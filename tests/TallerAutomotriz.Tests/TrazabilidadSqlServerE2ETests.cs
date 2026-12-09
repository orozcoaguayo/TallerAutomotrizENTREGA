using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;
using TallerAutomotriz.Application.DTOs;
using TallerAutomotriz.Application.Interfaces;
using TallerAutomotriz.Infrastructure.Persistence;

namespace TallerAutomotriz.Tests;

/// <summary>
/// Validación E2E real de trazabilidad y auditoría contra SQL Server (TallerAutomotrizDB_Pruebas):
/// comprueba INSERT, UPDATE, DELETE en bitacora_cambios, valores anteriores/nuevos,
/// historial_estado_orden, usuario autenticado, atomicidad y cero duplicados.
/// </summary>
public sealed class TrazabilidadSqlServerE2ETests : IClassFixture<ApiTestFixture>
{
    private readonly ApiTestFixture _fixture;

    public TrazabilidadSqlServerE2ETests(ApiTestFixture fixture) => _fixture = fixture;

    private sealed class InvalidUserForAtomicityTest : ICurrentUserService
    {
        public bool IsAuthenticated => true;
        public int? IdUsuario => 99999999; // Violación intencional de FK_bitacora_cambios_id_usuario
        public long? IdSesion => null;
        public string Username => "usuario_inexistente";
        public string IpAddress => "127.0.0.1";
        public string? UserAgent => "AtomicityTest";
        public bool IsAdmin => false;
        public bool HasPermission(string clavePermiso) => false;
    }

    [Fact]
    public async Task E2E_SqlServer_InsertUpdateDelete_Historial_UsuarioAutenticado_YCeroDuplicados()
    {
        var suffix = Guid.NewGuid().ToString("N")[..6].ToUpperInvariant();

        // 0. Identidad autenticada real del servidor (/api/auth/me)
        var meResp = await _fixture.Client.GetAsync("/api/auth/me");
        Assert.Equal(HttpStatusCode.OK, meResp.StatusCode);
        var meJson = await meResp.Content.ReadFromJsonAsync<JsonElement>();
        var idUsuarioAutenticado = meJson.GetProperty("idUsuario").GetInt32();
        Assert.True(idUsuarioAutenticado > 0);

        // 1. INSERT: Cliente -> Vehículo -> Recepción -> Orden (con idUsuario suplantado = 99999)
        var cliResp = await _fixture.Client.PostAsJsonAsync("/api/clientes", new
        {
            tipoPersona = "fisica",
            nombreRazonSocial = $"Cliente Traz {suffix}",
            apellidoPaterno = "SQL",
            limiteCredito = 3000m,
            aceptaAvisoPrivacidad = true,
            fechaAceptacionAviso = DateTime.UtcNow.AddMinutes(-1)
        });
        Assert.Equal(HttpStatusCode.Created, cliResp.StatusCode);
        var cliente = await cliResp.Content.ReadFromJsonAsync<ClienteDto>();

        var vin = $"3VWTRA{suffix}12345".Replace('I', '1').Replace('O', '0').Replace('Q', '9');
        var vehResp = await _fixture.Client.PostAsJsonAsync("/api/vehiculos", new
        {
            idModelo = 1,
            vin,
            placas = $"TRZ{suffix[..4]}",
            anioModelo = 2024,
            color = "Azul"
        });
        Assert.Equal(HttpStatusCode.Created, vehResp.StatusCode);
        var vehiculo = await vehResp.Content.ReadFromJsonAsync<VehiculoDto>();

        var recResp = await _fixture.Client.PostAsJsonAsync("/api/recepciones", new
        {
            idVehiculo = vehiculo!.IdVehiculo,
            idCliente = cliente!.IdCliente,
            idEmpleadoRecepciona = 1,
            nivelCombustible = "3/4",
            motivoIngreso = "Validación trazabilidad SQL Server",
            kilometraje = 41500
        });
        Assert.Equal(HttpStatusCode.Created, recResp.StatusCode);
        var recepcion = await recResp.Content.ReadFromJsonAsync<RecepcionDto>();

        var otResp = await _fixture.Client.PostAsJsonAsync("/api/ordenes/desde-recepcion", new
        {
            idRecepcion = recepcion!.IdRecepcion,
            idEmpleadoAsesor = 1,
            idUsuario = 99999, // Debe ser ignorado por el servidor
            tipoOrden = "correctivo",
            prioridad = "normal",
            comentario = "Apertura trazabilidad SQL"
        });
        Assert.Equal(HttpStatusCode.Created, otResp.StatusCode);
        var orden = await otResp.Content.ReadFromJsonAsync<OrdenTrabajoDto>();
        var idOrden = orden!.IdOrdenTrabajo;

        // 2. UPDATE en ordenes_trabajo (prioridad y tipoOrden)
        var updResp = await _fixture.Client.PutAsJsonAsync($"/api/ordenes/{idOrden}", new
        {
            idEmpleadoAsesor = 1,
            tipoOrden = "preventivo",
            prioridad = "urgente",
            fechaPromesaEntrega = DateTime.UtcNow.AddDays(3)
        });
        Assert.Equal(HttpStatusCode.OK, updResp.StatusCode);

        // 3. Cambio de estado (PATCH /api/ordenes/{id}/estado) -> historial_estado_orden + bitacora_cambios
        var estados = await _fixture.Client.GetFromJsonAsync<List<EstadoOrdenDto>>("/api/ordenes/catalogos/estados");
        var estadoSiguiente = estados!.FirstOrDefault(e => e.IdEstadoOrden != orden.IdEstadoOrden);
        if (estadoSiguiente is null)
        {
            using var seedScope = _fixture.Factory.Services.CreateScope();
            var seedDb = seedScope.ServiceProvider.GetRequiredService<TallerAutomotrizDbContext>();
            var nuevoEstado = new TallerAutomotriz.Domain.Entities.EstadosOrden
            {
                ClaveEstado = "en_diagnostico_e2e",
                NombreEstado = "En diagnóstico (E2E)",
                OrdenFlujo = 2,
                EsFinal = false,
                ColorHex = "#38BDF8"
            };
            seedDb.EstadosOrdens.Add(nuevoEstado);
            await seedDb.SaveChangesAsync();
            estadoSiguiente = new EstadoOrdenDto
            {
                IdEstadoOrden = nuevoEstado.IdEstadoOrden,
                ClaveEstado = nuevoEstado.ClaveEstado,
                NombreEstado = nuevoEstado.NombreEstado,
                OrdenFlujo = nuevoEstado.OrdenFlujo,
                EsFinal = nuevoEstado.EsFinal
            };
        }

        var patchEstado = await _fixture.Client.PatchAsJsonAsync($"/api/ordenes/{idOrden}/estado", new
        {
            idEstadoOrden = estadoSiguiente.IdEstadoOrden,
            idUsuario = 99999, // Debe ser ignorado por el servidor
            comentario = "Avance de estado en SQL Server"
        });
        Assert.Equal(HttpStatusCode.OK, patchEstado.StatusCode);

        // 4. INSERT + DELETE en observaciones_diagnostico para comprobar auditoría de DELETE real en SQL Server
        var diagResp = await _fixture.Client.PostAsJsonAsync("/api/diagnosticos", new
        {
            idOrdenTrabajo = idOrden,
            idEmpleadoTecnico = 1,
            sintomaConfirmado = "Vibración en suspensión delantera",
            requiereReparacion = true
        });
        Assert.Equal(HttpStatusCode.Created, diagResp.StatusCode);
        var diag = await diagResp.Content.ReadFromJsonAsync<DiagnosticoDto>();

        var obsResp = await _fixture.Client.PostAsJsonAsync($"/api/diagnosticos/{diag!.IdDiagnostico}/observaciones", new
        {
            idEmpleado = 1,
            tipoObservacion = "nota_interna",
            texto = "Observación temporal para prueba DELETE en bitácora",
            visibleCliente = false
        });
        Assert.Equal(HttpStatusCode.Created, obsResp.StatusCode);
        var obs = await obsResp.Content.ReadFromJsonAsync<ObservacionDiagnosticoDto>();

        var delObsResp = await _fixture.Client.DeleteAsync(
            $"/api/diagnosticos/{diag.IdDiagnostico}/observaciones/{obs!.IdObservacionDiagnostico}");
        Assert.Equal(HttpStatusCode.NoContent, delObsResp.StatusCode);

        // 5. Garantía (servicio heredado que también invoca IAuditService.LogChangeAsync) -> comprobar CERO duplicados
        var garResp = await _fixture.Client.PostAsJsonAsync("/api/garantias", new
        {
            idOrdenTrabajo = idOrden,
            tipoGarantia = "mano_obra",
            fechaInicio = DateOnly.FromDateTime(DateTime.UtcNow),
            fechaVencimiento = DateOnly.FromDateTime(DateTime.UtcNow.AddDays(90)),
            kilometrajeLimite = 5000,
            condiciones = "Prueba de cero duplicados en bitacora_cambios"
        });
        Assert.Equal(HttpStatusCode.Created, garResp.StatusCode);
        var garantia = await garResp.Content.ReadFromJsonAsync<GarantiaDto>();

        var garUpdResp = await _fixture.Client.PatchAsJsonAsync($"/api/garantias/{garantia!.IdGarantia}/estatus", new
        {
            estatus = "vencida"
        });
        Assert.Equal(HttpStatusCode.OK, garUpdResp.StatusCode);

        // 6. Verificación directa en SQL Server (TallerAutomotrizDB_Pruebas)
        using var scope = _fixture.Factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<TallerAutomotrizDbContext>();

        // 6a. Verificar historial_estado_orden
        var historial = await db.HistorialEstadoOrdens
            .AsNoTracking()
            .Where(h => h.IdOrdenTrabajo == idOrden)
            .OrderBy(h => h.IdHistorialEstado)
            .ToListAsync();
        Assert.Equal(2, historial.Count);
        Assert.Null(historial[0].IdEstadoAnterior);
        Assert.Equal(orden.IdEstadoOrden, historial[0].IdEstadoNuevo);
        Assert.Equal(idUsuarioAutenticado, historial[0].IdUsuario);
        Assert.Equal(orden.IdEstadoOrden, historial[1].IdEstadoAnterior);
        Assert.Equal(estadoSiguiente.IdEstadoOrden, historial[1].IdEstadoNuevo);
        Assert.Equal(idUsuarioAutenticado, historial[1].IdUsuario);
        Assert.Equal("Avance de estado en SQL Server", historial[1].Comentario);

        // 6b. Verificar INSERT y UPDATE en bitacora_cambios para ordenes_trabajo
        var logsOrden = await db.BitacoraCambios
            .AsNoTracking()
            .Where(b => b.TablaAfectada == "ordenes_trabajo" && b.IdRegistro == idOrden.ToString())
            .OrderBy(b => b.IdBitacoraCambio)
            .ToListAsync();
        Assert.Equal(3, logsOrden.Count); // 1 INSERT + 1 UPDATE (Put) + 1 UPDATE (Patch estado)
        Assert.Equal("INSERT", logsOrden[0].Accion);
        Assert.Null(logsOrden[0].ValoresAnteriores);
        Assert.Contains(orden.FolioOrden, logsOrden[0].ValoresNuevos);
        Assert.All(logsOrden, l => Assert.Equal(idUsuarioAutenticado, l.IdUsuario));

        Assert.Equal("UPDATE", logsOrden[1].Accion);
        using (var antes = JsonDocument.Parse(logsOrden[1].ValoresAnteriores!))
        using (var nuevos = JsonDocument.Parse(logsOrden[1].ValoresNuevos!))
        {
            Assert.Equal("normal", antes.RootElement.GetProperty("prioridad").GetString());
            Assert.Equal("urgente", nuevos.RootElement.GetProperty("prioridad").GetString());
            Assert.Equal("correctivo", antes.RootElement.GetProperty("tipo_orden").GetString());
            Assert.Equal("preventivo", nuevos.RootElement.GetProperty("tipo_orden").GetString());
        }

        // 6c. Verificar DELETE real en bitacora_cambios para observaciones_diagnostico
        var logDelete = await db.BitacoraCambios
            .AsNoTracking()
            .SingleAsync(b => b.TablaAfectada == "observaciones_diagnostico"
                           && b.IdRegistro == obs.IdObservacionDiagnostico.ToString()
                           && b.Accion == "DELETE");
        Assert.Equal(idUsuarioAutenticado, logDelete.IdUsuario);
        Assert.NotNull(logDelete.ValoresAnteriores);
        Assert.Contains("prueba DELETE", logDelete.ValoresAnteriores);
        Assert.Null(logDelete.ValoresNuevos);

        // 6d. Verificar CERO duplicados en garantias (donde GarantiaService también llama LogChangeAsync)
        var logsGarantiaInsert = await db.BitacoraCambios
            .AsNoTracking()
            .Where(b => b.TablaAfectada == "garantias" && b.IdRegistro == garantia.IdGarantia.ToString() && b.Accion == "INSERT")
            .ToListAsync();
        var logsGarantiaUpdate = await db.BitacoraCambios
            .AsNoTracking()
            .Where(b => b.TablaAfectada == "garantias" && b.IdRegistro == garantia.IdGarantia.ToString() && b.Accion == "UPDATE")
            .ToListAsync();
        Assert.Single(logsGarantiaInsert);
        Assert.Single(logsGarantiaUpdate);
        using (var garAntes = JsonDocument.Parse(logsGarantiaUpdate[0].ValoresAnteriores!))
        using (var garNuevos = JsonDocument.Parse(logsGarantiaUpdate[0].ValoresNuevos!))
        {
            Assert.Equal("vigente", garAntes.RootElement.GetProperty("estatus").GetString());
            Assert.Equal("vencida", garNuevos.RootElement.GetProperty("estatus").GetString());
        }

        // 7. Verificar ATOMICIDAD: si la inserción en bitacora_cambios falla (FK inválida en UPDATE),
        // la modificación de negocio sobre ordenes_trabajo DEBE revertirse en SQL Server.
        var connStr = db.Database.GetConnectionString()!;
        var brokenInterceptor = new AuditSaveChangesInterceptor(new InvalidUserForAtomicityTest(), new AuditScopeTracker());
        var atomicOptions = new DbContextOptionsBuilder<TallerAutomotrizDbContext>()
            .UseSqlServer(connStr)
            .AddInterceptors(brokenInterceptor)
            .Options;

        await using (var atomicDb = new TallerAutomotrizDbContext(atomicOptions))
        {
            var ordenEnSql = await atomicDb.OrdenesTrabajos.FirstAsync(o => o.IdOrdenTrabajo == idOrden);
            var prioridadAntes = ordenEnSql.Prioridad;
            ordenEnSql.Prioridad = "baja";

            await Assert.ThrowsAsync<DbUpdateException>(() => atomicDb.SaveChangesAsync());

            // Comprobar en una consulta fresca que el cambio fue revertido atómicamente en SQL Server
            var prioridadDespues = await db.OrdenesTrabajos
                .AsNoTracking()
                .Where(o => o.IdOrdenTrabajo == idOrden)
                .Select(o => o.Prioridad)
                .SingleAsync();
            Assert.Equal(prioridadAntes, prioridadDespues);
        }
    }
}
