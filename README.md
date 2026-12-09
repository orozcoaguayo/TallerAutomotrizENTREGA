# NexaSoft · Sistema Web para la Gestión de un Taller Automotriz

Aplicación web y API REST en **.NET 8**, **ASP.NET Core Web API**, **Entity Framework Core 8 (Database First)** y **SQL Server** para la administración integral de un taller automotriz.

Conserva íntegramente el esquema de base de datos existente **`TallerAutomotrizDB` (100 tablas, 807 columnas, 198 claves foráneas)** sin migraciones ni alteraciones estructurales.

---

## Arquitectura

- `src/TallerAutomotriz.Domain` — 100 entidades de dominio mapeadas a `TallerAutomotrizDB`.
- `src/TallerAutomotriz.Application` — DTOs, interfaces de servicio, validadores y hashing PBKDF2-SHA256 (600,000 iteraciones).
- `src/TallerAutomotriz.Infrastructure` — `TallerAutomotrizDbContext`, 19 servicios de negocio, seguridad RBAC, auditoría y ASP.NET Core Data Protection.
- `src/TallerAutomotriz.API` — 22 controladores REST, middleware global de excepciones/seguridad/CSRF y frontend HTML5/CSS3/JS en `wwwroot/`.
- `tests/TallerAutomotriz.Tests` — 62 pruebas automatizadas (unitarias, seguridad RBAC, sincronización de administrador e integración E2E contra `TallerAutomotrizDB_Pruebas`).

---

## Módulos incluidos (25)

1. Autenticación y cierre de sesión · 2. Usuarios · 3. Roles y permisos (RBAC) · 4. Clientes · 5. Vehículos · 6. Empleados · 7. Citas · 8. Recepciones · 9. Órdenes de servicio · 10. Diagnósticos · 11. Reparaciones · 12. Cotizaciones · 13. Inventario · 14. Refacciones · 15. Proveedores · 16. Compras · 17. Recepción de mercancías · 18. Pagos · 19. Caja · 20. Facturación interna · 21. Garantías · 22. Reportes y exportación CSV · 23. Notificaciones · 24. Bitácora de auditoría · 25. Dashboard.

Además incluye el módulo administrativo **Configuración de conexión SQL Server** (`/api/system/database`), protegido por rol administrador y cifrado con Data Protection.

---

## Inicio rápido

### 1. Requisitos
- Windows 10/11 o Windows Server
- .NET 8 SDK
- SQL Server con la base `TallerAutomotrizDB` existente

### 2. Restaurar, compilar y probar
```powershell
dotnet restore TallerAutomotriz.sln
dotnet build TallerAutomotriz.sln --configuration Release
dotnet test TallerAutomotriz.sln --configuration Release
```

### 3. Configurar token temporal para el administrador inicial
```powershell
cd src\TallerAutomotriz.API
dotnet user-secrets init
dotnet user-secrets set "TallerAutomotriz:SetupToken" "<TOKEN-SEGURO-ALEATORIO>"
```

### 4. Ejecutar
```powershell
dotnet run --project src\TallerAutomotriz.API
```

### 5. Crear el primer administrador (una sola vez)
Envíe `POST /api/setup/admin` con cabecera `X-Setup-Token: <TOKEN-SEGURO-ALEATORIO>` y cuerpo JSON:
```json
{
  "username": "admin_taller",
  "password": "<ContrasenaSegura123!>"
}
```
Si ya existe un administrador en SQL Server, el endpoint responde `409 Conflict` sin sobrescribir contraseñas ni duplicar usuarios.

---

## Documentación detallada (`docs/`)

- [`docs/AUDITORIA_FINAL.md`](docs/AUDITORIA_FINAL.md)
- [`docs/MODULOS_IMPLEMENTADOS.md`](docs/MODULOS_IMPLEMENTADOS.md)
- [`docs/CONFIGURACION_INSTALACION.md`](docs/CONFIGURACION_INSTALACION.md)
- [`docs/CONFIGURACION_SQL_SERVER.md`](docs/CONFIGURACION_SQL_SERVER.md)
- [`docs/SEGURIDAD.md`](docs/SEGURIDAD.md)
- [`docs/PRUEBAS_REALIZADAS.md`](docs/PRUEBAS_REALIZADAS.md)
- [`docs/MANUAL_DE_USUARIO.md`](docs/MANUAL_DE_USUARIO.md)
- [`docs/LIMITACIONES_CONOCIDAS.md`](docs/LIMITACIONES_CONOCIDAS.md)
