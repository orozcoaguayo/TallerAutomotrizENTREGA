/*
  06_ConsultasValidacion.sql
  Consultas de verificacion de estructura, restricciones, datos de prueba
  e integridad referencial. Todas deben ejecutarse sobre TallerAutomotrizDB.
*/
USE [TallerAutomotrizDB];
GO
SET NOCOUNT ON;
GO

-- V1. Numero de tablas del proyecto (esperado: 100).
SELECT COUNT(*) AS tablas_reales, 100 AS tablas_esperadas,
       CASE WHEN COUNT(*) = 100 THEN 'OK' ELSE 'ERROR' END AS resultado
FROM sys.tables WHERE is_ms_shipped = 0;
GO

-- V2. Conteo de columnas por tabla (esperado: 807 en total, 100 filas).
WITH esperado (tabla, columnas_esperadas) AS (
    SELECT * FROM (VALUES
    (N'roles', 5),
    (N'permisos', 5),
    (N'puestos', 6),
    (N'especialidades', 4),
    (N'turnos', 6),
    (N'clientes', 13),
    (N'marcas_vehiculo', 4),
    (N'tipos_vehiculo', 4),
    (N'inspeccion_items', 7),
    (N'estados_orden', 6),
    (N'catalogo_fallas', 7),
    (N'diagnostico_pruebas', 8),
    (N'categorias_refaccion', 4),
    (N'unidades_medida', 5),
    (N'proveedores', 11),
    (N'cajas', 6),
    (N'metodos_pago', 7),
    (N'impuestos', 8),
    (N'rol_permiso', 3),
    (N'empleados', 17),
    (N'contactos_cliente', 7),
    (N'direcciones_cliente', 11),
    (N'modelos_vehiculo', 9),
    (N'catalogo_servicios', 11),
    (N'refacciones', 13),
    (N'contactos_proveedor', 7),
    (N'usuarios', 12),
    (N'empleado_especialidad', 5),
    (N'horarios_empleado', 6),
    (N'asistencias', 8),
    (N'vacaciones_empleado', 10),
    (N'certificaciones_empleado', 9),
    (N'vehiculos', 9),
    (N'checklist_reparacion', 8),
    (N'almacenes', 7),
    (N'turnos_caja', 8),
    (N'usuario_rol', 4),
    (N'sesiones', 9),
    (N'intentos_acceso', 6),
    (N'bitacora_cambios', 9),
    (N'historial_propietarios', 7),
    (N'documentos_vehiculo', 8),
    (N'citas', 11),
    (N'ubicaciones_almacen', 7),
    (N'ajustes_inventario', 8),
    (N'bitacora_acceso', 8),
    (N'cita_servicios', 3),
    (N'recepciones', 11),
    (N'existencias', 6),
    (N'detalle_ajuste', 7),
    (N'historial_kilometraje', 6),
    (N'inspecciones', 7),
    (N'ordenes_trabajo', 10),
    (N'inspeccion_resultados', 6),
    (N'historial_estado_orden', 7),
    (N'asignaciones_orden', 6),
    (N'autorizaciones_cliente', 9),
    (N'diagnosticos', 9),
    (N'pruebas_calidad', 9),
    (N'reservas_refacciones', 7),
    (N'requisiciones_refacciones', 9),
    (N'facturas', 18),
    (N'encuestas_satisfaccion', 10),
    (N'evidencias', 10),
    (N'firmas_autorizacion', 8),
    (N'resultados_pruebas', 11),
    (N'cotizaciones', 8),
    (N'observaciones_diagnostico', 7),
    (N'detalle_requisicion', 5),
    (N'ordenes_compra', 11),
    (N'pagos', 10),
    (N'detalle_factura', 11),
    (N'diagnostico_fallas', 7),
    (N'versiones_cotizacion', 10),
    (N'detalle_orden_compra', 8),
    (N'recepciones_compra', 7),
    (N'facturas_proveedor', 12),
    (N'detalle_pago', 7),
    (N'detalle_cotizacion', 9),
    (N'autorizaciones_cotizacion', 7),
    (N'detalle_recepcion_compra', 8),
    (N'pagos_proveedor', 8),
    (N'orden_servicios', 9),
    (N'detalle_reserva', 6),
    (N'devoluciones_proveedor', 9),
    (N'movimientos_caja', 8),
    (N'operaciones_reparacion', 9),
    (N'checklist_orden', 7),
    (N'movimientos_inventario', 11),
    (N'garantias', 11),
    (N'mantenimientos_programados', 9),
    (N'tareas_reparacion', 8),
    (N'resultados_checklist', 6),
    (N'historial_reparacion', 7),
    (N'reclamaciones_garantia', 10),
    (N'recordatorios_cliente', 9),
    (N'tarea_empleado', 5),
    (N'detalle_movimiento', 9),
    (N'seguimientos_cliente', 11),
    (N'tiempos_trabajo', 6)
    ) AS v(tabla, columnas_esperadas)
)
SELECT e.tabla, e.columnas_esperadas, COUNT(c.column_id) AS columnas_reales,
       CASE WHEN COUNT(c.column_id) = e.columnas_esperadas THEN 'OK' ELSE 'ERROR' END AS resultado
FROM esperado AS e
LEFT JOIN sys.tables AS t ON t.name = e.tabla AND t.is_ms_shipped = 0
LEFT JOIN sys.columns AS c ON c.object_id = t.object_id
GROUP BY e.tabla, e.columnas_esperadas
ORDER BY e.tabla;
GO

-- V3. Resumen de columnas y tipos.
SELECT COUNT(*) AS columnas_totales FROM sys.columns c
JOIN sys.tables t ON t.object_id = c.object_id WHERE t.is_ms_shipped = 0;
GO

-- V4. Primary keys (esperado: 100; 96 simples y 4 compuestas).
SELECT COUNT(DISTINCT kc.object_id) AS primary_keys, 100 AS esperadas,
       COUNT(kcu.column_name) AS columnas_pk
FROM sys.key_constraints kc
LEFT JOIN INFORMATION_SCHEMA.KEY_COLUMN_USAGE kcu
       ON kcu.CONSTRAINT_NAME = kc.name AND kcu.TABLE_NAME = OBJECT_NAME(kc.parent_object_id)
WHERE kc.type = 'PK';
GO

SELECT kcu.TABLE_NAME AS tabla, COUNT(*) AS columnas_pk
FROM INFORMATION_SCHEMA.TABLE_CONSTRAINTS tc
JOIN INFORMATION_SCHEMA.KEY_COLUMN_USAGE kcu
  ON kcu.CONSTRAINT_NAME = tc.CONSTRAINT_NAME
 AND kcu.TABLE_NAME = tc.TABLE_NAME
WHERE tc.CONSTRAINT_TYPE = 'PRIMARY KEY'
GROUP BY kcu.TABLE_NAME
HAVING COUNT(*) > 1
ORDER BY tabla;
GO

-- V5. Foreign keys (esperado: 198) y acciones.
SELECT COUNT(*) AS foreign_keys, 198 AS esperadas FROM sys.foreign_keys;
GO

SELECT delete_referential_action_desc AS on_delete,
       update_referential_action_desc AS on_update,
       COUNT(*) AS cantidad
FROM sys.foreign_keys
GROUP BY delete_referential_action_desc, update_referential_action_desc
ORDER BY on_delete, on_update;
GO

-- V6. CHECK constraints (esperado: 173 = 167 de columna + 6 de tabla).
SELECT COUNT(*) AS check_constraints, 173 AS esperados FROM sys.check_constraints;
GO

-- V7. UNIQUE constraints (esperado: 62) e indices unicos filtrados (esperado: 7).
SELECT COUNT(*) AS unique_constraints, 62 AS esperados
FROM sys.key_constraints WHERE type = 'UQ';
GO

SELECT COUNT(*) AS unique_indexes_filtrados, 7 AS esperados
FROM sys.indexes i
WHERE i.is_unique = 1
  AND i.has_filter = 1
  AND i.name NOT IN (SELECT name FROM sys.key_constraints);
GO

-- V8. Cincuenta filas de datos de prueba por tabla (esperado: 100 tablas con 50 filas = 5,000 filas).
DECLARE @sql nvarchar(max) = N'';
SELECT @sql = @sql + N'SELECT N''' + t.name + N''' AS tabla, COUNT(*) AS filas FROM ' + QUOTENAME(t.name) + N' UNION ALL '
FROM sys.tables t WHERE t.is_ms_shipped = 0;
SET @sql = LEFT(@sql, LEN(@sql) - LEN(N' UNION ALL '));
EXEC sys.sp_executesql @sql;
GO

-- V9. Consulta de negocio de extremo a extremo (debe devolver 50 filas).
SELECT c.nombre_razon_social, v.vin, ot.folio_orden, f.uuid_cfdi, p.folio_recibo
FROM clientes c
JOIN historial_propietarios hp ON hp.id_cliente = c.id_cliente AND hp.fecha_fin IS NULL
JOIN vehiculos v ON v.id_vehiculo = hp.id_vehiculo
JOIN recepciones re ON re.id_vehiculo = v.id_vehiculo
JOIN ordenes_trabajo ot ON ot.id_recepcion = re.id_recepcion
JOIN facturas f ON f.id_orden_trabajo = ot.id_orden_trabajo
JOIN pagos p ON p.id_orden_trabajo = ot.id_orden_trabajo;
GO

-- V10. Integridad referencial: 198 consultas; todas deben dar 0.
SELECT * FROM (
    SELECT N'REL-001' AS relacion, N'usuarios' AS tabla_hija, N'id_empleado' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [usuarios] AS c LEFT JOIN [empleados] AS p ON c.[id_empleado] = p.[id_empleado]
    WHERE c.[id_empleado] IS NOT NULL AND p.[id_empleado] IS NULL
UNION ALL
    SELECT N'REL-002' AS relacion, N'usuario_rol' AS tabla_hija, N'id_usuario' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [usuario_rol] AS c LEFT JOIN [usuarios] AS p ON c.[id_usuario] = p.[id_usuario]
    WHERE c.[id_usuario] IS NOT NULL AND p.[id_usuario] IS NULL
UNION ALL
    SELECT N'REL-003' AS relacion, N'usuario_rol' AS tabla_hija, N'id_rol' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [usuario_rol] AS c LEFT JOIN [roles] AS p ON c.[id_rol] = p.[id_rol]
    WHERE c.[id_rol] IS NOT NULL AND p.[id_rol] IS NULL
UNION ALL
    SELECT N'REL-004' AS relacion, N'usuario_rol' AS tabla_hija, N'id_usuario_asigno' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [usuario_rol] AS c LEFT JOIN [usuarios] AS p ON c.[id_usuario_asigno] = p.[id_usuario]
    WHERE c.[id_usuario_asigno] IS NOT NULL AND p.[id_usuario] IS NULL
UNION ALL
    SELECT N'REL-005' AS relacion, N'rol_permiso' AS tabla_hija, N'id_rol' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [rol_permiso] AS c LEFT JOIN [roles] AS p ON c.[id_rol] = p.[id_rol]
    WHERE c.[id_rol] IS NOT NULL AND p.[id_rol] IS NULL
UNION ALL
    SELECT N'REL-006' AS relacion, N'rol_permiso' AS tabla_hija, N'id_permiso' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [rol_permiso] AS c LEFT JOIN [permisos] AS p ON c.[id_permiso] = p.[id_permiso]
    WHERE c.[id_permiso] IS NOT NULL AND p.[id_permiso] IS NULL
UNION ALL
    SELECT N'REL-007' AS relacion, N'sesiones' AS tabla_hija, N'id_usuario' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [sesiones] AS c LEFT JOIN [usuarios] AS p ON c.[id_usuario] = p.[id_usuario]
    WHERE c.[id_usuario] IS NOT NULL AND p.[id_usuario] IS NULL
UNION ALL
    SELECT N'REL-008' AS relacion, N'intentos_acceso' AS tabla_hija, N'id_usuario' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [intentos_acceso] AS c LEFT JOIN [usuarios] AS p ON c.[id_usuario] = p.[id_usuario]
    WHERE c.[id_usuario] IS NOT NULL AND p.[id_usuario] IS NULL
UNION ALL
    SELECT N'REL-009' AS relacion, N'bitacora_acceso' AS tabla_hija, N'id_usuario' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [bitacora_acceso] AS c LEFT JOIN [usuarios] AS p ON c.[id_usuario] = p.[id_usuario]
    WHERE c.[id_usuario] IS NOT NULL AND p.[id_usuario] IS NULL
UNION ALL
    SELECT N'REL-010' AS relacion, N'bitacora_acceso' AS tabla_hija, N'id_sesion' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [bitacora_acceso] AS c LEFT JOIN [sesiones] AS p ON c.[id_sesion] = p.[id_sesion]
    WHERE c.[id_sesion] IS NOT NULL AND p.[id_sesion] IS NULL
UNION ALL
    SELECT N'REL-011' AS relacion, N'bitacora_cambios' AS tabla_hija, N'id_usuario' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [bitacora_cambios] AS c LEFT JOIN [usuarios] AS p ON c.[id_usuario] = p.[id_usuario]
    WHERE c.[id_usuario] IS NOT NULL AND p.[id_usuario] IS NULL
UNION ALL
    SELECT N'REL-012' AS relacion, N'empleados' AS tabla_hija, N'id_puesto' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [empleados] AS c LEFT JOIN [puestos] AS p ON c.[id_puesto] = p.[id_puesto]
    WHERE c.[id_puesto] IS NOT NULL AND p.[id_puesto] IS NULL
UNION ALL
    SELECT N'REL-013' AS relacion, N'empleados' AS tabla_hija, N'id_empleado_jefe' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [empleados] AS c LEFT JOIN [empleados] AS p ON c.[id_empleado_jefe] = p.[id_empleado]
    WHERE c.[id_empleado_jefe] IS NOT NULL AND p.[id_empleado] IS NULL
UNION ALL
    SELECT N'REL-014' AS relacion, N'empleado_especialidad' AS tabla_hija, N'id_empleado' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [empleado_especialidad] AS c LEFT JOIN [empleados] AS p ON c.[id_empleado] = p.[id_empleado]
    WHERE c.[id_empleado] IS NOT NULL AND p.[id_empleado] IS NULL
UNION ALL
    SELECT N'REL-015' AS relacion, N'empleado_especialidad' AS tabla_hija, N'id_especialidad' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [empleado_especialidad] AS c LEFT JOIN [especialidades] AS p ON c.[id_especialidad] = p.[id_especialidad]
    WHERE c.[id_especialidad] IS NOT NULL AND p.[id_especialidad] IS NULL
UNION ALL
    SELECT N'REL-016' AS relacion, N'horarios_empleado' AS tabla_hija, N'id_empleado' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [horarios_empleado] AS c LEFT JOIN [empleados] AS p ON c.[id_empleado] = p.[id_empleado]
    WHERE c.[id_empleado] IS NOT NULL AND p.[id_empleado] IS NULL
UNION ALL
    SELECT N'REL-017' AS relacion, N'horarios_empleado' AS tabla_hija, N'id_turno' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [horarios_empleado] AS c LEFT JOIN [turnos] AS p ON c.[id_turno] = p.[id_turno]
    WHERE c.[id_turno] IS NOT NULL AND p.[id_turno] IS NULL
UNION ALL
    SELECT N'REL-018' AS relacion, N'asistencias' AS tabla_hija, N'id_empleado' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [asistencias] AS c LEFT JOIN [empleados] AS p ON c.[id_empleado] = p.[id_empleado]
    WHERE c.[id_empleado] IS NOT NULL AND p.[id_empleado] IS NULL
UNION ALL
    SELECT N'REL-019' AS relacion, N'vacaciones_empleado' AS tabla_hija, N'id_empleado' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [vacaciones_empleado] AS c LEFT JOIN [empleados] AS p ON c.[id_empleado] = p.[id_empleado]
    WHERE c.[id_empleado] IS NOT NULL AND p.[id_empleado] IS NULL
UNION ALL
    SELECT N'REL-020' AS relacion, N'vacaciones_empleado' AS tabla_hija, N'id_empleado_autoriza' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [vacaciones_empleado] AS c LEFT JOIN [empleados] AS p ON c.[id_empleado_autoriza] = p.[id_empleado]
    WHERE c.[id_empleado_autoriza] IS NOT NULL AND p.[id_empleado] IS NULL
UNION ALL
    SELECT N'REL-021' AS relacion, N'certificaciones_empleado' AS tabla_hija, N'id_empleado' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [certificaciones_empleado] AS c LEFT JOIN [empleados] AS p ON c.[id_empleado] = p.[id_empleado]
    WHERE c.[id_empleado] IS NOT NULL AND p.[id_empleado] IS NULL
UNION ALL
    SELECT N'REL-022' AS relacion, N'certificaciones_empleado' AS tabla_hija, N'id_especialidad' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [certificaciones_empleado] AS c LEFT JOIN [especialidades] AS p ON c.[id_especialidad] = p.[id_especialidad]
    WHERE c.[id_especialidad] IS NOT NULL AND p.[id_especialidad] IS NULL
UNION ALL
    SELECT N'REL-023' AS relacion, N'contactos_cliente' AS tabla_hija, N'id_cliente' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [contactos_cliente] AS c LEFT JOIN [clientes] AS p ON c.[id_cliente] = p.[id_cliente]
    WHERE c.[id_cliente] IS NOT NULL AND p.[id_cliente] IS NULL
UNION ALL
    SELECT N'REL-024' AS relacion, N'direcciones_cliente' AS tabla_hija, N'id_cliente' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [direcciones_cliente] AS c LEFT JOIN [clientes] AS p ON c.[id_cliente] = p.[id_cliente]
    WHERE c.[id_cliente] IS NOT NULL AND p.[id_cliente] IS NULL
UNION ALL
    SELECT N'REL-025' AS relacion, N'modelos_vehiculo' AS tabla_hija, N'id_marca' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [modelos_vehiculo] AS c LEFT JOIN [marcas_vehiculo] AS p ON c.[id_marca] = p.[id_marca]
    WHERE c.[id_marca] IS NOT NULL AND p.[id_marca] IS NULL
UNION ALL
    SELECT N'REL-026' AS relacion, N'modelos_vehiculo' AS tabla_hija, N'id_tipo_vehiculo' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [modelos_vehiculo] AS c LEFT JOIN [tipos_vehiculo] AS p ON c.[id_tipo_vehiculo] = p.[id_tipo_vehiculo]
    WHERE c.[id_tipo_vehiculo] IS NOT NULL AND p.[id_tipo_vehiculo] IS NULL
UNION ALL
    SELECT N'REL-027' AS relacion, N'vehiculos' AS tabla_hija, N'id_modelo' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [vehiculos] AS c LEFT JOIN [modelos_vehiculo] AS p ON c.[id_modelo] = p.[id_modelo]
    WHERE c.[id_modelo] IS NOT NULL AND p.[id_modelo] IS NULL
UNION ALL
    SELECT N'REL-028' AS relacion, N'historial_propietarios' AS tabla_hija, N'id_vehiculo' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [historial_propietarios] AS c LEFT JOIN [vehiculos] AS p ON c.[id_vehiculo] = p.[id_vehiculo]
    WHERE c.[id_vehiculo] IS NOT NULL AND p.[id_vehiculo] IS NULL
UNION ALL
    SELECT N'REL-029' AS relacion, N'historial_propietarios' AS tabla_hija, N'id_cliente' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [historial_propietarios] AS c LEFT JOIN [clientes] AS p ON c.[id_cliente] = p.[id_cliente]
    WHERE c.[id_cliente] IS NOT NULL AND p.[id_cliente] IS NULL
UNION ALL
    SELECT N'REL-030' AS relacion, N'documentos_vehiculo' AS tabla_hija, N'id_vehiculo' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [documentos_vehiculo] AS c LEFT JOIN [vehiculos] AS p ON c.[id_vehiculo] = p.[id_vehiculo]
    WHERE c.[id_vehiculo] IS NOT NULL AND p.[id_vehiculo] IS NULL
UNION ALL
    SELECT N'REL-031' AS relacion, N'documentos_vehiculo' AS tabla_hija, N'id_usuario_registro' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [documentos_vehiculo] AS c LEFT JOIN [usuarios] AS p ON c.[id_usuario_registro] = p.[id_usuario]
    WHERE c.[id_usuario_registro] IS NOT NULL AND p.[id_usuario] IS NULL
UNION ALL
    SELECT N'REL-032' AS relacion, N'historial_kilometraje' AS tabla_hija, N'id_vehiculo' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [historial_kilometraje] AS c LEFT JOIN [vehiculos] AS p ON c.[id_vehiculo] = p.[id_vehiculo]
    WHERE c.[id_vehiculo] IS NOT NULL AND p.[id_vehiculo] IS NULL
UNION ALL
    SELECT N'REL-033' AS relacion, N'historial_kilometraje' AS tabla_hija, N'id_recepcion' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [historial_kilometraje] AS c LEFT JOIN [recepciones] AS p ON c.[id_recepcion] = p.[id_recepcion]
    WHERE c.[id_recepcion] IS NOT NULL AND p.[id_recepcion] IS NULL
UNION ALL
    SELECT N'REL-034' AS relacion, N'citas' AS tabla_hija, N'id_cliente' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [citas] AS c LEFT JOIN [clientes] AS p ON c.[id_cliente] = p.[id_cliente]
    WHERE c.[id_cliente] IS NOT NULL AND p.[id_cliente] IS NULL
UNION ALL
    SELECT N'REL-035' AS relacion, N'citas' AS tabla_hija, N'id_vehiculo' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [citas] AS c LEFT JOIN [vehiculos] AS p ON c.[id_vehiculo] = p.[id_vehiculo]
    WHERE c.[id_vehiculo] IS NOT NULL AND p.[id_vehiculo] IS NULL
UNION ALL
    SELECT N'REL-036' AS relacion, N'citas' AS tabla_hija, N'id_empleado_asesor' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [citas] AS c LEFT JOIN [empleados] AS p ON c.[id_empleado_asesor] = p.[id_empleado]
    WHERE c.[id_empleado_asesor] IS NOT NULL AND p.[id_empleado] IS NULL
UNION ALL
    SELECT N'REL-037' AS relacion, N'cita_servicios' AS tabla_hija, N'id_cita' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [cita_servicios] AS c LEFT JOIN [citas] AS p ON c.[id_cita] = p.[id_cita]
    WHERE c.[id_cita] IS NOT NULL AND p.[id_cita] IS NULL
UNION ALL
    SELECT N'REL-038' AS relacion, N'cita_servicios' AS tabla_hija, N'id_servicio' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [cita_servicios] AS c LEFT JOIN [catalogo_servicios] AS p ON c.[id_servicio] = p.[id_servicio]
    WHERE c.[id_servicio] IS NOT NULL AND p.[id_servicio] IS NULL
UNION ALL
    SELECT N'REL-039' AS relacion, N'recepciones' AS tabla_hija, N'id_cita' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [recepciones] AS c LEFT JOIN [citas] AS p ON c.[id_cita] = p.[id_cita]
    WHERE c.[id_cita] IS NOT NULL AND p.[id_cita] IS NULL
UNION ALL
    SELECT N'REL-040' AS relacion, N'recepciones' AS tabla_hija, N'id_vehiculo' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [recepciones] AS c LEFT JOIN [vehiculos] AS p ON c.[id_vehiculo] = p.[id_vehiculo]
    WHERE c.[id_vehiculo] IS NOT NULL AND p.[id_vehiculo] IS NULL
UNION ALL
    SELECT N'REL-041' AS relacion, N'recepciones' AS tabla_hija, N'id_cliente' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [recepciones] AS c LEFT JOIN [clientes] AS p ON c.[id_cliente] = p.[id_cliente]
    WHERE c.[id_cliente] IS NOT NULL AND p.[id_cliente] IS NULL
UNION ALL
    SELECT N'REL-042' AS relacion, N'recepciones' AS tabla_hija, N'id_empleado_recepciona' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [recepciones] AS c LEFT JOIN [empleados] AS p ON c.[id_empleado_recepciona] = p.[id_empleado]
    WHERE c.[id_empleado_recepciona] IS NOT NULL AND p.[id_empleado] IS NULL
UNION ALL
    SELECT N'REL-043' AS relacion, N'inspecciones' AS tabla_hija, N'id_recepcion' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [inspecciones] AS c LEFT JOIN [recepciones] AS p ON c.[id_recepcion] = p.[id_recepcion]
    WHERE c.[id_recepcion] IS NOT NULL AND p.[id_recepcion] IS NULL
UNION ALL
    SELECT N'REL-044' AS relacion, N'inspecciones' AS tabla_hija, N'id_empleado_inspector' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [inspecciones] AS c LEFT JOIN [empleados] AS p ON c.[id_empleado_inspector] = p.[id_empleado]
    WHERE c.[id_empleado_inspector] IS NOT NULL AND p.[id_empleado] IS NULL
UNION ALL
    SELECT N'REL-045' AS relacion, N'inspeccion_resultados' AS tabla_hija, N'id_inspeccion' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [inspeccion_resultados] AS c LEFT JOIN [inspecciones] AS p ON c.[id_inspeccion] = p.[id_inspeccion]
    WHERE c.[id_inspeccion] IS NOT NULL AND p.[id_inspeccion] IS NULL
UNION ALL
    SELECT N'REL-046' AS relacion, N'inspeccion_resultados' AS tabla_hija, N'id_inspeccion_item' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [inspeccion_resultados] AS c LEFT JOIN [inspeccion_items] AS p ON c.[id_inspeccion_item] = p.[id_inspeccion_item]
    WHERE c.[id_inspeccion_item] IS NOT NULL AND p.[id_inspeccion_item] IS NULL
UNION ALL
    SELECT N'REL-047' AS relacion, N'evidencias' AS tabla_hija, N'id_recepcion' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [evidencias] AS c LEFT JOIN [recepciones] AS p ON c.[id_recepcion] = p.[id_recepcion]
    WHERE c.[id_recepcion] IS NOT NULL AND p.[id_recepcion] IS NULL
UNION ALL
    SELECT N'REL-048' AS relacion, N'evidencias' AS tabla_hija, N'id_inspeccion_resultado' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [evidencias] AS c LEFT JOIN [inspeccion_resultados] AS p ON c.[id_inspeccion_resultado] = p.[id_inspeccion_resultado]
    WHERE c.[id_inspeccion_resultado] IS NOT NULL AND p.[id_inspeccion_resultado] IS NULL
UNION ALL
    SELECT N'REL-049' AS relacion, N'evidencias' AS tabla_hija, N'id_orden_trabajo' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [evidencias] AS c LEFT JOIN [ordenes_trabajo] AS p ON c.[id_orden_trabajo] = p.[id_orden_trabajo]
    WHERE c.[id_orden_trabajo] IS NOT NULL AND p.[id_orden_trabajo] IS NULL
UNION ALL
    SELECT N'REL-050' AS relacion, N'evidencias' AS tabla_hija, N'id_usuario_captura' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [evidencias] AS c LEFT JOIN [usuarios] AS p ON c.[id_usuario_captura] = p.[id_usuario]
    WHERE c.[id_usuario_captura] IS NOT NULL AND p.[id_usuario] IS NULL
UNION ALL
    SELECT N'REL-051' AS relacion, N'ordenes_trabajo' AS tabla_hija, N'id_recepcion' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [ordenes_trabajo] AS c LEFT JOIN [recepciones] AS p ON c.[id_recepcion] = p.[id_recepcion]
    WHERE c.[id_recepcion] IS NOT NULL AND p.[id_recepcion] IS NULL
UNION ALL
    SELECT N'REL-052' AS relacion, N'ordenes_trabajo' AS tabla_hija, N'id_estado_orden' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [ordenes_trabajo] AS c LEFT JOIN [estados_orden] AS p ON c.[id_estado_orden] = p.[id_estado_orden]
    WHERE c.[id_estado_orden] IS NOT NULL AND p.[id_estado_orden] IS NULL
UNION ALL
    SELECT N'REL-053' AS relacion, N'ordenes_trabajo' AS tabla_hija, N'id_empleado_asesor' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [ordenes_trabajo] AS c LEFT JOIN [empleados] AS p ON c.[id_empleado_asesor] = p.[id_empleado]
    WHERE c.[id_empleado_asesor] IS NOT NULL AND p.[id_empleado] IS NULL
UNION ALL
    SELECT N'REL-054' AS relacion, N'historial_estado_orden' AS tabla_hija, N'id_orden_trabajo' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [historial_estado_orden] AS c LEFT JOIN [ordenes_trabajo] AS p ON c.[id_orden_trabajo] = p.[id_orden_trabajo]
    WHERE c.[id_orden_trabajo] IS NOT NULL AND p.[id_orden_trabajo] IS NULL
UNION ALL
    SELECT N'REL-055' AS relacion, N'historial_estado_orden' AS tabla_hija, N'id_estado_anterior' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [historial_estado_orden] AS c LEFT JOIN [estados_orden] AS p ON c.[id_estado_anterior] = p.[id_estado_orden]
    WHERE c.[id_estado_anterior] IS NOT NULL AND p.[id_estado_orden] IS NULL
UNION ALL
    SELECT N'REL-056' AS relacion, N'historial_estado_orden' AS tabla_hija, N'id_estado_nuevo' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [historial_estado_orden] AS c LEFT JOIN [estados_orden] AS p ON c.[id_estado_nuevo] = p.[id_estado_orden]
    WHERE c.[id_estado_nuevo] IS NOT NULL AND p.[id_estado_orden] IS NULL
UNION ALL
    SELECT N'REL-057' AS relacion, N'historial_estado_orden' AS tabla_hija, N'id_usuario' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [historial_estado_orden] AS c LEFT JOIN [usuarios] AS p ON c.[id_usuario] = p.[id_usuario]
    WHERE c.[id_usuario] IS NOT NULL AND p.[id_usuario] IS NULL
UNION ALL
    SELECT N'REL-058' AS relacion, N'asignaciones_orden' AS tabla_hija, N'id_orden_trabajo' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [asignaciones_orden] AS c LEFT JOIN [ordenes_trabajo] AS p ON c.[id_orden_trabajo] = p.[id_orden_trabajo]
    WHERE c.[id_orden_trabajo] IS NOT NULL AND p.[id_orden_trabajo] IS NULL
UNION ALL
    SELECT N'REL-059' AS relacion, N'asignaciones_orden' AS tabla_hija, N'id_empleado' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [asignaciones_orden] AS c LEFT JOIN [empleados] AS p ON c.[id_empleado] = p.[id_empleado]
    WHERE c.[id_empleado] IS NOT NULL AND p.[id_empleado] IS NULL
UNION ALL
    SELECT N'REL-060' AS relacion, N'autorizaciones_cliente' AS tabla_hija, N'id_orden_trabajo' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [autorizaciones_cliente] AS c LEFT JOIN [ordenes_trabajo] AS p ON c.[id_orden_trabajo] = p.[id_orden_trabajo]
    WHERE c.[id_orden_trabajo] IS NOT NULL AND p.[id_orden_trabajo] IS NULL
UNION ALL
    SELECT N'REL-061' AS relacion, N'firmas_autorizacion' AS tabla_hija, N'id_autorizacion_cliente' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [firmas_autorizacion] AS c LEFT JOIN [autorizaciones_cliente] AS p ON c.[id_autorizacion_cliente] = p.[id_autorizacion_cliente]
    WHERE c.[id_autorizacion_cliente] IS NOT NULL AND p.[id_autorizacion_cliente] IS NULL
UNION ALL
    SELECT N'REL-062' AS relacion, N'diagnosticos' AS tabla_hija, N'id_orden_trabajo' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [diagnosticos] AS c LEFT JOIN [ordenes_trabajo] AS p ON c.[id_orden_trabajo] = p.[id_orden_trabajo]
    WHERE c.[id_orden_trabajo] IS NOT NULL AND p.[id_orden_trabajo] IS NULL
UNION ALL
    SELECT N'REL-063' AS relacion, N'diagnosticos' AS tabla_hija, N'id_empleado_tecnico' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [diagnosticos] AS c LEFT JOIN [empleados] AS p ON c.[id_empleado_tecnico] = p.[id_empleado]
    WHERE c.[id_empleado_tecnico] IS NOT NULL AND p.[id_empleado] IS NULL
UNION ALL
    SELECT N'REL-064' AS relacion, N'resultados_pruebas' AS tabla_hija, N'id_diagnostico' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [resultados_pruebas] AS c LEFT JOIN [diagnosticos] AS p ON c.[id_diagnostico] = p.[id_diagnostico]
    WHERE c.[id_diagnostico] IS NOT NULL AND p.[id_diagnostico] IS NULL
UNION ALL
    SELECT N'REL-065' AS relacion, N'resultados_pruebas' AS tabla_hija, N'id_prueba_diagnostico' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [resultados_pruebas] AS c LEFT JOIN [diagnostico_pruebas] AS p ON c.[id_prueba_diagnostico] = p.[id_prueba_diagnostico]
    WHERE c.[id_prueba_diagnostico] IS NOT NULL AND p.[id_prueba_diagnostico] IS NULL
UNION ALL
    SELECT N'REL-066' AS relacion, N'resultados_pruebas' AS tabla_hija, N'id_unidad_medida' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [resultados_pruebas] AS c LEFT JOIN [unidades_medida] AS p ON c.[id_unidad_medida] = p.[id_unidad_medida]
    WHERE c.[id_unidad_medida] IS NOT NULL AND p.[id_unidad_medida] IS NULL
UNION ALL
    SELECT N'REL-067' AS relacion, N'diagnostico_fallas' AS tabla_hija, N'id_diagnostico' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [diagnostico_fallas] AS c LEFT JOIN [diagnosticos] AS p ON c.[id_diagnostico] = p.[id_diagnostico]
    WHERE c.[id_diagnostico] IS NOT NULL AND p.[id_diagnostico] IS NULL
UNION ALL
    SELECT N'REL-068' AS relacion, N'diagnostico_fallas' AS tabla_hija, N'id_falla' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [diagnostico_fallas] AS c LEFT JOIN [catalogo_fallas] AS p ON c.[id_falla] = p.[id_falla]
    WHERE c.[id_falla] IS NOT NULL AND p.[id_falla] IS NULL
UNION ALL
    SELECT N'REL-069' AS relacion, N'diagnostico_fallas' AS tabla_hija, N'id_resultado_prueba' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [diagnostico_fallas] AS c LEFT JOIN [resultados_pruebas] AS p ON c.[id_resultado_prueba] = p.[id_resultado_prueba]
    WHERE c.[id_resultado_prueba] IS NOT NULL AND p.[id_resultado_prueba] IS NULL
UNION ALL
    SELECT N'REL-070' AS relacion, N'cotizaciones' AS tabla_hija, N'id_orden_trabajo' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [cotizaciones] AS c LEFT JOIN [ordenes_trabajo] AS p ON c.[id_orden_trabajo] = p.[id_orden_trabajo]
    WHERE c.[id_orden_trabajo] IS NOT NULL AND p.[id_orden_trabajo] IS NULL
UNION ALL
    SELECT N'REL-071' AS relacion, N'cotizaciones' AS tabla_hija, N'id_diagnostico' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [cotizaciones] AS c LEFT JOIN [diagnosticos] AS p ON c.[id_diagnostico] = p.[id_diagnostico]
    WHERE c.[id_diagnostico] IS NOT NULL AND p.[id_diagnostico] IS NULL
UNION ALL
    SELECT N'REL-072' AS relacion, N'cotizaciones' AS tabla_hija, N'id_empleado_elabora' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [cotizaciones] AS c LEFT JOIN [empleados] AS p ON c.[id_empleado_elabora] = p.[id_empleado]
    WHERE c.[id_empleado_elabora] IS NOT NULL AND p.[id_empleado] IS NULL
UNION ALL
    SELECT N'REL-073' AS relacion, N'versiones_cotizacion' AS tabla_hija, N'id_cotizacion' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [versiones_cotizacion] AS c LEFT JOIN [cotizaciones] AS p ON c.[id_cotizacion] = p.[id_cotizacion]
    WHERE c.[id_cotizacion] IS NOT NULL AND p.[id_cotizacion] IS NULL
UNION ALL
    SELECT N'REL-074' AS relacion, N'detalle_cotizacion' AS tabla_hija, N'id_version_cotizacion' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [detalle_cotizacion] AS c LEFT JOIN [versiones_cotizacion] AS p ON c.[id_version_cotizacion] = p.[id_version_cotizacion]
    WHERE c.[id_version_cotizacion] IS NOT NULL AND p.[id_version_cotizacion] IS NULL
UNION ALL
    SELECT N'REL-075' AS relacion, N'detalle_cotizacion' AS tabla_hija, N'id_servicio' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [detalle_cotizacion] AS c LEFT JOIN [catalogo_servicios] AS p ON c.[id_servicio] = p.[id_servicio]
    WHERE c.[id_servicio] IS NOT NULL AND p.[id_servicio] IS NULL
UNION ALL
    SELECT N'REL-076' AS relacion, N'detalle_cotizacion' AS tabla_hija, N'id_refaccion' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [detalle_cotizacion] AS c LEFT JOIN [refacciones] AS p ON c.[id_refaccion] = p.[id_refaccion]
    WHERE c.[id_refaccion] IS NOT NULL AND p.[id_refaccion] IS NULL
UNION ALL
    SELECT N'REL-077' AS relacion, N'detalle_cotizacion' AS tabla_hija, N'id_impuesto' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [detalle_cotizacion] AS c LEFT JOIN [impuestos] AS p ON c.[id_impuesto] = p.[id_impuesto]
    WHERE c.[id_impuesto] IS NOT NULL AND p.[id_impuesto] IS NULL
UNION ALL
    SELECT N'REL-078' AS relacion, N'autorizaciones_cotizacion' AS tabla_hija, N'id_version_cotizacion' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [autorizaciones_cotizacion] AS c LEFT JOIN [versiones_cotizacion] AS p ON c.[id_version_cotizacion] = p.[id_version_cotizacion]
    WHERE c.[id_version_cotizacion] IS NOT NULL AND p.[id_version_cotizacion] IS NULL
UNION ALL
    SELECT N'REL-079' AS relacion, N'autorizaciones_cotizacion' AS tabla_hija, N'id_autorizacion_cliente' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [autorizaciones_cotizacion] AS c LEFT JOIN [autorizaciones_cliente] AS p ON c.[id_autorizacion_cliente] = p.[id_autorizacion_cliente]
    WHERE c.[id_autorizacion_cliente] IS NOT NULL AND p.[id_autorizacion_cliente] IS NULL
UNION ALL
    SELECT N'REL-080' AS relacion, N'observaciones_diagnostico' AS tabla_hija, N'id_diagnostico' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [observaciones_diagnostico] AS c LEFT JOIN [diagnosticos] AS p ON c.[id_diagnostico] = p.[id_diagnostico]
    WHERE c.[id_diagnostico] IS NOT NULL AND p.[id_diagnostico] IS NULL
UNION ALL
    SELECT N'REL-081' AS relacion, N'observaciones_diagnostico' AS tabla_hija, N'id_empleado' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [observaciones_diagnostico] AS c LEFT JOIN [empleados] AS p ON c.[id_empleado] = p.[id_empleado]
    WHERE c.[id_empleado] IS NOT NULL AND p.[id_empleado] IS NULL
UNION ALL
    SELECT N'REL-082' AS relacion, N'catalogo_servicios' AS tabla_hija, N'id_especialidad' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [catalogo_servicios] AS c LEFT JOIN [especialidades] AS p ON c.[id_especialidad] = p.[id_especialidad]
    WHERE c.[id_especialidad] IS NOT NULL AND p.[id_especialidad] IS NULL
UNION ALL
    SELECT N'REL-083' AS relacion, N'catalogo_servicios' AS tabla_hija, N'id_impuesto' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [catalogo_servicios] AS c LEFT JOIN [impuestos] AS p ON c.[id_impuesto] = p.[id_impuesto]
    WHERE c.[id_impuesto] IS NOT NULL AND p.[id_impuesto] IS NULL
UNION ALL
    SELECT N'REL-084' AS relacion, N'orden_servicios' AS tabla_hija, N'id_orden_trabajo' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [orden_servicios] AS c LEFT JOIN [ordenes_trabajo] AS p ON c.[id_orden_trabajo] = p.[id_orden_trabajo]
    WHERE c.[id_orden_trabajo] IS NOT NULL AND p.[id_orden_trabajo] IS NULL
UNION ALL
    SELECT N'REL-085' AS relacion, N'orden_servicios' AS tabla_hija, N'id_servicio' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [orden_servicios] AS c LEFT JOIN [catalogo_servicios] AS p ON c.[id_servicio] = p.[id_servicio]
    WHERE c.[id_servicio] IS NOT NULL AND p.[id_servicio] IS NULL
UNION ALL
    SELECT N'REL-086' AS relacion, N'orden_servicios' AS tabla_hija, N'id_detalle_cotizacion' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [orden_servicios] AS c LEFT JOIN [detalle_cotizacion] AS p ON c.[id_detalle_cotizacion] = p.[id_detalle_cotizacion]
    WHERE c.[id_detalle_cotizacion] IS NOT NULL AND p.[id_detalle_cotizacion] IS NULL
UNION ALL
    SELECT N'REL-087' AS relacion, N'operaciones_reparacion' AS tabla_hija, N'id_orden_servicio' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [operaciones_reparacion] AS c LEFT JOIN [orden_servicios] AS p ON c.[id_orden_servicio] = p.[id_orden_servicio]
    WHERE c.[id_orden_servicio] IS NOT NULL AND p.[id_orden_servicio] IS NULL
UNION ALL
    SELECT N'REL-088' AS relacion, N'tareas_reparacion' AS tabla_hija, N'id_operacion' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [tareas_reparacion] AS c LEFT JOIN [operaciones_reparacion] AS p ON c.[id_operacion] = p.[id_operacion]
    WHERE c.[id_operacion] IS NOT NULL AND p.[id_operacion] IS NULL
UNION ALL
    SELECT N'REL-089' AS relacion, N'tareas_reparacion' AS tabla_hija, N'id_falla' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [tareas_reparacion] AS c LEFT JOIN [catalogo_fallas] AS p ON c.[id_falla] = p.[id_falla]
    WHERE c.[id_falla] IS NOT NULL AND p.[id_falla] IS NULL
UNION ALL
    SELECT N'REL-090' AS relacion, N'tarea_empleado' AS tabla_hija, N'id_tarea' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [tarea_empleado] AS c LEFT JOIN [tareas_reparacion] AS p ON c.[id_tarea] = p.[id_tarea]
    WHERE c.[id_tarea] IS NOT NULL AND p.[id_tarea] IS NULL
UNION ALL
    SELECT N'REL-091' AS relacion, N'tarea_empleado' AS tabla_hija, N'id_empleado' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [tarea_empleado] AS c LEFT JOIN [empleados] AS p ON c.[id_empleado] = p.[id_empleado]
    WHERE c.[id_empleado] IS NOT NULL AND p.[id_empleado] IS NULL
UNION ALL
    SELECT N'REL-092' AS relacion, N'tiempos_trabajo' AS tabla_hija, N'id_tarea_empleado' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [tiempos_trabajo] AS c LEFT JOIN [tarea_empleado] AS p ON c.[id_tarea_empleado] = p.[id_tarea_empleado]
    WHERE c.[id_tarea_empleado] IS NOT NULL AND p.[id_tarea_empleado] IS NULL
UNION ALL
    SELECT N'REL-093' AS relacion, N'checklist_reparacion' AS tabla_hija, N'id_servicio' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [checklist_reparacion] AS c LEFT JOIN [catalogo_servicios] AS p ON c.[id_servicio] = p.[id_servicio]
    WHERE c.[id_servicio] IS NOT NULL AND p.[id_servicio] IS NULL
UNION ALL
    SELECT N'REL-094' AS relacion, N'checklist_orden' AS tabla_hija, N'id_orden_servicio' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [checklist_orden] AS c LEFT JOIN [orden_servicios] AS p ON c.[id_orden_servicio] = p.[id_orden_servicio]
    WHERE c.[id_orden_servicio] IS NOT NULL AND p.[id_orden_servicio] IS NULL
UNION ALL
    SELECT N'REL-095' AS relacion, N'checklist_orden' AS tabla_hija, N'id_empleado' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [checklist_orden] AS c LEFT JOIN [empleados] AS p ON c.[id_empleado] = p.[id_empleado]
    WHERE c.[id_empleado] IS NOT NULL AND p.[id_empleado] IS NULL
UNION ALL
    SELECT N'REL-096' AS relacion, N'resultados_checklist' AS tabla_hija, N'id_checklist_orden' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [resultados_checklist] AS c LEFT JOIN [checklist_orden] AS p ON c.[id_checklist_orden] = p.[id_checklist_orden]
    WHERE c.[id_checklist_orden] IS NOT NULL AND p.[id_checklist_orden] IS NULL
UNION ALL
    SELECT N'REL-097' AS relacion, N'resultados_checklist' AS tabla_hija, N'id_checklist_item' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [resultados_checklist] AS c LEFT JOIN [checklist_reparacion] AS p ON c.[id_checklist_item] = p.[id_checklist_item]
    WHERE c.[id_checklist_item] IS NOT NULL AND p.[id_checklist_item] IS NULL
UNION ALL
    SELECT N'REL-098' AS relacion, N'pruebas_calidad' AS tabla_hija, N'id_orden_trabajo' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [pruebas_calidad] AS c LEFT JOIN [ordenes_trabajo] AS p ON c.[id_orden_trabajo] = p.[id_orden_trabajo]
    WHERE c.[id_orden_trabajo] IS NOT NULL AND p.[id_orden_trabajo] IS NULL
UNION ALL
    SELECT N'REL-099' AS relacion, N'pruebas_calidad' AS tabla_hija, N'id_empleado_calidad' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [pruebas_calidad] AS c LEFT JOIN [empleados] AS p ON c.[id_empleado_calidad] = p.[id_empleado]
    WHERE c.[id_empleado_calidad] IS NOT NULL AND p.[id_empleado] IS NULL
UNION ALL
    SELECT N'REL-100' AS relacion, N'historial_reparacion' AS tabla_hija, N'id_orden_servicio' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [historial_reparacion] AS c LEFT JOIN [orden_servicios] AS p ON c.[id_orden_servicio] = p.[id_orden_servicio]
    WHERE c.[id_orden_servicio] IS NOT NULL AND p.[id_orden_servicio] IS NULL
UNION ALL
    SELECT N'REL-101' AS relacion, N'historial_reparacion' AS tabla_hija, N'id_operacion' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [historial_reparacion] AS c LEFT JOIN [operaciones_reparacion] AS p ON c.[id_operacion] = p.[id_operacion]
    WHERE c.[id_operacion] IS NOT NULL AND p.[id_operacion] IS NULL
UNION ALL
    SELECT N'REL-102' AS relacion, N'historial_reparacion' AS tabla_hija, N'id_usuario' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [historial_reparacion] AS c LEFT JOIN [usuarios] AS p ON c.[id_usuario] = p.[id_usuario]
    WHERE c.[id_usuario] IS NOT NULL AND p.[id_usuario] IS NULL
UNION ALL
    SELECT N'REL-103' AS relacion, N'categorias_refaccion' AS tabla_hija, N'id_categoria_padre' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [categorias_refaccion] AS c LEFT JOIN [categorias_refaccion] AS p ON c.[id_categoria_padre] = p.[id_categoria_refaccion]
    WHERE c.[id_categoria_padre] IS NOT NULL AND p.[id_categoria_refaccion] IS NULL
UNION ALL
    SELECT N'REL-104' AS relacion, N'refacciones' AS tabla_hija, N'id_categoria_refaccion' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [refacciones] AS c LEFT JOIN [categorias_refaccion] AS p ON c.[id_categoria_refaccion] = p.[id_categoria_refaccion]
    WHERE c.[id_categoria_refaccion] IS NOT NULL AND p.[id_categoria_refaccion] IS NULL
UNION ALL
    SELECT N'REL-105' AS relacion, N'refacciones' AS tabla_hija, N'id_unidad_medida' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [refacciones] AS c LEFT JOIN [unidades_medida] AS p ON c.[id_unidad_medida] = p.[id_unidad_medida]
    WHERE c.[id_unidad_medida] IS NOT NULL AND p.[id_unidad_medida] IS NULL
UNION ALL
    SELECT N'REL-106' AS relacion, N'refacciones' AS tabla_hija, N'id_impuesto' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [refacciones] AS c LEFT JOIN [impuestos] AS p ON c.[id_impuesto] = p.[id_impuesto]
    WHERE c.[id_impuesto] IS NOT NULL AND p.[id_impuesto] IS NULL
UNION ALL
    SELECT N'REL-107' AS relacion, N'almacenes' AS tabla_hija, N'id_empleado_responsable' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [almacenes] AS c LEFT JOIN [empleados] AS p ON c.[id_empleado_responsable] = p.[id_empleado]
    WHERE c.[id_empleado_responsable] IS NOT NULL AND p.[id_empleado] IS NULL
UNION ALL
    SELECT N'REL-108' AS relacion, N'ubicaciones_almacen' AS tabla_hija, N'id_almacen' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [ubicaciones_almacen] AS c LEFT JOIN [almacenes] AS p ON c.[id_almacen] = p.[id_almacen]
    WHERE c.[id_almacen] IS NOT NULL AND p.[id_almacen] IS NULL
UNION ALL
    SELECT N'REL-109' AS relacion, N'existencias' AS tabla_hija, N'id_refaccion' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [existencias] AS c LEFT JOIN [refacciones] AS p ON c.[id_refaccion] = p.[id_refaccion]
    WHERE c.[id_refaccion] IS NOT NULL AND p.[id_refaccion] IS NULL
UNION ALL
    SELECT N'REL-110' AS relacion, N'existencias' AS tabla_hija, N'id_ubicacion' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [existencias] AS c LEFT JOIN [ubicaciones_almacen] AS p ON c.[id_ubicacion] = p.[id_ubicacion]
    WHERE c.[id_ubicacion] IS NOT NULL AND p.[id_ubicacion] IS NULL
UNION ALL
    SELECT N'REL-111' AS relacion, N'movimientos_inventario' AS tabla_hija, N'id_almacen_origen' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [movimientos_inventario] AS c LEFT JOIN [almacenes] AS p ON c.[id_almacen_origen] = p.[id_almacen]
    WHERE c.[id_almacen_origen] IS NOT NULL AND p.[id_almacen] IS NULL
UNION ALL
    SELECT N'REL-112' AS relacion, N'movimientos_inventario' AS tabla_hija, N'id_almacen_destino' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [movimientos_inventario] AS c LEFT JOIN [almacenes] AS p ON c.[id_almacen_destino] = p.[id_almacen]
    WHERE c.[id_almacen_destino] IS NOT NULL AND p.[id_almacen] IS NULL
UNION ALL
    SELECT N'REL-113' AS relacion, N'movimientos_inventario' AS tabla_hija, N'id_orden_trabajo' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [movimientos_inventario] AS c LEFT JOIN [ordenes_trabajo] AS p ON c.[id_orden_trabajo] = p.[id_orden_trabajo]
    WHERE c.[id_orden_trabajo] IS NOT NULL AND p.[id_orden_trabajo] IS NULL
UNION ALL
    SELECT N'REL-114' AS relacion, N'movimientos_inventario' AS tabla_hija, N'id_recepcion_compra' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [movimientos_inventario] AS c LEFT JOIN [recepciones_compra] AS p ON c.[id_recepcion_compra] = p.[id_recepcion_compra]
    WHERE c.[id_recepcion_compra] IS NOT NULL AND p.[id_recepcion_compra] IS NULL
UNION ALL
    SELECT N'REL-115' AS relacion, N'movimientos_inventario' AS tabla_hija, N'id_ajuste' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [movimientos_inventario] AS c LEFT JOIN [ajustes_inventario] AS p ON c.[id_ajuste] = p.[id_ajuste]
    WHERE c.[id_ajuste] IS NOT NULL AND p.[id_ajuste] IS NULL
UNION ALL
    SELECT N'REL-116' AS relacion, N'movimientos_inventario' AS tabla_hija, N'id_devolucion_proveedor' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [movimientos_inventario] AS c LEFT JOIN [devoluciones_proveedor] AS p ON c.[id_devolucion_proveedor] = p.[id_devolucion_proveedor]
    WHERE c.[id_devolucion_proveedor] IS NOT NULL AND p.[id_devolucion_proveedor] IS NULL
UNION ALL
    SELECT N'REL-117' AS relacion, N'movimientos_inventario' AS tabla_hija, N'id_empleado_responsable' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [movimientos_inventario] AS c LEFT JOIN [empleados] AS p ON c.[id_empleado_responsable] = p.[id_empleado]
    WHERE c.[id_empleado_responsable] IS NOT NULL AND p.[id_empleado] IS NULL
UNION ALL
    SELECT N'REL-118' AS relacion, N'detalle_movimiento' AS tabla_hija, N'id_movimiento' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [detalle_movimiento] AS c LEFT JOIN [movimientos_inventario] AS p ON c.[id_movimiento] = p.[id_movimiento]
    WHERE c.[id_movimiento] IS NOT NULL AND p.[id_movimiento] IS NULL
UNION ALL
    SELECT N'REL-119' AS relacion, N'detalle_movimiento' AS tabla_hija, N'id_refaccion' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [detalle_movimiento] AS c LEFT JOIN [refacciones] AS p ON c.[id_refaccion] = p.[id_refaccion]
    WHERE c.[id_refaccion] IS NOT NULL AND p.[id_refaccion] IS NULL
UNION ALL
    SELECT N'REL-120' AS relacion, N'detalle_movimiento' AS tabla_hija, N'id_ubicacion_origen' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [detalle_movimiento] AS c LEFT JOIN [ubicaciones_almacen] AS p ON c.[id_ubicacion_origen] = p.[id_ubicacion]
    WHERE c.[id_ubicacion_origen] IS NOT NULL AND p.[id_ubicacion] IS NULL
UNION ALL
    SELECT N'REL-121' AS relacion, N'detalle_movimiento' AS tabla_hija, N'id_ubicacion_destino' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [detalle_movimiento] AS c LEFT JOIN [ubicaciones_almacen] AS p ON c.[id_ubicacion_destino] = p.[id_ubicacion]
    WHERE c.[id_ubicacion_destino] IS NOT NULL AND p.[id_ubicacion] IS NULL
UNION ALL
    SELECT N'REL-122' AS relacion, N'detalle_movimiento' AS tabla_hija, N'id_tarea' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [detalle_movimiento] AS c LEFT JOIN [tareas_reparacion] AS p ON c.[id_tarea] = p.[id_tarea]
    WHERE c.[id_tarea] IS NOT NULL AND p.[id_tarea] IS NULL
UNION ALL
    SELECT N'REL-123' AS relacion, N'reservas_refacciones' AS tabla_hija, N'id_orden_trabajo' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [reservas_refacciones] AS c LEFT JOIN [ordenes_trabajo] AS p ON c.[id_orden_trabajo] = p.[id_orden_trabajo]
    WHERE c.[id_orden_trabajo] IS NOT NULL AND p.[id_orden_trabajo] IS NULL
UNION ALL
    SELECT N'REL-124' AS relacion, N'reservas_refacciones' AS tabla_hija, N'id_almacen' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [reservas_refacciones] AS c LEFT JOIN [almacenes] AS p ON c.[id_almacen] = p.[id_almacen]
    WHERE c.[id_almacen] IS NOT NULL AND p.[id_almacen] IS NULL
UNION ALL
    SELECT N'REL-125' AS relacion, N'reservas_refacciones' AS tabla_hija, N'id_empleado_solicita' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [reservas_refacciones] AS c LEFT JOIN [empleados] AS p ON c.[id_empleado_solicita] = p.[id_empleado]
    WHERE c.[id_empleado_solicita] IS NOT NULL AND p.[id_empleado] IS NULL
UNION ALL
    SELECT N'REL-126' AS relacion, N'detalle_reserva' AS tabla_hija, N'id_reserva' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [detalle_reserva] AS c LEFT JOIN [reservas_refacciones] AS p ON c.[id_reserva] = p.[id_reserva]
    WHERE c.[id_reserva] IS NOT NULL AND p.[id_reserva] IS NULL
UNION ALL
    SELECT N'REL-127' AS relacion, N'detalle_reserva' AS tabla_hija, N'id_refaccion' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [detalle_reserva] AS c LEFT JOIN [refacciones] AS p ON c.[id_refaccion] = p.[id_refaccion]
    WHERE c.[id_refaccion] IS NOT NULL AND p.[id_refaccion] IS NULL
UNION ALL
    SELECT N'REL-128' AS relacion, N'detalle_reserva' AS tabla_hija, N'id_detalle_cotizacion' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [detalle_reserva] AS c LEFT JOIN [detalle_cotizacion] AS p ON c.[id_detalle_cotizacion] = p.[id_detalle_cotizacion]
    WHERE c.[id_detalle_cotizacion] IS NOT NULL AND p.[id_detalle_cotizacion] IS NULL
UNION ALL
    SELECT N'REL-129' AS relacion, N'requisiciones_refacciones' AS tabla_hija, N'id_orden_trabajo' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [requisiciones_refacciones] AS c LEFT JOIN [ordenes_trabajo] AS p ON c.[id_orden_trabajo] = p.[id_orden_trabajo]
    WHERE c.[id_orden_trabajo] IS NOT NULL AND p.[id_orden_trabajo] IS NULL
UNION ALL
    SELECT N'REL-130' AS relacion, N'requisiciones_refacciones' AS tabla_hija, N'id_empleado_solicita' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [requisiciones_refacciones] AS c LEFT JOIN [empleados] AS p ON c.[id_empleado_solicita] = p.[id_empleado]
    WHERE c.[id_empleado_solicita] IS NOT NULL AND p.[id_empleado] IS NULL
UNION ALL
    SELECT N'REL-131' AS relacion, N'requisiciones_refacciones' AS tabla_hija, N'id_empleado_autoriza' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [requisiciones_refacciones] AS c LEFT JOIN [empleados] AS p ON c.[id_empleado_autoriza] = p.[id_empleado]
    WHERE c.[id_empleado_autoriza] IS NOT NULL AND p.[id_empleado] IS NULL
UNION ALL
    SELECT N'REL-132' AS relacion, N'detalle_requisicion' AS tabla_hija, N'id_requisicion' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [detalle_requisicion] AS c LEFT JOIN [requisiciones_refacciones] AS p ON c.[id_requisicion] = p.[id_requisicion]
    WHERE c.[id_requisicion] IS NOT NULL AND p.[id_requisicion] IS NULL
UNION ALL
    SELECT N'REL-133' AS relacion, N'detalle_requisicion' AS tabla_hija, N'id_refaccion' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [detalle_requisicion] AS c LEFT JOIN [refacciones] AS p ON c.[id_refaccion] = p.[id_refaccion]
    WHERE c.[id_refaccion] IS NOT NULL AND p.[id_refaccion] IS NULL
UNION ALL
    SELECT N'REL-134' AS relacion, N'ajustes_inventario' AS tabla_hija, N'id_almacen' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [ajustes_inventario] AS c LEFT JOIN [almacenes] AS p ON c.[id_almacen] = p.[id_almacen]
    WHERE c.[id_almacen] IS NOT NULL AND p.[id_almacen] IS NULL
UNION ALL
    SELECT N'REL-135' AS relacion, N'ajustes_inventario' AS tabla_hija, N'id_empleado_responsable' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [ajustes_inventario] AS c LEFT JOIN [empleados] AS p ON c.[id_empleado_responsable] = p.[id_empleado]
    WHERE c.[id_empleado_responsable] IS NOT NULL AND p.[id_empleado] IS NULL
UNION ALL
    SELECT N'REL-136' AS relacion, N'ajustes_inventario' AS tabla_hija, N'id_empleado_autoriza' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [ajustes_inventario] AS c LEFT JOIN [empleados] AS p ON c.[id_empleado_autoriza] = p.[id_empleado]
    WHERE c.[id_empleado_autoriza] IS NOT NULL AND p.[id_empleado] IS NULL
UNION ALL
    SELECT N'REL-137' AS relacion, N'detalle_ajuste' AS tabla_hija, N'id_ajuste' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [detalle_ajuste] AS c LEFT JOIN [ajustes_inventario] AS p ON c.[id_ajuste] = p.[id_ajuste]
    WHERE c.[id_ajuste] IS NOT NULL AND p.[id_ajuste] IS NULL
UNION ALL
    SELECT N'REL-138' AS relacion, N'detalle_ajuste' AS tabla_hija, N'id_refaccion' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [detalle_ajuste] AS c LEFT JOIN [refacciones] AS p ON c.[id_refaccion] = p.[id_refaccion]
    WHERE c.[id_refaccion] IS NOT NULL AND p.[id_refaccion] IS NULL
UNION ALL
    SELECT N'REL-139' AS relacion, N'detalle_ajuste' AS tabla_hija, N'id_ubicacion' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [detalle_ajuste] AS c LEFT JOIN [ubicaciones_almacen] AS p ON c.[id_ubicacion] = p.[id_ubicacion]
    WHERE c.[id_ubicacion] IS NOT NULL AND p.[id_ubicacion] IS NULL
UNION ALL
    SELECT N'REL-140' AS relacion, N'contactos_proveedor' AS tabla_hija, N'id_proveedor' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [contactos_proveedor] AS c LEFT JOIN [proveedores] AS p ON c.[id_proveedor] = p.[id_proveedor]
    WHERE c.[id_proveedor] IS NOT NULL AND p.[id_proveedor] IS NULL
UNION ALL
    SELECT N'REL-141' AS relacion, N'ordenes_compra' AS tabla_hija, N'id_proveedor' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [ordenes_compra] AS c LEFT JOIN [proveedores] AS p ON c.[id_proveedor] = p.[id_proveedor]
    WHERE c.[id_proveedor] IS NOT NULL AND p.[id_proveedor] IS NULL
UNION ALL
    SELECT N'REL-142' AS relacion, N'ordenes_compra' AS tabla_hija, N'id_requisicion' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [ordenes_compra] AS c LEFT JOIN [requisiciones_refacciones] AS p ON c.[id_requisicion] = p.[id_requisicion]
    WHERE c.[id_requisicion] IS NOT NULL AND p.[id_requisicion] IS NULL
UNION ALL
    SELECT N'REL-143' AS relacion, N'ordenes_compra' AS tabla_hija, N'id_empleado_compra' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [ordenes_compra] AS c LEFT JOIN [empleados] AS p ON c.[id_empleado_compra] = p.[id_empleado]
    WHERE c.[id_empleado_compra] IS NOT NULL AND p.[id_empleado] IS NULL
UNION ALL
    SELECT N'REL-144' AS relacion, N'ordenes_compra' AS tabla_hija, N'id_almacen_destino' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [ordenes_compra] AS c LEFT JOIN [almacenes] AS p ON c.[id_almacen_destino] = p.[id_almacen]
    WHERE c.[id_almacen_destino] IS NOT NULL AND p.[id_almacen] IS NULL
UNION ALL
    SELECT N'REL-145' AS relacion, N'detalle_orden_compra' AS tabla_hija, N'id_orden_compra' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [detalle_orden_compra] AS c LEFT JOIN [ordenes_compra] AS p ON c.[id_orden_compra] = p.[id_orden_compra]
    WHERE c.[id_orden_compra] IS NOT NULL AND p.[id_orden_compra] IS NULL
UNION ALL
    SELECT N'REL-146' AS relacion, N'detalle_orden_compra' AS tabla_hija, N'id_refaccion' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [detalle_orden_compra] AS c LEFT JOIN [refacciones] AS p ON c.[id_refaccion] = p.[id_refaccion]
    WHERE c.[id_refaccion] IS NOT NULL AND p.[id_refaccion] IS NULL
UNION ALL
    SELECT N'REL-147' AS relacion, N'detalle_orden_compra' AS tabla_hija, N'id_detalle_requisicion' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [detalle_orden_compra] AS c LEFT JOIN [detalle_requisicion] AS p ON c.[id_detalle_requisicion] = p.[id_detalle_requisicion]
    WHERE c.[id_detalle_requisicion] IS NOT NULL AND p.[id_detalle_requisicion] IS NULL
UNION ALL
    SELECT N'REL-148' AS relacion, N'detalle_orden_compra' AS tabla_hija, N'id_impuesto' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [detalle_orden_compra] AS c LEFT JOIN [impuestos] AS p ON c.[id_impuesto] = p.[id_impuesto]
    WHERE c.[id_impuesto] IS NOT NULL AND p.[id_impuesto] IS NULL
UNION ALL
    SELECT N'REL-149' AS relacion, N'recepciones_compra' AS tabla_hija, N'id_orden_compra' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [recepciones_compra] AS c LEFT JOIN [ordenes_compra] AS p ON c.[id_orden_compra] = p.[id_orden_compra]
    WHERE c.[id_orden_compra] IS NOT NULL AND p.[id_orden_compra] IS NULL
UNION ALL
    SELECT N'REL-150' AS relacion, N'recepciones_compra' AS tabla_hija, N'id_empleado_recibe' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [recepciones_compra] AS c LEFT JOIN [empleados] AS p ON c.[id_empleado_recibe] = p.[id_empleado]
    WHERE c.[id_empleado_recibe] IS NOT NULL AND p.[id_empleado] IS NULL
UNION ALL
    SELECT N'REL-151' AS relacion, N'detalle_recepcion_compra' AS tabla_hija, N'id_recepcion_compra' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [detalle_recepcion_compra] AS c LEFT JOIN [recepciones_compra] AS p ON c.[id_recepcion_compra] = p.[id_recepcion_compra]
    WHERE c.[id_recepcion_compra] IS NOT NULL AND p.[id_recepcion_compra] IS NULL
UNION ALL
    SELECT N'REL-152' AS relacion, N'detalle_recepcion_compra' AS tabla_hija, N'id_detalle_orden_compra' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [detalle_recepcion_compra] AS c LEFT JOIN [detalle_orden_compra] AS p ON c.[id_detalle_orden_compra] = p.[id_detalle_orden_compra]
    WHERE c.[id_detalle_orden_compra] IS NOT NULL AND p.[id_detalle_orden_compra] IS NULL
UNION ALL
    SELECT N'REL-153' AS relacion, N'detalle_recepcion_compra' AS tabla_hija, N'id_ubicacion' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [detalle_recepcion_compra] AS c LEFT JOIN [ubicaciones_almacen] AS p ON c.[id_ubicacion] = p.[id_ubicacion]
    WHERE c.[id_ubicacion] IS NOT NULL AND p.[id_ubicacion] IS NULL
UNION ALL
    SELECT N'REL-154' AS relacion, N'facturas_proveedor' AS tabla_hija, N'id_proveedor' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [facturas_proveedor] AS c LEFT JOIN [proveedores] AS p ON c.[id_proveedor] = p.[id_proveedor]
    WHERE c.[id_proveedor] IS NOT NULL AND p.[id_proveedor] IS NULL
UNION ALL
    SELECT N'REL-155' AS relacion, N'facturas_proveedor' AS tabla_hija, N'id_orden_compra' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [facturas_proveedor] AS c LEFT JOIN [ordenes_compra] AS p ON c.[id_orden_compra] = p.[id_orden_compra]
    WHERE c.[id_orden_compra] IS NOT NULL AND p.[id_orden_compra] IS NULL
UNION ALL
    SELECT N'REL-156' AS relacion, N'pagos_proveedor' AS tabla_hija, N'id_factura_proveedor' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [pagos_proveedor] AS c LEFT JOIN [facturas_proveedor] AS p ON c.[id_factura_proveedor] = p.[id_factura_proveedor]
    WHERE c.[id_factura_proveedor] IS NOT NULL AND p.[id_factura_proveedor] IS NULL
UNION ALL
    SELECT N'REL-157' AS relacion, N'pagos_proveedor' AS tabla_hija, N'id_metodo_pago' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [pagos_proveedor] AS c LEFT JOIN [metodos_pago] AS p ON c.[id_metodo_pago] = p.[id_metodo_pago]
    WHERE c.[id_metodo_pago] IS NOT NULL AND p.[id_metodo_pago] IS NULL
UNION ALL
    SELECT N'REL-158' AS relacion, N'pagos_proveedor' AS tabla_hija, N'id_empleado_registra' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [pagos_proveedor] AS c LEFT JOIN [empleados] AS p ON c.[id_empleado_registra] = p.[id_empleado]
    WHERE c.[id_empleado_registra] IS NOT NULL AND p.[id_empleado] IS NULL
UNION ALL
    SELECT N'REL-159' AS relacion, N'devoluciones_proveedor' AS tabla_hija, N'id_detalle_recepcion' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [devoluciones_proveedor] AS c LEFT JOIN [detalle_recepcion_compra] AS p ON c.[id_detalle_recepcion] = p.[id_detalle_recepcion]
    WHERE c.[id_detalle_recepcion] IS NOT NULL AND p.[id_detalle_recepcion] IS NULL
UNION ALL
    SELECT N'REL-160' AS relacion, N'devoluciones_proveedor' AS tabla_hija, N'id_empleado_registra' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [devoluciones_proveedor] AS c LEFT JOIN [empleados] AS p ON c.[id_empleado_registra] = p.[id_empleado]
    WHERE c.[id_empleado_registra] IS NOT NULL AND p.[id_empleado] IS NULL
UNION ALL
    SELECT N'REL-161' AS relacion, N'turnos_caja' AS tabla_hija, N'id_caja' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [turnos_caja] AS c LEFT JOIN [cajas] AS p ON c.[id_caja] = p.[id_caja]
    WHERE c.[id_caja] IS NOT NULL AND p.[id_caja] IS NULL
UNION ALL
    SELECT N'REL-162' AS relacion, N'turnos_caja' AS tabla_hija, N'id_empleado_cajero' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [turnos_caja] AS c LEFT JOIN [empleados] AS p ON c.[id_empleado_cajero] = p.[id_empleado]
    WHERE c.[id_empleado_cajero] IS NOT NULL AND p.[id_empleado] IS NULL
UNION ALL
    SELECT N'REL-163' AS relacion, N'pagos' AS tabla_hija, N'id_cliente' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [pagos] AS c LEFT JOIN [clientes] AS p ON c.[id_cliente] = p.[id_cliente]
    WHERE c.[id_cliente] IS NOT NULL AND p.[id_cliente] IS NULL
UNION ALL
    SELECT N'REL-164' AS relacion, N'pagos' AS tabla_hija, N'id_orden_trabajo' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [pagos] AS c LEFT JOIN [ordenes_trabajo] AS p ON c.[id_orden_trabajo] = p.[id_orden_trabajo]
    WHERE c.[id_orden_trabajo] IS NOT NULL AND p.[id_orden_trabajo] IS NULL
UNION ALL
    SELECT N'REL-165' AS relacion, N'pagos' AS tabla_hija, N'id_factura' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [pagos] AS c LEFT JOIN [facturas] AS p ON c.[id_factura] = p.[id_factura]
    WHERE c.[id_factura] IS NOT NULL AND p.[id_factura] IS NULL
UNION ALL
    SELECT N'REL-166' AS relacion, N'pagos' AS tabla_hija, N'id_turno_caja' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [pagos] AS c LEFT JOIN [turnos_caja] AS p ON c.[id_turno_caja] = p.[id_turno_caja]
    WHERE c.[id_turno_caja] IS NOT NULL AND p.[id_turno_caja] IS NULL
UNION ALL
    SELECT N'REL-167' AS relacion, N'detalle_pago' AS tabla_hija, N'id_pago' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [detalle_pago] AS c LEFT JOIN [pagos] AS p ON c.[id_pago] = p.[id_pago]
    WHERE c.[id_pago] IS NOT NULL AND p.[id_pago] IS NULL
UNION ALL
    SELECT N'REL-168' AS relacion, N'detalle_pago' AS tabla_hija, N'id_metodo_pago' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [detalle_pago] AS c LEFT JOIN [metodos_pago] AS p ON c.[id_metodo_pago] = p.[id_metodo_pago]
    WHERE c.[id_metodo_pago] IS NOT NULL AND p.[id_metodo_pago] IS NULL
UNION ALL
    SELECT N'REL-169' AS relacion, N'facturas' AS tabla_hija, N'id_cliente' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [facturas] AS c LEFT JOIN [clientes] AS p ON c.[id_cliente] = p.[id_cliente]
    WHERE c.[id_cliente] IS NOT NULL AND p.[id_cliente] IS NULL
UNION ALL
    SELECT N'REL-170' AS relacion, N'facturas' AS tabla_hija, N'id_orden_trabajo' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [facturas] AS c LEFT JOIN [ordenes_trabajo] AS p ON c.[id_orden_trabajo] = p.[id_orden_trabajo]
    WHERE c.[id_orden_trabajo] IS NOT NULL AND p.[id_orden_trabajo] IS NULL
UNION ALL
    SELECT N'REL-171' AS relacion, N'facturas' AS tabla_hija, N'id_empleado_emite' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [facturas] AS c LEFT JOIN [empleados] AS p ON c.[id_empleado_emite] = p.[id_empleado]
    WHERE c.[id_empleado_emite] IS NOT NULL AND p.[id_empleado] IS NULL
UNION ALL
    SELECT N'REL-172' AS relacion, N'detalle_factura' AS tabla_hija, N'id_factura' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [detalle_factura] AS c LEFT JOIN [facturas] AS p ON c.[id_factura] = p.[id_factura]
    WHERE c.[id_factura] IS NOT NULL AND p.[id_factura] IS NULL
UNION ALL
    SELECT N'REL-173' AS relacion, N'detalle_factura' AS tabla_hija, N'id_servicio' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [detalle_factura] AS c LEFT JOIN [catalogo_servicios] AS p ON c.[id_servicio] = p.[id_servicio]
    WHERE c.[id_servicio] IS NOT NULL AND p.[id_servicio] IS NULL
UNION ALL
    SELECT N'REL-174' AS relacion, N'detalle_factura' AS tabla_hija, N'id_refaccion' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [detalle_factura] AS c LEFT JOIN [refacciones] AS p ON c.[id_refaccion] = p.[id_refaccion]
    WHERE c.[id_refaccion] IS NOT NULL AND p.[id_refaccion] IS NULL
UNION ALL
    SELECT N'REL-175' AS relacion, N'detalle_factura' AS tabla_hija, N'id_unidad_medida' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [detalle_factura] AS c LEFT JOIN [unidades_medida] AS p ON c.[id_unidad_medida] = p.[id_unidad_medida]
    WHERE c.[id_unidad_medida] IS NOT NULL AND p.[id_unidad_medida] IS NULL
UNION ALL
    SELECT N'REL-176' AS relacion, N'detalle_factura' AS tabla_hija, N'id_impuesto' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [detalle_factura] AS c LEFT JOIN [impuestos] AS p ON c.[id_impuesto] = p.[id_impuesto]
    WHERE c.[id_impuesto] IS NOT NULL AND p.[id_impuesto] IS NULL
UNION ALL
    SELECT N'REL-177' AS relacion, N'movimientos_caja' AS tabla_hija, N'id_turno_caja' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [movimientos_caja] AS c LEFT JOIN [turnos_caja] AS p ON c.[id_turno_caja] = p.[id_turno_caja]
    WHERE c.[id_turno_caja] IS NOT NULL AND p.[id_turno_caja] IS NULL
UNION ALL
    SELECT N'REL-178' AS relacion, N'movimientos_caja' AS tabla_hija, N'id_pago' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [movimientos_caja] AS c LEFT JOIN [pagos] AS p ON c.[id_pago] = p.[id_pago]
    WHERE c.[id_pago] IS NOT NULL AND p.[id_pago] IS NULL
UNION ALL
    SELECT N'REL-179' AS relacion, N'movimientos_caja' AS tabla_hija, N'id_pago_proveedor' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [movimientos_caja] AS c LEFT JOIN [pagos_proveedor] AS p ON c.[id_pago_proveedor] = p.[id_pago_proveedor]
    WHERE c.[id_pago_proveedor] IS NOT NULL AND p.[id_pago_proveedor] IS NULL
UNION ALL
    SELECT N'REL-180' AS relacion, N'garantias' AS tabla_hija, N'id_orden_trabajo' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [garantias] AS c LEFT JOIN [ordenes_trabajo] AS p ON c.[id_orden_trabajo] = p.[id_orden_trabajo]
    WHERE c.[id_orden_trabajo] IS NOT NULL AND p.[id_orden_trabajo] IS NULL
UNION ALL
    SELECT N'REL-181' AS relacion, N'garantias' AS tabla_hija, N'id_orden_servicio' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [garantias] AS c LEFT JOIN [orden_servicios] AS p ON c.[id_orden_servicio] = p.[id_orden_servicio]
    WHERE c.[id_orden_servicio] IS NOT NULL AND p.[id_orden_servicio] IS NULL
UNION ALL
    SELECT N'REL-182' AS relacion, N'garantias' AS tabla_hija, N'id_refaccion' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [garantias] AS c LEFT JOIN [refacciones] AS p ON c.[id_refaccion] = p.[id_refaccion]
    WHERE c.[id_refaccion] IS NOT NULL AND p.[id_refaccion] IS NULL
UNION ALL
    SELECT N'REL-183' AS relacion, N'reclamaciones_garantia' AS tabla_hija, N'id_garantia' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [reclamaciones_garantia] AS c LEFT JOIN [garantias] AS p ON c.[id_garantia] = p.[id_garantia]
    WHERE c.[id_garantia] IS NOT NULL AND p.[id_garantia] IS NULL
UNION ALL
    SELECT N'REL-184' AS relacion, N'reclamaciones_garantia' AS tabla_hija, N'id_orden_trabajo_atencion' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [reclamaciones_garantia] AS c LEFT JOIN [ordenes_trabajo] AS p ON c.[id_orden_trabajo_atencion] = p.[id_orden_trabajo]
    WHERE c.[id_orden_trabajo_atencion] IS NOT NULL AND p.[id_orden_trabajo] IS NULL
UNION ALL
    SELECT N'REL-185' AS relacion, N'reclamaciones_garantia' AS tabla_hija, N'id_empleado_dictamina' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [reclamaciones_garantia] AS c LEFT JOIN [empleados] AS p ON c.[id_empleado_dictamina] = p.[id_empleado]
    WHERE c.[id_empleado_dictamina] IS NOT NULL AND p.[id_empleado] IS NULL
UNION ALL
    SELECT N'REL-186' AS relacion, N'mantenimientos_programados' AS tabla_hija, N'id_vehiculo' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [mantenimientos_programados] AS c LEFT JOIN [vehiculos] AS p ON c.[id_vehiculo] = p.[id_vehiculo]
    WHERE c.[id_vehiculo] IS NOT NULL AND p.[id_vehiculo] IS NULL
UNION ALL
    SELECT N'REL-187' AS relacion, N'mantenimientos_programados' AS tabla_hija, N'id_servicio' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [mantenimientos_programados] AS c LEFT JOIN [catalogo_servicios] AS p ON c.[id_servicio] = p.[id_servicio]
    WHERE c.[id_servicio] IS NOT NULL AND p.[id_servicio] IS NULL
UNION ALL
    SELECT N'REL-188' AS relacion, N'mantenimientos_programados' AS tabla_hija, N'id_cita' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [mantenimientos_programados] AS c LEFT JOIN [citas] AS p ON c.[id_cita] = p.[id_cita]
    WHERE c.[id_cita] IS NOT NULL AND p.[id_cita] IS NULL
UNION ALL
    SELECT N'REL-189' AS relacion, N'mantenimientos_programados' AS tabla_hija, N'id_orden_servicio' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [mantenimientos_programados] AS c LEFT JOIN [orden_servicios] AS p ON c.[id_orden_servicio] = p.[id_orden_servicio]
    WHERE c.[id_orden_servicio] IS NOT NULL AND p.[id_orden_servicio] IS NULL
UNION ALL
    SELECT N'REL-190' AS relacion, N'recordatorios_cliente' AS tabla_hija, N'id_cliente' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [recordatorios_cliente] AS c LEFT JOIN [clientes] AS p ON c.[id_cliente] = p.[id_cliente]
    WHERE c.[id_cliente] IS NOT NULL AND p.[id_cliente] IS NULL
UNION ALL
    SELECT N'REL-191' AS relacion, N'recordatorios_cliente' AS tabla_hija, N'id_mantenimiento' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [recordatorios_cliente] AS c LEFT JOIN [mantenimientos_programados] AS p ON c.[id_mantenimiento] = p.[id_mantenimiento]
    WHERE c.[id_mantenimiento] IS NOT NULL AND p.[id_mantenimiento] IS NULL
UNION ALL
    SELECT N'REL-192' AS relacion, N'recordatorios_cliente' AS tabla_hija, N'id_contacto_cliente' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [recordatorios_cliente] AS c LEFT JOIN [contactos_cliente] AS p ON c.[id_contacto_cliente] = p.[id_contacto_cliente]
    WHERE c.[id_contacto_cliente] IS NOT NULL AND p.[id_contacto_cliente] IS NULL
UNION ALL
    SELECT N'REL-193' AS relacion, N'encuestas_satisfaccion' AS tabla_hija, N'id_orden_trabajo' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [encuestas_satisfaccion] AS c LEFT JOIN [ordenes_trabajo] AS p ON c.[id_orden_trabajo] = p.[id_orden_trabajo]
    WHERE c.[id_orden_trabajo] IS NOT NULL AND p.[id_orden_trabajo] IS NULL
UNION ALL
    SELECT N'REL-194' AS relacion, N'encuestas_satisfaccion' AS tabla_hija, N'id_cliente' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [encuestas_satisfaccion] AS c LEFT JOIN [clientes] AS p ON c.[id_cliente] = p.[id_cliente]
    WHERE c.[id_cliente] IS NOT NULL AND p.[id_cliente] IS NULL
UNION ALL
    SELECT N'REL-195' AS relacion, N'seguimientos_cliente' AS tabla_hija, N'id_cliente' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [seguimientos_cliente] AS c LEFT JOIN [clientes] AS p ON c.[id_cliente] = p.[id_cliente]
    WHERE c.[id_cliente] IS NOT NULL AND p.[id_cliente] IS NULL
UNION ALL
    SELECT N'REL-196' AS relacion, N'seguimientos_cliente' AS tabla_hija, N'id_empleado' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [seguimientos_cliente] AS c LEFT JOIN [empleados] AS p ON c.[id_empleado] = p.[id_empleado]
    WHERE c.[id_empleado] IS NOT NULL AND p.[id_empleado] IS NULL
UNION ALL
    SELECT N'REL-197' AS relacion, N'seguimientos_cliente' AS tabla_hija, N'id_orden_trabajo' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [seguimientos_cliente] AS c LEFT JOIN [ordenes_trabajo] AS p ON c.[id_orden_trabajo] = p.[id_orden_trabajo]
    WHERE c.[id_orden_trabajo] IS NOT NULL AND p.[id_orden_trabajo] IS NULL
UNION ALL
    SELECT N'REL-198' AS relacion, N'seguimientos_cliente' AS tabla_hija, N'id_reclamacion' AS campo_fk, COUNT(*) AS filas_huerfanas
    FROM [seguimientos_cliente] AS c LEFT JOIN [reclamaciones_garantia] AS p ON c.[id_reclamacion] = p.[id_reclamacion]
    WHERE c.[id_reclamacion] IS NOT NULL AND p.[id_reclamacion] IS NULL
) AS q
WHERE q.filas_huerfanas > 0
ORDER BY q.relacion;
GO

-- V11. Verificacion interna de todas las restricciones (sin salida = OK).
DBCC CHECKCONSTRAINTS WITH ALL_CONSTRAINTS;
GO