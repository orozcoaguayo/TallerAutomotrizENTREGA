# Configuración de SQL Server — NexaSoft

## 1. Principio de integridad de base de datos

NexaSoft opera en modo **Entity Framework Core 8 Database First** sobre la base existente **`TallerAutomotrizDB`**:
- **100 tablas**
- **807 columnas**
- **198 claves foráneas**

No existen migraciones de Entity Framework ni llamadas a `EnsureCreated`, `EnsureDeleted` o `Database.Migrate`. El esquema de producción no debe alterarse desde la aplicación.

## 2. Configuración por ambiente

| Archivo | Uso | Configuración TLS predeterminada |
|---|---|---|
| `appsettings.Development.json` | Desarrollo local (`localhost\SQLEXPRESS01`) | `Encrypt=false;TrustServerCertificate=true;` |
| `appsettings.json` | Base predeterminada | `Encrypt=true;TrustServerCertificate=false;` |
| `appsettings.Production.json` | Producción / Red | `Encrypt=true;TrustServerCertificate=false;` |

En producción, utilice un certificado TLS confiable en SQL Server en lugar de desactivar permanentemente la validación de certificados.

## 3. Configuración dinámica desde la interfaz administrativa

Un usuario con rol `Administrador` puede cambiar el servidor, instancia, base de datos, tipo de autenticación (**Windows** o **SQL Server**) y parámetros TLS sin recompilar:

1. Inicie sesión como administrador.
2. Vaya a **Configuración del sistema → Conexión a base de datos**.
3. Capture los datos del servidor (p. ej. `192.168.1.50`, instancia `SQLEXPRESS01`, base `TallerAutomotrizDB`).
4. Pulse **Probar conexión** (`POST /api/system/database/test`) para verificar conectividad y confirmar la detección de las 100 tablas.
5. Pulse **Guardar configuración** (`PUT /api/system/database/save`).
6. Si requiere revertir al ajuste previo, utilice **Restaurar anterior** (`POST /api/system/database/restore`).

### Protección de credenciales
- La configuración se cifra en servidor con **ASP.NET Core Data Protection** (protegido con DPAPI en Windows) y se almacena en `App_Data/database-connection.json`.
- La cadena de conexión y la contraseña **nunca** se envían al navegador; `GET /api/system/database` únicamente indica `passwordConfigured: true/false`.

## 4. Indisponibilidad temporal de SQL Server

Si SQL Server no está disponible al iniciar:
- La aplicación no se bloquea con errores no controlados.
- Si existe un administrador local de emergencia (creado durante una configuración inicial sin conexión), puede iniciar sesión únicamente para corregir la conexión en **Configuración del sistema**.
- En cuanto SQL Server vuelve a estar disponible, la autenticación se realiza exclusivamente contra la tabla `usuarios` de SQL Server.

## 5. Base de datos de pruebas (`TallerAutomotrizDB_Pruebas`)

Nunca ejecute pruebas destructivas sobre `TallerAutomotrizDB`. Para ejecutar pruebas de integración con escritura real:
1. Ejecute el script `database/crear_copia_pruebas.sql`, el cual utiliza `BACKUP DATABASE ... WITH COPY_ONLY` y `RESTORE DATABASE TallerAutomotrizDB_Pruebas`.
2. Las pruebas automatizadas en `ApiTestFixture.cs` apuntan exclusivamente a `TallerAutomotrizDB_Pruebas`.
