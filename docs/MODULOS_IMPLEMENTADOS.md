# Módulos Implementados — NexaSoft

Este documento detalla el estado verificado de los **25 módulos** del sistema **NexaSoft – Gestión de Taller Automotriz** sobre el esquema existente `TallerAutomotrizDB` (100 tablas, 807 columnas, 198 claves foráneas).

| # | Módulo | Controlador API | Servicio | Permisos RBAC | Interfaz Web | Estado |
|---|---|---|---|---|---|---|
| 1 | Autenticación | `AuthController`, `SetupController` | `AuthService`, `AdminAccountService` | Público (`/login`, `/csrf`, `/setup/admin` con token) / `[Authorize]` (`/me`, `/logout`, `/change-password`) | `#loginView`, cambio de clave | Verificado |
| 2 | Usuarios | `UsuariosController` | `SeguridadService` | `seguridad:leer/crear/actualizar` | `#seguridad` | Verificado |
| 3 | Roles y permisos | `RolesController` | `SeguridadService` | `seguridad:leer/crear/actualizar` | `#seguridad` | Verificado |
| 4 | Clientes | `ClientesController` | `ClienteService` | `clientes:leer/crear/actualizar/eliminar` | `#clientes` | Verificado |
| 5 | Vehículos | `VehiculosController` | `VehiculoService` | `vehiculos:leer/crear/actualizar/eliminar` | `#vehiculos` | Verificado |
| 6 | Empleados | `EmpleadosController` | `EmpleadoService` | `empleados:leer/crear/actualizar/eliminar` | `#empleados` | Verificado |
| 7 | Citas | `CitasController` | `CitaService` | `citas:leer/crear/actualizar` | `#citas` | Verificado |
| 8 | Recepciones | `RecepcionesController` | `RecepcionService` | `recepciones:leer/crear/actualizar` | `#recepciones` | Verificado |
| 9 | Órdenes de servicio | `OrdenesController` | `OrdenService` | `ordenes_trabajo:leer/crear/actualizar` | `#ordenes` | Verificado |
| 10 | Diagnósticos | `DiagnosticosController` | `DiagnosticoService` | `diagnosticos:leer/crear/actualizar/eliminar` | `#diagnosticos` | Verificado |
| 11 | Reparaciones | `ReparacionesController` | `ReparacionService` | `reparaciones:leer/crear/actualizar` | `#reparaciones` | Verificado |
| 12 | Cotizaciones | `CotizacionesController` | `CotizacionService` | `cotizaciones:leer/crear/actualizar/aprobar` | `#cotizaciones` | Verificado |
| 13 | Inventario | `InventarioController` | `InventarioService` | `inventario:leer/crear/actualizar` | `#inventario` | Verificado |
| 14 | Refacciones | `InventarioController` | `InventarioService` | `inventario:leer/crear/actualizar` | `#inventario` | Verificado |
| 15 | Proveedores | `ComprasController` | `ComprasService` | `compras:leer/crear/actualizar/eliminar` | `#compras` | Verificado |
| 16 | Compras | `ComprasController` | `ComprasService` | `compras:leer/crear/actualizar` | `#compras` | Verificado |
| 17 | Recepción de mercancías | `ComprasController` | `ComprasService` | `compras:leer/crear` | `#compras` | Verificado |
| 18 | Pagos | `FinanzasController` | `FinanzasService` | `pagos:leer/crear/actualizar` | `#finanzas` | Verificado |
| 19 | Caja | `FinanzasController` | `FinanzasService` | `pagos:leer/crear/actualizar` | `#finanzas` | Verificado |
| 20 | Facturación interna | `FinanzasController` | `FinanzasService` | `facturacion:leer/crear/actualizar` | `#finanzas` | Verificado |
| 21 | Garantías | `GarantiasController` | `GarantiaService` | `garantias:leer/crear/actualizar` | `#garantias` | Verificado |
| 22 | Reportes | `ReportesController` | `ReportesNotificacionesService` | `reportes:leer/exportar` | `#reportes` | Verificado |
| 23 | Notificaciones | `NotificacionesController` | `ReportesNotificacionesService` | `notificaciones:leer/crear/actualizar` | `#notificaciones` | Verificado |
| 24 | Bitácora de auditoría | `AuditoriaController` | `AuditService`, `SeguridadService` | `auditoria:leer`, `seguridad:actualizar` | `#auditoria` | Verificado |
| 25 | Dashboard | `DashboardController` | `DashboardService` | `[Authorize]` | `#dashboard` | Verificado |

## Capacidades transversales verificadas

- **Paginación y filtros:** Listados paginados (`pageNumber`, `pageSize` acotado a máximo 100) con búsqueda textual y filtros por estatus/fechas en todos los módulos operativos.
- **Integridad relacional:** Validaciones de negocio, claves foráneas, restricciones `CHECK`, índices únicos y traducción global de errores SQL (`2601/2627 → 409 Conflict`, `547 → 400 BadRequest`).
- **Configuración de conexión SQL Server:** `DatabaseController` (`/api/system/database`, restringido a `AdminOnly`) permite probar, guardar cifrada y restaurar la cadena de conexión sin recompilar.
