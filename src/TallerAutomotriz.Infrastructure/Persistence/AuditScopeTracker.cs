namespace TallerAutomotriz.Infrastructure.Persistence;

/// <summary>
/// Rastrea por petición HTTP (Scoped) los registros ya capturados por
/// <see cref="AuditSaveChangesInterceptor"/> para evitar entradas duplicadas
/// en <c>bitacora_cambios</c> cuando un servicio también invoca <c>IAuditService.LogChangeAsync</c>.
/// </summary>
public sealed class AuditScopeTracker
{
    private readonly HashSet<string> _recorded = new(StringComparer.OrdinalIgnoreCase);

    public void MarkRecorded(string tabla, string idRegistro, string accion)
        => _recorded.Add(BuildKey(tabla, idRegistro, accion));

    public bool WasRecorded(string tabla, string idRegistro, string accion)
        => _recorded.Contains(BuildKey(tabla, idRegistro, accion));

    private static string BuildKey(string tabla, string idRegistro, string accion)
        => $"{tabla.Trim()}|{idRegistro.Trim()}|{accion.Trim().ToUpperInvariant()}";
}
