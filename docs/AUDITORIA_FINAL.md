# Auditoría Final — NexaSoft

**Fecha:** 2 de diciembre de 2026  
**Solución:** `TallerAutomotriz.sln` (.NET 8, ASP.NET Core Web API, EF Core 8 Database First, SQL Server)  
**Base de datos:** `TallerAutomotrizDB` (100 tablas, 807 columnas, 198 claves foráneas) — **esquema intacto**.

---

## 1. Resumen de hallazgos y correcciones aplicadas

Durante la auditoría final integral se detectaron y corrigieron los siguientes defectos reales sobre el código fuente existente, sin reconstruir la aplicación ni alterar la base de datos:

### A. Autenticación y sincronización del administrador (`AuthService.cs`, `AdminAccountService.cs`, `SetupController.cs`)
1. **Sincronización bloqueada por respaldo local previo:** Anteriormente, `CreateInitialAdminAsync` creaba primero `App_Data/admin.json` y devolvía `AlreadyExists` si ya existía localmente, impidiendo sincronizar con SQL Server cuando la base se conectaba posteriormente.
   - **Corrección:** `CreateInitialAdminAsync` valida primero `X-Setup-Token` (con comparación en tiempo constante sobre SHA-256) y los datos de entrada; cuando SQL Server está disponible, consulta si ya existe un administrador o usuario con ese nombre en `usuarios`/`usuario_rol`/`roles` antes de crear.
2. **Sobrescritura de contraseña existente:** `EnsureAdminUserInDatabaseAsync` sobrescribía `ContrasenaHash` cuando el usuario ya existía en SQL Server.
   - **Corrección:** Nunca se sobrescribe `ContrasenaHash` ni `AlgoritmoHash` de usuarios existentes; si ya existe un administrador en SQL Server, `POST /api/setup/admin` responde `409 Conflict`.
3. **Sincronización idempotente de administrador local no sincronizado:** Cuando un administrador fue creado localmente mientras SQL Server estaba desconectado y posteriormente SQL Server está disponible, `LoginAsync` sincroniza al administrador de forma idempotente **únicamente** si aún no existe ningún administrador en SQL Server y las credenciales locales son válidas. Una vez que existe al menos un administrador en SQL Server, el respaldo local nunca puede usarse para evadir la autenticación contra base de datos.
4. **Protección contra fuerza bruta en alta inicial:** Se agregó `[EnableRateLimiting("login")]` en `SetupController.CreateAdmin`.

### B. Seguridad y autorización RBAC granular (22 controladores auditados)
Se auditaron los 22 controladores y se corrigieron inconsistencias de autorización en:
- **`ClientesController`**: lecturas protegidas con `Permiso:clientes:leer`; mutaciones migradas de `AdminOnly` a `Permiso:clientes:crear`, `Permiso:clientes:actualizar` y `Permiso:clientes:eliminar`.
- **`CitasController`**: lecturas protegidas con `Permiso:citas:leer`; mutaciones migradas de `AdminOnly` a `Permiso:citas:crear` y `Permiso:citas:actualizar`.
- **`RecepcionesController`**: lecturas protegidas con `Permiso:recepciones:leer`.
- **`VehiculosController`**: todas las lecturas y catálogos protegidos con `Permiso:vehiculos:leer`; mutaciones migradas de `AdminOnly` a `Permiso:vehiculos:crear`, `Permiso:vehiculos:actualizar` y `Permiso:vehiculos:eliminar`; `IdUsuarioRegistro` forzado desde el claim autenticado (`ICurrentUserService`).
- **`OrdenesController`**: detalle, historial, asignaciones y catálogos protegidos con `Permiso:ordenes_trabajo:leer`; `IdUsuario` forzado desde el claim autenticado.
- **`EmpleadosController`**, **`DiagnosticosController`** y **`CotizacionesController`**: lecturas y mutaciones estandarizadas a sus políticas granulares `Permiso:<modulo>:<accion>`.
- Los roles `Admin` y `Administrador` conservan acceso completo mediante `PermissionAuthorizationHandler`, mientras que los roles personalizados reciben `200/201` solo en los permisos asignados y `403 Forbidden` en los demás.

### C. Integridad transaccional y calidad de Entity Framework Core
- **Transacciones atómicas en escrituras multi-tabla:**
  - `AuthService.EnsureAdminUserInDatabaseAsync` y `SeguridadService.CreateUsuarioAsync` envueltos en `CreateExecutionStrategy().ExecuteAsync` + `BeginTransactionAsync` cuando el proveedor es relacional (compatible con `EnableRetryOnFailure` y con pruebas unitarias InMemory).
  - `ReparacionService.CreateOrdenServicioAsync` y `SeguridadService.CreateRoleAsync` unificados a un único `SaveChangesAsync` mediante propiedades de navegación.
- **Eliminación de advertencia `MultipleCollectionIncludeWarning`:** Configurado `QuerySplittingBehavior.SplitQuery` en `DependencyInjection.cs` y `.AsSplitQuery()` en consultas con múltiples colecciones (`AuthService`, `ClienteService`).
- **Corrección menor en `DatabaseConfigurationService.SaveAsync`:** Ahora reporta `PreviousConfigurationAvailable = _previousStore.Exists()` con exactitud.

### D. Configuración segura por ambiente y entrega (`Program.cs`, `appsettings*.json`)
- Separación por ambiente: `appsettings.json` y `appsettings.Production.json` utilizan `Encrypt=true;TrustServerCertificate=false;` por defecto; `appsettings.Development.json` conserva `Encrypt=false;TrustServerCertificate=true;` para desarrollo local en `SQLEXPRESS01`.
- Soporte de CORS configurable por ambiente mediante `TallerAutomotriz:AllowedOrigins` (sin comodines con credenciales) y `AddProblemDetails()`.
- Sin secretos, tokens ni contraseñas en el código fuente, `wwwroot/` ni logs.

---

## 2. Verificación de compilación y pruebas

- **Compilación `Release`:** `0 errores, 0 advertencias` en los 5 proyectos.
- **Pruebas automatizadas `Release`:** `62 / 62 superadas` (56 pruebas existentes + 6 pruebas nuevas de sincronización de administrador, RBAC granular y verificación de 100 tablas / 807 columnas / 198 FKs).
