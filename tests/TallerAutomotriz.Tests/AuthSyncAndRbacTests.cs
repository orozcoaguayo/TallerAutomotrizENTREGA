using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using Microsoft.AspNetCore.DataProtection;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Options;
using TallerAutomotriz.Application.DTOs;
using TallerAutomotriz.Application.Enums;
using TallerAutomotriz.Application.Interfaces;
using TallerAutomotriz.Infrastructure.Options;
using TallerAutomotriz.Infrastructure.Persistence;
using TallerAutomotriz.Infrastructure.Services;

namespace TallerAutomotriz.Tests;

/// <summary>
/// Pruebas de estabilización y seguridad:
/// - 8 escenarios de autenticación y sincronización idempotente del administrador.
/// - RBAC granular (401/403/200/201) en controladores corregidos.
/// - Correspondencia de 100 entidades, 807 columnas y 198 llaves foráneas.
/// </summary>
public sealed class AuthSyncAndRbacTests : IClassFixture<ApiTestFixture>
{
    private readonly ApiTestFixture _fixture;

    public AuthSyncAndRbacTests(ApiTestFixture fixture) => _fixture = fixture;

    private sealed class NoOpAuditService : IAuditService
    {
        public Task LogAccessAsync(int idUsuario, long? idSesion, string evento, string modulo, string? detalle = null, string? ipOverride = null, CancellationToken cancellationToken = default)
            => Task.CompletedTask;

        public Task LogChangeAsync(string tablaAfectada, string idRegistro, string accion, object? valoresAnteriores, object? valoresNuevos, int? idUsuarioOverride = null, CancellationToken cancellationToken = default)
            => Task.CompletedTask;
    }

    private static (TallerAutomotrizDbContext Db, AdminAccountService LocalAdmin, AuthService Auth, string TempDir) CreateIsolatedAuth(string setupToken = "TokenSeguro2026!")
    {
        var tempDir = Path.Combine(Path.GetTempPath(), "nexasoft-auth-test-" + Guid.NewGuid().ToString("N"));
        Directory.CreateDirectory(tempDir);

        var dbOptions = new DbContextOptionsBuilder<TallerAutomotrizDbContext>()
            .UseInMemoryDatabase("AuthSync_" + Guid.NewGuid().ToString("N"))
            .Options;
        var db = new TallerAutomotrizDbContext(dbOptions);

        var options = Options.Create(new TallerAutomotrizOptions
        {
            SetupToken = setupToken,
            AdminFilePath = Path.Combine(tempDir, "admin.json")
        });

        var dp = new EphemeralDataProtectionProvider();
        var localAdmin = new AdminAccountService(options, dp, tempDir);
        var auth = new AuthService(db, localAdmin, new NoOpAuditService());
        return (db, localAdmin, auth, tempDir);
    }

    [Fact]
    public async Task PrimeraConfiguracion_AdminExistente_Y_Duplicado_NoSobrescribeContrasena()
    {
        var (db, _, auth, tempDir) = CreateIsolatedAuth();
        try
        {
            // 1. Token inválido rechazado
            var badToken = await auth.CreateInitialAdminAsync("wrong-token", "admin_init", "ClaveInicial1!");
            Assert.Equal(AdminCreationResult.InvalidSetupToken, badToken);

            // 2. Primera configuración -> Created
            var created = await auth.CreateInitialAdminAsync("TokenSeguro2026!", "admin_init", "ClaveInicial1!");
            Assert.Equal(AdminCreationResult.Created, created);

            var userBefore = await db.Usuarios.AsNoTracking().SingleAsync(u => u.NombreUsuario == "admin_init");
            var hashOriginal = userBefore.ContrasenaHash;

            // 3. Intento con mismo usuario y otra contraseña -> AlreadyExists y NO sobrescribe hash
            var existingSame = await auth.CreateInitialAdminAsync("TokenSeguro2026!", "admin_init", "OtraClave999!");
            Assert.Equal(AdminCreationResult.AlreadyExists, existingSame);

            // 4. Intento de crear administrador duplicado con otro username -> AlreadyExists
            var duplicateOther = await auth.CreateInitialAdminAsync("TokenSeguro2026!", "admin_dos", "OtraClave999!");
            Assert.Equal(AdminCreationResult.AlreadyExists, duplicateOther);

            Assert.Equal(1, await db.Usuarios.CountAsync());
            var userAfter = await db.Usuarios.AsNoTracking().SingleAsync(u => u.NombreUsuario == "admin_init");
            Assert.Equal(hashOriginal, userAfter.ContrasenaHash);

            // 5. Login correcto con contraseña original
            var loginOk = await auth.LoginAsync(new LoginRequest { Username = "admin_init", Password = "ClaveInicial1!" }, "127.0.0.1", "xUnit");
            Assert.True(loginOk.Success);
            Assert.NotNull(loginOk.User);
            Assert.True(loginOk.User!.IdUsuario > 0);

            // 6. Contraseña incorrecta -> rechazada (no evade con admin local)
            var loginBadPass = await auth.LoginAsync(new LoginRequest { Username = "admin_init", Password = "OtraClave999!" }, "127.0.0.1", "xUnit");
            Assert.False(loginBadPass.Success);

            // 7. Usuario inexistente -> rechazado y registrado en IntentosAcceso
            var loginMissing = await auth.LoginAsync(new LoginRequest { Username = "no_existe", Password = "ClaveInicial1!" }, "127.0.0.1", "xUnit");
            Assert.False(loginMissing.Success);
            Assert.True(await db.IntentosAccesos.AnyAsync(i => i.NombreUsuarioIntentado == "no_existe" && i.Resultado == "usuario_inexistente"));
        }
        finally
        {
            await db.DisposeAsync();
            if (Directory.Exists(tempDir)) Directory.Delete(tempDir, recursive: true);
        }
    }

    [Fact]
    public async Task AdminLocalExistenteNoSincronizado_SeSincronizaIdempotentementeAlConectarSql()
    {
        var (db, localAdmin, auth, tempDir) = CreateIsolatedAuth();
        try
        {
            // Simula escenario: el administrador fue creado únicamente en el almacén local mientras SQL estaba desconectado.
            var localCreated = await localAdmin.CreateAsync("TokenSeguro2026!", "admin_offline", "ClaveOffline1!");
            Assert.Equal(AdminCreationResult.Created, localCreated);
            Assert.Equal(0, await db.Usuarios.CountAsync());

            // Ahora SQL Server está disponible: iniciar sesión sincroniza al admin de forma segura e idempotente.
            var login = await auth.LoginAsync(new LoginRequest { Username = "admin_offline", Password = "ClaveOffline1!" }, "127.0.0.1", "xUnit");
            Assert.True(login.Success);
            Assert.NotNull(login.User);
            Assert.True(login.User!.IdUsuario > 0);
            Assert.Contains("Administrador", login.User.Roles);
            Assert.Equal(1, await db.Usuarios.CountAsync(u => u.NombreUsuario == "admin_offline"));

            // Un intento posterior de setup con token válido debe devolver AlreadyExists sin duplicar.
            var dup = await auth.CreateInitialAdminAsync("TokenSeguro2026!", "admin_offline", "NuevaClave999!");
            Assert.Equal(AdminCreationResult.AlreadyExists, dup);
            Assert.Equal(1, await db.Usuarios.CountAsync());
        }
        finally
        {
            await db.DisposeAsync();
            if (Directory.Exists(tempDir)) Directory.Delete(tempDir, recursive: true);
        }
    }

    [Fact]
    public async Task SqlServerDesconectado_ManejaIndisponibilidadSinError500()
    {
        var tempDir = Path.Combine(Path.GetTempPath(), "nexasoft-offline-test-" + Guid.NewGuid().ToString("N"));
        Directory.CreateDirectory(tempDir);

        // Cadena inválida que apunta a servidor inexistente con timeout mínimo (1s).
        var dbOptions = new DbContextOptionsBuilder<TallerAutomotrizDbContext>()
            .UseSqlServer("Server=127.0.0.1,14399;Database=NoExiste;Integrated Security=true;Encrypt=false;TrustServerCertificate=true;Connect Timeout=1;")
            .Options;

        await using var db = new TallerAutomotrizDbContext(dbOptions);
        try
        {
            var options = Options.Create(new TallerAutomotrizOptions
            {
                SetupToken = "TokenOffline2026!",
                AdminFilePath = Path.Combine(tempDir, "admin.json")
            });
            var localAdmin = new AdminAccountService(options, new EphemeralDataProtectionProvider(), tempDir);
            var auth = new AuthService(db, localAdmin, new NoOpAuditService());

            // Setup offline guarda el respaldo local sin lanzar excepción.
            var created = await auth.CreateInitialAdminAsync("TokenOffline2026!", "admin_emergencia", "Emergencia2026!");
            Assert.Equal(AdminCreationResult.Created, created);

            // Login con credenciales erróneas offline devuelve Failure limpio (sin excepción).
            var bad = await auth.LoginAsync(new LoginRequest { Username = "admin_emergencia", Password = "WrongPassword!" }, "127.0.0.1", "xUnit");
            Assert.False(bad.Success);

            // Login con admin de emergencia offline permite entrar para configurar SQL Server.
            var ok = await auth.LoginAsync(new LoginRequest { Username = "admin_emergencia", Password = "Emergencia2026!" }, "127.0.0.1", "xUnit");
            Assert.True(ok.Success);
            Assert.Equal(0, ok.User!.IdUsuario);
        }
        finally
        {
            if (Directory.Exists(tempDir)) Directory.Delete(tempDir, recursive: true);
        }
    }

    [Fact]
    public async Task SetupDuplicado_EnApiReal_Devuelve409YConservaAdminExistente()
    {
        var dup = await _fixture.Client.PostAsJsonAsync(
            "/api/setup/admin",
            new { username = ApiTestFixture.AdminUser, password = "PasswordQueNoDebeAplicar1!" },
            headers: ("X-Setup-Token", ApiTestFixture.SetupToken));

        Assert.Equal(HttpStatusCode.Conflict, dup.StatusCode);

        // Verificar que la contraseña original del admin sigue funcionando.
        using var verifyClient = _fixture.Factory.CreateClient(new WebApplicationFactoryClientOptions
        {
            AllowAutoRedirect = false,
            HandleCookies = true
        });
        var login = await verifyClient.PostAsJsonAsync("/api/auth/login", new
        {
            username = ApiTestFixture.AdminUser,
            password = ApiTestFixture.AdminPassword
        });
        Assert.Equal(HttpStatusCode.OK, login.StatusCode);
    }

    [Fact]
    public async Task RbacGranular_PermiteSoloPermisosAsignados_YRechazaCon403LosNoAsignados()
    {
        var suffix = Guid.NewGuid().ToString("N")[..6];
        var permisos = await _fixture.Client.GetFromJsonAsync<List<PermisoDto>>("/api/roles/permisos");
        Assert.NotNull(permisos);

        var permCitasLeer = permisos!.First(p => p.ClavePermiso == "citas:leer");
        var permClientesLeer = permisos.First(p => p.ClavePermiso == "clientes:leer");
        var permClientesCrear = permisos.First(p => p.ClavePermiso == "clientes:crear");

        // Rol no-administrador con permisos específicos (citas:leer, clientes:leer, clientes:crear)
        var roleResp = await _fixture.Client.PostAsJsonAsync("/api/roles", new
        {
            nombreRol = $"Asesor_{suffix}",
            descripcion = "Rol con permisos granulares de prueba",
            permisoIds = new[] { permCitasLeer.IdPermiso, permClientesLeer.IdPermiso, permClientesCrear.IdPermiso }
        });
        Assert.Equal(HttpStatusCode.Created, roleResp.StatusCode);
        var role = await roleResp.Content.ReadFromJsonAsync<RoleDto>();

        var username = $"asesor_{suffix}";
        const string pass = "AsesorClave2026!";
        var userResp = await _fixture.Client.PostAsJsonAsync("/api/usuarios", new
        {
            nombreUsuario = username,
            correoElectronico = $"{username}@taller.local",
            password = pass,
            requiereCambioClave = false,
            roleIds = new[] { role!.IdRol }
        });
        Assert.Equal(HttpStatusCode.Created, userResp.StatusCode);

        using var client = _fixture.Factory.CreateClient(new WebApplicationFactoryClientOptions
        {
            AllowAutoRedirect = false,
            HandleCookies = true
        });

        var login = await client.PostAsJsonAsync("/api/auth/login", new { username, password = pass });
        Assert.Equal(HttpStatusCode.OK, login.StatusCode);

        var csrf = await client.GetFromJsonAsync<JsonElement>("/api/auth/csrf");
        client.DefaultRequestHeaders.Add("X-CSRF-TOKEN", csrf.GetProperty("requestToken").GetString());

        // Permitidos por permisos granulares (sin ser Admin):
        Assert.Equal(HttpStatusCode.OK, (await client.GetAsync("/api/citas")).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await client.GetAsync("/api/clientes")).StatusCode);
        var createCli = await client.PostAsJsonAsync("/api/clientes", new
        {
            tipoPersona = "fisica",
            nombreRazonSocial = $"Cliente RBAC {suffix}",
            apellidoPaterno = "Granular",
            limiteCredito = 1000m,
            aceptaAvisoPrivacidad = true,
            fechaAceptacionAviso = DateTime.UtcNow.AddMinutes(-1)
        });
        Assert.Equal(HttpStatusCode.Created, createCli.StatusCode);

        // Denegados (403 Forbidden) por no tener el permiso correspondiente:
        Assert.Equal(HttpStatusCode.Forbidden, (await client.GetAsync("/api/recepciones")).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await client.GetAsync("/api/vehiculos")).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await client.GetAsync("/api/ordenes")).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await client.GetAsync("/api/empleados")).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await client.GetAsync("/api/diagnosticos")).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await client.GetAsync("/api/cotizaciones")).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await client.GetAsync("/api/system/database")).StatusCode);

        // Sin permiso citas:crear -> 403 Forbidden
        var createCita = await client.PostAsJsonAsync("/api/citas", new
        {
            idCliente = 1,
            idVehiculo = 1,
            idEmpleadoAsesor = 1,
            fechaHoraProgramada = DateTime.UtcNow.AddDays(2),
            duracionEstimadaMin = 60,
            motivo = "Intento sin permiso"
        });
        Assert.Equal(HttpStatusCode.Forbidden, createCita.StatusCode);
    }

    [Fact]
    public async Task EsquemaSqlServer_Conserva_100Tablas_807Columnas_198ClavesForaneas()
    {
        using var scope = _fixture.Factory.Services.CreateScope();
        var context = scope.ServiceProvider.GetRequiredService<TallerAutomotrizDbContext>();

        var entityCount = context.Model.GetEntityTypes().Count();
        var propertyCount = context.Model.GetEntityTypes().Sum(e => e.GetProperties().Count());
        var fkCount = context.Model.GetEntityTypes().SelectMany(e => e.GetForeignKeys()).Count();

        Assert.Equal(100, entityCount);
        Assert.Equal(807, propertyCount);
        Assert.Equal(198, fkCount);

        var sqlColumns = await context.Database
            .SqlQueryRaw<int>("SELECT COUNT(*) AS [Value] FROM INFORMATION_SCHEMA.COLUMNS")
            .SingleAsync();
        Assert.Equal(807, sqlColumns);
    }
}
