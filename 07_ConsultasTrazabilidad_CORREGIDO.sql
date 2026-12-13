-- =============================================================================
-- 07_ConsultasTrazabilidad_CORREGIDO.sql
-- Consultas de trazabilidad de extremo a extremo para TallerAutomotrizDB
-- Verificadas contra el esquema real (02_CrearTablas.sql y 03_ClavesYRelaciones.sql)
-- Folio recomendado para demostración: OT-2026-0009
-- VIN recomendado para demostración:   3VWTEST00A0000009 (Placas: JAL-1009)
-- =============================================================================
USE TallerAutomotrizDB;
GO

DECLARE @folio NVARCHAR(20) = N'OT-2026-0009';
DECLARE @vin   NVARCHAR(17) = N'3VWTEST00A0000009';
DECLARE @id_orden INT = (SELECT TOP 1 id_orden_trabajo FROM dbo.ordenes_trabajo WHERE folio_orden = @folio);

-- -----------------------------------------------------------------------------
-- 1. FICHA COMPLETA DE LA ORDEN DE TRABAJO
-- -----------------------------------------------------------------------------
SELECT
    ot.id_orden_trabajo,
    ot.folio_orden,
    eo.clave_estado,
    eo.nombre_estado                                                AS estado_actual,
    ot.tipo_orden,
    ot.prioridad,
    ot.fecha_apertura,
    ot.fecha_promesa_entrega,
    ot.fecha_cierre,
    r.folio_recepcion,
    r.fecha_hora_recepcion,
    r.motivo_ingreso,
    r.nivel_combustible,
    c.nombre_razon_social                                           AS cliente,
    v.vin,
    v.placas,
    v.anio_modelo,
    v.color,
    CONCAT(emp_rec.nombre, N' ', emp_rec.apellido_paterno)          AS empleado_recepciona,
    CONCAT(emp_ase.nombre, N' ', emp_ase.apellido_paterno)          AS empleado_asesor
FROM dbo.ordenes_trabajo ot
INNER JOIN dbo.estados_orden eo   ON eo.id_estado_orden = ot.id_estado_orden
INNER JOIN dbo.recepciones r      ON r.id_recepcion     = ot.id_recepcion
INNER JOIN dbo.clientes c         ON c.id_cliente       = r.id_cliente
INNER JOIN dbo.vehiculos v        ON v.id_vehiculo      = r.id_vehiculo
INNER JOIN dbo.empleados emp_rec  ON emp_rec.id_empleado = r.id_empleado_recepciona
INNER JOIN dbo.empleados emp_ase  ON emp_ase.id_empleado = ot.id_empleado_asesor
WHERE ot.folio_orden = @folio;

-- -----------------------------------------------------------------------------
-- 2. LÍNEA DE TIEMPO COMPLETA DE LA ORDEN (ORDENADA CRONOLÓGICAMENTE)
-- -----------------------------------------------------------------------------
SELECT etapa, fecha_evento, responsable, detalle
FROM (
    SELECT
        CAST(N'1. Recepción' AS NVARCHAR(40)) AS etapa,
        r.fecha_hora_recepcion                AS fecha_evento,
        CONCAT(e.nombre, N' ', e.apellido_paterno) AS responsable,
        CONCAT(N'Folio ', r.folio_recepcion, N' · Motivo: ', r.motivo_ingreso) AS detalle
    FROM dbo.ordenes_trabajo ot
    INNER JOIN dbo.recepciones r ON r.id_recepcion = ot.id_recepcion
    INNER JOIN dbo.empleados e   ON e.id_empleado  = r.id_empleado_recepciona
    WHERE ot.id_orden_trabajo = @id_orden

    UNION ALL
    SELECT
        CAST(N'2. Cambio de estado' AS NVARCHAR(40)),
        h.fecha_cambio,
        u.nombre_usuario,
        CONCAT(ISNULL(ea.nombre_estado, N'(Inicio)'), N' -> ', en.nombre_estado,
               ISNULL(CONCAT(N' · ', h.comentario), N''))
    FROM dbo.historial_estado_orden h
    INNER JOIN dbo.usuarios u       ON u.id_usuario      = h.id_usuario
    LEFT  JOIN dbo.estados_orden ea ON ea.id_estado_orden = h.id_estado_anterior
    INNER JOIN dbo.estados_orden en ON en.id_estado_orden = h.id_estado_nuevo
    WHERE h.id_orden_trabajo = @id_orden

    UNION ALL
    SELECT
        CAST(N'3. Diagnóstico' AS NVARCHAR(40)),
        d.fecha_hora_inicio,
        CONCAT(e.nombre, N' ', e.apellido_paterno),
        CONCAT(N'Estatus: ', d.estatus, N' · ', d.sintoma_confirmado)
    FROM dbo.diagnosticos d
    INNER JOIN dbo.empleados e ON e.id_empleado = d.id_empleado_tecnico
    WHERE d.id_orden_trabajo = @id_orden

    UNION ALL
    SELECT
        CAST(N'4. Cotización' AS NVARCHAR(40)),
        cot.fecha_creacion,
        CONCAT(e.nombre, N' ', e.apellido_paterno),
        CONCAT(cot.folio_cotizacion, N' (', cot.estatus, N')')
    FROM dbo.cotizaciones cot
    INNER JOIN dbo.empleados e ON e.id_empleado = cot.id_empleado_elabora
    WHERE cot.id_orden_trabajo = @id_orden

    UNION ALL
    SELECT
        CAST(N'5. Autorización' AS NVARCHAR(40)),
        acot.fecha_decision,
        acot.nombre_quien_autoriza,
        CONCAT(N'Decisión: ', acot.decision, N' · Medio: ', acli.medio)
    FROM dbo.autorizaciones_cliente acli
    INNER JOIN dbo.autorizaciones_cotizacion acot ON acot.id_autorizacion_cliente = acli.id_autorizacion_cliente
    WHERE acli.id_orden_trabajo = @id_orden

    UNION ALL
    SELECT
        CAST(N'6. Movimiento inventario' AS NVARCHAR(40)),
        m.fecha_movimiento,
        CONCAT(e.nombre, N' ', e.apellido_paterno),
        CONCAT(N'Tipo: ', m.tipo_movimiento, ISNULL(CONCAT(N' · Ref: ', m.referencia), N''))
    FROM dbo.movimientos_inventario m
    INNER JOIN dbo.empleados e ON e.id_empleado = m.id_empleado_responsable
    WHERE m.id_orden_trabajo = @id_orden

    UNION ALL
    SELECT
        CAST(N'7. Pago' AS NVARCHAR(40)),
        p.fecha_pago,
        c.nombre_razon_social,
        CONCAT(p.folio_recibo, N' · ', p.tipo_pago, N' (', p.estatus, N')')
    FROM dbo.pagos p
    INNER JOIN dbo.clientes c ON c.id_cliente = p.id_cliente
    WHERE p.id_orden_trabajo = @id_orden

    UNION ALL
    SELECT
        CAST(N'8. Garantía' AS NVARCHAR(40)),
        CAST(g.fecha_inicio AS DATETIME2(0)),
        N'Sistema',
        CONCAT(g.folio_garantia, N' · ', g.tipo_garantia, N' (', g.estatus, N')')
    FROM dbo.garantias g
    WHERE g.id_orden_trabajo = @id_orden
) AS linea_tiempo
ORDER BY fecha_evento ASC, etapa ASC;

-- -----------------------------------------------------------------------------
-- 3. REFACCIONES UTILIZADAS EN LA ORDEN (SALIDAS A ORDEN)
-- -----------------------------------------------------------------------------
SELECT
    ot.folio_orden,
    m.id_movimiento,
    m.tipo_movimiento,
    m.fecha_movimiento,
    CONCAT(e.nombre, N' ', e.apellido_paterno) AS responsable_almacen,
    ref.sku,
    ref.nombre_refaccion,
    dm.cantidad,
    dm.costo_unitario,
    (dm.cantidad * dm.costo_unitario)          AS importe_estimado
FROM dbo.movimientos_inventario m
INNER JOIN dbo.ordenes_trabajo ot    ON ot.id_orden_trabajo = m.id_orden_trabajo
INNER JOIN dbo.empleados e           ON e.id_empleado       = m.id_empleado_responsable
INNER JOIN dbo.detalle_movimiento dm ON dm.id_movimiento    = m.id_movimiento
INNER JOIN dbo.refacciones ref       ON ref.id_refaccion    = dm.id_refaccion
WHERE ot.id_orden_trabajo = @id_orden
  AND m.tipo_movimiento = N'salida_orden'
ORDER BY m.fecha_movimiento ASC;

-- -----------------------------------------------------------------------------
-- 4. REPARACIONES Y TÉCNICOS PARTICIPANTES (VÍA orden_servicios)
-- -----------------------------------------------------------------------------
SELECT
    ot.folio_orden,
    cs.nombre_servicio,
    os.estatus                                 AS estatus_servicio,
    op.secuencia,
    op.nombre_operacion,
    tr.descripcion_tarea,
    tr.estatus                                 AS estatus_tarea,
    CONCAT(e.nombre, N' ', e.apellido_paterno) AS tecnico,
    te.rol_en_tarea,
    te.fecha_asignacion
FROM dbo.orden_servicios os
INNER JOIN dbo.ordenes_trabajo ot        ON ot.id_orden_trabajo = os.id_orden_trabajo
INNER JOIN dbo.catalogo_servicios cs     ON cs.id_servicio      = os.id_servicio
LEFT  JOIN dbo.operaciones_reparacion op ON op.id_orden_servicio = os.id_orden_servicio
LEFT  JOIN dbo.tareas_reparacion tr      ON tr.id_operacion      = op.id_operacion
LEFT  JOIN dbo.tarea_empleado te         ON te.id_tarea          = tr.id_tarea
LEFT  JOIN dbo.empleados e               ON e.id_empleado        = te.id_empleado
WHERE ot.id_orden_trabajo = @id_orden
ORDER BY os.id_orden_servicio, op.secuencia, tr.id_tarea;

-- -----------------------------------------------------------------------------
-- 5. AUDITORÍA EN BITÁCORA DE CAMBIOS PARA LA ORDEN
-- -----------------------------------------------------------------------------
SELECT
    bc.id_bitacora_cambio,
    bc.fecha_cambio,
    u.nombre_usuario                           AS usuario_responsable,
    bc.accion,
    bc.tabla_afectada,
    bc.id_registro,
    bc.direccion_ip,
    bc.valores_anteriores,
    bc.valores_nuevos
FROM dbo.bitacora_cambios bc
INNER JOIN dbo.usuarios u ON u.id_usuario = bc.id_usuario
WHERE bc.tabla_afectada = N'ordenes_trabajo'
  AND bc.id_registro = CAST(@id_orden AS NVARCHAR(40))
ORDER BY bc.fecha_cambio ASC, bc.id_bitacora_cambio ASC;

-- -----------------------------------------------------------------------------
-- 6. HISTORIAL COMPLETO DEL VEHÍCULO POR VIN
-- -----------------------------------------------------------------------------
SELECT
    v.vin,
    v.placas,
    c.nombre_razon_social                      AS cliente,
    r.folio_recepcion,
    r.fecha_hora_recepcion,
    hk.kilometraje,
    ot.folio_orden,
    eo.nombre_estado                           AS estado_orden,
    ot.fecha_apertura,
    ot.fecha_cierre,
    (SELECT COUNT(*) FROM dbo.diagnosticos d WHERE d.id_orden_trabajo = ot.id_orden_trabajo) AS total_diagnosticos,
    (SELECT COUNT(*) FROM dbo.pagos p        WHERE p.id_orden_trabajo = ot.id_orden_trabajo) AS total_pagos,
    (SELECT COUNT(*) FROM dbo.garantias g    WHERE g.id_orden_trabajo = ot.id_orden_trabajo) AS total_garantias
FROM dbo.vehiculos v
INNER JOIN dbo.recepciones r             ON r.id_vehiculo      = v.id_vehiculo
INNER JOIN dbo.clientes c                ON c.id_cliente       = r.id_cliente
LEFT  JOIN dbo.historial_kilometraje hk  ON hk.id_recepcion    = r.id_recepcion
LEFT  JOIN dbo.ordenes_trabajo ot        ON ot.id_recepcion    = r.id_recepcion
LEFT  JOIN dbo.estados_orden eo          ON eo.id_estado_orden = ot.id_estado_orden
WHERE v.vin = @vin
ORDER BY r.fecha_hora_recepcion DESC;
GO
