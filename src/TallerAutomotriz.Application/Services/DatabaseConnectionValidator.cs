using TallerAutomotriz.Application.DTOs;
using TallerAutomotriz.Application.Enums;
using TallerAutomotriz.Application.Interfaces;
using TallerAutomotriz.Application.Models;

namespace TallerAutomotriz.Application.Services;

/// <summary>
/// Validación pura de parámetros. No construye cadenas de conexión ni ejecuta SQL.
/// </summary>
public sealed class DatabaseConnectionValidator : IDatabaseConnectionValidator
{
    private const int MaxLength = 200;

    public ValidationResult Validate(DatabaseConnectionRequest request)
    {
        var result = ValidationResult.Ok();
        if (request is null)
        {
            result.AddError("No se recibieron datos de conexión.");
            return result;
        }

        var isPostgres = request.Provider == DatabaseProviderType.PostgreSql;

        if (string.IsNullOrWhiteSpace(request.Server))
            result.AddError(isPostgres ? "El host de PostgreSQL es obligatorio." : "El servidor SQL Server es obligatorio.");
        else if (!IsSafeToken(request.Server))
            result.AddError("El servidor contiene caracteres no permitidos.");

        if (!isPostgres && !string.IsNullOrWhiteSpace(request.Instance) && !IsSafeToken(request.Instance))
            result.AddError("La instancia contiene caracteres no permitidos.");

        if (request.Port.HasValue && (request.Port.Value < 1 || request.Port.Value > 65535))
            result.AddError("El puerto debe estar entre 1 y 65535.");

        if (string.IsNullOrWhiteSpace(request.Database))
            result.AddError("El nombre de la base de datos es obligatorio.");
        else if (!IsSafeToken(request.Database))
            result.AddError("La base de datos contiene caracteres no permitidos.");

        if (isPostgres || request.AuthenticationType == DatabaseAuthenticationType.SqlServer)
        {
            if (string.IsNullOrWhiteSpace(request.Username))
                result.AddError(isPostgres
                    ? "El usuario de PostgreSQL es obligatorio."
                    : "El usuario SQL Server es obligatorio con autenticación SQL.");
            if (string.IsNullOrWhiteSpace(request.Password))
                result.AddError(isPostgres
                    ? "La contraseña de PostgreSQL es obligatoria."
                    : "La contraseña es obligatoria con autenticación SQL.");
        }

        if (request.Username is { Length: > MaxLength })
            result.AddError("El usuario es demasiado largo.");

        return result;
    }

    private static bool IsSafeToken(string value)
    {
        if (value.Trim().Length == 0 || value.Trim().Length > MaxLength)
            return false;
        return !value.Contains(';') && !value.Contains('\r') && !value.Contains('\n') && !value.Contains('=');
    }
}