# Manual de Usuario — NexaSoft

## 1. Acceso al sistema

1. Abra la aplicación en su navegador (p. ej. `https://localhost:7292` o la URL del servidor del taller).
2. Ingrese su **usuario** y **contraseña** y haga clic en **Iniciar sesión**.
3. Si acumula 5 intentos fallidos consecutivos, la cuenta se bloqueará temporalmente durante 15 minutos (un administrador puede desbloquearla desde **Usuarios y Roles**).
4. El menú lateral mostrará únicamente los módulos para los que su rol tiene permisos asignados.

## 2. Flujo operativo del taller

1. **Dashboard:** Muestra indicadores en tiempo real (clientes, vehículos, citas del día, órdenes activas, stock bajo e ingresos).
2. **Clientes:** Registre clientes físicos o morales, administre sus contactos (teléfonos/correos) y direcciones.
3. **Vehículos:** Registre vehículos por marca, modelo y VIN; consulte y actualice propietarios históricos, kilometraje y documentos.
4. **Citas:** Programe citas verificando automáticamente la disponibilidad del asesor seleccionado.
5. **Recepciones:** Registre el ingreso físico del vehículo (directo o convirtiendo una cita), kilometraje y nivel de combustible.
6. **Órdenes de servicio:** Abra órdenes de trabajo a partir de recepciones, asigne técnicos y avance estados respetando el flujo configurado.
7. **Diagnósticos y Cotizaciones:** Registre fallas, pruebas y observaciones; genere cotizaciones versionadas con cálculo de impuestos y registre la autorización del cliente.
8. **Reparaciones:** Asigne servicios, operaciones, tareas, tiempos de trabajo y pruebas de calidad a la orden.
9. **Inventario y Refacciones:** Administre el catálogo de refacciones, consulte existencias y alertas de stock bajo, y registre entradas, salidas a orden o traspasos.
10. **Compras y Proveedores:** Administre proveedores, emita órdenes de compra y registre recepciones de mercancía (actualizan inventario y costo promedio automáticamente).
11. **Caja, Pagos y Facturación interna:** Abra y cierre turnos de caja, emita facturas internas con folio consecutivo y registre pagos vinculados a caja.
12. **Garantías:** Emita garantías sobre órdenes terminadas y gestione reclamaciones y dictámenes.
13. **Notificaciones:** Programe recordatorios y seguimientos post-servicio para clientes.
14. **Reportes:** Consulte reportes de órdenes, ingresos, inventario e historial por vehículo, y exporte datos a CSV.

## 3. Administración y seguridad

- **Usuarios y Roles:** Cree cuentas, asigne roles con permisos granulares, restablezca contraseñas o desbloquee cuentas.
- **Bitácora de auditoría:** Consulte accesos, cambios en tablas, intentos fallidos y revoque sesiones activas.
- **Configuración del sistema:** Cambie su propia contraseña y (solo Administradores) configure y pruebe la conexión a SQL Server sin recompilar.
- **Cierre de sesión:** Utilice el botón **Cerrar sesión** en la barra superior para cerrar su sesión tanto en el navegador como en el servidor.
