using Microsoft.Data.SqlClient;
using Npgsql;
using TallerAutomotriz.Application.DTOs;
using TallerAutomotriz.Application.Enums;
using TallerAutomotriz.Infrastructure.Options;

namespace TallerAutomotriz.Infrastructure.Services;

/// <summary>
/// Único lugar donde se construyen cadenas de conexión (SQL Server y PostgreSQL).
/// Los controladores nunca construyen cadenas de conexión directamente.
/// </summary>
internal static class SqlConnectionStringFactory
{
    internal static string Build(DatabaseConnectionRequest request, int commandTimeout = 15)
    {
        if (request.Provider == DatabaseProviderType.PostgreSql)
        {
            var pgBuilder = new NpgsqlConnectionStringBuilder
            {
                Host = request.Server.Trim(),
                Port = request.Port is > 0 and <= 65535 ? request.Port.Value : 5432,
                Database = request.Database.Trim(),
                Username = request.Username?.Trim() ?? string.Empty,
                Password = request.Password ?? string.Empty,
                SslMode = request.Encrypt
                    ? (request.TrustServerCertificate ? SslMode.Require : SslMode.VerifyFull)
                    : SslMode.Prefer,
                Timeout = 15,
                CommandTimeout = commandTimeout,
                ApplicationName = "TallerAutomotriz.API"
            };
            return pgBuilder.ConnectionString;
        }

        var dataSource = string.IsNullOrWhiteSpace(request.Instance)
            ? request.Server.Trim()
            : $"{request.Server.Trim()}\\{request.Instance.Trim()}";

        if (request.Port is > 0 and <= 65535 && string.IsNullOrWhiteSpace(request.Instance))
            dataSource = $"{request.Server.Trim()},{request.Port.Value}";

        var builder = new SqlConnectionStringBuilder
        {
            DataSource = dataSource,
            InitialCatalog = request.Database.Trim(),
            Encrypt = request.Encrypt,
            TrustServerCertificate = request.TrustServerCertificate,
            ConnectTimeout = 15,
            CommandTimeout = commandTimeout,
            ApplicationName = "TallerAutomotriz.API"
        };

        if (request.AuthenticationType == DatabaseAuthenticationType.SqlServer)
        {
            builder.IntegratedSecurity = false;
            builder.UserID = request.Username?.Trim() ?? string.Empty;
            builder.Password = request.Password ?? string.Empty;
        }
        else
        {
            builder.IntegratedSecurity = true;
        }

        return builder.ConnectionString;
    }

    internal static DatabaseConnectionRequest Parse(string connectionString)
    {
        if (connectionString.Contains("Host=", StringComparison.OrdinalIgnoreCase))
        {
            var pg = new NpgsqlConnectionStringBuilder(connectionString);
            return new DatabaseConnectionRequest
            {
                Provider = DatabaseProviderType.PostgreSql,
                Server = pg.Host ?? "localhost",
                Instance = string.Empty,
                Port = pg.Port > 0 ? pg.Port : 5432,
                Database = pg.Database ?? string.Empty,
                AuthenticationType = DatabaseAuthenticationType.SqlServer,
                Username = pg.Username,
                Password = pg.Password,
                Encrypt = pg.SslMode is SslMode.Require or SslMode.VerifyCA or SslMode.VerifyFull,
                TrustServerCertificate = pg.SslMode != SslMode.VerifyFull
            };
        }

        var builder = new SqlConnectionStringBuilder(connectionString);
        var parts = builder.DataSource.Split('\\', 2, StringSplitOptions.RemoveEmptyEntries);
        var isSqlAuth = !builder.IntegratedSecurity && !string.IsNullOrWhiteSpace(builder.UserID);

        return new DatabaseConnectionRequest
        {
            Provider = DatabaseProviderType.SqlServer,
            Server = parts.Length > 0 ? parts[0] : builder.DataSource,
            Instance = parts.Length > 1 ? parts[1] : string.Empty,
            Port = null,
            Database = builder.InitialCatalog,
            AuthenticationType = isSqlAuth
                ? DatabaseAuthenticationType.SqlServer
                : DatabaseAuthenticationType.Windows,
            Username = isSqlAuth ? builder.UserID : null,
            Password = isSqlAuth ? builder.Password : null,
            Encrypt = builder.Encrypt,
            TrustServerCertificate = builder.TrustServerCertificate
        };
    }

    internal static DatabaseProviderType ParseProvider(string? provider) =>
        string.Equals(provider, "PostgreSql", StringComparison.OrdinalIgnoreCase)
            ? DatabaseProviderType.PostgreSql
            : DatabaseProviderType.SqlServer;

    internal static DatabaseConnectionRequest ToRequest(StoredDatabaseConnection stored)
    {
        var provider = ParseProvider(stored.Provider);
        var isSqlAuth = provider == DatabaseProviderType.PostgreSql
            || string.Equals(stored.AuthenticationType, "SqlServer", StringComparison.OrdinalIgnoreCase);

        return new DatabaseConnectionRequest
        {
            Provider = provider,
            Server = stored.Server,
            Instance = provider == DatabaseProviderType.PostgreSql ? string.Empty : stored.Instance,
            Port = stored.Port,
            Database = stored.Database,
            AuthenticationType = isSqlAuth
                ? DatabaseAuthenticationType.SqlServer
                : DatabaseAuthenticationType.Windows,
            Username = isSqlAuth ? stored.Username : null,
            Password = isSqlAuth ? stored.Password : null,
            Encrypt = stored.Encrypt,
            TrustServerCertificate = stored.TrustServerCertificate
        };
    }

    internal static StoredDatabaseConnection ToStored(DatabaseConnectionRequest request)
    {
        var isPostgres = request.Provider == DatabaseProviderType.PostgreSql;
        var useCredentials = isPostgres || request.AuthenticationType == DatabaseAuthenticationType.SqlServer;

        return new StoredDatabaseConnection
        {
            Provider = request.Provider.ToString(),
            Server = request.Server.Trim(),
            Instance = isPostgres ? string.Empty : request.Instance.Trim(),
            Port = isPostgres ? (request.Port is > 0 and <= 65535 ? request.Port : 5432) : request.Port,
            Database = request.Database.Trim(),
            AuthenticationType = useCredentials
                ? DatabaseAuthenticationType.SqlServer.ToString()
                : DatabaseAuthenticationType.Windows.ToString(),
            Username = useCredentials ? request.Username?.Trim() : null,
            Password = useCredentials ? request.Password : null,
            Encrypt = request.Encrypt,
            TrustServerCertificate = request.TrustServerCertificate,
            SavedAtUtc = DateTimeOffset.UtcNow
        };
    }

    internal static DatabaseConnectionDto ToDto(StoredDatabaseConnection stored, bool isDefault, bool hasPrevious)
    {
        var provider = ParseProvider(stored.Provider);
        return new DatabaseConnectionDto
        {
            Provider = provider,
            Server = stored.Server,
            Instance = provider == DatabaseProviderType.PostgreSql ? string.Empty : stored.Instance,
            Port = provider == DatabaseProviderType.PostgreSql ? (stored.Port ?? 5432) : stored.Port,
            Database = stored.Database,
            AuthenticationType = provider == DatabaseProviderType.PostgreSql
                || string.Equals(stored.AuthenticationType, "SqlServer", StringComparison.OrdinalIgnoreCase)
                ? DatabaseAuthenticationType.SqlServer
                : DatabaseAuthenticationType.Windows,
            Username = stored.Username,
            PasswordConfigured = !string.IsNullOrWhiteSpace(stored.Password),
            Encrypt = stored.Encrypt,
            TrustServerCertificate = stored.TrustServerCertificate,
            IsUsingDefaultConfiguration = isDefault,
            PreviousConfigurationAvailable = hasPrevious
        };
    }
}
