using TallerAutomotriz.Application.DTOs;
using TallerAutomotriz.Application.Enums;

namespace TallerAutomotriz.Application.Interfaces;

public interface IDatabaseConfigurationService
{
    Task InitializeAsync(CancellationToken cancellationToken = default);

    Task<DatabaseConnectionDto> GetAsync(CancellationToken cancellationToken = default);

    Task<DatabaseConnectionDto> SaveAsync(DatabaseConnectionRequest request, CancellationToken cancellationToken = default);

    Task<DatabaseConnectionDto> SwitchProviderAsync(DatabaseProviderType provider, CancellationToken cancellationToken = default);

    Task<DatabaseConnectionDto?> RestorePreviousAsync(CancellationToken cancellationToken = default);

    Task<DatabaseConnectionRequest> GetCurrentRequestAsync(CancellationToken cancellationToken = default);
}