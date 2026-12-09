using TallerAutomotriz.Application.Enums;

namespace TallerAutomotriz.Application.Interfaces;

/// <summary>
/// Proporciona la cadena de conexión y el motor vigente a los DbContext recién creados.
/// </summary>
public interface IConnectionStringProvider
{
    string GetCurrentConnectionString();

    DatabaseProviderType GetCurrentProvider() => DatabaseProviderType.SqlServer;
}