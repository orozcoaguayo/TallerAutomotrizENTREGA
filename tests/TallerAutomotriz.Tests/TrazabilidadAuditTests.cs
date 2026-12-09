using System.Text.Json;
using Microsoft.EntityFrameworkCore;
using TallerAutomotriz.Application.DTOs;
using TallerAutomotriz.Application.Interfaces;
using TallerAutomotriz.Application.Models;
using TallerAutomotriz.Domain.Entities;
using TallerAutomotriz.Infrastructure.Persistence;
using TallerAutomotriz.Infrastructure.Services;

namespace TallerAutomotriz.Tests;

/// <summary>
/// Pruebas funcionales de trazabilidad y auditoría centralizada:
/// verifica historial_estado_orden, bitacora_cambios (INSERT/UPDATE/DELETE),
/// valores anteriores/nuevos, usuario autenticado, IP, fecha/hora, filtrado de
/// campos sensibles y deduplicación con AuditService.
/// </summary>
public sealed class TrazabilidadAuditTests
{
    private sealed class FakeCurrentUserService : ICurrentUserService
    {
        public bool IsAuthenticated { get; set; } = true;
        public int? IdUsuario { get; set; } = 7;
        public long? IdSesion { get; set; } = 100;
        public string Username { get; set; } = "auditor_test";
        public string IpAddress { get; set; } = "192.168.10.25";
        public string? UserAgent { get; set; } = "NexaSoft-Test";
        public bool IsAdmin { get; set; } = true;
        public bool HasPermission(string clavePermiso) => true;
    }

    private static (TallerAutomotrizDbContext Db, FakeCurrentUserService User, AuditScopeTracker Tracker) NewAuditedDb()
    {
        var user = new FakeCurrentUserService();
        var tracker = new AuditScopeTracker();
        var interceptor = new AuditSaveChangesInterceptor(user, tracker);
        var options = new DbContextOptionsBuilder<TallerAutomotrizDbContext>()
            .UseInMemoryDatabase($"taller-trazabilidad-{Guid.NewGuid():N}")
            .AddInterceptors(interceptor)
            .Options;

        var db = new TallerAutomotrizDbContext(options);

        // Sembrar datos base sin usuario autenticado para no ensuciar la bitácora de prueba.
        user.IdUsuario = null;
        SeedBase(db);
        user.IdUsuario = 7;

        return (db, user, tracker);
    }

    private static void SeedBase(TallerAutomotrizDbContext db)
    {
        db.Clientes.Add(new Cliente
        {
            IdCliente = 1,
            TipoPersona = "fisica",
            NombreRazonSocial = "Carlos Ramírez",
            Rfc = "RAC900101AAA",
            FechaRegistro = DateTime.UtcNow,
            Activo = true
        });
        db.Vehiculos.Add(new Vehiculo
        {
            IdVehiculo = 1,
            IdModelo = 1,
            Vin = "3VWTEST00A0000099",
            Placas = "JAL-9099",
            AnioModelo = 2023,
            Color = "Gris",
            FechaRegistro = DateTime.UtcNow,
            Activo = true
        });
        db.Empleados.AddRange(
            new Empleado
            {
                IdEmpleado = 1, IdPuesto = 1, NumeroEmpleado = "EMP001",
                Nombre = "Ana", ApellidoPaterno = "López",
                Curp = "CURP010101AAA", Rfc = "RFC010101AAA", Nss = "NSS010101",
                FechaNacimiento = new DateOnly(1990, 1, 1), FechaIngreso = new DateOnly(2021, 1, 1),
                SalarioDiario = 500, Estatus = "activo"
            },
            new Empleado
            {
                IdEmpleado = 2, IdPuesto = 2, NumeroEmpleado = "EMP002",
                Nombre = "Luis", ApellidoPaterno = "Mendoza",
                Curp = "CURP020202BBB", Rfc = "RFC020202BBB", Nss = "NSS020202",
                FechaNacimiento = new DateOnly(1988, 5, 10), FechaIngreso = new DateOnly(2020, 3, 15),
                SalarioDiario = 650, Estatus = "activo"
            });
        db.Usuarios.AddRange(
            new Usuario
            {
                IdUsuario = 7, NombreUsuario = "auditor_test", CorreoElectronico = "auditor@nexasoft.mx",
                ContrasenaHash = "HASH_SECRETO_1", AlgoritmoHash = "PBKDF2-SHA256",
                FechaCreacion = DateTime.UtcNow, Activo = true
            },
            new Usuario
            {
                IdUsuario = 99, NombreUsuario = "suplantado", CorreoElectronico = "otro@nexasoft.mx",
                ContrasenaHash = "HASH_SECRETO_2", AlgoritmoHash = "PBKDF2-SHA256",
                FechaCreacion = DateTime.UtcNow, Activo = true
            });
        db.EstadosOrdens.AddRange(
            new EstadosOrden { IdEstadoOrden = 1, ClaveEstado = "recibida", NombreEstado = "Recibida", OrdenFlujo = 1, EsFinal = false },
            new EstadosOrden { IdEstadoOrden = 2, ClaveEstado = "diagnostico", NombreEstado = "En diagnóstico", OrdenFlujo = 2, EsFinal = false },
            new EstadosOrden { IdEstadoOrden = 3, ClaveEstado = "en_reparacion", NombreEstado = "En reparación", OrdenFlujo = 3, EsFinal = false },
            new EstadosOrden { IdEstadoOrden = 4, ClaveEstado = "entregada", NombreEstado = "Entregada", OrdenFlujo = 4, EsFinal = true });
        db.Impuestos.Add(new Impuesto
        {
            IdImpuesto = 1, ClaveSat = "002", NombreImpuesto = "IVA 16%", TipoFactor = "tasa", Tasa = 0.16m, AplicaA = "traslado", Activo = true
        });
        db.CatalogoServicios.Add(new CatalogoServicio
        {
            IdServicio = 1, CodigoServicio = "SRV-100", NombreServicio = "Afinación mayor",
            IdImpuesto = 1, PrecioBase = 1500m, HorasEstandar = 2m, GarantiaDias = 90, Activo = true
        });
        db.SaveChanges();
    }

    [Fact]
    public async Task Prueba1_2_3_4_5_6_TrazabilidadCompletaDeOrden_RegistraHistorialYBitacora()
    {
        var (db, user, _) = NewAuditedDb();
        await using var _ = db;

        var recepciones = new RecepcionService(db);
        var ordenes = new OrdenService(db, user);

        // PRUEBA 1: Crear recepción + orden de trabajo y verificar relación recepción -> vehículo -> orden
        var rec = await recepciones.CreateAsync(new RecepcionSaveRequest
        {
            IdCliente = 1,
            IdVehiculo = 1,
            IdEmpleadoRecepciona = 1,
            NivelCombustible = "3/4",
            MotivoIngreso = "Ruido en frenos delanteros",
            Kilometraje = 62500
        });
        Assert.Equal(ServiceStatus.Ok, rec.Status);

        // Enviamos un IdUsuario distinto (99) en el request para comprobar que prevalece el usuario autenticado (7)
        var ord = await ordenes.CreateFromRecepcionAsync(new OrdenCreacionRequest
        {
            IdRecepcion = rec.Data!.IdRecepcion,
            IdEmpleadoAsesor = 2,
            IdUsuario = 99,
            TipoOrden = "correctivo",
            Prioridad = "normal",
            Comentario = "Apertura inicial"
        });
        Assert.Equal(ServiceStatus.Ok, ord.Status);
        var idOrden = ord.Data!.IdOrdenTrabajo;

        // Verificar INSERT en bitacora_cambios para recepciones, historial_kilometraje y ordenes_trabajo
        var insertOrden = await db.BitacoraCambios
            .SingleAsync(b => b.TablaAfectada == "ordenes_trabajo" && b.IdRegistro == idOrden.ToString() && b.Accion == "INSERT");
        Assert.Equal(7, insertOrden.IdUsuario);
        Assert.Equal("192.168.10.25", insertOrden.DireccionIp);
        Assert.Null(insertOrden.ValoresAnteriores);
        Assert.Contains(ord.Data.FolioOrden, insertOrden.ValoresNuevos);
        Assert.True(insertOrden.FechaCambio <= DateTime.UtcNow);

        Assert.True(await db.BitacoraCambios.AnyAsync(b => b.TablaAfectada == "recepciones" && b.Accion == "INSERT"));
        Assert.True(await db.BitacoraCambios.AnyAsync(b => b.TablaAfectada == "historial_kilometraje" && b.Accion == "INSERT"));

        // PRUEBA 2: Cambiar estado de la orden -> historial_estado_orden + bitacora_cambios
        var cambioEstado = await ordenes.ChangeStatusAsync(idOrden, new OrdenCambioEstadoRequest
        {
            IdEstadoOrden = 2,
            IdUsuario = 99, // debe ignorarse y usar 7
            Comentario = "Pasa a diagnóstico"
        });
        Assert.Equal(ServiceStatus.Ok, cambioEstado.Status);

        var historial = await db.HistorialEstadoOrdens
            .Where(h => h.IdOrdenTrabajo == idOrden)
            .OrderBy(h => h.IdHistorialEstado)
            .ToListAsync();
        Assert.Equal(2, historial.Count);
        Assert.Null(historial[0].IdEstadoAnterior);
        Assert.Equal(1, historial[0].IdEstadoNuevo);
        Assert.Equal(7, historial[0].IdUsuario);
        Assert.Equal(1, historial[1].IdEstadoAnterior);
        Assert.Equal(2, historial[1].IdEstadoNuevo);
        Assert.Equal(7, historial[1].IdUsuario);
        Assert.Equal("Pasa a diagnóstico", historial[1].Comentario);

        // PRUEBA 3, 4, 5, 6: Modificar datos de la orden -> bitacora_cambios con valores anteriores y nuevos
        var update = await ordenes.UpdateAsync(idOrden, new OrdenUpdateRequest
        {
            IdEmpleadoAsesor = 1,
            TipoOrden = "preventivo",
            Prioridad = "urgente",
            FechaPromesaEntrega = DateTime.UtcNow.AddDays(2)
        });
        Assert.Equal(ServiceStatus.Ok, update.Status);

        var updatesOrden = await db.BitacoraCambios
            .Where(b => b.TablaAfectada == "ordenes_trabajo" && b.IdRegistro == idOrden.ToString() && b.Accion == "UPDATE")
            .OrderBy(b => b.IdBitacoraCambio)
            .ToListAsync();
        Assert.Equal(2, updatesOrden.Count); // 1 por cambio de estado + 1 por UpdateAsync

        var updateDatos = updatesOrden[1];
        Assert.Equal(7, updateDatos.IdUsuario);
        Assert.Equal("192.168.10.25", updateDatos.DireccionIp);
        Assert.NotNull(updateDatos.ValoresAnteriores);
        Assert.NotNull(updateDatos.ValoresNuevos);

        using var antesDoc = JsonDocument.Parse(updateDatos.ValoresAnteriores!);
        using var nuevosDoc = JsonDocument.Parse(updateDatos.ValoresNuevos!);
        Assert.Equal("normal", antesDoc.RootElement.GetProperty("prioridad").GetString());
        Assert.Equal("urgente", nuevosDoc.RootElement.GetProperty("prioridad").GetString());
        Assert.Equal("correctivo", antesDoc.RootElement.GetProperty("tipo_orden").GetString());
        Assert.Equal("preventivo", nuevosDoc.RootElement.GetProperty("tipo_orden").GetString());
    }

    [Fact]
    public async Task Interceptor_NoRegistraDatosSensiblesYEvitaDuplicadosConAuditService()
    {
        var (db, user, tracker) = NewAuditedDb();
        await using var _ = db;

        // 1. Modificar contraseña del usuario: no debe exponerse en bitacora_cambios
        var usuario = await db.Usuarios.FindAsync(7);
        usuario!.ContrasenaHash = "NUEVO_HASH_SUPER_SECRETO";
        await db.SaveChangesAsync();

        var registrosUsuario = await db.BitacoraCambios
            .Where(b => b.TablaAfectada == "usuarios")
            .ToListAsync();
        Assert.Empty(registrosUsuario);

        // 2. Deduplicación con AuditService.LogChangeAsync en el mismo scope
        var auditService = new AuditService(db, user, tracker);
        var diagnosticos = new DiagnosticoService(db);
        var recepciones = new RecepcionService(db);
        var ordenes = new OrdenService(db, user);

        var rec = await recepciones.CreateAsync(new RecepcionSaveRequest
        {
            IdCliente = 1, IdVehiculo = 1, IdEmpleadoRecepciona = 1,
            NivelCombustible = "1/2", MotivoIngreso = "Test deduplicación"
        });
        var ord = await ordenes.CreateFromRecepcionAsync(new OrdenCreacionRequest
        {
            IdRecepcion = rec.Data!.IdRecepcion, IdEmpleadoAsesor = 2, IdUsuario = 7,
            TipoOrden = "correctivo", Prioridad = "normal"
        });
        var diag = await diagnosticos.CreateAsync(new DiagnosticoSaveRequest
        {
            IdOrdenTrabajo = ord.Data!.IdOrdenTrabajo,
            IdEmpleadoTecnico = 2,
            SintomaConfirmado = "Pastillas desgastadas",
            RequiereReparacion = true
        });
        Assert.Equal(ServiceStatus.Ok, diag.Status);

        // Simular llamada manual redundante de un servicio heredado en el mismo scope
        await auditService.LogChangeAsync("diagnosticos", diag.Data!.IdDiagnostico.ToString(), "INSERT", null, new { ok = true });

        var diagLogs = await db.BitacoraCambios
            .Where(b => b.TablaAfectada == "diagnosticos" && b.IdRegistro == diag.Data.IdDiagnostico.ToString() && b.Accion == "INSERT")
            .ToListAsync();
        Assert.Single(diagLogs);
    }
}
