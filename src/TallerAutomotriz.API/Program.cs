using System.Net;
using System.Net.NetworkInformation;
using System.Net.Sockets;
using System.Security.Claims;
using System.Text.Json.Serialization;
using System.Threading.RateLimiting;
using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.Authentication.Cookies;
using Microsoft.AspNetCore.HttpOverrides;
using Microsoft.AspNetCore.RateLimiting;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;
using Npgsql;
using TallerAutomotriz.Application.Interfaces;
using TallerAutomotriz.Infrastructure;

AppContext.SetSwitch("Npgsql.EnableLegacyTimestampBehavior", true);

var builder = WebApplication.CreateBuilder(args);

var isProd = builder.Environment.IsProduction();
var enableHttpsRedirection = builder.Configuration.GetValue<bool?>("TallerAutomotriz:EnableHttpsRedirection") ?? false;
var requireHttpsCookies = builder.Configuration.GetValue<bool?>("TallerAutomotriz:RequireHttpsCookies") ?? false;
var cookieSecurePolicy = requireHttpsCookies ? CookieSecurePolicy.Always : CookieSecurePolicy.SameAsRequest;

builder.Services.Configure<ForwardedHeadersOptions>(options =>
{
    options.ForwardedHeaders =
        ForwardedHeaders.XForwardedFor |
        ForwardedHeaders.XForwardedProto |
        ForwardedHeaders.XForwardedHost;
    options.KnownNetworks.Clear();
    options.KnownProxies.Clear();
});

builder.Services
    .AddControllers()
    .AddJsonOptions(options =>
        options.JsonSerializerOptions.Converters.Add(new JsonStringEnumConverter()));

builder.Services.AddProblemDetails();

var allowedOrigins = builder.Configuration
    .GetSection("TallerAutomotriz:AllowedOrigins")
    .Get<string[]>() ?? Array.Empty<string>();

builder.Services.AddCors(options =>
{
    options.AddPolicy("ConfiguredOrigins", policy =>
    {
        if (allowedOrigins.Length > 0)
        {
            policy.WithOrigins(allowedOrigins)
                  .AllowAnyHeader()
                  .AllowAnyMethod()
                  .AllowCredentials();
        }
    });
});

builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen(options =>
{
    options.SwaggerDoc("v1", new Microsoft.OpenApi.Models.OpenApiInfo
    {
        Title = "TallerAutomotriz API",
        Version = "v1",
        Description = "API integral de gestión de taller automotriz NexaSoft (25 módulos sobre SQL Server Database First)."
    });
});

builder.Services.AddTallerAutomotrizInfrastructure(
    builder.Configuration,
    builder.Environment.ContentRootPath);

builder.Services
    .AddAuthentication(CookieAuthenticationDefaults.AuthenticationScheme)
    .AddCookie(options =>
    {
        options.LoginPath = "/";
        options.AccessDeniedPath = "/";
        options.ExpireTimeSpan = TimeSpan.FromHours(8);
        options.SlidingExpiration = true;
        options.Cookie.HttpOnly = true;
        options.Cookie.SameSite = SameSiteMode.Lax;
        options.Cookie.SecurePolicy = cookieSecurePolicy;
        options.Events.OnRedirectToLogin = context =>
        {
            if (context.Request.Path.StartsWithSegments("/api"))
            {
                context.Response.StatusCode = StatusCodes.Status401Unauthorized;
                return Task.CompletedTask;
            }
            context.Response.Redirect(context.RedirectUri);
            return Task.CompletedTask;
        };
        options.Events.OnRedirectToAccessDenied = context =>
        {
            context.Response.StatusCode = StatusCodes.Status403Forbidden;
            return Task.CompletedTask;
        };
        options.Events.OnValidatePrincipal = async context =>
        {
            var idRaw = context.Principal?.FindFirstValue(ClaimTypes.NameIdentifier);
            var sesRaw = context.Principal?.FindFirstValue("session_id");
            var hash = context.Principal?.FindFirstValue("session_token_hash");
            if (int.TryParse(idRaw, out var idUsuario) && idUsuario > 0 &&
                long.TryParse(sesRaw, out var idSesion) && idSesion > 0)
            {
                var auth = context.HttpContext.RequestServices.GetRequiredService<IAuthService>();
                var valid = await auth.IsSessionValidAsync(idUsuario, idSesion, hash, context.HttpContext.RequestAborted);
                if (!valid)
                {
                    context.RejectPrincipal();
                    await context.HttpContext.SignOutAsync(CookieAuthenticationDefaults.AuthenticationScheme);
                }
            }
        };
    });

builder.Services.AddAuthorization(options =>
{
    options.AddPolicy("AdminOnly", policy =>
        policy.RequireAssertion(ctx => ctx.User.IsInRole("Admin") || ctx.User.IsInRole("Administrador")));
});

builder.Services.AddAntiforgery(options =>
{
    options.HeaderName = "X-CSRF-TOKEN";
    options.Cookie.Name = "TallerAutomotriz.AntiForgery";
    options.Cookie.HttpOnly = true;
    options.Cookie.SameSite = SameSiteMode.Strict;
    options.Cookie.SecurePolicy = cookieSecurePolicy;
});

builder.Services.AddRateLimiter(options =>
{
    options.RejectionStatusCode = StatusCodes.Status429TooManyRequests;
    options.AddFixedWindowLimiter("login", limiter =>
    {
        limiter.PermitLimit = builder.Environment.IsEnvironment("Testing") ? 200 : 20;
        limiter.Window = TimeSpan.FromMinutes(1);
        limiter.QueueLimit = 0;
    });
});

var app = builder.Build();

app.UseForwardedHeaders();

await app.Services.GetRequiredService<IDatabaseConfigurationService>().InitializeAsync();
await app.Services.GetRequiredService<IAdminAccountService>().InitializeAsync();

// Manejo global de excepciones (traduce violaciones SQL de unicidad/FK/CHECK sin filtrar trazas).
app.Use(async (context, next) =>
{
    try
    {
        await next();
    }
    catch (DbUpdateException ex)
    {
        var pgEx = ex.InnerException as PostgresException ?? ex.GetBaseException() as PostgresException;
        if (pgEx is not null)
        {
            if (pgEx.SqlState == PostgresErrorCodes.UniqueViolation)
            {
                context.Response.StatusCode = StatusCodes.Status409Conflict;
                await context.Response.WriteAsJsonAsync(new { message = "Ya existe un registro con los mismos datos únicos." });
                return;
            }
            if (pgEx.SqlState is PostgresErrorCodes.ForeignKeyViolation or PostgresErrorCodes.CheckViolation)
            {
                context.Response.StatusCode = StatusCodes.Status400BadRequest;
                await context.Response.WriteAsJsonAsync(new { message = "La operación viola una relación o regla de integridad de la base de datos." });
                return;
            }
        }
        var sqlEx = ex.InnerException as SqlException ?? ex.GetBaseException() as SqlException;
        if (sqlEx is not null)
        {
            if (sqlEx.Number is 2601 or 2627)
            {
                context.Response.StatusCode = StatusCodes.Status409Conflict;
                await context.Response.WriteAsJsonAsync(new { message = "Ya existe un registro con los mismos datos únicos." });
                return;
            }
            if (sqlEx.Number == 547)
            {
                context.Response.StatusCode = StatusCodes.Status400BadRequest;
                await context.Response.WriteAsJsonAsync(new { message = "La operación viola una relación o regla de integridad de la base de datos." });
                return;
            }
        }
        context.Response.StatusCode = StatusCodes.Status500InternalServerError;
        await context.Response.WriteAsJsonAsync(new { message = "No fue posible guardar los cambios en la base de datos." });
    }
    catch (OperationCanceledException) when (context.RequestAborted.IsCancellationRequested)
    {
        context.Response.StatusCode = 499;
    }
    catch (Exception)
    {
        context.Response.StatusCode = StatusCodes.Status500InternalServerError;
        await context.Response.WriteAsJsonAsync(new { message = "Ocurrió un error interno al procesar la solicitud." });
    }
});

// Cabeceras de seguridad HTTP.
app.Use(async (context, next) =>
{
    context.Response.Headers["X-Content-Type-Options"] = "nosniff";
    context.Response.Headers["X-Frame-Options"] = "DENY";
    context.Response.Headers["Referrer-Policy"] = "strict-origin-when-cross-origin";
    context.Response.Headers["Permissions-Policy"] = "geolocation=(), microphone=(), camera=()";
    if (!context.Request.Path.StartsWithSegments("/swagger"))
    {
        context.Response.Headers["Content-Security-Policy"] =
            "default-src 'self'; script-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self' data:; frame-ancestors 'none'; base-uri 'self'";
    }
    await next();
});

if (isProd && enableHttpsRedirection)
{
    app.UseHsts();
}

if (enableHttpsRedirection)
{
    app.UseHttpsRedirection();
}
app.UseDefaultFiles();
app.UseStaticFiles();

if (allowedOrigins.Length > 0)
{
    app.UseCors("ConfiguredOrigins");
}

app.UseRateLimiter();
app.UseAuthentication();

if (!isProd)
{
    app.UseSwagger();
    app.UseSwaggerUI(options =>
    {
        options.SwaggerEndpoint("/swagger/v1/swagger.json", "TallerAutomotriz API v1");
        options.RoutePrefix = "swagger";
    });
}
else
{
    // En producción, Swagger solo es accesible para administradores autenticados.
    app.UseWhen(
        ctx => ctx.Request.Path.StartsWithSegments("/swagger"),
        branch =>
        {
            branch.Use(async (ctx, next) =>
            {
                if (ctx.User.Identity?.IsAuthenticated != true ||
                    (!ctx.User.IsInRole("Admin") && !ctx.User.IsInRole("Administrador")))
                {
                    ctx.Response.StatusCode = StatusCodes.Status404NotFound;
                    return;
                }
                await next();
            });
            branch.UseSwagger();
            branch.UseSwaggerUI(options =>
            {
                options.SwaggerEndpoint("/swagger/v1/swagger.json", "TallerAutomotriz API v1");
                options.RoutePrefix = "swagger";
            });
        });
}

// Protección CSRF para todas las mutaciones autenticadas bajo /api.
app.Use(async (context, next) =>
{
    var isApiMutation = context.Request.Path.StartsWithSegments("/api") &&
        (HttpMethods.IsPost(context.Request.Method) || HttpMethods.IsPut(context.Request.Method) ||
         HttpMethods.IsPatch(context.Request.Method) || HttpMethods.IsDelete(context.Request.Method));

    if (isApiMutation && context.User.Identity?.IsAuthenticated == true)
    {
        try
        {
            await context.RequestServices.GetRequiredService<Microsoft.AspNetCore.Antiforgery.IAntiforgery>()
                .ValidateRequestAsync(context);
        }
        catch (Microsoft.AspNetCore.Antiforgery.AntiforgeryValidationException)
        {
            context.Response.StatusCode = StatusCodes.Status400BadRequest;
            await context.Response.WriteAsJsonAsync(new { message = "Token de seguridad inválido o ausente. Actualiza la sesión e inténtalo de nuevo." });
            return;
        }
    }

    await next();
});

app.UseAuthorization();

app.MapControllers();

app.Lifetime.ApplicationStarted.Register(() =>
{
    var urls = app.Urls.Count > 0 ? app.Urls : new[] { "http://0.0.0.0:5256" };
    var ports = urls
        .Select(u => Uri.TryCreate(u.Replace("0.0.0.0", "localhost").Replace("+", "localhost").Replace("*", "localhost"), UriKind.Absolute, out var uri) ? (uri.Scheme, uri.Port) : (Scheme: "http", Port: 5256))
        .Distinct()
        .ToList();

    var lanIps = NetworkInterface.GetAllNetworkInterfaces()
        .Where(nic => nic.OperationalStatus == OperationalStatus.Up &&
                      nic.NetworkInterfaceType != NetworkInterfaceType.Loopback)
        .SelectMany(nic => nic.GetIPProperties().UnicastAddresses)
        .Where(addr => addr.Address.AddressFamily == AddressFamily.InterNetwork && !IPAddress.IsLoopback(addr.Address))
        .Select(addr => addr.Address.ToString())
        .Distinct()
        .ToList();

    Console.WriteLine();
    Console.WriteLine("=== NexaSoft Taller Automotriz disponible en ===");
    foreach (var (scheme, port) in ports)
    {
        Console.WriteLine($"  Local:  {scheme}://localhost:{port}");
        foreach (var ip in lanIps)
        {
            Console.WriteLine($"  Red:    {scheme}://{ip}:{port}");
        }
    }
    Console.WriteLine("================================================");
    Console.WriteLine();
});

app.Run();

/// <summary>
/// Expuesto para WebApplicationFactory en pruebas de integración.
/// </summary>
public partial class Program { }
