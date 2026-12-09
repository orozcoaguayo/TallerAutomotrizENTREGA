# Arquitectura de Seguridad — NexaSoft

## 1. Autenticación y gestión de sesiones

- **Almacenamiento de contraseñas:** PBKDF2-HMAC-SHA256 con **600,000 iteraciones**, sal aleatoria de 16 bytes y comparación en tiempo constante (`CryptographicOperations.FixedTimeEquals`).
- **Sesiones respaldadas en SQL Server:** Cada inicio de sesión crea un registro en `sesiones` con hash SHA-256 de un token de 256 bits, dirección IP, agente de usuario y expiración de 8 horas.
- **Validación en cada solicitud:** `OnValidatePrincipal` verifica que la sesión exista, siga abierta, no haya expirado y el usuario permanezca activo. Revocar una sesión desde el panel de Auditoría invalida el acceso de inmediato (`401 Unauthorized`).
- **Bloqueo por intentos fallidos y rate limiting:**
  - Registro obligatorio en `intentos_acceso` (exitosos, credenciales inválidas, usuario inexistente, cuenta bloqueada).
  - Bloqueo temporal de 15 minutos tras **5 intentos fallidos** (`423 Locked`).
  - Rate limiting (`login`) de 20 solicitudes por minuto en `/api/auth/login` y `/api/setup/admin`.
- **Sincronización segura del administrador inicial:**
  - Protegida mediante cabecera `X-Setup-Token` validada en tiempo constante sobre SHA-256.
  - Idempotente: si ya existe un administrador en SQL Server responde `409 Conflict`, sin crear duplicados ni sobrescribir contraseñas.
  - Si existía un administrador local creado mientras SQL Server estuvo desconectado y aún no hay administradores en SQL Server, se sincroniza automáticamente al conectar SQL Server. Una vez sincronizado, el respaldo local nunca puede evadir la autenticación de base de datos.

## 2. Autorización granular (RBAC)

- **Modelo en SQL Server:** `usuarios`, `roles`, `permisos`, `usuario_rol`, `rol_permiso`.
- **Políticas dinámicas (`PermissionPolicyProvider` + `PermissionAuthorizationHandler`):** Todos los controladores operativos exigen políticas `Permiso:<modulo>:<accion>` tanto en lectura como en escritura.
- **Códigos HTTP estrictos:**
  - Sin sesión autenticada → `401 Unauthorized`.
  - Sesión válida sin permiso requerido → `403 Forbidden`.
  - Roles `Administrador` / `Admin` → acceso completo a los permisos del sistema y a `/api/system/database` (`AdminOnly`).
- **Prevención de suplantación de identidad (IDOR):** El identificador del usuario (`IdUsuario` / `IdUsuarioRegistro`) se obtiene del claim autenticado (`ICurrentUserService`) en controladores como `OrdenesController`, `VehiculosController`, `UsuariosController`, `ReparacionesController`, `ReportesController` y `AuthController`, ignorando valores enviados por el cliente.

## 3. Protección web y transporte

- **Cookies:** `HttpOnly = true`, `SameSite = Lax`, `SecurePolicy = Always` en producción.
- **Protección CSRF:** Antiforgery (`TallerAutomotriz.AntiForgery`, `SameSite = Strict`, `HttpOnly = true`) exigida mediante cabecera `X-CSRF-TOKEN` en todas las mutaciones autenticadas (`POST`, `PUT`, `PATCH`, `DELETE`) bajo `/api`.
- **Cabeceras HTTP de seguridad:** `X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`, `Referrer-Policy: strict-origin-when-cross-origin`, `Permissions-Policy`, `Content-Security-Policy` (`script-src 'self'`), y `HSTS` en producción.
- **Prevención de XSS y CSV Injection:** Todas las inserciones dinámicas en el frontend utilizan `esc()`; las exportaciones CSV neutralizan prefijos de fórmulas (`=`, `+`, `-`, `@`).
- **Swagger restringido en producción:** En `Production`, `/swagger` devuelve `404` a usuarios no autenticados o sin rol administrador.
- **Cifrado de secretos en reposo:** `App_Data/database-connection.json` y `App_Data/admin.json` se cifran con **ASP.NET Core Data Protection** (protegido con DPAPI en Windows). Ningún secreto, hash ni token se expone en el frontend, respuestas HTTP ni logs.
