# Limitaciones Conocidas — NexaSoft

Este documento registra con transparencia las limitaciones vigentes que dependen del esquema de base de datos actual o del entorno de ejecución, sin ocultar alcances parciales:

1. **Facturación interna (sin timbrado fiscal ante PAC/SAT):**
   - El módulo de facturación gestiona series, folios consecutivos, cálculo de impuestos, emisión interna y cancelación en las tablas `facturas` y `detalle_factura`. No incluye integración con un Proveedor Autorizado de Certificación (PAC) ni generación de XML/CFDI timbrado oficialmente ante el SAT.
2. **Catálogos auxiliares semilla sin pantalla CRUD dedicada:**
   - El sistema consume y consulta catálogos existentes en las 100 tablas (`marcas_vehiculo`, `modelos_vehiculo`, `tipos_vehiculo`, `estados_orden`, `orden_flujo`, `almacenes`, `ubicaciones_almacen`, `impuestos`, `unidades_medida`, `cajas`, `metodos_pago`). Algunos catálogos estáticos se administran directamente en SQL Server al no requerir pantalla operativa diaria, y ciertas tablas complementarias del esquema original (`inspecciones`, `encuestas_satisfaccion`, `pagos_proveedor`, `requisiciones_refacciones`, `reservas_refacciones`) permanecen mapeadas en EF Core para conservar las 100 entidades sin alterar el esquema.
3. **Notificaciones sin pasarela externa SMTP/WhatsApp:**
   - El módulo de notificaciones registra, filtra y actualiza estados de `recordatorios_cliente` y `seguimientos_cliente` en SQL Server, pero no realiza envíos automáticos por correo SMTP o SMS/WhatsApp externos.
4. **Entorno local Windows con archivo `C:\Windows\System32\dotnet`:**
   - En la estación de desarrollo se observó un archivo sin extensión en `C:\Windows\System32\dotnet` que intercepta el comando `dotnet` en PATH; la compilación y pruebas se ejecutaron invocando explícitamente `"C:\Program Files\dotnet\dotnet.exe"`.
5. **Validación visual interactiva en dispositivos físicos:**
   - Los breakpoints responsivos CSS (`1100px` para laptop y `900px` para tablet), la estructura HTML5, el manejo de errores y la protección XSS (`esc()`) fueron verificados sobre el código fuente; la inspección visual interactiva en pantalla táctil física de tablet queda sujeta a verificación en el equipo destino.
6. **Requisitos de certificado TLS en despliegue en red:**
   - En producción (`appsettings.Production.json`), la conexión SQL Server exige `Encrypt=true;TrustServerCertificate=false;` por seguridad. Para conectarse a un SQL Server remoto en red local sin desactivar la validación de certificados, el administrador deberá instalar un certificado TLS confiable en SQL Server o habilitar la opción desde el panel de configuración solo en redes aisladas controladas.
