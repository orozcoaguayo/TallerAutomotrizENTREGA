using System.Text.Json;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.ChangeTracking;
using Microsoft.EntityFrameworkCore.Diagnostics;
using TallerAutomotriz.Application.Interfaces;
using TallerAutomotriz.Domain.Entities;

namespace TallerAutomotriz.Infrastructure.Persistence;

/// <summary>
/// Interceptor centralizado de Entity Framework Core que registra automáticamente
/// INSERT, UPDATE y DELETE de las tablas de negocio en <c>bitacora_cambios</c>,
/// conservando usuario autenticado, IP, fecha/hora, valores anteriores y valores nuevos.
/// Respeta íntegro el esquema existente de <c>TallerAutomotrizDB</c>.
/// </summary>
public sealed class AuditSaveChangesInterceptor : SaveChangesInterceptor
{
    private static readonly JsonSerializerOptions JsonOptions = new()
    {
        WriteIndented = false
    };

    /// <summary>
    /// Tablas de auditoría/sesiones excluidas para evitar recursión o ruido operativo.
    /// </summary>
    private static readonly HashSet<string> ExcludedTables = new(StringComparer.OrdinalIgnoreCase)
    {
        "bitacora_cambios",
        "bitacora_acceso",
        "intentos_acceso",
        "sesiones"
    };

    /// <summary>
    /// Fragmentos de nombres de columnas sensibles que nunca deben guardarse en bitácora.
    /// </summary>
    private static readonly string[] SensitiveColumnFragments =
    {
        "contrasena",
        "password",
        "hash",
        "salt",
        "token",
        "secret",
        "clave_acceso"
    };

    private readonly ICurrentUserService _currentUser;
    private readonly AuditScopeTracker _tracker;
    private readonly List<PendingInsertAudit> _pendingInserts = new();
    private bool _isSavingAudit;

    public AuditSaveChangesInterceptor(ICurrentUserService currentUser, AuditScopeTracker tracker)
    {
        _currentUser = currentUser;
        _tracker = tracker;
    }

    public override InterceptionResult<int> SavingChanges(
        DbContextEventData eventData,
        InterceptionResult<int> result)
    {
        if (eventData.Context is not null)
        {
            PrepareAuditEntries(eventData.Context);
        }

        return base.SavingChanges(eventData, result);
    }

    public override ValueTask<InterceptionResult<int>> SavingChangesAsync(
        DbContextEventData eventData,
        InterceptionResult<int> result,
        CancellationToken cancellationToken = default)
    {
        if (eventData.Context is not null)
        {
            PrepareAuditEntries(eventData.Context);
        }

        return base.SavingChangesAsync(eventData, result, cancellationToken);
    }

    public override int SavedChanges(SaveChangesCompletedEventData eventData, int result)
    {
        if (eventData.Context is not null && !_isSavingAudit && _pendingInserts.Count > 0)
        {
            PersistPendingInserts(eventData.Context);
        }

        return base.SavedChanges(eventData, result);
    }

    public override async ValueTask<int> SavedChangesAsync(
        SaveChangesCompletedEventData eventData,
        int result,
        CancellationToken cancellationToken = default)
    {
        if (eventData.Context is not null && !_isSavingAudit && _pendingInserts.Count > 0)
        {
            await PersistPendingInsertsAsync(eventData.Context, cancellationToken);
        }

        return await base.SavedChangesAsync(eventData, result, cancellationToken);
    }

    public override void SaveChangesFailed(DbContextErrorEventData eventData)
    {
        _pendingInserts.Clear();
        base.SaveChangesFailed(eventData);
    }

    public override Task SaveChangesFailedAsync(
        DbContextErrorEventData eventData,
        CancellationToken cancellationToken = default)
    {
        _pendingInserts.Clear();
        return base.SaveChangesFailedAsync(eventData, cancellationToken);
    }

    private void PrepareAuditEntries(DbContext context)
    {
        if (_isSavingAudit)
            return;

        _pendingInserts.Clear();

        var idUsuario = _currentUser.IdUsuario;
        if (!idUsuario.HasValue || idUsuario.Value <= 0)
            return;

        var ip = Normalize(_currentUser.IpAddress, 45);
        var now = DateTime.UtcNow;
        var immediateEntries = new List<BitacoraCambio>();

        foreach (var entry in context.ChangeTracker.Entries().ToList())
        {
            if (entry.State is not (EntityState.Added or EntityState.Modified or EntityState.Deleted))
                continue;

            var tableName = entry.Metadata.GetTableName();
            if (string.IsNullOrWhiteSpace(tableName) || ExcludedTables.Contains(tableName))
                continue;

            var normalizedTable = Normalize(tableName, 64);

            if (entry.State == EntityState.Added)
            {
                var nuevos = BuildValuesDictionary(entry, useOriginal: false, onlyModified: false);
                if (nuevos.Count == 0)
                    continue;

                _pendingInserts.Add(new PendingInsertAudit(
                    entry,
                    normalizedTable,
                    idUsuario.Value,
                    ip,
                    now,
                    nuevos));
            }
            else if (entry.State == EntityState.Modified)
            {
                var anteriores = new Dictionary<string, object?>();
                var nuevos = new Dictionary<string, object?>();

                foreach (var prop in entry.Properties)
                {
                    if (!prop.IsModified)
                        continue;

                    var colName = prop.Metadata.GetColumnName() ?? prop.Metadata.Name;
                    if (IsSensitive(colName))
                        continue;

                    if (Equals(prop.OriginalValue, prop.CurrentValue))
                        continue;

                    anteriores[colName] = prop.OriginalValue;
                    nuevos[colName] = prop.CurrentValue;
                }

                // Si solo cambiaron columnas sensibles (ej. contrasena_hash), no exponemos datos aquí.
                if (nuevos.Count == 0)
                    continue;

                var idRegistro = ExtractPrimaryKey(entry);
                immediateEntries.Add(new BitacoraCambio
                {
                    IdUsuario = idUsuario.Value,
                    TablaAfectada = normalizedTable,
                    IdRegistro = idRegistro,
                    Accion = "UPDATE",
                    ValoresAnteriores = JsonSerializer.Serialize(anteriores, JsonOptions),
                    ValoresNuevos = JsonSerializer.Serialize(nuevos, JsonOptions),
                    DireccionIp = ip,
                    FechaCambio = now
                });

                _tracker.MarkRecorded(normalizedTable, idRegistro, "UPDATE");
            }
            else if (entry.State == EntityState.Deleted)
            {
                var anteriores = BuildValuesDictionary(entry, useOriginal: true, onlyModified: false);
                var idRegistro = ExtractPrimaryKey(entry);

                immediateEntries.Add(new BitacoraCambio
                {
                    IdUsuario = idUsuario.Value,
                    TablaAfectada = normalizedTable,
                    IdRegistro = idRegistro,
                    Accion = "DELETE",
                    ValoresAnteriores = anteriores.Count > 0
                        ? JsonSerializer.Serialize(anteriores, JsonOptions)
                        : null,
                    ValoresNuevos = null,
                    DireccionIp = ip,
                    FechaCambio = now
                });

                _tracker.MarkRecorded(normalizedTable, idRegistro, "DELETE");
            }
        }

        if (immediateEntries.Count > 0)
        {
            context.Set<BitacoraCambio>().AddRange(immediateEntries);
        }
    }

    private void PersistPendingInserts(DbContext context)
    {
        var items = BuildInsertAuditRows();
        if (items.Count == 0)
            return;

        _isSavingAudit = true;
        try
        {
            context.Set<BitacoraCambio>().AddRange(items);
            context.SaveChanges();
        }
        finally
        {
            _isSavingAudit = false;
        }
    }

    private async Task PersistPendingInsertsAsync(DbContext context, CancellationToken cancellationToken)
    {
        var items = BuildInsertAuditRows();
        if (items.Count == 0)
            return;

        _isSavingAudit = true;
        try
        {
            context.Set<BitacoraCambio>().AddRange(items);
            await context.SaveChangesAsync(cancellationToken);
        }
        finally
        {
            _isSavingAudit = false;
        }
    }

    private List<BitacoraCambio> BuildInsertAuditRows()
    {
        var snapshot = _pendingInserts.ToList();
        _pendingInserts.Clear();

        var rows = new List<BitacoraCambio>(snapshot.Count);
        foreach (var item in snapshot)
        {
            var idRegistro = ExtractPrimaryKey(item.Entry);
            // Actualizar el valor de la clave primaria generada por SQL Server en valores_nuevos.
            var pk = item.Entry.Metadata.FindPrimaryKey();
            if (pk is not null)
            {
                foreach (var pkProp in pk.Properties)
                {
                    var colName = pkProp.GetColumnName() ?? pkProp.Name;
                    if (!IsSensitive(colName))
                    {
                        item.ValoresNuevos[colName] = item.Entry.Property(pkProp.Name).CurrentValue;
                    }
                }
            }

            rows.Add(new BitacoraCambio
            {
                IdUsuario = item.IdUsuario,
                TablaAfectada = item.TablaAfectada,
                IdRegistro = idRegistro,
                Accion = "INSERT",
                ValoresAnteriores = null,
                ValoresNuevos = JsonSerializer.Serialize(item.ValoresNuevos, JsonOptions),
                DireccionIp = item.DireccionIp,
                FechaCambio = item.FechaCambio
            });

            _tracker.MarkRecorded(item.TablaAfectada, idRegistro, "INSERT");
        }

        return rows;
    }

    private static Dictionary<string, object?> BuildValuesDictionary(
        EntityEntry entry,
        bool useOriginal,
        bool onlyModified)
    {
        var dict = new Dictionary<string, object?>();
        foreach (var prop in entry.Properties)
        {
            if (onlyModified && !prop.IsModified)
                continue;

            var colName = prop.Metadata.GetColumnName() ?? prop.Metadata.Name;
            if (IsSensitive(colName))
                continue;

            var value = useOriginal ? prop.OriginalValue : prop.CurrentValue;
            if (value is not null)
            {
                dict[colName] = value;
            }
        }

        return dict;
    }

    private static string ExtractPrimaryKey(EntityEntry entry)
    {
        var pk = entry.Metadata.FindPrimaryKey();
        if (pk is null || pk.Properties.Count == 0)
            return "0";

        var parts = pk.Properties
            .Select(p => entry.Property(p.Name).CurrentValue?.ToString()
                      ?? entry.Property(p.Name).OriginalValue?.ToString()
                      ?? "0");

        return Normalize(string.Join(":", parts), 40);
    }

    private static bool IsSensitive(string columnName)
    {
        foreach (var fragment in SensitiveColumnFragments)
        {
            if (columnName.Contains(fragment, StringComparison.OrdinalIgnoreCase))
                return true;
        }

        return false;
    }

    private static string Normalize(string? value, int maxLength)
    {
        var trimmed = string.IsNullOrWhiteSpace(value) ? "desconocida" : value.Trim();
        return trimmed.Length > maxLength ? trimmed[..maxLength] : trimmed;
    }

    private sealed record PendingInsertAudit(
        EntityEntry Entry,
        string TablaAfectada,
        int IdUsuario,
        string DireccionIp,
        DateTime FechaCambio,
        Dictionary<string, object?> ValoresNuevos);
}
