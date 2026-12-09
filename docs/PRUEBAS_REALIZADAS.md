# Pruebas Realizadas — NexaSoft

**Fecha de ejecución:** 2 de diciembre de 2026  
**Configuración:** `Release` (`net8.0`, SDK 10.0.401 / Runtime .NET 8.0.31)  
**Base de datos de integración:** `TallerAutomotrizDB_Pruebas` (copia `COPY_ONLY` aislada; `TallerAutomotrizDB` de producción nunca fue modificada)

---

## 1. Comandos ejecutados

```powershell
dotnet restore TallerAutomotriz.sln
dotnet build TallerAutomotriz.sln --configuration Release
dotnet test TallerAutomotriz.sln --configuration Release
```

## 2. Resultado de compilación

- **Proyectos compilados (5/5):** `Domain`, `Application`, `Infrastructure`, `API`, `Tests`.
- **Errores:** `0`
- **Advertencias:** `0`

## 3. Resultado de pruebas automatizadas (`62 / 62 superadas`)

| Suite de pruebas | Cantidad | Cobertura verificada | Resultado |
|---|---:|---|---|
| `AuthSyncAndRbacTests` *(nueva)* | 6 | 8 escenarios de autenticación y sincronización idempotente del admin (primera config, admin existente sin sobrescribir clave, login válido, clave incorrecta, usuario inexistente, SQL desconectado, admin local no sincronizado, intento duplicado -> 409), RBAC granular (`401`/`403`/`200`/`201`) en `Clientes`, `Citas`, `Recepciones`, `Vehiculos`, `Ordenes`, `Empleados`, `Diagnosticos`, `Cotizaciones`, y verificación de 100 tablas / 807 columnas / 198 FKs | **6 / 6 Superadas** |
| `NexaSoftFinalizacionTests` | 4 | CSRF negativo (`400`), Dashboard real desde SQL Server, RBAC + bloqueo tras 5 intentos (`423`) + desbloqueo + revocación inmediata de sesión (`401`), y flujo E2E completo (Cliente → Vehículo → Recepción → Orden → Reparación → Calidad → Proveedor → Refacción → OC → Recepción OC → Movimiento inventario → Factura → Pago → Garantía → Reporte CSV) | **4 / 4 Superadas** |
| `ApiIntegrationTests` | 9 | Arranque de API, Swagger, CSRF, acceso denegado a configuración BD sin sesión, prueba de conexión real detectando 100 tablas, modelo EF Core (100 entidades / 198 FKs), cifrado y restauración de conexión BD, validación de parámetros | **9 / 9 Superadas** |
| `ModulosAuthorizationTests` | 1 | Rechazo `401 Unauthorized` en endpoints protegidos sin sesión | **1 / 1 Superada** |
| `ModuloServiceTests` | 12 | CRUD de Clientes, contactos principales, saldo calculado, vehículos, VIN único, cambio de propietario, kilometraje, documentos | **12 / 12 Superadas** |
| `ModuloValidatorsTests` | 5 | Validaciones de RFC, correo, CP, VIN (sin I/O/Q), kilometraje y documentos | **5 / 5 Superadas** |
| `ModuloEmpleadosTests` | 7 | Empleados, puestos, especialidades, horarios, asistencias, vacaciones y validadores CURP/RFC/NSS | **7 / 7 Superadas** |
| `Etapa3ServiceTests` | 9 | Citas, disponibilidad por asesor, recepciones desde cita, órdenes de trabajo, flujo de estados y asignaciones | **9 / 9 Superadas** |
| `ModuloDiagnosticosTests` | 9 | Diagnósticos, fallas, resultados, observaciones, cotizaciones, versiones, impuestos y autorizaciones | **9 / 9 Superadas** |
| **TOTAL** | **62** | **0 errores, 0 omitidas** | **62 / 62 Superadas** |
