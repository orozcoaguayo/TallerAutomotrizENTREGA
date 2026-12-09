using System.Security.Claims;
using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.Authentication.Cookies;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using TallerAutomotriz.Application.DTOs;
using TallerAutomotriz.Application.Enums;
using TallerAutomotriz.Application.Interfaces;

namespace TallerAutomotriz.API.Controllers;

[ApiController]
[Route("api/system/database")]
[Authorize(Policy = "AdminOnly")]
public sealed class DatabaseController : ControllerBase
{
    private readonly IDatabaseConfigurationService _configuration;
    private readonly IDatabaseConnectionService _connections;
    private readonly IDatabaseConnectionValidator _validator;
    private readonly IServiceScopeFactory _scopeFactory;

    public DatabaseController(
        IDatabaseConfigurationService configuration,
        IDatabaseConnectionService connections,
        IDatabaseConnectionValidator validator,
        IServiceScopeFactory scopeFactory)
    {
        _configuration = configuration;
        _connections = connections;
        _validator = validator;
        _scopeFactory = scopeFactory;
    }

    [HttpGet]
    public async Task<IActionResult> Get() => Ok(await _configuration.GetAsync());

    [HttpGet("status")]
    public async Task<IActionResult> Status() => Ok(await _connections.TestCurrentAsync());

    [HttpPost("test")]
    public async Task<IActionResult> Test([FromBody] DatabaseConnectionRequest request)
    {
        var validation = _validator.Validate(request);
        if (!validation.IsValid)
            return BadRequest(new { message = "Datos de conexión inválidos.", errors = validation.Errors });

        return Ok(await _connections.TestAsync(request));
    }

    [HttpPut("save")]
    public async Task<IActionResult> Save([FromBody] DatabaseConnectionRequest request, CancellationToken cancellationToken)
    {
        try
        {
            var saved = await _configuration.SaveAsync(request, cancellationToken);
            var status = await _connections.TestCurrentAsync(cancellationToken);
            if (status.Success)
            {
                await RefreshSessionInActiveDatabaseAsync(cancellationToken);
            }
            return Ok(new { message = "Configuración guardada y cifrada correctamente.", configuration = saved, status });
        }
        catch (ArgumentException ex)
        {
            return BadRequest(new { message = ex.Message });
        }
    }

    [HttpPost("switch/{provider}")]
    public async Task<IActionResult> Switch(DatabaseProviderType provider, CancellationToken cancellationToken)
    {
        try
        {
            var switched = await _configuration.SwitchProviderAsync(provider, cancellationToken);
            var status = await _connections.TestCurrentAsync(cancellationToken);
            if (!status.Success)
            {
                await _configuration.RestorePreviousAsync(cancellationToken);
                return BadRequest(new { message = $"No se pudo conectar con {provider}: {status.Message}", status });
            }

            await RefreshSessionInActiveDatabaseAsync(cancellationToken);
            var label = provider == DatabaseProviderType.PostgreSql ? "PostgreSQL" : "SQL Server";
            return Ok(new
            {
                message = $"Conectado correctamente a {label} ({status.DatabaseName}).",
                configuration = switched,
                status
            });
        }
        catch (InvalidOperationException ex)
        {
            return BadRequest(new { message = ex.Message });
        }
    }

    [HttpPost("restore")]
    public async Task<IActionResult> Restore(CancellationToken cancellationToken)
    {
        var restored = await _configuration.RestorePreviousAsync(cancellationToken);
        if (restored is null)
            return NotFound(new { message = "No hay una configuración anterior disponible." });

        var status = await _connections.TestCurrentAsync(cancellationToken);
        if (status.Success)
        {
            await RefreshSessionInActiveDatabaseAsync(cancellationToken);
        }

        return Ok(new { message = "Configuración anterior restaurada.", configuration = restored, status });
    }

    private async Task RefreshSessionInActiveDatabaseAsync(CancellationToken cancellationToken)
    {
        var username = User.Identity?.Name;
        if (string.IsNullOrWhiteSpace(username)) return;

        var ip = HttpContext.Connection.RemoteIpAddress?.ToString() ?? "desconocida";
        var ua = Request.Headers.UserAgent.ToString();

        using var scope = _scopeFactory.CreateScope();
        var authService = scope.ServiceProvider.GetRequiredService<IAuthService>();
        var result = await authService.CreateSessionForAuthenticatedUserAsync(username, ip, ua, cancellationToken);
        if (!result.Success || result.User is null) return;

        var claims = new List<Claim>
        {
            new(ClaimTypes.NameIdentifier, result.User.IdUsuario.ToString()),
            new(ClaimTypes.Name, result.User.Username),
            new(ClaimTypes.Email, result.User.CorreoElectronico)
        };

        if (result.IdSesion.HasValue)
            claims.Add(new Claim("session_id", result.IdSesion.Value.ToString()));
        if (!string.IsNullOrWhiteSpace(result.SessionTokenHash))
            claims.Add(new Claim("session_token_hash", result.SessionTokenHash));

        foreach (var role in result.User.Roles)
            claims.Add(new Claim(ClaimTypes.Role, role));
        foreach (var permiso in result.User.Permisos)
            claims.Add(new Claim("permiso", permiso));

        var identity = new ClaimsIdentity(claims, CookieAuthenticationDefaults.AuthenticationScheme);
        await HttpContext.SignInAsync(
            CookieAuthenticationDefaults.AuthenticationScheme,
            new ClaimsPrincipal(identity),
            new AuthenticationProperties { IsPersistent = false });
    }
}