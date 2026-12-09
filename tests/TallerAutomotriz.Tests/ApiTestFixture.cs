using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using System.Text.Json.Serialization;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using TallerAutomotriz.Application.Services;
using TallerAutomotriz.Infrastructure.Persistence;

namespace TallerAutomotriz.Tests;

public sealed class ApiTestFixture : IAsyncLifetime
{
    public const string SetupToken = "test-setup-token-2026";
    public const string AdminUser = "admin";
    public const string AdminPassword = "Admin12345!";
    public const string SqlServer = "localhost";
    public const string SqlInstance = "SQLEXPRESS";
    public const string Database = "TallerAutomotrizDB";
    public const string TestDatabase = "TallerAutomotrizDB_Pruebas";
    private const string TestConnectionString =
        "Server=localhost\\SQLEXPRESS;Database=TallerAutomotrizDB_Pruebas;Integrated Security=true;TrustServerCertificate=true;Encrypt=false;Connect Timeout=15;";

    public string TempRoot { get; }
    public WebApplicationFactory<global::Program> Factory { get; }
    public HttpClient Client { get; private set; } = null!;

    public ApiTestFixture()
    {
        TempRoot = Path.Combine(Path.GetTempPath(), "tallerautomotriz-tests-" + Guid.NewGuid().ToString("N"));
        Directory.CreateDirectory(TempRoot);

        Environment.SetEnvironmentVariable("TallerAutomotriz__DefaultConnection", TestConnectionString);
        Environment.SetEnvironmentVariable("TallerAutomotriz__SetupToken", SetupToken);
        Environment.SetEnvironmentVariable(
            "TallerAutomotriz__DataProtectionKeysDirectory",
            Path.Combine(TempRoot, "keys"));
        Environment.SetEnvironmentVariable(
            "TallerAutomotriz__DatabaseSettingsFilePath",
            Path.Combine(TempRoot, "database-connection.json"));
        Environment.SetEnvironmentVariable(
            "TallerAutomotriz__PreviousDatabaseSettingsFilePath",
            Path.Combine(TempRoot, "database-connection.previous.json"));
        Environment.SetEnvironmentVariable(
            "TallerAutomotriz__AdminFilePath",
            Path.Combine(TempRoot, "admin.json"));

        Factory = new WebApplicationFactory<global::Program>()
            .WithWebHostBuilder(builder =>
            {
                builder.UseEnvironment("Testing");
                builder.UseSetting("TallerAutomotriz:DefaultConnection", TestConnectionString);
                builder.UseSetting("TallerAutomotriz:SetupToken", SetupToken);
                builder.UseSetting("TallerAutomotriz:DataProtectionKeysDirectory", Path.Combine(TempRoot, "keys"));
                builder.UseSetting("TallerAutomotriz:DatabaseSettingsFilePath", Path.Combine(TempRoot, "database-connection.json"));
                builder.UseSetting("TallerAutomotriz:PreviousDatabaseSettingsFilePath", Path.Combine(TempRoot, "database-connection.previous.json"));
                builder.UseSetting("TallerAutomotriz:AdminFilePath", Path.Combine(TempRoot, "admin.json"));
            });
    }

    public async Task InitializeAsync()
    {
        Client = Factory.CreateClient(new WebApplicationFactoryClientOptions
        {
            AllowAutoRedirect = false,
            HandleCookies = true
        });

        var setup = await Client.PostAsJsonAsync(
            "/api/setup/admin",
            new { username = AdminUser, password = AdminPassword },
            headers: ("X-Setup-Token", SetupToken));
        Assert.True(
            setup.StatusCode is HttpStatusCode.Created or HttpStatusCode.Conflict,
            $"Se esperaba 201 o 409 en /api/setup/admin y se recibió {(int)setup.StatusCode}.");

        // Si TallerAutomotrizDB_Pruebas ya traía un usuario 'admin' clonado con otra clave,
        // normalizamos su hash exclusivamente en la base de pruebas para que el login E2E sea determinista.
        if (setup.StatusCode == HttpStatusCode.Conflict)
        {
            using var scope = Factory.Services.CreateScope();
            var db = scope.ServiceProvider.GetRequiredService<TallerAutomotrizDbContext>();
            if (db.Database.GetDbConnection().Database.Equals(TestDatabase, StringComparison.OrdinalIgnoreCase))
            {
                var admin = await db.Usuarios.FirstOrDefaultAsync(u => u.NombreUsuario == AdminUser);
                if (admin is not null)
                {
                    admin.ContrasenaHash = PasswordHasher.Hash(AdminPassword);
                    admin.AlgoritmoHash = "pbkdf2";
                    admin.IntentosFallidos = 0;
                    admin.BloqueadoHasta = null;
                    admin.Activo = true;
                    await db.SaveChangesAsync();
                }
            }
        }

        var login = await Client.PostAsJsonAsync(
            "/api/auth/login",
            new { username = AdminUser, password = AdminPassword });
        Assert.Equal(HttpStatusCode.OK, login.StatusCode);

        var csrf = await Client.GetFromJsonAsync<JsonElement>("/api/auth/csrf");
        var requestToken = csrf.GetProperty("requestToken").GetString();
        Assert.False(string.IsNullOrWhiteSpace(requestToken));
        Client.DefaultRequestHeaders.Add("X-CSRF-TOKEN", requestToken);
    }

    public Task DisposeAsync()
    {
        Client.Dispose();
        Factory.Dispose();
        if (Directory.Exists(TempRoot)) Directory.Delete(TempRoot, recursive: true);
        return Task.CompletedTask;
    }
}

internal static class HttpClientExtensions
{
    public static readonly JsonSerializerOptions JsonOptions = new()
    {
        PropertyNameCaseInsensitive = true,
        Converters = { new JsonStringEnumConverter() }
    };

    public static async Task<T?> GetFromJsonWithEnumsAsync<T>(this HttpClient client, string url)
    {
        var response = await client.GetAsync(url);
        response.EnsureSuccessStatusCode();
        return await response.Content.ReadFromJsonAsync<T>(JsonOptions);
    }

    public static async Task<HttpResponseMessage> PostAsJsonAsync<T>(
        this HttpClient client,
        string url,
        T value,
        params (string Name, string Value)[] headers)
    {
        var request = new HttpRequestMessage(HttpMethod.Post, url)
        {
            Content = JsonContent.Create(value)
        };
        foreach (var header in headers) request.Headers.TryAddWithoutValidation(header.Name, header.Value);
        return await client.SendAsync(request);
    }
}
