using System.Security.Cryptography;
using Microsoft.EntityFrameworkCore;
using TallerAutomotriz.Application.DTOs;
using TallerAutomotriz.Application.Enums;
using TallerAutomotriz.Application.Interfaces;
using TallerAutomotriz.Application.Models;
using TallerAutomotriz.Application.Services;
using TallerAutomotriz.Domain.Entities;
using TallerAutomotriz.Infrastructure.Persistence;

namespace TallerAutomotriz.Infrastructure.Services;

/// <summary>
/// Autenticación real contra SQL Server (usuarios, roles, permisos, sesiones, intentos_acceso, bitacora_acceso).
/// Conserva compatibilidad con la inicialización segura por X-Setup-Token.
/// </summary>
public sealed class AuthService : IAuthService
{
    private const short MaxFailedAttempts = 5;
    private static readonly TimeSpan LockoutDuration = TimeSpan.FromMinutes(15);
    private static readonly TimeSpan SessionLifetime = TimeSpan.FromHours(8);

    private static readonly (string Clave, string Modulo, string Accion)[] PermisosBase =
    {
        ("clientes:leer", "clientes", "leer"),
        ("clientes:crear", "clientes", "crear"),
        ("clientes:actualizar", "clientes", "actualizar"),
        ("clientes:eliminar", "clientes", "eliminar"),
        ("vehiculos:leer", "vehiculos", "leer"),
        ("vehiculos:crear", "vehiculos", "crear"),
        ("vehiculos:actualizar", "vehiculos", "actualizar"),
        ("vehiculos:eliminar", "vehiculos", "eliminar"),
        ("empleados:leer", "empleados", "leer"),
        ("empleados:crear", "empleados", "crear"),
        ("empleados:actualizar", "empleados", "actualizar"),
        ("empleados:eliminar", "empleados", "eliminar"),
        ("citas:leer", "citas", "leer"),
        ("citas:crear", "citas", "crear"),
        ("citas:actualizar", "citas", "actualizar"),
        ("recepciones:leer", "recepciones", "leer"),
        ("recepciones:crear", "recepciones", "crear"),
        ("recepciones:actualizar", "recepciones", "actualizar"),
        ("ordenes_trabajo:leer", "ordenes_trabajo", "leer"),
        ("ordenes_trabajo:crear", "ordenes_trabajo", "crear"),
        ("ordenes_trabajo:actualizar", "ordenes_trabajo", "actualizar"),
        ("diagnosticos:leer", "diagnosticos", "leer"),
        ("diagnosticos:crear", "diagnosticos", "crear"),
        ("diagnosticos:actualizar", "diagnosticos", "actualizar"),
        ("diagnosticos:eliminar", "diagnosticos", "eliminar"),
        ("cotizaciones:leer", "cotizaciones", "leer"),
        ("cotizaciones:crear", "cotizaciones", "crear"),
        ("cotizaciones:actualizar", "cotizaciones", "actualizar"),
        ("cotizaciones:aprobar", "cotizaciones", "aprobar"),
        ("reparaciones:leer", "reparaciones", "leer"),
        ("reparaciones:crear", "reparaciones", "crear"),
        ("reparaciones:actualizar", "reparaciones", "actualizar"),
        ("inventario:leer", "inventario", "leer"),
        ("inventario:crear", "inventario", "crear"),
        ("inventario:actualizar", "inventario", "actualizar"),
        ("inventario:eliminar", "inventario", "eliminar"),
        ("compras:leer", "compras", "leer"),
        ("compras:crear", "compras", "crear"),
        ("compras:actualizar", "compras", "actualizar"),
        ("compras:eliminar", "compras", "eliminar"),
        ("pagos:leer", "pagos", "leer"),
        ("pagos:crear", "pagos", "crear"),
        ("pagos:actualizar", "pagos", "actualizar"),
        ("facturacion:leer", "facturacion", "leer"),
        ("facturacion:crear", "facturacion", "crear"),
        ("facturacion:actualizar", "facturacion", "actualizar"),
        ("garantias:leer", "garantias", "leer"),
        ("garantias:crear", "garantias", "crear"),
        ("garantias:actualizar", "garantias", "actualizar"),
        ("notificaciones:leer", "notificaciones", "leer"),
        ("notificaciones:crear", "notificaciones", "crear"),
        ("notificaciones:actualizar", "notificaciones", "actualizar"),
        ("reportes:leer", "reportes", "leer"),
        ("reportes:exportar", "reportes", "exportar"),
        ("auditoria:leer", "auditoria", "leer"),
        ("seguridad:leer", "seguridad", "leer"),
        ("seguridad:crear", "seguridad", "crear"),
        ("seguridad:actualizar", "seguridad", "actualizar"),
        ("seguridad:eliminar", "seguridad", "eliminar")
    };

    private readonly TallerAutomotrizDbContext _context;
    private readonly IAdminAccountService _adminAccountFallback;
    private readonly IAuditService _audit;

    public AuthService(
        TallerAutomotrizDbContext context,
        IAdminAccountService adminAccountFallback,
        IAuditService audit)
    {
        _context = context;
        _adminAccountFallback = adminAccountFallback;
        _audit = audit;
    }

    public async Task<AdminCreationResult> CreateInitialAdminAsync(
        string setupToken,
        string username,
        string password,
        CancellationToken cancellationToken = default)
    {
        if (!_adminAccountFallback.ValidateSetupToken(setupToken))
            return AdminCreationResult.InvalidSetupToken;

        var cleanUsername = username?.Trim() ?? string.Empty;
        if (string.IsNullOrWhiteSpace(cleanUsername) || cleanUsername.Length > 100 ||
            string.IsNullOrWhiteSpace(password) || password.Length < 8)
            return AdminCreationResult.InvalidInput;

        var dbAvailable = await TryCanConnectAsync(cancellationToken);
        if (dbAvailable)
        {
            if (await HasAnyAdminInDatabaseAsync(cancellationToken))
                return AdminCreationResult.AlreadyExists;

            var normalized = cleanUsername.ToUpperInvariant();
            if (await _context.Usuarios.AnyAsync(u => u.NombreUsuario.ToUpper() == normalized, cancellationToken))
                return AdminCreationResult.AlreadyExists;

            await EnsureAdminUserInDatabaseAsync(cleanUsername, password, cancellationToken);

            // Sincroniza el respaldo local de emergencia solo si aún no existe; no falla si ya existía localmente sin sincronizar.
            if (!await _adminAccountFallback.ExistsAsync(cancellationToken))
            {
                await _adminAccountFallback.CreateAsync(setupToken, cleanUsername, password, cancellationToken);
            }

            return AdminCreationResult.Created;
        }

        // Si SQL Server no está disponible todavía, crea únicamente el respaldo local de emergencia.
        return await _adminAccountFallback.CreateAsync(setupToken, cleanUsername, password, cancellationToken);
    }

    public async Task<ServiceResult<AuthenticatedUserDto>> RegisterAsync(
        RegisterRequest request,
        string ipAddress,
        CancellationToken cancellationToken = default)
    {
        var username = request.Username?.Trim() ?? string.Empty;
        var email = request.Email?.Trim() ?? string.Empty;
        var password = request.Password ?? string.Empty;
        var confirmPassword = request.ConfirmPassword ?? string.Empty;

        if (username.Length < 3 || username.Length > 50)
            return ServiceResult<AuthenticatedUserDto>.Invalid("El nombre de usuario debe tener entre 3 y 50 caracteres.");

        if (!username.All(c => char.IsLetterOrDigit(c) || c is '_' or '.' or '-'))
            return ServiceResult<AuthenticatedUserDto>.Invalid("El usuario solo puede contener letras, números, puntos, guiones o guiones bajos.");

        if (string.IsNullOrWhiteSpace(email) || email.Length > 100 || !email.Contains('@') || !email.Contains('.'))
            return ServiceResult<AuthenticatedUserDto>.Invalid("Ingresa un correo electrónico válido.");

        if (password.Length < 8)
            return ServiceResult<AuthenticatedUserDto>.Invalid("La contraseña debe tener al menos 8 caracteres.");

        if (!string.IsNullOrEmpty(confirmPassword) && !string.Equals(password, confirmPassword, StringComparison.Ordinal))
            return ServiceResult<AuthenticatedUserDto>.Invalid("Las contraseñas no coinciden.");

        if (!await TryCanConnectAsync(cancellationToken))
            return ServiceResult<AuthenticatedUserDto>.Invalid("No fue posible conectar con SQL Server para crear la cuenta.");

        var normalizedUser = username.ToUpperInvariant();
        var normalizedEmail = email.ToUpperInvariant();

        if (await _context.Usuarios.AnyAsync(u => u.NombreUsuario.ToUpper() == normalizedUser, cancellationToken))
            return ServiceResult<AuthenticatedUserDto>.Conflict("Ese nombre de usuario ya está registrado.");

        if (await _context.Usuarios.AnyAsync(u => u.CorreoElectronico.ToUpper() == normalizedEmail, cancellationToken))
            return ServiceResult<AuthenticatedUserDto>.Conflict("Ese correo electrónico ya está registrado.");

        var role = await _context.Roles
            .FirstOrDefaultAsync(r => r.NombreRol == "Usuario" && r.Activo, cancellationToken);

        if (role is null)
        {
            role = new Role
            {
                NombreRol = "Usuario",
                Descripcion = "Usuario estándar registrado desde el acceso inicial.",
                EsSistema = false,
                Activo = true
            };
            _context.Roles.Add(role);
            await _context.SaveChangesAsync(cancellationToken);

            var existingKeys = await _context.Permisos
                .Select(p => p.ClavePermiso)
                .ToListAsync(cancellationToken);
            var existingSet = new HashSet<string>(existingKeys, StringComparer.OrdinalIgnoreCase);

            foreach (var (clave, modulo, accion) in PermisosBase)
            {
                if (!existingSet.Contains(clave))
                {
                    _context.Permisos.Add(new Permiso
                    {
                        ClavePermiso = clave,
                        Modulo = modulo,
                        Accion = accion,
                        Descripcion = $"Acceso {accion} al módulo {modulo}."
                    });
                }
            }
            await _context.SaveChangesAsync(cancellationToken);

            var standardPermIds = await _context.Permisos
                .Where(p => p.Modulo != "seguridad" && p.Modulo != "auditoria" && p.Accion != "eliminar")
                .Select(p => p.IdPermiso)
                .ToListAsync(cancellationToken);

            foreach (var pid in standardPermIds)
            {
                _context.RolPermisos.Add(new RolPermiso
                {
                    IdRol = role.IdRol,
                    IdPermiso = pid,
                    FechaAsignacion = DateTime.UtcNow
                });
            }
            await _context.SaveChangesAsync(cancellationToken);
        }

        var usuario = new Usuario
        {
            NombreUsuario = username,
            CorreoElectronico = email,
            ContrasenaHash = PasswordHasher.Hash(password),
            AlgoritmoHash = PasswordHasher.AlgorithmName,
            IntentosFallidos = 0,
            RequiereCambioClave = false,
            Activo = true,
            FechaCreacion = DateTime.UtcNow
        };
        _context.Usuarios.Add(usuario);
        await _context.SaveChangesAsync(cancellationToken);

        _context.UsuarioRols.Add(new UsuarioRol
        {
            IdUsuario = usuario.IdUsuario,
            IdRol = role.IdRol,
            FechaAsignacion = DateTime.UtcNow,
            IdUsuarioAsigno = usuario.IdUsuario
        });
        await _context.SaveChangesAsync(cancellationToken);

        await _audit.LogChangeAsync(
            "usuarios",
            usuario.IdUsuario.ToString(),
            "INSERT",
            null,
            $"Cuenta registrada desde acceso inicial (IP: {NormalizeIp(ipAddress)}).",
            usuario.IdUsuario,
            cancellationToken);

        var loaded = await LoadUserWithRolesAsync(normalizedUser, cancellationToken);
        return ServiceResult<AuthenticatedUserDto>.Ok(BuildAuthenticatedUser(loaded ?? usuario));
    }

    public async Task<AuthLoginResult> LoginAsync(
        LoginRequest request,
        string ipAddress,
        string? userAgent,
        CancellationToken cancellationToken = default)
    {
        var username = request.Username?.Trim() ?? string.Empty;
        var password = request.Password ?? string.Empty;
        var ip = NormalizeIp(ipAddress);
        var ua = string.IsNullOrWhiteSpace(userAgent) ? null : (userAgent.Length > 250 ? userAgent[..250] : userAgent);

        if (string.IsNullOrWhiteSpace(username) || string.IsNullOrWhiteSpace(password))
            return new AuthLoginResult { Success = false, ErrorMessage = "Credenciales inválidas." };

        var dbAvailable = await TryCanConnectAsync(cancellationToken);

        if (!dbAvailable)
        {
            // Respaldo de emergencia únicamente cuando SQL Server no está accesible todavía.
            if (await _adminAccountFallback.ValidateCredentialsAsync(username, password, cancellationToken))
            {
                return new AuthLoginResult
                {
                    Success = true,
                    User = new AuthenticatedUserDto
                    {
                        IdUsuario = 0,
                        Username = username,
                        Role = "Admin",
                        Roles = new[] { "Administrador", "Admin" },
                        Permisos = PermisosBase.Select(p => p.Clave).ToList()
                    }
                };
            }

            return new AuthLoginResult
            {
                Success = false,
                ErrorMessage = "No fue posible conectar con SQL Server o las credenciales son inválidas."
            };
        }

        var normalized = username.ToUpperInvariant();
        var usuario = await LoadUserWithRolesAsync(normalized, cancellationToken);

        // Sincronización idempotente: únicamente si aún NO existe ningún administrador en SQL Server
        // y las credenciales coinciden con el administrador local creado mientras SQL estaba desconectado.
        if (usuario is null &&
            !await HasAnyAdminInDatabaseAsync(cancellationToken) &&
            await _adminAccountFallback.ValidateCredentialsAsync(username, password, cancellationToken))
        {
            await EnsureAdminUserInDatabaseAsync(username, password, cancellationToken);
            usuario = await LoadUserWithRolesAsync(normalized, cancellationToken);
        }

        var ahora = DateTime.UtcNow;

        if (usuario is null)
        {
            _context.IntentosAccesos.Add(new IntentosAcceso
            {
                IdUsuario = null,
                NombreUsuarioIntentado = username.Length > 50 ? username[..50] : username,
                DireccionIp = ip,
                Resultado = "usuario_inexistente",
                FechaIntento = ahora
            });
            await _context.SaveChangesAsync(cancellationToken);
            return new AuthLoginResult { Success = false, ErrorMessage = "Credenciales inválidas." };
        }

        if (!usuario.Activo)
        {
            _context.IntentosAccesos.Add(new IntentosAcceso
            {
                IdUsuario = usuario.IdUsuario,
                NombreUsuarioIntentado = usuario.NombreUsuario,
                DireccionIp = ip,
                Resultado = "cuenta_bloqueada",
                FechaIntento = ahora
            });
            await _context.SaveChangesAsync(cancellationToken);
            return new AuthLoginResult { Success = false, IsLocked = true, ErrorMessage = "La cuenta se encuentra inactiva." };
        }

        if (usuario.BloqueadoHasta.HasValue && usuario.BloqueadoHasta.Value > ahora)
        {
            _context.IntentosAccesos.Add(new IntentosAcceso
            {
                IdUsuario = usuario.IdUsuario,
                NombreUsuarioIntentado = usuario.NombreUsuario,
                DireccionIp = ip,
                Resultado = "cuenta_bloqueada",
                FechaIntento = ahora
            });
            await _context.SaveChangesAsync(cancellationToken);
            return new AuthLoginResult
            {
                Success = false,
                IsLocked = true,
                ErrorMessage = $"Cuenta bloqueada temporalmente por intentos fallidos hasta {usuario.BloqueadoHasta.Value:HH:mm} UTC."
            };
        }

        if (!PasswordHasher.Verify(password, usuario.ContrasenaHash))
        {
            usuario.IntentosFallidos++;
            var bloqueada = false;
            if (usuario.IntentosFallidos >= MaxFailedAttempts)
            {
                usuario.BloqueadoHasta = ahora.Add(LockoutDuration);
                bloqueada = true;
            }

            _context.IntentosAccesos.Add(new IntentosAcceso
            {
                IdUsuario = usuario.IdUsuario,
                NombreUsuarioIntentado = usuario.NombreUsuario,
                DireccionIp = ip,
                Resultado = bloqueada ? "cuenta_bloqueada" : "credenciales_invalidas",
                FechaIntento = ahora
            });
            await _context.SaveChangesAsync(cancellationToken);

            return new AuthLoginResult
            {
                Success = false,
                IsLocked = bloqueada,
                ErrorMessage = bloqueada
                    ? "Cuenta bloqueada temporalmente tras 5 intentos fallidos."
                    : "Credenciales inválidas."
            };
        }

        usuario.IntentosFallidos = 0;
        usuario.BloqueadoHasta = null;
        usuario.UltimoAcceso = ahora;

        var tokenBytes = RandomNumberGenerator.GetBytes(32);
        var tokenHash = PasswordHasher.ComputeSha256Hex(tokenBytes);

        var sesion = new Sesione
        {
            IdUsuario = usuario.IdUsuario,
            TokenHash = tokenHash,
            DireccionIp = ip,
            AgenteUsuario = ua,
            FechaInicio = ahora,
            FechaExpiracion = ahora.Add(SessionLifetime)
        };
        _context.Sesiones.Add(sesion);

        _context.IntentosAccesos.Add(new IntentosAcceso
        {
            IdUsuario = usuario.IdUsuario,
            NombreUsuarioIntentado = usuario.NombreUsuario,
            DireccionIp = ip,
            Resultado = "exitoso",
            FechaIntento = ahora
        });

        await _context.SaveChangesAsync(cancellationToken);

        await _audit.LogAccessAsync(
            usuario.IdUsuario,
            sesion.IdSesion,
            "login",
            "autenticacion",
            "Inicio de sesión correcto.",
            ip,
            cancellationToken);

        var userDto = BuildAuthenticatedUser(usuario);
        return new AuthLoginResult
        {
            Success = true,
            User = userDto,
            IdSesion = sesion.IdSesion,
            SessionTokenHash = tokenHash
        };
    }

    public async Task<AuthLoginResult> CreateSessionForAuthenticatedUserAsync(
        string username,
        string ipAddress,
        string? userAgent,
        CancellationToken cancellationToken = default)
    {
        var cleanUser = username?.Trim() ?? string.Empty;
        if (string.IsNullOrWhiteSpace(cleanUser))
            return new AuthLoginResult { Success = false, ErrorMessage = "Usuario no válido." };

        var normalized = cleanUser.ToUpperInvariant();
        var usuario = await _context.Usuarios
            .Include(u => u.UsuarioRolIdUsuarioNavigations)
                .ThenInclude(ur => ur.IdRolNavigation)
                    .ThenInclude(r => r.RolPermisos)
                        .ThenInclude(rp => rp.IdPermisoNavigation)
            .FirstOrDefaultAsync(u => u.NombreUsuario.ToUpper() == normalized && u.Activo, cancellationToken);

        if (usuario is null)
            return new AuthLoginResult { Success = false, ErrorMessage = "Usuario no encontrado en la base de datos destino." };

        var ahora = DateTime.UtcNow;
        var ip = string.IsNullOrWhiteSpace(ipAddress) ? "desconocida" : ipAddress.Trim();
        if (ip.Length > 45) ip = ip[..45];
        var ua = string.IsNullOrWhiteSpace(userAgent) ? null : (userAgent.Length > 250 ? userAgent[..250] : userAgent);

        var tokenBytes = RandomNumberGenerator.GetBytes(32);
        var tokenHash = PasswordHasher.ComputeSha256Hex(tokenBytes);

        var sesion = new Sesione
        {
            IdUsuario = usuario.IdUsuario,
            TokenHash = tokenHash,
            DireccionIp = ip,
            AgenteUsuario = ua,
            FechaInicio = ahora,
            FechaExpiracion = ahora.Add(SessionLifetime)
        };
        _context.Sesiones.Add(sesion);
        await _context.SaveChangesAsync(cancellationToken);

        var userDto = BuildAuthenticatedUser(usuario);
        return new AuthLoginResult
        {
            Success = true,
            User = userDto,
            IdSesion = sesion.IdSesion,
            SessionTokenHash = tokenHash
        };
    }

    public async Task LogoutAsync(
        int idUsuario,
        long? idSesion,
        string ipAddress,
        CancellationToken cancellationToken = default)
    {
        if (idUsuario <= 0) return;

        try
        {
            if (idSesion.HasValue)
            {
                var sesion = await _context.Sesiones.FindAsync(new object[] { idSesion.Value }, cancellationToken);
                if (sesion is not null && sesion.IdUsuario == idUsuario && !sesion.FechaCierre.HasValue)
                {
                    sesion.FechaCierre = DateTime.UtcNow;
                    sesion.MotivoCierre = "logout";
                    await _context.SaveChangesAsync(cancellationToken);
                }
            }

            await _audit.LogAccessAsync(
                idUsuario,
                idSesion,
                "logout",
                "autenticacion",
                "Cierre de sesión por el usuario.",
                NormalizeIp(ipAddress),
                cancellationToken);
        }
        catch
        {
            // No bloquear el cierre de cookie si la BD está temporalmente inaccesible.
        }
    }

    public async Task<bool> IsSessionValidAsync(
        int idUsuario,
        long idSesion,
        string? tokenHash,
        CancellationToken cancellationToken = default)
    {
        if (idUsuario <= 0 || idSesion <= 0) return true;

        try
        {
            var ahora = DateTime.UtcNow;
            var sesion = await _context.Sesiones
                .AsNoTracking()
                .Include(s => s.IdUsuarioNavigation)
                .FirstOrDefaultAsync(s => s.IdSesion == idSesion && s.IdUsuario == idUsuario, cancellationToken);

            if (sesion is null) return false;
            if (!sesion.IdUsuarioNavigation.Activo) return false;
            if (sesion.FechaCierre.HasValue) return false;
            if (sesion.FechaExpiracion <= ahora) return false;
            if (!string.IsNullOrWhiteSpace(tokenHash) && !string.Equals(sesion.TokenHash, tokenHash, StringComparison.OrdinalIgnoreCase))
                return false;

            return true;
        }
        catch (Microsoft.Data.SqlClient.SqlException)
        {
            // Si el servidor SQL configurado está temporalmente inaccesible (p. ej. al cambiar configuración),
            // no bloquear al administrador con 500 para que pueda restaurar o corregir la conexión.
            return true;
        }
        catch (InvalidOperationException)
        {
            return true;
        }
    }

    public async Task<AuthenticatedUserDto?> GetCurrentUserAsync(
        int idUsuario,
        CancellationToken cancellationToken = default)
    {
        if (idUsuario <= 0) return null;

        var usuario = await _context.Usuarios
            .AsNoTracking()
            .AsSplitQuery()
            .Include(u => u.UsuarioRolIdUsuarioNavigations)
                .ThenInclude(ur => ur.IdRolNavigation)
                    .ThenInclude(r => r.RolPermisos)
                        .ThenInclude(rp => rp.IdPermisoNavigation)
            .FirstOrDefaultAsync(u => u.IdUsuario == idUsuario && u.Activo, cancellationToken);

        return usuario is null ? null : BuildAuthenticatedUser(usuario);
    }

    public async Task<ServiceResult<bool>> ChangePasswordAsync(
        int idUsuario,
        ChangePasswordRequest request,
        string ipAddress,
        CancellationToken cancellationToken = default)
    {
        var validation = SeguridadValidator.ValidateChangePassword(request);
        if (!validation.IsValid)
            return ServiceResult<bool>.Invalid(validation);

        var usuario = await _context.Usuarios.FindAsync(new object[] { idUsuario }, cancellationToken);
        if (usuario is null || !usuario.Activo)
            return ServiceResult<bool>.NotFound("Usuario no encontrado.");

        if (!PasswordHasher.Verify(request.CurrentPassword, usuario.ContrasenaHash))
            return ServiceResult<bool>.Invalid("La contraseña actual es incorrecta.");

        usuario.ContrasenaHash = PasswordHasher.Hash(request.NewPassword);
        usuario.AlgoritmoHash = PasswordHasher.AlgorithmName;
        usuario.RequiereCambioClave = false;
        await _context.SaveChangesAsync(cancellationToken);

        await _audit.LogAccessAsync(
            idUsuario,
            null,
            "cambio_clave",
            "autenticacion",
            "El usuario actualizó su contraseña.",
            NormalizeIp(ipAddress),
            cancellationToken);

        return ServiceResult<bool>.Ok(true);
    }

    private async Task<bool> TryCanConnectAsync(CancellationToken cancellationToken)
    {
        try
        {
            return await _context.Database.CanConnectAsync(cancellationToken);
        }
        catch
        {
            return false;
        }
    }

    private Task<bool> HasAnyAdminInDatabaseAsync(CancellationToken cancellationToken)
    {
        return _context.UsuarioRols
            .AsNoTracking()
            .AnyAsync(ur =>
                ur.IdRolNavigation.NombreRol == "Administrador" ||
                ur.IdRolNavigation.NombreRol == "Admin",
                cancellationToken);
    }

    private Task<Usuario?> LoadUserWithRolesAsync(string normalizedUsername, CancellationToken cancellationToken)
    {
        return _context.Usuarios
            .AsSplitQuery()
            .Include(u => u.UsuarioRolIdUsuarioNavigations)
                .ThenInclude(ur => ur.IdRolNavigation)
                    .ThenInclude(r => r.RolPermisos)
                        .ThenInclude(rp => rp.IdPermisoNavigation)
            .FirstOrDefaultAsync(u => u.NombreUsuario.ToUpper() == normalizedUsername, cancellationToken);
    }

    private async Task EnsureAdminUserInDatabaseAsync(
        string username,
        string password,
        CancellationToken cancellationToken)
    {
        async Task ExecuteSyncAsync()
        {
            var role = await _context.Roles
                .FirstOrDefaultAsync(r => r.NombreRol == "Administrador", cancellationToken);

            if (role is null)
            {
                role = new Role
                {
                    NombreRol = "Administrador",
                    Descripcion = "Acceso completo al sistema.",
                    EsSistema = true,
                    Activo = true
                };
                _context.Roles.Add(role);
                await _context.SaveChangesAsync(cancellationToken);
            }

            var existingKeys = await _context.Permisos
                .Select(p => p.ClavePermiso)
                .ToListAsync(cancellationToken);
            var existingSet = new HashSet<string>(existingKeys, StringComparer.OrdinalIgnoreCase);

            foreach (var (clave, modulo, accion) in PermisosBase)
            {
                if (!existingSet.Contains(clave))
                {
                    _context.Permisos.Add(new Permiso
                    {
                        ClavePermiso = clave,
                        Modulo = modulo,
                        Accion = accion,
                        Descripcion = $"Acceso {accion} al módulo {modulo}."
                    });
                }
            }
            await _context.SaveChangesAsync(cancellationToken);

            var allPermisoIds = await _context.Permisos.Select(p => p.IdPermiso).ToListAsync(cancellationToken);
            var assignedIds = await _context.RolPermisos
                .Where(rp => rp.IdRol == role.IdRol)
                .Select(rp => rp.IdPermiso)
                .ToListAsync(cancellationToken);
            var assignedSet = new HashSet<int>(assignedIds);

            foreach (var pid in allPermisoIds)
            {
                if (!assignedSet.Contains(pid))
                {
                    _context.RolPermisos.Add(new RolPermiso
                    {
                        IdRol = role.IdRol,
                        IdPermiso = pid,
                        FechaAsignacion = DateTime.UtcNow
                    });
                }
            }
            await _context.SaveChangesAsync(cancellationToken);

            var normalized = username.ToUpperInvariant();
            var usuario = await _context.Usuarios
                .FirstOrDefaultAsync(u => u.NombreUsuario.ToUpper() == normalized, cancellationToken);

            if (usuario is null)
            {
                var hash = PasswordHasher.Hash(password);
                var correo = $"{username}@taller.local";
                if (await _context.Usuarios.AnyAsync(u => u.CorreoElectronico.ToUpper() == correo.ToUpperInvariant(), cancellationToken))
                    correo = $"{username}_{Guid.NewGuid().ToString("N")[..6]}@taller.local";

                usuario = new Usuario
                {
                    NombreUsuario = username.Length > 50 ? username[..50] : username,
                    CorreoElectronico = correo,
                    ContrasenaHash = hash,
                    AlgoritmoHash = PasswordHasher.AlgorithmName,
                    IntentosFallidos = 0,
                    RequiereCambioClave = false,
                    Activo = true,
                    FechaCreacion = DateTime.UtcNow
                };
                _context.Usuarios.Add(usuario);
                await _context.SaveChangesAsync(cancellationToken);

                _context.UsuarioRols.Add(new UsuarioRol
                {
                    IdUsuario = usuario.IdUsuario,
                    IdRol = role.IdRol,
                    FechaAsignacion = DateTime.UtcNow,
                    IdUsuarioAsigno = usuario.IdUsuario
                });
                await _context.SaveChangesAsync(cancellationToken);

                await _audit.LogChangeAsync(
                    "usuarios",
                    usuario.IdUsuario.ToString(),
                    "INSERT",
                    null,
                    "Administrador inicial sincronizado con hash PBKDF2-600k.",
                    usuario.IdUsuario,
                    cancellationToken);
            }
            else
            {
                // Nunca sobrescribir contraseñas existentes ni duplicar roles.
                var hasRole = await _context.UsuarioRols
                    .AnyAsync(ur => ur.IdUsuario == usuario.IdUsuario && ur.IdRol == role.IdRol, cancellationToken);
                if (!hasRole)
                {
                    _context.UsuarioRols.Add(new UsuarioRol
                    {
                        IdUsuario = usuario.IdUsuario,
                        IdRol = role.IdRol,
                        FechaAsignacion = DateTime.UtcNow,
                        IdUsuarioAsigno = usuario.IdUsuario
                    });
                    await _context.SaveChangesAsync(cancellationToken);
                }
            }
        }

        if (_context.Database.IsRelational())
        {
            var strategy = _context.Database.CreateExecutionStrategy();
            await strategy.ExecuteAsync(async () =>
            {
                await using var tx = await _context.Database.BeginTransactionAsync(cancellationToken);
                await ExecuteSyncAsync();
                await tx.CommitAsync(cancellationToken);
            });
        }
        else
        {
            await ExecuteSyncAsync();
        }
    }

    private static AuthenticatedUserDto BuildAuthenticatedUser(Usuario usuario)
    {
        var activeRoles = usuario.UsuarioRolIdUsuarioNavigations
            .Where(ur => ur.IdRolNavigation is { Activo: true })
            .Select(ur => ur.IdRolNavigation)
            .ToList();

        var roleNames = activeRoles
            .Select(r => r.NombreRol)
            .Distinct(StringComparer.OrdinalIgnoreCase)
            .ToList();

        var isAdmin = roleNames.Any(r =>
            r.Equals("Administrador", StringComparison.OrdinalIgnoreCase) ||
            r.Equals("Admin", StringComparison.OrdinalIgnoreCase));

        if (isAdmin && !roleNames.Contains("Admin", StringComparer.OrdinalIgnoreCase))
            roleNames.Add("Admin");

        var permisos = activeRoles
            .SelectMany(r => r.RolPermisos)
            .Select(rp => rp.IdPermisoNavigation.ClavePermiso)
            .Distinct(StringComparer.OrdinalIgnoreCase)
            .OrderBy(p => p)
            .ToList();

        return new AuthenticatedUserDto
        {
            IdUsuario = usuario.IdUsuario,
            Username = usuario.NombreUsuario,
            CorreoElectronico = usuario.CorreoElectronico,
            Role = isAdmin ? "Admin" : (roleNames.FirstOrDefault() ?? "Usuario"),
            Roles = roleNames,
            Permisos = permisos,
            RequiereCambioClave = usuario.RequiereCambioClave
        };
    }

    private static string NormalizeIp(string? ip)
    {
        if (string.IsNullOrWhiteSpace(ip)) return "desconocida";
        var trimmed = ip.Trim();
        return trimmed.Length > 45 ? trimmed[..45] : trimmed;
    }
}
