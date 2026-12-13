/*
  02_CrearTablas.sql
  Crea las 100 tablas del diccionario oficial (807 campos).
  Los tipos, longitudes, nulabilidad, DEFAULT y CHECK de columna se toman
  literalmente de la hoja "Diccionario de datos".
  Las PRIMARY KEY y FOREIGN KEY se crean en 03_ClavesYRelaciones.sql para
  respetar el orden de dependencias y evitar errores de creacion.
  Los UNIQUE simples/compuestos no filtrados se definen aqui.
  Los UNIQUE sobre columnas nullable se implementan como indices unicos
  filtrados en 04_Indices.sql (OB-15 del diccionario).
*/
USE [TallerAutomotrizDB];
GO
SET QUOTED_IDENTIFIER ON;
GO

-- Tabla 2: roles | Modulo 1 | Catálogo
CREATE TABLE [roles] (
    [id_rol] INT IDENTITY(1,1) NOT NULL,
    [nombre_rol] NVARCHAR(40) NOT NULL,
    [descripcion] NVARCHAR(200) NOT NULL,
    [es_sistema] BIT NOT NULL CONSTRAINT [DF_roles_es_sistema] DEFAULT 0,
    [activo] BIT NOT NULL CONSTRAINT [DF_roles_activo] DEFAULT 1,
    CONSTRAINT [uq_roles_nombre_rol] UNIQUE ([nombre_rol])
);
GO

-- Tabla 3: permisos | Modulo 1 | Catálogo
CREATE TABLE [permisos] (
    [id_permiso] INT IDENTITY(1,1) NOT NULL,
    [clave_permiso] NVARCHAR(60) NOT NULL,
    [modulo] NVARCHAR(40) NOT NULL,
    [accion] NVARCHAR(20) NOT NULL CONSTRAINT [CK_permisos_accion] CHECK (accion IN ('crear','leer','actualizar','eliminar','aprobar','exportar','imprimir')),
    [descripcion] NVARCHAR(200) NOT NULL,
    CONSTRAINT [uq_permisos_clave_permiso] UNIQUE ([clave_permiso])
);
GO

-- Tabla 11: puestos | Modulo 2 | Catálogo
CREATE TABLE [puestos] (
    [id_puesto] INT IDENTITY(1,1) NOT NULL,
    [nombre_puesto] NVARCHAR(60) NOT NULL,
    [area] NVARCHAR(30) NOT NULL CONSTRAINT [CK_puestos_area] CHECK (area IN ('Recepción','Taller','Almacén','Caja','Administración','Compras')),
    [salario_diario_minimo] DECIMAL(10,2) NOT NULL,
    [salario_diario_maximo] DECIMAL(10,2) NOT NULL,
    [requiere_certificacion] BIT NOT NULL CONSTRAINT [DF_puestos_requiere_certificacion] DEFAULT 0,
    CONSTRAINT [uq_puestos_nombre_puesto] UNIQUE ([nombre_puesto])
);
GO

-- Tabla 12: especialidades | Modulo 2 | Catálogo
CREATE TABLE [especialidades] (
    [id_especialidad] INT IDENTITY(1,1) NOT NULL,
    [nombre_especialidad] NVARCHAR(60) NOT NULL,
    [sistema_vehicular] NVARCHAR(30) NOT NULL,
    [descripcion] NVARCHAR(200) NULL,
    CONSTRAINT [uq_especialidades_nombre_especialidad] UNIQUE ([nombre_especialidad])
);
GO

-- Tabla 14: turnos | Modulo 2 | Catálogo
CREATE TABLE [turnos] (
    [id_turno] INT IDENTITY(1,1) NOT NULL,
    [nombre_turno] NVARCHAR(30) NOT NULL,
    [hora_inicio] TIME(0) NOT NULL,
    [hora_fin] TIME(0) NOT NULL,
    [minutos_descanso] SMALLINT NOT NULL CONSTRAINT [DF_turnos_minutos_descanso] DEFAULT 60 CONSTRAINT [CK_turnos_minutos_descanso] CHECK (minutos_descanso >= 0),
    [activo] BIT NOT NULL CONSTRAINT [DF_turnos_activo] DEFAULT 1,
    CONSTRAINT [uq_turnos_nombre_turno] UNIQUE ([nombre_turno])
);
GO

-- Tabla 19: clientes | Modulo 3 | Maestra
CREATE TABLE [clientes] (
    [id_cliente] INT IDENTITY(1,1) NOT NULL,
    [tipo_persona] NVARCHAR(10) NOT NULL CONSTRAINT [CK_clientes_tipo_persona] CHECK (tipo_persona IN ('fisica','moral')),
    [nombre_razon_social] NVARCHAR(150) NOT NULL,
    [apellido_paterno] NVARCHAR(50) NULL,
    [apellido_materno] NVARCHAR(50) NULL,
    [rfc] NVARCHAR(13) NULL,
    [regimen_fiscal] CHAR(3) NULL,
    [fecha_nacimiento] DATE NULL,
    [limite_credito] DECIMAL(12,2) NOT NULL CONSTRAINT [DF_clientes_limite_credito] DEFAULT 0 CONSTRAINT [CK_clientes_limite_credito] CHECK (limite_credito >= 0),
    [acepta_aviso_privacidad] BIT NOT NULL CONSTRAINT [DF_clientes_acepta_aviso_privacidad] DEFAULT 0,
    [fecha_aceptacion_aviso] DATETIME2(0) NULL,
    [fecha_registro] DATETIME2(0) NOT NULL CONSTRAINT [DF_clientes_fecha_registro] DEFAULT CURRENT_TIMESTAMP,
    [activo] BIT NOT NULL CONSTRAINT [DF_clientes_activo] DEFAULT 1
);
GO

-- Tabla 22: marcas_vehiculo | Modulo 3 | Catálogo
CREATE TABLE [marcas_vehiculo] (
    [id_marca] INT IDENTITY(1,1) NOT NULL,
    [nombre_marca] NVARCHAR(40) NOT NULL,
    [pais_origen] NVARCHAR(40) NULL,
    [activo] BIT NOT NULL CONSTRAINT [DF_marcas_vehiculo_activo] DEFAULT 1,
    CONSTRAINT [uq_marcas_vehiculo_nombre_marca] UNIQUE ([nombre_marca])
);
GO

-- Tabla 24: tipos_vehiculo | Modulo 3 | Catálogo
CREATE TABLE [tipos_vehiculo] (
    [id_tipo_vehiculo] INT IDENTITY(1,1) NOT NULL,
    [nombre_tipo] NVARCHAR(40) NOT NULL,
    [descripcion] NVARCHAR(120) NULL,
    [factor_complejidad] DECIMAL(4,2) NOT NULL CONSTRAINT [DF_tipos_vehiculo_factor_complejidad] DEFAULT 1.00 CONSTRAINT [CK_tipos_vehiculo_factor_complejidad] CHECK (factor_complejidad > 0),
    CONSTRAINT [uq_tipos_vehiculo_nombre_tipo] UNIQUE ([nombre_tipo])
);
GO

-- Tabla 33: inspeccion_items | Modulo 4 | Catálogo
CREATE TABLE [inspeccion_items] (
    [id_inspeccion_item] INT IDENTITY(1,1) NOT NULL,
    [clave_item] NVARCHAR(20) NOT NULL,
    [nombre_item] NVARCHAR(100) NOT NULL,
    [categoria] NVARCHAR(20) NOT NULL CONSTRAINT [CK_inspeccion_items_categoria] CHECK (categoria IN ('carroceria','interior','llantas','luces','fluidos','motor','seguridad')),
    [es_obligatorio] BIT NOT NULL CONSTRAINT [DF_inspeccion_items_es_obligatorio] DEFAULT 1,
    [orden_presentacion] SMALLINT NOT NULL,
    [activo] BIT NOT NULL CONSTRAINT [DF_inspeccion_items_activo] DEFAULT 1,
    CONSTRAINT [uq_inspeccion_items_clave_item] UNIQUE ([clave_item])
);
GO

-- Tabla 37: estados_orden | Modulo 4 | Catálogo
CREATE TABLE [estados_orden] (
    [id_estado_orden] INT IDENTITY(1,1) NOT NULL,
    [clave_estado] NVARCHAR(20) NOT NULL,
    [nombre_estado] NVARCHAR(40) NOT NULL,
    [orden_flujo] SMALLINT NOT NULL,
    [es_final] BIT NOT NULL CONSTRAINT [DF_estados_orden_es_final] DEFAULT 0,
    [color_hex] CHAR(7) NULL,
    CONSTRAINT [uq_estados_orden_clave_estado] UNIQUE ([clave_estado])
);
GO

-- Tabla 42: catalogo_fallas | Modulo 5 | Catálogo
CREATE TABLE [catalogo_fallas] (
    [id_falla] INT IDENTITY(1,1) NOT NULL,
    [codigo_falla] NVARCHAR(20) NOT NULL,
    [nombre_falla] NVARCHAR(120) NOT NULL,
    [sistema_afectado] NVARCHAR(20) NOT NULL CONSTRAINT [CK_catalogo_fallas_sistema_afectado] CHECK (sistema_afectado IN ('motor','transmision','frenos','suspension','direccion','electrico','climatizacion','escape','carroceria')),
    [severidad] NVARCHAR(10) NOT NULL CONSTRAINT [CK_catalogo_fallas_severidad] CHECK (severidad IN ('leve','moderada','grave','critica')),
    [es_codigo_dtc] BIT NOT NULL CONSTRAINT [DF_catalogo_fallas_es_codigo_dtc] DEFAULT 0,
    [descripcion] NVARCHAR(300) NULL,
    CONSTRAINT [uq_catalogo_fallas_codigo_falla] UNIQUE ([codigo_falla])
);
GO

-- Tabla 44: diagnostico_pruebas | Modulo 5 | Catálogo
CREATE TABLE [diagnostico_pruebas] (
    [id_prueba_diagnostico] INT IDENTITY(1,1) NOT NULL,
    [codigo_prueba] NVARCHAR(20) NOT NULL,
    [nombre_prueba] NVARCHAR(100) NOT NULL,
    [sistema_vehicular] NVARCHAR(20) NOT NULL,
    [procedimiento] NVARCHAR(MAX) NULL,
    [equipo_requerido] NVARCHAR(80) NULL,
    [duracion_estimada_min] SMALLINT NOT NULL CONSTRAINT [CK_diagnostico_pruebas_duracion_estimada_min] CHECK (duracion_estimada_min > 0),
    [activo] BIT NOT NULL CONSTRAINT [DF_diagnostico_pruebas_activo] DEFAULT 1,
    CONSTRAINT [uq_diagnostico_pruebas_codigo_prueba] UNIQUE ([codigo_prueba])
);
GO

-- Tabla 63: categorias_refaccion | Modulo 7 | Catálogo
CREATE TABLE [categorias_refaccion] (
    [id_categoria_refaccion] INT IDENTITY(1,1) NOT NULL,
    [id_categoria_padre] INT NULL,
    [nombre_categoria] NVARCHAR(60) NOT NULL,
    [descripcion] NVARCHAR(200) NULL,
    CONSTRAINT [uq_categorias_refaccion_nombre_categoria] UNIQUE ([nombre_categoria])
);
GO

-- Tabla 64: unidades_medida | Modulo 7 | Catálogo
CREATE TABLE [unidades_medida] (
    [id_unidad_medida] INT IDENTITY(1,1) NOT NULL,
    [clave_unidad] NVARCHAR(10) NOT NULL,
    [nombre_unidad] NVARCHAR(40) NOT NULL,
    [tipo_magnitud] NVARCHAR(20) NOT NULL CONSTRAINT [CK_unidades_medida_tipo_magnitud] CHECK (tipo_magnitud IN ('cantidad','volumen','masa','longitud','presion','tension','temperatura','tiempo')),
    [clave_sat] NVARCHAR(5) NULL,
    CONSTRAINT [uq_unidades_medida_clave_unidad] UNIQUE ([clave_unidad])
);
GO

-- Tabla 77: proveedores | Modulo 8 | Maestra
CREATE TABLE [proveedores] (
    [id_proveedor] INT IDENTITY(1,1) NOT NULL,
    [razon_social] NVARCHAR(150) NOT NULL,
    [nombre_comercial] NVARCHAR(100) NULL,
    [rfc] NVARCHAR(13) NOT NULL,
    [tipo_proveedor] NVARCHAR(20) NOT NULL CONSTRAINT [CK_proveedores_tipo_proveedor] CHECK (tipo_proveedor IN ('refacciones','herramienta','servicios_externos','consumibles')),
    [dias_credito] SMALLINT NOT NULL CONSTRAINT [DF_proveedores_dias_credito] DEFAULT 0 CONSTRAINT [CK_proveedores_dias_credito] CHECK (dias_credito >= 0),
    [limite_credito] DECIMAL(12,2) NOT NULL CONSTRAINT [DF_proveedores_limite_credito] DEFAULT 0 CONSTRAINT [CK_proveedores_limite_credito] CHECK (limite_credito >= 0),
    [calificacion] DECIMAL(3,2) NULL CONSTRAINT [CK_proveedores_calificacion] CHECK (calificacion BETWEEN 0 AND 5),
    [direccion_fiscal] NVARCHAR(250) NULL,
    [estatus] NVARCHAR(15) NOT NULL CONSTRAINT [DF_proveedores_estatus] DEFAULT 'activo' CONSTRAINT [CK_proveedores_estatus] CHECK (estatus IN ('activo','suspendido','baja')),
    [fecha_alta] DATE NOT NULL CONSTRAINT [DF_proveedores_fecha_alta] DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT [uq_proveedores_rfc] UNIQUE ([rfc])
);
GO

-- Tabla 86: cajas | Modulo 9 | Maestra
CREATE TABLE [cajas] (
    [id_caja] INT IDENTITY(1,1) NOT NULL,
    [clave_caja] NVARCHAR(10) NOT NULL,
    [nombre_caja] NVARCHAR(50) NOT NULL,
    [ubicacion_fisica] NVARCHAR(60) NULL,
    [fondo_fijo] DECIMAL(12,2) NOT NULL CONSTRAINT [DF_cajas_fondo_fijo] DEFAULT 0 CONSTRAINT [CK_cajas_fondo_fijo] CHECK (fondo_fijo >= 0),
    [activa] BIT NOT NULL CONSTRAINT [DF_cajas_activa] DEFAULT 1,
    CONSTRAINT [uq_cajas_clave_caja] UNIQUE ([clave_caja])
);
GO

-- Tabla 88: metodos_pago | Modulo 9 | Catálogo
CREATE TABLE [metodos_pago] (
    [id_metodo_pago] INT IDENTITY(1,1) NOT NULL,
    [clave_metodo] NVARCHAR(10) NOT NULL,
    [nombre_metodo] NVARCHAR(40) NOT NULL,
    [clave_sat_forma_pago] CHAR(2) NOT NULL,
    [requiere_referencia] BIT NOT NULL CONSTRAINT [DF_metodos_pago_requiere_referencia] DEFAULT 0,
    [afecta_efectivo_caja] BIT NOT NULL CONSTRAINT [DF_metodos_pago_afecta_efectivo_caja] DEFAULT 0,
    [activo] BIT NOT NULL CONSTRAINT [DF_metodos_pago_activo] DEFAULT 1,
    CONSTRAINT [uq_metodos_pago_clave_metodo] UNIQUE ([clave_metodo])
);
GO

-- Tabla 93: impuestos | Modulo 9 | Catálogo
CREATE TABLE [impuestos] (
    [id_impuesto] INT IDENTITY(1,1) NOT NULL,
    [nombre_impuesto] NVARCHAR(30) NOT NULL,
    [clave_sat] CHAR(3) NOT NULL,
    [tipo_factor] NVARCHAR(10) NOT NULL CONSTRAINT [CK_impuestos_tipo_factor] CHECK (tipo_factor IN ('tasa','cuota','exento')),
    [tasa] DECIMAL(6,4) NOT NULL CONSTRAINT [CK_impuestos_tasa] CHECK (tasa >= 0),
    [aplica_a] NVARCHAR(15) NOT NULL CONSTRAINT [CK_impuestos_aplica_a] CHECK (aplica_a IN ('traslado','retencion')),
    [vigente_desde] DATE NOT NULL,
    [activo] BIT NOT NULL CONSTRAINT [DF_impuestos_activo] DEFAULT 1,
    CONSTRAINT [uq_impuestos_nombre_impuesto] UNIQUE ([nombre_impuesto])
);
GO

-- Tabla 5: rol_permiso | Modulo 1 | Intermedia o asociativa
CREATE TABLE [rol_permiso] (
    [id_rol] INT NOT NULL,
    [id_permiso] INT NOT NULL,
    [fecha_asignacion] DATETIME2(0) NOT NULL CONSTRAINT [DF_rol_permiso_fecha_asignacion] DEFAULT CURRENT_TIMESTAMP
);
GO

-- Tabla 10: empleados | Modulo 2 | Maestra
CREATE TABLE [empleados] (
    [id_empleado] INT IDENTITY(1,1) NOT NULL,
    [id_puesto] INT NOT NULL,
    [id_empleado_jefe] INT NULL,
    [numero_empleado] NVARCHAR(15) NOT NULL,
    [nombre] NVARCHAR(60) NOT NULL,
    [apellido_paterno] NVARCHAR(50) NOT NULL,
    [apellido_materno] NVARCHAR(50) NULL,
    [curp] CHAR(18) NOT NULL,
    [rfc] CHAR(13) NOT NULL,
    [nss] CHAR(11) NOT NULL,
    [fecha_nacimiento] DATE NOT NULL,
    [fecha_ingreso] DATE NOT NULL,
    [fecha_baja] DATE NULL,
    [salario_diario] DECIMAL(10,2) NOT NULL CONSTRAINT [CK_empleados_salario_diario] CHECK (salario_diario > 0),
    [correo_institucional] NVARCHAR(150) NULL,
    [telefono_movil] NVARCHAR(15) NULL,
    [estatus] NVARCHAR(10) NOT NULL CONSTRAINT [DF_empleados_estatus] DEFAULT 'activo' CONSTRAINT [CK_empleados_estatus] CHECK (estatus IN ('activo','baja','licencia')),
    CONSTRAINT [uq_empleados_rfc] UNIQUE ([rfc]),
    CONSTRAINT [uq_empleados_nss] UNIQUE ([nss]),
    CONSTRAINT [uq_empleados_numero_empleado] UNIQUE ([numero_empleado]),
    CONSTRAINT [uq_empleados_curp] UNIQUE ([curp])
);
GO

-- Tabla 20: contactos_cliente | Modulo 3 | Maestra
CREATE TABLE [contactos_cliente] (
    [id_contacto_cliente] INT IDENTITY(1,1) NOT NULL,
    [id_cliente] INT NOT NULL,
    [tipo_contacto] NVARCHAR(15) NOT NULL CONSTRAINT [CK_contactos_cliente_tipo_contacto] CHECK (tipo_contacto IN ('telefono','movil','correo','whatsapp')),
    [valor_contacto] NVARCHAR(150) NOT NULL,
    [nombre_contacto] NVARCHAR(100) NULL,
    [es_principal] BIT NOT NULL CONSTRAINT [DF_contactos_cliente_es_principal] DEFAULT 0,
    [acepta_notificaciones] BIT NOT NULL CONSTRAINT [DF_contactos_cliente_acepta_notificaciones] DEFAULT 1,
    CONSTRAINT [uq_contactos_cliente_cli_val] UNIQUE ([id_cliente], [valor_contacto])
);
GO

-- Tabla 21: direcciones_cliente | Modulo 3 | Maestra
CREATE TABLE [direcciones_cliente] (
    [id_direccion_cliente] INT IDENTITY(1,1) NOT NULL,
    [id_cliente] INT NOT NULL,
    [tipo_direccion] NVARCHAR(15) NOT NULL CONSTRAINT [CK_direcciones_cliente_tipo_direccion] CHECK (tipo_direccion IN ('fiscal','particular','entrega')),
    [calle] NVARCHAR(100) NOT NULL,
    [numero_exterior] NVARCHAR(10) NOT NULL,
    [numero_interior] NVARCHAR(10) NULL,
    [colonia] NVARCHAR(80) NOT NULL,
    [codigo_postal] CHAR(5) NOT NULL,
    [municipio] NVARCHAR(80) NOT NULL,
    [estado] NVARCHAR(60) NOT NULL,
    [es_principal] BIT NOT NULL CONSTRAINT [DF_direcciones_cliente_es_principal] DEFAULT 0
);
GO

-- Tabla 23: modelos_vehiculo | Modulo 3 | Maestra
CREATE TABLE [modelos_vehiculo] (
    [id_modelo] INT IDENTITY(1,1) NOT NULL,
    [id_marca] INT NOT NULL,
    [id_tipo_vehiculo] INT NOT NULL,
    [nombre_modelo] NVARCHAR(60) NOT NULL,
    [anio_inicio] SMALLINT NOT NULL CONSTRAINT [CK_modelos_vehiculo_anio_inicio] CHECK (anio_inicio >= 1950),
    [anio_fin] SMALLINT NULL,
    [tipo_combustible] NVARCHAR(15) NOT NULL CONSTRAINT [CK_modelos_vehiculo_tipo_combustible] CHECK (tipo_combustible IN ('gasolina','diesel','hibrido','electrico','gas_lp')),
    [cilindrada_cc] SMALLINT NULL CONSTRAINT [CK_modelos_vehiculo_cilindrada_cc] CHECK (cilindrada_cc > 0),
    [transmision] NVARCHAR(15) NOT NULL CONSTRAINT [CK_modelos_vehiculo_transmision] CHECK (transmision IN ('manual','automatica','cvt','dct')),
    CONSTRAINT [uq_modelos_vehiculo_mod] UNIQUE ([id_marca], [nombre_modelo], [anio_inicio])
);
GO

-- Tabla 52: catalogo_servicios | Modulo 6 | Catálogo
CREATE TABLE [catalogo_servicios] (
    [id_servicio] INT IDENTITY(1,1) NOT NULL,
    [id_especialidad] INT NULL,
    [id_impuesto] INT NOT NULL,
    [codigo_servicio] NVARCHAR(20) NOT NULL,
    [nombre_servicio] NVARCHAR(120) NOT NULL,
    [descripcion] NVARCHAR(300) NULL,
    [precio_base] DECIMAL(12,2) NOT NULL CONSTRAINT [CK_catalogo_servicios_precio_base] CHECK (precio_base >= 0),
    [horas_estandar] DECIMAL(5,2) NOT NULL CONSTRAINT [CK_catalogo_servicios_horas_estandar] CHECK (horas_estandar > 0),
    [garantia_dias] SMALLINT NOT NULL CONSTRAINT [DF_catalogo_servicios_garantia_dias] DEFAULT 0 CONSTRAINT [CK_catalogo_servicios_garantia_dias] CHECK (garantia_dias >= 0),
    [periodicidad_km] INT NULL,
    [activo] BIT NOT NULL CONSTRAINT [DF_catalogo_servicios_activo] DEFAULT 1,
    CONSTRAINT [uq_catalogo_servicios_codigo_servicio] UNIQUE ([codigo_servicio])
);
GO

-- Tabla 65: refacciones | Modulo 7 | Maestra
CREATE TABLE [refacciones] (
    [id_refaccion] INT IDENTITY(1,1) NOT NULL,
    [id_categoria_refaccion] INT NOT NULL,
    [id_unidad_medida] INT NOT NULL,
    [id_impuesto] INT NOT NULL,
    [sku] NVARCHAR(30) NOT NULL,
    [numero_parte_fabricante] NVARCHAR(40) NULL,
    [nombre_refaccion] NVARCHAR(150) NOT NULL,
    [fabricante] NVARCHAR(60) NULL,
    [costo_promedio] DECIMAL(12,2) NOT NULL CONSTRAINT [CK_refacciones_costo_promedio] CHECK (costo_promedio >= 0),
    [precio_venta] DECIMAL(12,2) NOT NULL CONSTRAINT [CK_refacciones_precio_venta] CHECK (precio_venta >= 0),
    [stock_minimo] DECIMAL(10,2) NOT NULL CONSTRAINT [DF_refacciones_stock_minimo] DEFAULT 0 CONSTRAINT [CK_refacciones_stock_minimo] CHECK (stock_minimo >= 0),
    [stock_maximo] DECIMAL(10,2) NOT NULL CONSTRAINT [DF_refacciones_stock_maximo] DEFAULT 0 CONSTRAINT [CK_refacciones_stock_maximo] CHECK (stock_maximo >= 0),
    [activo] BIT NOT NULL CONSTRAINT [DF_refacciones_activo] DEFAULT 1,
    CONSTRAINT [uq_refacciones_sku] UNIQUE ([sku])
);
GO

-- Tabla 78: contactos_proveedor | Modulo 8 | Maestra
CREATE TABLE [contactos_proveedor] (
    [id_contacto_proveedor] INT IDENTITY(1,1) NOT NULL,
    [id_proveedor] INT NOT NULL,
    [nombre_contacto] NVARCHAR(100) NOT NULL,
    [puesto] NVARCHAR(60) NULL,
    [telefono] NVARCHAR(15) NULL,
    [correo] NVARCHAR(150) NULL,
    [es_principal] BIT NOT NULL CONSTRAINT [DF_contactos_proveedor_es_principal] DEFAULT 0
);
GO

-- Tabla 1: usuarios | Modulo 1 | Maestra
CREATE TABLE [usuarios] (
    [id_usuario] INT IDENTITY(1,1) NOT NULL,
    [id_empleado] INT NULL,
    [nombre_usuario] NVARCHAR(50) NOT NULL CONSTRAINT [CK_usuarios_nombre_usuario] CHECK (nombre_usuario <> ''),
    [correo_electronico] NVARCHAR(150) NOT NULL,
    [contrasena_hash] NVARCHAR(255) NOT NULL,
    [algoritmo_hash] NVARCHAR(20) NOT NULL CONSTRAINT [DF_usuarios_algoritmo_hash] DEFAULT 'bcrypt' CONSTRAINT [CK_usuarios_algoritmo_hash] CHECK (algoritmo_hash IN ('bcrypt','argon2id','pbkdf2')),
    [intentos_fallidos] SMALLINT NOT NULL CONSTRAINT [DF_usuarios_intentos_fallidos] DEFAULT 0 CONSTRAINT [CK_usuarios_intentos_fallidos] CHECK (intentos_fallidos >= 0),
    [bloqueado_hasta] DATETIME2(0) NULL,
    [requiere_cambio_clave] BIT NOT NULL CONSTRAINT [DF_usuarios_requiere_cambio_clave] DEFAULT 0,
    [ultimo_acceso] DATETIME2(0) NULL,
    [activo] BIT NOT NULL CONSTRAINT [DF_usuarios_activo] DEFAULT 1,
    [fecha_creacion] DATETIME2(0) NOT NULL CONSTRAINT [DF_usuarios_fecha_creacion] DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT [uq_usuarios_correo_electronico] UNIQUE ([correo_electronico]),
    CONSTRAINT [uq_usuarios_nombre_usuario] UNIQUE ([nombre_usuario])
);
GO

-- Tabla 13: empleado_especialidad | Modulo 2 | Intermedia o asociativa
CREATE TABLE [empleado_especialidad] (
    [id_empleado] INT NOT NULL,
    [id_especialidad] INT NOT NULL,
    [nivel_dominio] NVARCHAR(15) NOT NULL CONSTRAINT [CK_empleado_especialidad_nivel_dominio] CHECK (nivel_dominio IN ('basico','intermedio','avanzado','experto')),
    [anios_experiencia] TINYINT NOT NULL CONSTRAINT [DF_empleado_especialidad_anios_experiencia] DEFAULT 0 CONSTRAINT [CK_empleado_especialidad_anios_experiencia] CHECK (anios_experiencia >= 0),
    [fecha_registro] DATE NOT NULL CONSTRAINT [DF_empleado_especialidad_fecha_registro] DEFAULT CURRENT_TIMESTAMP
);
GO

-- Tabla 15: horarios_empleado | Modulo 2 | Intermedia o asociativa
CREATE TABLE [horarios_empleado] (
    [id_horario_empleado] INT IDENTITY(1,1) NOT NULL,
    [id_empleado] INT NOT NULL,
    [id_turno] INT NOT NULL,
    [dia_semana] TINYINT NOT NULL CONSTRAINT [CK_horarios_empleado_dia_semana] CHECK (dia_semana BETWEEN 1 AND 7),
    [fecha_inicio_vigencia] DATE NOT NULL,
    [fecha_fin_vigencia] DATE NULL,
    CONSTRAINT [uq_horarios_empleado_horario] UNIQUE ([id_empleado], [dia_semana], [fecha_inicio_vigencia])
);
GO

-- Tabla 16: asistencias | Modulo 2 | Transaccional
CREATE TABLE [asistencias] (
    [id_asistencia] INT IDENTITY(1,1) NOT NULL,
    [id_empleado] INT NOT NULL,
    [fecha] DATE NOT NULL,
    [hora_entrada] TIME(0) NULL,
    [hora_salida] TIME(0) NULL,
    [minutos_retardo] SMALLINT NOT NULL CONSTRAINT [DF_asistencias_minutos_retardo] DEFAULT 0 CONSTRAINT [CK_asistencias_minutos_retardo] CHECK (minutos_retardo >= 0),
    [estatus] NVARCHAR(15) NOT NULL CONSTRAINT [CK_asistencias_estatus] CHECK (estatus IN ('presente','retardo','falta','justificada','descanso')),
    [observaciones] NVARCHAR(200) NULL,
    CONSTRAINT [uq_asistencias_asis] UNIQUE ([id_empleado], [fecha])
);
GO

-- Tabla 17: vacaciones_empleado | Modulo 2 | Transaccional
CREATE TABLE [vacaciones_empleado] (
    [id_vacacion] INT IDENTITY(1,1) NOT NULL,
    [id_empleado] INT NOT NULL,
    [id_empleado_autoriza] INT NULL,
    [tipo_ausencia] NVARCHAR(15) NOT NULL CONSTRAINT [CK_vacaciones_empleado_tipo_ausencia] CHECK (tipo_ausencia IN ('vacaciones','permiso','incapacidad')),
    [fecha_inicio] DATE NOT NULL,
    [fecha_fin] DATE NOT NULL,
    [dias_habiles] SMALLINT NOT NULL CONSTRAINT [CK_vacaciones_empleado_dias_habiles] CHECK (dias_habiles > 0),
    [estatus] NVARCHAR(15) NOT NULL CONSTRAINT [DF_vacaciones_empleado_estatus] DEFAULT 'solicitada' CONSTRAINT [CK_vacaciones_empleado_estatus] CHECK (estatus IN ('solicitada','aprobada','rechazada','cancelada')),
    [motivo] NVARCHAR(200) NULL,
    [fecha_solicitud] DATETIME2(0) NOT NULL CONSTRAINT [DF_vacaciones_empleado_fecha_solicitud] DEFAULT CURRENT_TIMESTAMP
);
GO

-- Tabla 18: certificaciones_empleado | Modulo 2 | Transaccional
CREATE TABLE [certificaciones_empleado] (
    [id_certificacion] INT IDENTITY(1,1) NOT NULL,
    [id_empleado] INT NOT NULL,
    [id_especialidad] INT NULL,
    [nombre_certificacion] NVARCHAR(100) NOT NULL,
    [entidad_emisora] NVARCHAR(100) NOT NULL,
    [folio] NVARCHAR(40) NULL,
    [fecha_emision] DATE NOT NULL,
    [fecha_vencimiento] DATE NULL,
    [archivo_url] NVARCHAR(300) NULL
);
GO

-- Tabla 25: vehiculos | Modulo 3 | Maestra
CREATE TABLE [vehiculos] (
    [id_vehiculo] INT IDENTITY(1,1) NOT NULL,
    [id_modelo] INT NOT NULL,
    [vin] CHAR(17) NOT NULL,
    [placas] NVARCHAR(10) NULL,
    [anio_modelo] SMALLINT NOT NULL CONSTRAINT [CK_vehiculos_anio_modelo] CHECK (anio_modelo >= 1950),
    [color] NVARCHAR(30) NOT NULL,
    [numero_motor] NVARCHAR(25) NULL,
    [fecha_registro] DATETIME2(0) NOT NULL CONSTRAINT [DF_vehiculos_fecha_registro] DEFAULT CURRENT_TIMESTAMP,
    [activo] BIT NOT NULL CONSTRAINT [DF_vehiculos_activo] DEFAULT 1,
    CONSTRAINT [uq_vehiculos_vin] UNIQUE ([vin])
);
GO

-- Tabla 58: checklist_reparacion | Modulo 6 | Catálogo
CREATE TABLE [checklist_reparacion] (
    [id_checklist_item] INT IDENTITY(1,1) NOT NULL,
    [id_servicio] INT NULL,
    [clave_punto] NVARCHAR(20) NOT NULL,
    [descripcion_punto] NVARCHAR(200) NOT NULL,
    [tipo_verificacion] NVARCHAR(15) NOT NULL CONSTRAINT [CK_checklist_reparacion_tipo_verificacion] CHECK (tipo_verificacion IN ('visual','medicion','funcional')),
    [valor_esperado] NVARCHAR(80) NOT NULL,
    [es_critico] BIT NOT NULL CONSTRAINT [DF_checklist_reparacion_es_critico] DEFAULT 0,
    [activo] BIT NOT NULL CONSTRAINT [DF_checklist_reparacion_activo] DEFAULT 1,
    CONSTRAINT [uq_checklist_reparacion_clave_punto] UNIQUE ([clave_punto])
);
GO

-- Tabla 66: almacenes | Modulo 7 | Maestra
CREATE TABLE [almacenes] (
    [id_almacen] INT IDENTITY(1,1) NOT NULL,
    [id_empleado_responsable] INT NOT NULL,
    [clave_almacen] NVARCHAR(10) NOT NULL,
    [nombre_almacen] NVARCHAR(60) NOT NULL,
    [tipo_almacen] NVARCHAR(15) NOT NULL CONSTRAINT [CK_almacenes_tipo_almacen] CHECK (tipo_almacen IN ('general','herramienta','consigna','obsoleto')),
    [direccion_fisica] NVARCHAR(150) NULL,
    [activo] BIT NOT NULL CONSTRAINT [DF_almacenes_activo] DEFAULT 1,
    CONSTRAINT [uq_almacenes_clave_almacen] UNIQUE ([clave_almacen])
);
GO

-- Tabla 87: turnos_caja | Modulo 9 | Transaccional
CREATE TABLE [turnos_caja] (
    [id_turno_caja] INT IDENTITY(1,1) NOT NULL,
    [id_caja] INT NOT NULL,
    [id_empleado_cajero] INT NOT NULL,
    [fecha_apertura] DATETIME2(0) NOT NULL CONSTRAINT [DF_turnos_caja_fecha_apertura] DEFAULT CURRENT_TIMESTAMP,
    [fecha_cierre] DATETIME2(0) NULL,
    [fondo_inicial] DECIMAL(12,2) NOT NULL CONSTRAINT [CK_turnos_caja_fondo_inicial] CHECK (fondo_inicial >= 0),
    [efectivo_declarado_cierre] DECIMAL(12,2) NULL CONSTRAINT [CK_turnos_caja_efectivo_declarado_cierre] CHECK (efectivo_declarado_cierre >= 0),
    [estatus] NVARCHAR(15) NOT NULL CONSTRAINT [DF_turnos_caja_estatus] DEFAULT 'abierto' CONSTRAINT [CK_turnos_caja_estatus] CHECK (estatus IN ('abierto','cerrado','arqueado'))
);
GO

-- Tabla 4: usuario_rol | Modulo 1 | Intermedia o asociativa
CREATE TABLE [usuario_rol] (
    [id_usuario] INT NOT NULL,
    [id_rol] INT NOT NULL,
    [fecha_asignacion] DATETIME2(0) NOT NULL CONSTRAINT [DF_usuario_rol_fecha_asignacion] DEFAULT CURRENT_TIMESTAMP,
    [id_usuario_asigno] INT NOT NULL
);
GO

-- Tabla 6: sesiones | Modulo 1 | Transaccional
CREATE TABLE [sesiones] (
    [id_sesion] BIGINT IDENTITY(1,1) NOT NULL,
    [id_usuario] INT NOT NULL,
    [token_hash] CHAR(64) NOT NULL,
    [direccion_ip] NVARCHAR(45) NOT NULL,
    [agente_usuario] NVARCHAR(250) NULL,
    [fecha_inicio] DATETIME2(0) NOT NULL CONSTRAINT [DF_sesiones_fecha_inicio] DEFAULT CURRENT_TIMESTAMP,
    [fecha_expiracion] DATETIME2(0) NOT NULL,
    [fecha_cierre] DATETIME2(0) NULL,
    [motivo_cierre] NVARCHAR(20) NULL CONSTRAINT [CK_sesiones_motivo_cierre] CHECK (motivo_cierre IN ('logout','expiracion','revocada','bloqueo')),
    CONSTRAINT [uq_sesiones_token_hash] UNIQUE ([token_hash])
);
GO

-- Tabla 7: intentos_acceso | Modulo 1 | Bitácora o historial
CREATE TABLE [intentos_acceso] (
    [id_intento] BIGINT IDENTITY(1,1) NOT NULL,
    [id_usuario] INT NULL,
    [nombre_usuario_intentado] NVARCHAR(50) NOT NULL,
    [direccion_ip] NVARCHAR(45) NOT NULL,
    [resultado] NVARCHAR(25) NOT NULL CONSTRAINT [CK_intentos_acceso_resultado] CHECK (resultado IN ('exitoso','credenciales_invalidas','cuenta_bloqueada','usuario_inexistente')),
    [fecha_intento] DATETIME2(0) NOT NULL CONSTRAINT [DF_intentos_acceso_fecha_intento] DEFAULT CURRENT_TIMESTAMP
);
GO

-- Tabla 9: bitacora_cambios | Modulo 1 | Bitácora o historial
CREATE TABLE [bitacora_cambios] (
    [id_bitacora_cambio] BIGINT IDENTITY(1,1) NOT NULL,
    [id_usuario] INT NOT NULL,
    [tabla_afectada] NVARCHAR(64) NOT NULL,
    [id_registro] NVARCHAR(40) NOT NULL,
    [accion] NVARCHAR(10) NOT NULL CONSTRAINT [CK_bitacora_cambios_accion] CHECK (accion IN ('INSERT','UPDATE','DELETE')),
    [valores_anteriores] NVARCHAR(MAX) NULL,
    [valores_nuevos] NVARCHAR(MAX) NULL,
    [direccion_ip] NVARCHAR(45) NULL,
    [fecha_cambio] DATETIME2(0) NOT NULL CONSTRAINT [DF_bitacora_cambios_fecha_cambio] DEFAULT CURRENT_TIMESTAMP
);
GO

-- Tabla 26: historial_propietarios | Modulo 3 | Bitácora o historial
CREATE TABLE [historial_propietarios] (
    [id_historial_propietario] INT IDENTITY(1,1) NOT NULL,
    [id_vehiculo] INT NOT NULL,
    [id_cliente] INT NOT NULL,
    [fecha_inicio] DATE NOT NULL,
    [fecha_fin] DATE NULL,
    [motivo_cambio] NVARCHAR(20) NOT NULL CONSTRAINT [CK_historial_propietarios_motivo_cambio] CHECK (motivo_cambio IN ('alta_inicial','compra','venta','herencia','donacion')),
    [documento_acreditacion] NVARCHAR(60) NULL,
    CONSTRAINT [uq_historial_propietarios_prop] UNIQUE ([id_vehiculo], [fecha_inicio])
);
GO

-- Tabla 27: documentos_vehiculo | Modulo 3 | Maestra
CREATE TABLE [documentos_vehiculo] (
    [id_documento_vehiculo] INT IDENTITY(1,1) NOT NULL,
    [id_vehiculo] INT NOT NULL,
    [id_usuario_registro] INT NOT NULL,
    [tipo_documento] NVARCHAR(30) NOT NULL CONSTRAINT [CK_documentos_vehiculo_tipo_documento] CHECK (tipo_documento IN ('tarjeta_circulacion','poliza_seguro','factura_origen','verificacion','otro')),
    [numero_documento] NVARCHAR(40) NULL,
    [fecha_emision] DATE NULL,
    [fecha_vencimiento] DATE NULL,
    [archivo_url] NVARCHAR(300) NOT NULL
);
GO

-- Tabla 29: citas | Modulo 4 | Transaccional
CREATE TABLE [citas] (
    [id_cita] INT IDENTITY(1,1) NOT NULL,
    [id_cliente] INT NOT NULL,
    [id_vehiculo] INT NOT NULL,
    [id_empleado_asesor] INT NULL,
    [fecha_hora_programada] DATETIME2(0) NOT NULL,
    [duracion_estimada_min] SMALLINT NOT NULL CONSTRAINT [CK_citas_duracion_estimada_min] CHECK (duracion_estimada_min > 0),
    [canal] NVARCHAR(15) NOT NULL CONSTRAINT [CK_citas_canal] CHECK (canal IN ('telefono','presencial','web','whatsapp')),
    [motivo_visita] NVARCHAR(250) NOT NULL,
    [estatus] NVARCHAR(15) NOT NULL CONSTRAINT [DF_citas_estatus] DEFAULT 'programada' CONSTRAINT [CK_citas_estatus] CHECK (estatus IN ('programada','confirmada','cancelada','atendida','no_asistio')),
    [motivo_cancelacion] NVARCHAR(200) NULL,
    [fecha_creacion] DATETIME2(0) NOT NULL CONSTRAINT [DF_citas_fecha_creacion] DEFAULT CURRENT_TIMESTAMP
);
GO

-- Tabla 67: ubicaciones_almacen | Modulo 7 | Maestra
CREATE TABLE [ubicaciones_almacen] (
    [id_ubicacion] INT IDENTITY(1,1) NOT NULL,
    [id_almacen] INT NOT NULL,
    [codigo_ubicacion] NVARCHAR(20) NOT NULL,
    [pasillo] NVARCHAR(10) NULL,
    [estante] NVARCHAR(10) NULL,
    [nivel] NVARCHAR(10) NULL,
    [capacidad_maxima] DECIMAL(10,2) NULL CONSTRAINT [CK_ubicaciones_almacen_capacidad_maxima] CHECK (capacidad_maxima > 0),
    CONSTRAINT [uq_ubicaciones_almacen_ubi] UNIQUE ([id_almacen], [codigo_ubicacion])
);
GO

-- Tabla 75: ajustes_inventario | Modulo 7 | Transaccional
CREATE TABLE [ajustes_inventario] (
    [id_ajuste] INT IDENTITY(1,1) NOT NULL,
    [id_almacen] INT NOT NULL,
    [id_empleado_responsable] INT NOT NULL,
    [id_empleado_autoriza] INT NULL,
    [tipo_ajuste] NVARCHAR(20) NOT NULL CONSTRAINT [CK_ajustes_inventario_tipo_ajuste] CHECK (tipo_ajuste IN ('conteo_fisico','merma','danio','correccion','caducidad')),
    [motivo] NVARCHAR(300) NOT NULL,
    [estatus] NVARCHAR(15) NOT NULL CONSTRAINT [DF_ajustes_inventario_estatus] DEFAULT 'borrador' CONSTRAINT [CK_ajustes_inventario_estatus] CHECK (estatus IN ('borrador','aplicado','cancelado')),
    [fecha_ajuste] DATETIME2(0) NOT NULL CONSTRAINT [DF_ajustes_inventario_fecha_ajuste] DEFAULT CURRENT_TIMESTAMP
);
GO

-- Tabla 8: bitacora_acceso | Modulo 1 | Bitácora o historial
CREATE TABLE [bitacora_acceso] (
    [id_bitacora_acceso] BIGINT IDENTITY(1,1) NOT NULL,
    [id_usuario] INT NOT NULL,
    [id_sesion] BIGINT NULL,
    [evento] NVARCHAR(30) NOT NULL CONSTRAINT [CK_bitacora_acceso_evento] CHECK (evento IN ('login','logout','acceso_denegado','cambio_clave','consulta_dato_personal','exportacion')),
    [modulo_accedido] NVARCHAR(60) NOT NULL,
    [direccion_ip] NVARCHAR(45) NOT NULL,
    [fecha_evento] DATETIME2(0) NOT NULL CONSTRAINT [DF_bitacora_acceso_fecha_evento] DEFAULT CURRENT_TIMESTAMP,
    [detalle] NVARCHAR(300) NULL
);
GO

-- Tabla 30: cita_servicios | Modulo 4 | Intermedia o asociativa
CREATE TABLE [cita_servicios] (
    [id_cita] INT NOT NULL,
    [id_servicio] INT NOT NULL,
    [observaciones] NVARCHAR(200) NULL
);
GO

-- Tabla 31: recepciones | Modulo 4 | Transaccional
CREATE TABLE [recepciones] (
    [id_recepcion] INT IDENTITY(1,1) NOT NULL,
    [id_cita] INT NULL,
    [id_vehiculo] INT NOT NULL,
    [id_cliente] INT NOT NULL,
    [id_empleado_recepciona] INT NOT NULL,
    [folio_recepcion] NVARCHAR(20) NOT NULL,
    [fecha_hora_recepcion] DATETIME2(0) NOT NULL CONSTRAINT [DF_recepciones_fecha_hora_recepcion] DEFAULT CURRENT_TIMESTAMP,
    [nivel_combustible] NVARCHAR(10) NOT NULL CONSTRAINT [CK_recepciones_nivel_combustible] CHECK (nivel_combustible IN ('vacio','1/4','1/2','3/4','lleno')),
    [motivo_ingreso] NVARCHAR(300) NOT NULL,
    [objetos_personales] NVARCHAR(300) NULL,
    [estatus] NVARCHAR(15) NOT NULL CONSTRAINT [DF_recepciones_estatus] DEFAULT 'abierta' CONSTRAINT [CK_recepciones_estatus] CHECK (estatus IN ('abierta','cerrada','cancelada')),
    CONSTRAINT [uq_recepciones_folio_recepcion] UNIQUE ([folio_recepcion])
);
GO

-- Tabla 68: existencias | Modulo 7 | Transaccional
CREATE TABLE [existencias] (
    [id_existencia] INT IDENTITY(1,1) NOT NULL,
    [id_refaccion] INT NOT NULL,
    [id_ubicacion] INT NOT NULL,
    [cantidad_disponible] DECIMAL(12,3) NOT NULL CONSTRAINT [DF_existencias_cantidad_disponible] DEFAULT 0 CONSTRAINT [CK_existencias_cantidad_disponible] CHECK (cantidad_disponible >= 0),
    [cantidad_reservada] DECIMAL(12,3) NOT NULL CONSTRAINT [DF_existencias_cantidad_reservada] DEFAULT 0 CONSTRAINT [CK_existencias_cantidad_reservada] CHECK (cantidad_reservada >= 0),
    [fecha_ultimo_movimiento] DATETIME2(0) NULL,
    CONSTRAINT [uq_existencias_ex] UNIQUE ([id_refaccion], [id_ubicacion])
);
GO

-- Tabla 76: detalle_ajuste | Modulo 7 | Transaccional
CREATE TABLE [detalle_ajuste] (
    [id_detalle_ajuste] INT IDENTITY(1,1) NOT NULL,
    [id_ajuste] INT NOT NULL,
    [id_refaccion] INT NOT NULL,
    [id_ubicacion] INT NOT NULL,
    [cantidad_sistema] DECIMAL(12,3) NOT NULL CONSTRAINT [CK_detalle_ajuste_cantidad_sistema] CHECK (cantidad_sistema >= 0),
    [cantidad_fisica] DECIMAL(12,3) NOT NULL CONSTRAINT [CK_detalle_ajuste_cantidad_fisica] CHECK (cantidad_fisica >= 0),
    [costo_unitario] DECIMAL(12,2) NOT NULL CONSTRAINT [CK_detalle_ajuste_costo_unitario] CHECK (costo_unitario >= 0),
    CONSTRAINT [uq_detalle_ajuste_da] UNIQUE ([id_ajuste], [id_refaccion], [id_ubicacion])
);
GO

-- Tabla 28: historial_kilometraje | Modulo 3 | Bitácora o historial
CREATE TABLE [historial_kilometraje] (
    [id_historial_km] INT IDENTITY(1,1) NOT NULL,
    [id_vehiculo] INT NOT NULL,
    [id_recepcion] INT NULL,
    [kilometraje] INT NOT NULL CONSTRAINT [CK_historial_kilometraje_kilometraje] CHECK (kilometraje >= 0),
    [fecha_lectura] DATETIME2(0) NOT NULL,
    [fuente] NVARCHAR(15) NOT NULL CONSTRAINT [CK_historial_kilometraje_fuente] CHECK (fuente IN ('recepcion','cita','mantenimiento','manual'))
);
GO

-- Tabla 32: inspecciones | Modulo 4 | Transaccional
CREATE TABLE [inspecciones] (
    [id_inspeccion] INT IDENTITY(1,1) NOT NULL,
    [id_recepcion] INT NOT NULL,
    [id_empleado_inspector] INT NOT NULL,
    [fecha_hora_inicio] DATETIME2(0) NOT NULL CONSTRAINT [DF_inspecciones_fecha_hora_inicio] DEFAULT CURRENT_TIMESTAMP,
    [fecha_hora_fin] DATETIME2(0) NULL,
    [estatus] NVARCHAR(15) NOT NULL CONSTRAINT [DF_inspecciones_estatus] DEFAULT 'en_proceso' CONSTRAINT [CK_inspecciones_estatus] CHECK (estatus IN ('en_proceso','completada')),
    [observaciones_generales] NVARCHAR(500) NULL
);
GO

-- Tabla 36: ordenes_trabajo | Modulo 4 | Transaccional
CREATE TABLE [ordenes_trabajo] (
    [id_orden_trabajo] INT IDENTITY(1,1) NOT NULL,
    [id_recepcion] INT NOT NULL,
    [id_estado_orden] INT NOT NULL,
    [id_empleado_asesor] INT NOT NULL,
    [folio_orden] NVARCHAR(20) NOT NULL,
    [tipo_orden] NVARCHAR(15) NOT NULL CONSTRAINT [CK_ordenes_trabajo_tipo_orden] CHECK (tipo_orden IN ('correctivo','preventivo','garantia','siniestro')),
    [prioridad] NVARCHAR(10) NOT NULL CONSTRAINT [DF_ordenes_trabajo_prioridad] DEFAULT 'normal' CONSTRAINT [CK_ordenes_trabajo_prioridad] CHECK (prioridad IN ('baja','normal','alta','urgente')),
    [fecha_apertura] DATETIME2(0) NOT NULL CONSTRAINT [DF_ordenes_trabajo_fecha_apertura] DEFAULT CURRENT_TIMESTAMP,
    [fecha_promesa_entrega] DATETIME2(0) NULL,
    [fecha_cierre] DATETIME2(0) NULL,
    CONSTRAINT [uq_ordenes_trabajo_id_recepcion] UNIQUE ([id_recepcion]),
    CONSTRAINT [uq_ordenes_trabajo_folio_orden] UNIQUE ([folio_orden])
);
GO

-- Tabla 34: inspeccion_resultados | Modulo 4 | Transaccional
CREATE TABLE [inspeccion_resultados] (
    [id_inspeccion_resultado] INT IDENTITY(1,1) NOT NULL,
    [id_inspeccion] INT NOT NULL,
    [id_inspeccion_item] INT NOT NULL,
    [condicion] NVARCHAR(15) NOT NULL CONSTRAINT [CK_inspeccion_resultados_condicion] CHECK (condicion IN ('bueno','regular','malo','no_aplica')),
    [observacion] NVARCHAR(250) NULL,
    [requiere_atencion] BIT NOT NULL CONSTRAINT [DF_inspeccion_resultados_requiere_atencion] DEFAULT 0,
    CONSTRAINT [uq_inspeccion_resultados_insp] UNIQUE ([id_inspeccion], [id_inspeccion_item])
);
GO

-- Tabla 38: historial_estado_orden | Modulo 4 | Bitácora o historial
CREATE TABLE [historial_estado_orden] (
    [id_historial_estado] INT IDENTITY(1,1) NOT NULL,
    [id_orden_trabajo] INT NOT NULL,
    [id_estado_anterior] INT NULL,
    [id_estado_nuevo] INT NOT NULL,
    [id_usuario] INT NOT NULL,
    [fecha_cambio] DATETIME2(0) NOT NULL CONSTRAINT [DF_historial_estado_orden_fecha_cambio] DEFAULT CURRENT_TIMESTAMP,
    [comentario] NVARCHAR(250) NULL
);
GO

-- Tabla 39: asignaciones_orden | Modulo 4 | Intermedia o asociativa
CREATE TABLE [asignaciones_orden] (
    [id_asignacion_orden] INT IDENTITY(1,1) NOT NULL,
    [id_orden_trabajo] INT NOT NULL,
    [id_empleado] INT NOT NULL,
    [rol_asignacion] NVARCHAR(20) NOT NULL CONSTRAINT [CK_asignaciones_orden_rol_asignacion] CHECK (rol_asignacion IN ('asesor','tecnico_lider','tecnico_apoyo','calidad')),
    [fecha_asignacion] DATETIME2(0) NOT NULL CONSTRAINT [DF_asignaciones_orden_fecha_asignacion] DEFAULT CURRENT_TIMESTAMP,
    [fecha_liberacion] DATETIME2(0) NULL,
    CONSTRAINT [uq_asignaciones_orden_asig] UNIQUE ([id_orden_trabajo], [id_empleado], [rol_asignacion])
);
GO

-- Tabla 40: autorizaciones_cliente | Modulo 4 | Transaccional
CREATE TABLE [autorizaciones_cliente] (
    [id_autorizacion_cliente] INT IDENTITY(1,1) NOT NULL,
    [id_orden_trabajo] INT NOT NULL,
    [tipo_autorizacion] NVARCHAR(25) NOT NULL CONSTRAINT [CK_autorizaciones_cliente_tipo_autorizacion] CHECK (tipo_autorizacion IN ('ingreso_vehiculo','prueba_manejo','trabajos_adicionales','cotizacion','entrega','aviso_privacidad')),
    [nombre_autoriza] NVARCHAR(100) NULL,
    [medio] NVARCHAR(15) NOT NULL CONSTRAINT [CK_autorizaciones_cliente_medio] CHECK (medio IN ('presencial','telefono','whatsapp','correo','firma_digital')),
    [estatus] NVARCHAR(15) NOT NULL CONSTRAINT [DF_autorizaciones_cliente_estatus] DEFAULT 'pendiente' CONSTRAINT [CK_autorizaciones_cliente_estatus] CHECK (estatus IN ('pendiente','otorgada','rechazada')),
    [fecha_solicitud] DATETIME2(0) NOT NULL CONSTRAINT [DF_autorizaciones_cliente_fecha_solicitud] DEFAULT CURRENT_TIMESTAMP,
    [fecha_respuesta] DATETIME2(0) NULL,
    [comentario] NVARCHAR(300) NULL
);
GO

-- Tabla 43: diagnosticos | Modulo 5 | Transaccional
CREATE TABLE [diagnosticos] (
    [id_diagnostico] INT IDENTITY(1,1) NOT NULL,
    [id_orden_trabajo] INT NOT NULL,
    [id_empleado_tecnico] INT NOT NULL,
    [fecha_hora_inicio] DATETIME2(0) NOT NULL CONSTRAINT [DF_diagnosticos_fecha_hora_inicio] DEFAULT CURRENT_TIMESTAMP,
    [fecha_hora_fin] DATETIME2(0) NULL,
    [sintoma_confirmado] NVARCHAR(500) NOT NULL,
    [conclusion] NVARCHAR(MAX) NULL,
    [requiere_reparacion] BIT NOT NULL CONSTRAINT [DF_diagnosticos_requiere_reparacion] DEFAULT 1,
    [estatus] NVARCHAR(15) NOT NULL CONSTRAINT [DF_diagnosticos_estatus] DEFAULT 'en_proceso' CONSTRAINT [CK_diagnosticos_estatus] CHECK (estatus IN ('en_proceso','concluido','cancelado'))
);
GO

-- Tabla 61: pruebas_calidad | Modulo 6 | Transaccional
CREATE TABLE [pruebas_calidad] (
    [id_prueba_calidad] INT IDENTITY(1,1) NOT NULL,
    [id_orden_trabajo] INT NOT NULL,
    [id_empleado_calidad] INT NOT NULL,
    [tipo_prueba] NVARCHAR(20) NOT NULL CONSTRAINT [CK_pruebas_calidad_tipo_prueba] CHECK (tipo_prueba IN ('ruta','frenos','alineacion','fugas','electronica','limpieza')),
    [kilometros_recorridos] DECIMAL(6,1) NULL CONSTRAINT [CK_pruebas_calidad_kilometros_recorridos] CHECK (kilometros_recorridos >= 0),
    [resultado] NVARCHAR(15) NOT NULL CONSTRAINT [CK_pruebas_calidad_resultado] CHECK (resultado IN ('aprobada','reprobada','condicionada')),
    [requiere_retrabajo] BIT NOT NULL CONSTRAINT [DF_pruebas_calidad_requiere_retrabajo] DEFAULT 0,
    [observaciones] NVARCHAR(300) NULL,
    [fecha_prueba] DATETIME2(0) NOT NULL CONSTRAINT [DF_pruebas_calidad_fecha_prueba] DEFAULT CURRENT_TIMESTAMP
);
GO

-- Tabla 71: reservas_refacciones | Modulo 7 | Transaccional
CREATE TABLE [reservas_refacciones] (
    [id_reserva] INT IDENTITY(1,1) NOT NULL,
    [id_orden_trabajo] INT NOT NULL,
    [id_almacen] INT NOT NULL,
    [id_empleado_solicita] INT NOT NULL,
    [fecha_reserva] DATETIME2(0) NOT NULL CONSTRAINT [DF_reservas_refacciones_fecha_reserva] DEFAULT CURRENT_TIMESTAMP,
    [fecha_vencimiento] DATETIME2(0) NULL,
    [estatus] NVARCHAR(20) NOT NULL CONSTRAINT [DF_reservas_refacciones_estatus] DEFAULT 'activa' CONSTRAINT [CK_reservas_refacciones_estatus] CHECK (estatus IN ('activa','surtida_parcial','surtida','cancelada','vencida'))
);
GO

-- Tabla 73: requisiciones_refacciones | Modulo 7 | Transaccional
CREATE TABLE [requisiciones_refacciones] (
    [id_requisicion] INT IDENTITY(1,1) NOT NULL,
    [id_orden_trabajo] INT NULL,
    [id_empleado_solicita] INT NOT NULL,
    [id_empleado_autoriza] INT NULL,
    [folio_requisicion] NVARCHAR(20) NOT NULL,
    [prioridad] NVARCHAR(10) NOT NULL CONSTRAINT [CK_requisiciones_refacciones_prioridad] CHECK (prioridad IN ('baja','normal','alta','urgente')),
    [estatus] NVARCHAR(15) NOT NULL CONSTRAINT [DF_requisiciones_refacciones_estatus] DEFAULT 'solicitada' CONSTRAINT [CK_requisiciones_refacciones_estatus] CHECK (estatus IN ('solicitada','autorizada','rechazada','en_compra','atendida')),
    [justificacion] NVARCHAR(300) NULL,
    [fecha_solicitud] DATETIME2(0) NOT NULL CONSTRAINT [DF_requisiciones_refacciones_fecha_solicitud] DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT [uq_requisiciones_refacciones_folio_requisicion] UNIQUE ([folio_requisicion])
);
GO

-- Tabla 91: facturas | Modulo 9 | Transaccional
CREATE TABLE [facturas] (
    [id_factura] INT IDENTITY(1,1) NOT NULL,
    [id_cliente] INT NOT NULL,
    [id_orden_trabajo] INT NOT NULL,
    [id_empleado_emite] INT NOT NULL,
    [uuid_cfdi] CHAR(36) NULL,
    [serie] NVARCHAR(10) NOT NULL,
    [folio] INT NOT NULL,
    [uso_cfdi] CHAR(3) NOT NULL,
    [metodo_pago_sat] CHAR(3) NOT NULL CONSTRAINT [CK_facturas_metodo_pago_sat] CHECK (metodo_pago_sat IN ('PUE','PPD')),
    [moneda] CHAR(3) NOT NULL CONSTRAINT [DF_facturas_moneda] DEFAULT 'MXN',
    [tipo_cambio] DECIMAL(10,4) NULL CONSTRAINT [CK_facturas_tipo_cambio] CHECK (tipo_cambio > 0),
    [subtotal] DECIMAL(14,2) NOT NULL CONSTRAINT [CK_facturas_subtotal] CHECK (subtotal >= 0),
    [descuento] DECIMAL(14,2) NOT NULL CONSTRAINT [DF_facturas_descuento] DEFAULT 0,
    [impuestos_trasladados] DECIMAL(14,2) NOT NULL CONSTRAINT [DF_facturas_impuestos_trasladados] DEFAULT 0,
    [total] DECIMAL(14,2) NOT NULL CONSTRAINT [CK_facturas_total] CHECK (total >= 0),
    [estatus] NVARCHAR(15) NOT NULL CONSTRAINT [DF_facturas_estatus] DEFAULT 'borrador' CONSTRAINT [CK_facturas_estatus] CHECK (estatus IN ('borrador','timbrada','cancelada')),
    [fecha_emision] DATETIME2(0) NOT NULL CONSTRAINT [DF_facturas_fecha_emision] DEFAULT CURRENT_TIMESTAMP,
    [fecha_timbrado] DATETIME2(0) NULL,
    CONSTRAINT [uq_facturas_sf] UNIQUE ([serie], [folio])
);
GO

-- Tabla 99: encuestas_satisfaccion | Modulo 10 | Transaccional
CREATE TABLE [encuestas_satisfaccion] (
    [id_encuesta] INT IDENTITY(1,1) NOT NULL,
    [id_orden_trabajo] INT NOT NULL,
    [id_cliente] INT NOT NULL,
    [calificacion_general] TINYINT NULL CONSTRAINT [CK_encuestas_satisfaccion_calificacion_general] CHECK (calificacion_general BETWEEN 0 AND 10),
    [calificacion_atencion] TINYINT NULL CONSTRAINT [CK_encuestas_satisfaccion_calificacion_atencion] CHECK (calificacion_atencion BETWEEN 1 AND 5),
    [calificacion_calidad] TINYINT NULL CONSTRAINT [CK_encuestas_satisfaccion_calificacion_calidad] CHECK (calificacion_calidad BETWEEN 1 AND 5),
    [calificacion_tiempo] TINYINT NULL CONSTRAINT [CK_encuestas_satisfaccion_calificacion_tiempo] CHECK (calificacion_tiempo BETWEEN 1 AND 5),
    [comentarios] NVARCHAR(1000) NULL,
    [fecha_envio] DATETIME2(0) NOT NULL CONSTRAINT [DF_encuestas_satisfaccion_fecha_envio] DEFAULT CURRENT_TIMESTAMP,
    [fecha_respuesta] DATETIME2(0) NULL,
    CONSTRAINT [uq_encuestas_satisfaccion_id_orden_trabajo] UNIQUE ([id_orden_trabajo])
);
GO

-- Tabla 35: evidencias | Modulo 4 | Transaccional
CREATE TABLE [evidencias] (
    [id_evidencia] INT IDENTITY(1,1) NOT NULL,
    [id_recepcion] INT NOT NULL,
    [id_inspeccion_resultado] INT NULL,
    [id_orden_trabajo] INT NULL,
    [id_usuario_captura] INT NOT NULL,
    [tipo_archivo] NVARCHAR(10) NOT NULL CONSTRAINT [CK_evidencias_tipo_archivo] CHECK (tipo_archivo IN ('foto','video','audio','documento')),
    [archivo_url] NVARCHAR(300) NOT NULL,
    [hash_sha256] CHAR(64) NOT NULL,
    [descripcion] NVARCHAR(200) NULL,
    [fecha_captura] DATETIME2(0) NOT NULL CONSTRAINT [DF_evidencias_fecha_captura] DEFAULT CURRENT_TIMESTAMP
);
GO

-- Tabla 41: firmas_autorizacion | Modulo 4 | Transaccional
CREATE TABLE [firmas_autorizacion] (
    [id_firma_autorizacion] INT IDENTITY(1,1) NOT NULL,
    [id_autorizacion_cliente] INT NOT NULL,
    [nombre_firmante] NVARCHAR(100) NOT NULL,
    [tipo_firma] NVARCHAR(20) NOT NULL CONSTRAINT [CK_firmas_autorizacion_tipo_firma] CHECK (tipo_firma IN ('autografa_digital','pin','otp')),
    [firma_imagen] VARBINARY(MAX) NULL,
    [hash_documento] CHAR(64) NOT NULL,
    [direccion_ip] NVARCHAR(45) NULL,
    [fecha_firma] DATETIME2(0) NOT NULL CONSTRAINT [DF_firmas_autorizacion_fecha_firma] DEFAULT CURRENT_TIMESTAMP
);
GO

-- Tabla 45: resultados_pruebas | Modulo 5 | Transaccional
CREATE TABLE [resultados_pruebas] (
    [id_resultado_prueba] INT IDENTITY(1,1) NOT NULL,
    [id_diagnostico] INT NOT NULL,
    [id_prueba_diagnostico] INT NOT NULL,
    [id_unidad_medida] INT NULL,
    [parametro_medido] NVARCHAR(60) NOT NULL,
    [valor_medido] DECIMAL(12,3) NULL,
    [rango_minimo] DECIMAL(12,3) NULL,
    [rango_maximo] DECIMAL(12,3) NULL,
    [dentro_de_rango] BIT NULL,
    [observacion] NVARCHAR(250) NULL,
    [fecha_prueba] DATETIME2(0) NOT NULL CONSTRAINT [DF_resultados_pruebas_fecha_prueba] DEFAULT CURRENT_TIMESTAMP
);
GO

-- Tabla 47: cotizaciones | Modulo 5 | Transaccional
CREATE TABLE [cotizaciones] (
    [id_cotizacion] INT IDENTITY(1,1) NOT NULL,
    [id_orden_trabajo] INT NOT NULL,
    [id_diagnostico] INT NULL,
    [id_empleado_elabora] INT NOT NULL,
    [folio_cotizacion] NVARCHAR(20) NOT NULL,
    [estatus] NVARCHAR(15) NOT NULL CONSTRAINT [DF_cotizaciones_estatus] DEFAULT 'borrador' CONSTRAINT [CK_cotizaciones_estatus] CHECK (estatus IN ('borrador','enviada','aceptada','rechazada','vencida','cancelada')),
    [notas] NVARCHAR(500) NULL,
    [fecha_creacion] DATETIME2(0) NOT NULL CONSTRAINT [DF_cotizaciones_fecha_creacion] DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT [uq_cotizaciones_folio_cotizacion] UNIQUE ([folio_cotizacion])
);
GO

-- Tabla 51: observaciones_diagnostico | Modulo 5 | Transaccional
CREATE TABLE [observaciones_diagnostico] (
    [id_observacion_diagnostico] INT IDENTITY(1,1) NOT NULL,
    [id_diagnostico] INT NOT NULL,
    [id_empleado] INT NOT NULL,
    [tipo_observacion] NVARCHAR(20) NOT NULL CONSTRAINT [CK_observaciones_diagnostico_tipo_observacion] CHECK (tipo_observacion IN ('hallazgo','recomendacion','advertencia','nota_interna')),
    [texto] NVARCHAR(MAX) NOT NULL,
    [visible_cliente] BIT NOT NULL CONSTRAINT [DF_observaciones_diagnostico_visible_cliente] DEFAULT 0,
    [fecha_registro] DATETIME2(0) NOT NULL CONSTRAINT [DF_observaciones_diagnostico_fecha_registro] DEFAULT CURRENT_TIMESTAMP
);
GO

-- Tabla 74: detalle_requisicion | Modulo 7 | Transaccional
CREATE TABLE [detalle_requisicion] (
    [id_detalle_requisicion] INT IDENTITY(1,1) NOT NULL,
    [id_requisicion] INT NOT NULL,
    [id_refaccion] INT NOT NULL,
    [cantidad_solicitada] DECIMAL(12,3) NOT NULL CONSTRAINT [CK_detalle_requisicion_cantidad_solicitada] CHECK (cantidad_solicitada > 0),
    [observaciones] NVARCHAR(200) NULL,
    CONSTRAINT [uq_detalle_requisicion_drq] UNIQUE ([id_requisicion], [id_refaccion])
);
GO

-- Tabla 79: ordenes_compra | Modulo 8 | Transaccional
CREATE TABLE [ordenes_compra] (
    [id_orden_compra] INT IDENTITY(1,1) NOT NULL,
    [id_proveedor] INT NOT NULL,
    [id_requisicion] INT NULL,
    [id_empleado_compra] INT NOT NULL,
    [id_almacen_destino] INT NOT NULL,
    [folio_oc] NVARCHAR(20) NOT NULL,
    [condiciones_pago] NVARCHAR(60) NOT NULL,
    [moneda] CHAR(3) NOT NULL CONSTRAINT [DF_ordenes_compra_moneda] DEFAULT 'MXN',
    [estatus] NVARCHAR(15) NOT NULL CONSTRAINT [DF_ordenes_compra_estatus] DEFAULT 'borrador' CONSTRAINT [CK_ordenes_compra_estatus] CHECK (estatus IN ('borrador','emitida','parcial','completa','cancelada')),
    [fecha_emision] DATETIME2(0) NOT NULL CONSTRAINT [DF_ordenes_compra_fecha_emision] DEFAULT CURRENT_TIMESTAMP,
    [fecha_entrega_estimada] DATE NULL,
    CONSTRAINT [uq_ordenes_compra_folio_oc] UNIQUE ([folio_oc])
);
GO

-- Tabla 89: pagos | Modulo 9 | Transaccional
CREATE TABLE [pagos] (
    [id_pago] INT IDENTITY(1,1) NOT NULL,
    [id_cliente] INT NOT NULL,
    [id_orden_trabajo] INT NOT NULL,
    [id_factura] INT NULL,
    [id_turno_caja] INT NOT NULL,
    [folio_recibo] NVARCHAR(20) NOT NULL,
    [tipo_pago] NVARCHAR(15) NOT NULL CONSTRAINT [CK_pagos_tipo_pago] CHECK (tipo_pago IN ('anticipo','parcial','liquidacion')),
    [estatus] NVARCHAR(15) NOT NULL CONSTRAINT [DF_pagos_estatus] DEFAULT 'aplicado' CONSTRAINT [CK_pagos_estatus] CHECK (estatus IN ('aplicado','cancelado')),
    [observaciones] NVARCHAR(200) NULL,
    [fecha_pago] DATETIME2(0) NOT NULL CONSTRAINT [DF_pagos_fecha_pago] DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT [uq_pagos_folio_recibo] UNIQUE ([folio_recibo])
);
GO

-- Tabla 92: detalle_factura | Modulo 9 | Transaccional
CREATE TABLE [detalle_factura] (
    [id_detalle_factura] INT IDENTITY(1,1) NOT NULL,
    [id_factura] INT NOT NULL,
    [id_servicio] INT NULL,
    [id_refaccion] INT NULL,
    [id_unidad_medida] INT NOT NULL,
    [id_impuesto] INT NOT NULL,
    [clave_prod_serv_sat] CHAR(8) NOT NULL,
    [descripcion] NVARCHAR(250) NOT NULL,
    [cantidad] DECIMAL(10,2) NOT NULL CONSTRAINT [CK_detalle_factura_cantidad] CHECK (cantidad > 0),
    [precio_unitario] DECIMAL(12,2) NOT NULL CONSTRAINT [CK_detalle_factura_precio_unitario] CHECK (precio_unitario >= 0),
    [descuento] DECIMAL(12,2) NOT NULL CONSTRAINT [DF_detalle_factura_descuento] DEFAULT 0 CONSTRAINT [CK_detalle_factura_descuento] CHECK (descuento >= 0)
);
GO

-- Tabla 46: diagnostico_fallas | Modulo 5 | Intermedia o asociativa
CREATE TABLE [diagnostico_fallas] (
    [id_diagnostico_falla] INT IDENTITY(1,1) NOT NULL,
    [id_diagnostico] INT NOT NULL,
    [id_falla] INT NOT NULL,
    [id_resultado_prueba] INT NULL,
    [causa_probable] NVARCHAR(300) NULL,
    [confirmada] BIT NOT NULL CONSTRAINT [DF_diagnostico_fallas_confirmada] DEFAULT 0,
    [prioridad_reparacion] TINYINT NOT NULL CONSTRAINT [CK_diagnostico_fallas_prioridad_reparacion] CHECK (prioridad_reparacion BETWEEN 1 AND 5),
    CONSTRAINT [uq_diagnostico_fallas_df] UNIQUE ([id_diagnostico], [id_falla])
);
GO

-- Tabla 48: versiones_cotizacion | Modulo 5 | Transaccional
CREATE TABLE [versiones_cotizacion] (
    [id_version_cotizacion] INT IDENTITY(1,1) NOT NULL,
    [id_cotizacion] INT NOT NULL,
    [numero_version] SMALLINT NOT NULL CONSTRAINT [CK_versiones_cotizacion_numero_version] CHECK (numero_version >= 1),
    [motivo_version] NVARCHAR(200) NULL,
    [fecha_version] DATETIME2(0) NOT NULL CONSTRAINT [DF_versiones_cotizacion_fecha_version] DEFAULT CURRENT_TIMESTAMP,
    [fecha_vigencia] DATE NOT NULL,
    [subtotal] DECIMAL(12,2) NOT NULL CONSTRAINT [CK_versiones_cotizacion_subtotal] CHECK (subtotal >= 0),
    [descuento] DECIMAL(12,2) NOT NULL CONSTRAINT [DF_versiones_cotizacion_descuento] DEFAULT 0 CONSTRAINT [CK_versiones_cotizacion_descuento] CHECK (descuento >= 0),
    [impuestos_total] DECIMAL(12,2) NOT NULL CONSTRAINT [DF_versiones_cotizacion_impuestos_total] DEFAULT 0 CONSTRAINT [CK_versiones_cotizacion_impuestos_total] CHECK (impuestos_total >= 0),
    [total] DECIMAL(12,2) NOT NULL CONSTRAINT [CK_versiones_cotizacion_total] CHECK (total >= 0),
    CONSTRAINT [uq_versiones_cotizacion_ver] UNIQUE ([id_cotizacion], [numero_version])
);
GO

-- Tabla 80: detalle_orden_compra | Modulo 8 | Transaccional
CREATE TABLE [detalle_orden_compra] (
    [id_detalle_orden_compra] INT IDENTITY(1,1) NOT NULL,
    [id_orden_compra] INT NOT NULL,
    [id_refaccion] INT NOT NULL,
    [id_detalle_requisicion] INT NULL,
    [id_impuesto] INT NOT NULL,
    [cantidad_ordenada] DECIMAL(12,3) NOT NULL CONSTRAINT [CK_detalle_orden_compra_cantidad_ordenada] CHECK (cantidad_ordenada > 0),
    [costo_unitario] DECIMAL(12,2) NOT NULL CONSTRAINT [CK_detalle_orden_compra_costo_unitario] CHECK (costo_unitario >= 0),
    [descuento_pct] DECIMAL(5,2) NOT NULL CONSTRAINT [DF_detalle_orden_compra_descuento_pct] DEFAULT 0 CONSTRAINT [CK_detalle_orden_compra_descuento_pct] CHECK (descuento_pct BETWEEN 0 AND 100),
    CONSTRAINT [uq_detalle_orden_compra_doc] UNIQUE ([id_orden_compra], [id_refaccion])
);
GO

-- Tabla 81: recepciones_compra | Modulo 8 | Transaccional
CREATE TABLE [recepciones_compra] (
    [id_recepcion_compra] INT IDENTITY(1,1) NOT NULL,
    [id_orden_compra] INT NOT NULL,
    [id_empleado_recibe] INT NOT NULL,
    [folio_remision] NVARCHAR(30) NOT NULL,
    [estatus] NVARCHAR(20) NOT NULL CONSTRAINT [CK_recepciones_compra_estatus] CHECK (estatus IN ('parcial','completa','con_diferencias')),
    [observaciones] NVARCHAR(300) NULL,
    [fecha_recepcion] DATETIME2(0) NOT NULL CONSTRAINT [DF_recepciones_compra_fecha_recepcion] DEFAULT CURRENT_TIMESTAMP
);
GO

-- Tabla 83: facturas_proveedor | Modulo 8 | Transaccional
CREATE TABLE [facturas_proveedor] (
    [id_factura_proveedor] INT IDENTITY(1,1) NOT NULL,
    [id_proveedor] INT NOT NULL,
    [id_orden_compra] INT NULL,
    [uuid_cfdi] CHAR(36) NOT NULL,
    [serie_folio] NVARCHAR(30) NOT NULL,
    [fecha_emision] DATE NOT NULL,
    [fecha_vencimiento] DATE NOT NULL,
    [subtotal] DECIMAL(14,2) NOT NULL CONSTRAINT [CK_facturas_proveedor_subtotal] CHECK (subtotal >= 0),
    [impuestos] DECIMAL(14,2) NOT NULL CONSTRAINT [DF_facturas_proveedor_impuestos] DEFAULT 0,
    [total] DECIMAL(14,2) NOT NULL CONSTRAINT [CK_facturas_proveedor_total] CHECK (total >= 0),
    [moneda] CHAR(3) NOT NULL CONSTRAINT [DF_facturas_proveedor_moneda] DEFAULT 'MXN',
    [estatus] NVARCHAR(15) NOT NULL CONSTRAINT [DF_facturas_proveedor_estatus] DEFAULT 'registrada' CONSTRAINT [CK_facturas_proveedor_estatus] CHECK (estatus IN ('registrada','parcial','pagada','cancelada')),
    CONSTRAINT [uq_facturas_proveedor_uuid_cfdi] UNIQUE ([uuid_cfdi])
);
GO

-- Tabla 90: detalle_pago | Modulo 9 | Transaccional
CREATE TABLE [detalle_pago] (
    [id_detalle_pago] INT IDENTITY(1,1) NOT NULL,
    [id_pago] INT NOT NULL,
    [id_metodo_pago] INT NOT NULL,
    [monto] DECIMAL(12,2) NOT NULL CONSTRAINT [CK_detalle_pago_monto] CHECK (monto > 0),
    [referencia] NVARCHAR(60) NULL,
    [ultimos_digitos_tarjeta] CHAR(4) NULL,
    [banco] NVARCHAR(60) NULL
);
GO

-- Tabla 49: detalle_cotizacion | Modulo 5 | Transaccional
CREATE TABLE [detalle_cotizacion] (
    [id_detalle_cotizacion] INT IDENTITY(1,1) NOT NULL,
    [id_version_cotizacion] INT NOT NULL,
    [id_servicio] INT NULL,
    [id_refaccion] INT NULL,
    [id_impuesto] INT NOT NULL,
    [descripcion_concepto] NVARCHAR(200) NULL,
    [cantidad] DECIMAL(10,2) NOT NULL CONSTRAINT [CK_detalle_cotizacion_cantidad] CHECK (cantidad > 0),
    [precio_unitario] DECIMAL(12,2) NOT NULL CONSTRAINT [CK_detalle_cotizacion_precio_unitario] CHECK (precio_unitario >= 0),
    [descuento_pct] DECIMAL(5,2) NOT NULL CONSTRAINT [DF_detalle_cotizacion_descuento_pct] DEFAULT 0 CONSTRAINT [CK_detalle_cotizacion_descuento_pct] CHECK (descuento_pct BETWEEN 0 AND 100)
);
GO

-- Tabla 50: autorizaciones_cotizacion | Modulo 5 | Transaccional
CREATE TABLE [autorizaciones_cotizacion] (
    [id_autorizacion_cotizacion] INT IDENTITY(1,1) NOT NULL,
    [id_version_cotizacion] INT NOT NULL,
    [id_autorizacion_cliente] INT NOT NULL,
    [decision] NVARCHAR(15) NOT NULL CONSTRAINT [CK_autorizaciones_cotizacion_decision] CHECK (decision IN ('aprobada','rechazada','parcial')),
    [alcance_aprobado] NVARCHAR(300) NULL,
    [nombre_quien_autoriza] NVARCHAR(100) NOT NULL,
    [fecha_decision] DATETIME2(0) NOT NULL CONSTRAINT [DF_autorizaciones_cotizacion_fecha_decision] DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT [uq_autorizaciones_cotizacion_id_autorizacion_cliente] UNIQUE ([id_autorizacion_cliente])
);
GO

-- Tabla 82: detalle_recepcion_compra | Modulo 8 | Transaccional
CREATE TABLE [detalle_recepcion_compra] (
    [id_detalle_recepcion] INT IDENTITY(1,1) NOT NULL,
    [id_recepcion_compra] INT NOT NULL,
    [id_detalle_orden_compra] INT NOT NULL,
    [id_ubicacion] INT NOT NULL,
    [cantidad_recibida] DECIMAL(12,3) NOT NULL CONSTRAINT [CK_detalle_recepcion_compra_cantidad_recibida] CHECK (cantidad_recibida >= 0),
    [cantidad_rechazada] DECIMAL(12,3) NOT NULL CONSTRAINT [DF_detalle_recepcion_compra_cantidad_rechazada] DEFAULT 0 CONSTRAINT [CK_detalle_recepcion_compra_cantidad_rechazada] CHECK (cantidad_rechazada >= 0),
    [lote] NVARCHAR(30) NULL,
    [fecha_caducidad] DATE NULL,
    CONSTRAINT [uq_detalle_recepcion_compra_drc] UNIQUE ([id_recepcion_compra], [id_detalle_orden_compra])
);
GO

-- Tabla 84: pagos_proveedor | Modulo 8 | Transaccional
CREATE TABLE [pagos_proveedor] (
    [id_pago_proveedor] INT IDENTITY(1,1) NOT NULL,
    [id_factura_proveedor] INT NOT NULL,
    [id_metodo_pago] INT NOT NULL,
    [id_empleado_registra] INT NOT NULL,
    [monto] DECIMAL(14,2) NOT NULL CONSTRAINT [CK_pagos_proveedor_monto] CHECK (monto > 0),
    [referencia] NVARCHAR(60) NULL,
    [estatus] NVARCHAR(15) NOT NULL CONSTRAINT [DF_pagos_proveedor_estatus] DEFAULT 'programado' CONSTRAINT [CK_pagos_proveedor_estatus] CHECK (estatus IN ('programado','aplicado','cancelado')),
    [fecha_pago] DATETIME2(0) NOT NULL CONSTRAINT [DF_pagos_proveedor_fecha_pago] DEFAULT CURRENT_TIMESTAMP
);
GO

-- Tabla 53: orden_servicios | Modulo 6 | Intermedia o asociativa
CREATE TABLE [orden_servicios] (
    [id_orden_servicio] INT IDENTITY(1,1) NOT NULL,
    [id_orden_trabajo] INT NOT NULL,
    [id_servicio] INT NOT NULL,
    [id_detalle_cotizacion] INT NULL,
    [cantidad] DECIMAL(6,2) NOT NULL CONSTRAINT [DF_orden_servicios_cantidad] DEFAULT 1 CONSTRAINT [CK_orden_servicios_cantidad] CHECK (cantidad > 0),
    [precio_aplicado] DECIMAL(12,2) NOT NULL CONSTRAINT [CK_orden_servicios_precio_aplicado] CHECK (precio_aplicado >= 0),
    [estatus] NVARCHAR(15) NOT NULL CONSTRAINT [DF_orden_servicios_estatus] DEFAULT 'pendiente' CONSTRAINT [CK_orden_servicios_estatus] CHECK (estatus IN ('pendiente','en_proceso','terminado','cancelado')),
    [fecha_inicio] DATETIME2(0) NULL,
    [fecha_fin] DATETIME2(0) NULL,
    CONSTRAINT [uq_orden_servicios_os] UNIQUE ([id_orden_trabajo], [id_servicio])
);
GO

-- Tabla 72: detalle_reserva | Modulo 7 | Transaccional
CREATE TABLE [detalle_reserva] (
    [id_detalle_reserva] INT IDENTITY(1,1) NOT NULL,
    [id_reserva] INT NOT NULL,
    [id_refaccion] INT NOT NULL,
    [id_detalle_cotizacion] INT NULL,
    [cantidad_reservada] DECIMAL(12,3) NOT NULL CONSTRAINT [CK_detalle_reserva_cantidad_reservada] CHECK (cantidad_reservada > 0),
    [cantidad_surtida] DECIMAL(12,3) NOT NULL CONSTRAINT [DF_detalle_reserva_cantidad_surtida] DEFAULT 0 CONSTRAINT [CK_detalle_reserva_cantidad_surtida] CHECK (cantidad_surtida >= 0),
    CONSTRAINT [uq_detalle_reserva_dr] UNIQUE ([id_reserva], [id_refaccion])
);
GO

-- Tabla 85: devoluciones_proveedor | Modulo 8 | Transaccional
CREATE TABLE [devoluciones_proveedor] (
    [id_devolucion_proveedor] INT IDENTITY(1,1) NOT NULL,
    [id_detalle_recepcion] INT NOT NULL,
    [id_empleado_registra] INT NOT NULL,
    [cantidad_devuelta] DECIMAL(12,3) NOT NULL CONSTRAINT [CK_devoluciones_proveedor_cantidad_devuelta] CHECK (cantidad_devuelta > 0),
    [motivo] NVARCHAR(20) NOT NULL CONSTRAINT [CK_devoluciones_proveedor_motivo] CHECK (motivo IN ('defectuoso','incorrecto','exceso','garantia','danado_transporte')),
    [estatus] NVARCHAR(20) NOT NULL CONSTRAINT [DF_devoluciones_proveedor_estatus] DEFAULT 'solicitada' CONSTRAINT [CK_devoluciones_proveedor_estatus] CHECK (estatus IN ('solicitada','enviada','aceptada','nota_credito')),
    [folio_nota_credito] NVARCHAR(30) NULL,
    [monto_credito] DECIMAL(12,2) NULL CONSTRAINT [CK_devoluciones_proveedor_monto_credito] CHECK (monto_credito >= 0),
    [fecha_devolucion] DATETIME2(0) NOT NULL CONSTRAINT [DF_devoluciones_proveedor_fecha_devolucion] DEFAULT CURRENT_TIMESTAMP
);
GO

-- Tabla 94: movimientos_caja | Modulo 9 | Transaccional
CREATE TABLE [movimientos_caja] (
    [id_movimiento_caja] INT IDENTITY(1,1) NOT NULL,
    [id_turno_caja] INT NOT NULL,
    [id_pago] INT NULL,
    [id_pago_proveedor] INT NULL,
    [tipo_movimiento] NVARCHAR(20) NOT NULL CONSTRAINT [CK_movimientos_caja_tipo_movimiento] CHECK (tipo_movimiento IN ('ingreso','egreso','retiro_parcial','deposito_fondo')),
    [concepto] NVARCHAR(150) NOT NULL,
    [monto] DECIMAL(12,2) NOT NULL CONSTRAINT [CK_movimientos_caja_monto] CHECK (monto > 0),
    [fecha_movimiento] DATETIME2(0) NOT NULL CONSTRAINT [DF_movimientos_caja_fecha_movimiento] DEFAULT CURRENT_TIMESTAMP
);
GO

-- Tabla 54: operaciones_reparacion | Modulo 6 | Transaccional
CREATE TABLE [operaciones_reparacion] (
    [id_operacion] INT IDENTITY(1,1) NOT NULL,
    [id_orden_servicio] INT NOT NULL,
    [secuencia] SMALLINT NOT NULL CONSTRAINT [CK_operaciones_reparacion_secuencia] CHECK (secuencia > 0),
    [nombre_operacion] NVARCHAR(120) NOT NULL,
    [descripcion] NVARCHAR(400) NULL,
    [horas_estimadas] DECIMAL(5,2) NOT NULL CONSTRAINT [CK_operaciones_reparacion_horas_estimadas] CHECK (horas_estimadas >= 0),
    [estatus] NVARCHAR(15) NOT NULL CONSTRAINT [DF_operaciones_reparacion_estatus] DEFAULT 'pendiente' CONSTRAINT [CK_operaciones_reparacion_estatus] CHECK (estatus IN ('pendiente','en_proceso','terminada','pausada')),
    [fecha_inicio] DATETIME2(0) NULL,
    [fecha_fin] DATETIME2(0) NULL,
    CONSTRAINT [uq_operaciones_reparacion_op] UNIQUE ([id_orden_servicio], [secuencia])
);
GO

-- Tabla 59: checklist_orden | Modulo 6 | Transaccional
CREATE TABLE [checklist_orden] (
    [id_checklist_orden] INT IDENTITY(1,1) NOT NULL,
    [id_orden_servicio] INT NOT NULL,
    [id_empleado] INT NOT NULL,
    [tipo_checklist] NVARCHAR(15) NOT NULL CONSTRAINT [CK_checklist_orden_tipo_checklist] CHECK (tipo_checklist IN ('inicio','proceso','final','entrega')),
    [estatus] NVARCHAR(20) NOT NULL CONSTRAINT [DF_checklist_orden_estatus] DEFAULT 'pendiente' CONSTRAINT [CK_checklist_orden_estatus] CHECK (estatus IN ('pendiente','aprobado','con_observaciones')),
    [observaciones] NVARCHAR(300) NULL,
    [fecha_hora] DATETIME2(0) NOT NULL CONSTRAINT [DF_checklist_orden_fecha_hora] DEFAULT CURRENT_TIMESTAMP
);
GO

-- Tabla 69: movimientos_inventario | Modulo 7 | Transaccional
CREATE TABLE [movimientos_inventario] (
    [id_movimiento] BIGINT IDENTITY(1,1) NOT NULL,
    [id_almacen_origen] INT NULL,
    [id_almacen_destino] INT NULL,
    [id_orden_trabajo] INT NULL,
    [id_recepcion_compra] INT NULL,
    [id_ajuste] INT NULL,
    [id_devolucion_proveedor] INT NULL,
    [id_empleado_responsable] INT NOT NULL,
    [tipo_movimiento] NVARCHAR(25) NOT NULL CONSTRAINT [CK_movimientos_inventario_tipo_movimiento] CHECK (tipo_movimiento IN ('entrada_compra','salida_orden','ajuste_entrada','ajuste_salida','traspaso','devolucion_proveedor','devolucion_cliente')),
    [fecha_movimiento] DATETIME2(0) NOT NULL CONSTRAINT [DF_movimientos_inventario_fecha_movimiento] DEFAULT CURRENT_TIMESTAMP,
    [observaciones] NVARCHAR(250) NULL
);
GO

-- Tabla 95: garantias | Modulo 10 | Transaccional
CREATE TABLE [garantias] (
    [id_garantia] INT IDENTITY(1,1) NOT NULL,
    [id_orden_trabajo] INT NOT NULL,
    [id_orden_servicio] INT NULL,
    [id_refaccion] INT NULL,
    [folio_garantia] NVARCHAR(20) NOT NULL,
    [tipo_garantia] NVARCHAR(15) NOT NULL CONSTRAINT [CK_garantias_tipo_garantia] CHECK (tipo_garantia IN ('mano_obra','refaccion','combinada')),
    [fecha_inicio] DATE NOT NULL,
    [fecha_vencimiento] DATE NOT NULL,
    [kilometraje_limite] INT NULL CONSTRAINT [CK_garantias_kilometraje_limite] CHECK (kilometraje_limite > 0),
    [condiciones] NVARCHAR(500) NOT NULL,
    [estatus] NVARCHAR(15) NOT NULL CONSTRAINT [DF_garantias_estatus] DEFAULT 'vigente' CONSTRAINT [CK_garantias_estatus] CHECK (estatus IN ('vigente','vencida','reclamada','anulada')),
    CONSTRAINT [uq_garantias_folio_garantia] UNIQUE ([folio_garantia])
);
GO

-- Tabla 97: mantenimientos_programados | Modulo 10 | Transaccional
CREATE TABLE [mantenimientos_programados] (
    [id_mantenimiento] INT IDENTITY(1,1) NOT NULL,
    [id_vehiculo] INT NOT NULL,
    [id_servicio] INT NOT NULL,
    [id_cita] INT NULL,
    [id_orden_servicio] INT NULL,
    [fecha_programada] DATE NULL,
    [kilometraje_programado] INT NULL CONSTRAINT [CK_mantenimientos_programados_kilometraje_programado] CHECK (kilometraje_programado > 0),
    [estatus] NVARCHAR(15) NOT NULL CONSTRAINT [DF_mantenimientos_programados_estatus] DEFAULT 'pendiente' CONSTRAINT [CK_mantenimientos_programados_estatus] CHECK (estatus IN ('pendiente','notificado','agendado','realizado','omitido')),
    [fecha_generacion] DATETIME2(0) NOT NULL CONSTRAINT [DF_mantenimientos_programados_fecha_generacion] DEFAULT CURRENT_TIMESTAMP
);
GO

-- Tabla 55: tareas_reparacion | Modulo 6 | Transaccional
CREATE TABLE [tareas_reparacion] (
    [id_tarea] INT IDENTITY(1,1) NOT NULL,
    [id_operacion] INT NOT NULL,
    [id_falla] INT NULL,
    [secuencia] SMALLINT NOT NULL CONSTRAINT [CK_tareas_reparacion_secuencia] CHECK (secuencia > 0),
    [descripcion_tarea] NVARCHAR(250) NOT NULL,
    [horas_estimadas] DECIMAL(5,2) NOT NULL CONSTRAINT [CK_tareas_reparacion_horas_estimadas] CHECK (horas_estimadas >= 0),
    [requiere_refaccion] BIT NOT NULL CONSTRAINT [DF_tareas_reparacion_requiere_refaccion] DEFAULT 0,
    [estatus] NVARCHAR(15) NOT NULL CONSTRAINT [DF_tareas_reparacion_estatus] DEFAULT 'pendiente' CONSTRAINT [CK_tareas_reparacion_estatus] CHECK (estatus IN ('pendiente','en_proceso','terminada','pausada')),
    CONSTRAINT [uq_tareas_reparacion_tar] UNIQUE ([id_operacion], [secuencia])
);
GO

-- Tabla 60: resultados_checklist | Modulo 6 | Transaccional
CREATE TABLE [resultados_checklist] (
    [id_resultado_checklist] INT IDENTITY(1,1) NOT NULL,
    [id_checklist_orden] INT NOT NULL,
    [id_checklist_item] INT NOT NULL,
    [resultado] NVARCHAR(15) NOT NULL CONSTRAINT [CK_resultados_checklist_resultado] CHECK (resultado IN ('cumple','no_cumple','no_aplica')),
    [valor_medido] NVARCHAR(60) NULL,
    [observacion] NVARCHAR(250) NULL,
    CONSTRAINT [uq_resultados_checklist_rc] UNIQUE ([id_checklist_orden], [id_checklist_item])
);
GO

-- Tabla 62: historial_reparacion | Modulo 6 | Bitácora o historial
CREATE TABLE [historial_reparacion] (
    [id_historial_reparacion] INT IDENTITY(1,1) NOT NULL,
    [id_orden_servicio] INT NOT NULL,
    [id_operacion] INT NULL,
    [id_usuario] INT NOT NULL,
    [tipo_evento] NVARCHAR(20) NOT NULL CONSTRAINT [CK_historial_reparacion_tipo_evento] CHECK (tipo_evento IN ('inicio','pausa','reanudacion','cambio_alcance','retrabajo','finalizacion')),
    [descripcion] NVARCHAR(300) NOT NULL,
    [fecha_evento] DATETIME2(0) NOT NULL CONSTRAINT [DF_historial_reparacion_fecha_evento] DEFAULT CURRENT_TIMESTAMP
);
GO

-- Tabla 96: reclamaciones_garantia | Modulo 10 | Transaccional
CREATE TABLE [reclamaciones_garantia] (
    [id_reclamacion] INT IDENTITY(1,1) NOT NULL,
    [id_garantia] INT NOT NULL,
    [id_orden_trabajo_atencion] INT NULL,
    [id_empleado_dictamina] INT NULL,
    [descripcion_problema] NVARCHAR(500) NOT NULL,
    [kilometraje_reclamo] INT NULL,
    [dictamen] NVARCHAR(15) NOT NULL CONSTRAINT [DF_reclamaciones_garantia_dictamen] DEFAULT 'pendiente' CONSTRAINT [CK_reclamaciones_garantia_dictamen] CHECK (dictamen IN ('pendiente','procede','no_procede','parcial')),
    [justificacion_dictamen] NVARCHAR(500) NULL,
    [fecha_reclamacion] DATETIME2(0) NOT NULL CONSTRAINT [DF_reclamaciones_garantia_fecha_reclamacion] DEFAULT CURRENT_TIMESTAMP,
    [fecha_resolucion] DATETIME2(0) NULL
);
GO

-- Tabla 98: recordatorios_cliente | Modulo 10 | Transaccional
CREATE TABLE [recordatorios_cliente] (
    [id_recordatorio] INT IDENTITY(1,1) NOT NULL,
    [id_cliente] INT NOT NULL,
    [id_mantenimiento] INT NULL,
    [id_contacto_cliente] INT NOT NULL,
    [canal] NVARCHAR(15) NOT NULL CONSTRAINT [CK_recordatorios_cliente_canal] CHECK (canal IN ('sms','whatsapp','correo','llamada')),
    [mensaje] NVARCHAR(500) NOT NULL,
    [estatus] NVARCHAR(15) NOT NULL CONSTRAINT [DF_recordatorios_cliente_estatus] DEFAULT 'programado' CONSTRAINT [CK_recordatorios_cliente_estatus] CHECK (estatus IN ('programado','enviado','fallido','leido','cancelado')),
    [fecha_programada] DATETIME2(0) NOT NULL,
    [fecha_envio] DATETIME2(0) NULL
);
GO

-- Tabla 56: tarea_empleado | Modulo 6 | Intermedia o asociativa
CREATE TABLE [tarea_empleado] (
    [id_tarea_empleado] INT IDENTITY(1,1) NOT NULL,
    [id_tarea] INT NOT NULL,
    [id_empleado] INT NOT NULL,
    [rol_en_tarea] NVARCHAR(15) NOT NULL CONSTRAINT [CK_tarea_empleado_rol_en_tarea] CHECK (rol_en_tarea IN ('responsable','apoyo')),
    [fecha_asignacion] DATETIME2(0) NOT NULL CONSTRAINT [DF_tarea_empleado_fecha_asignacion] DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT [uq_tarea_empleado_te] UNIQUE ([id_tarea], [id_empleado])
);
GO

-- Tabla 70: detalle_movimiento | Modulo 7 | Transaccional
CREATE TABLE [detalle_movimiento] (
    [id_detalle_movimiento] BIGINT IDENTITY(1,1) NOT NULL,
    [id_movimiento] BIGINT NOT NULL,
    [id_refaccion] INT NOT NULL,
    [id_ubicacion_origen] INT NULL,
    [id_ubicacion_destino] INT NULL,
    [id_tarea] INT NULL,
    [cantidad] DECIMAL(12,3) NOT NULL CONSTRAINT [CK_detalle_movimiento_cantidad] CHECK (cantidad > 0),
    [costo_unitario] DECIMAL(12,2) NOT NULL CONSTRAINT [CK_detalle_movimiento_costo_unitario] CHECK (costo_unitario >= 0),
    [lote] NVARCHAR(30) NULL
);
GO

-- Tabla 100: seguimientos_cliente | Modulo 10 | Transaccional
CREATE TABLE [seguimientos_cliente] (
    [id_seguimiento] INT IDENTITY(1,1) NOT NULL,
    [id_cliente] INT NOT NULL,
    [id_empleado] INT NOT NULL,
    [id_orden_trabajo] INT NULL,
    [id_reclamacion] INT NULL,
    [tipo_seguimiento] NVARCHAR(20) NOT NULL CONSTRAINT [CK_seguimientos_cliente_tipo_seguimiento] CHECK (tipo_seguimiento IN ('postservicio','cobranza','reclamacion','fidelizacion','recordatorio')),
    [canal] NVARCHAR(15) NOT NULL CONSTRAINT [CK_seguimientos_cliente_canal] CHECK (canal IN ('llamada','whatsapp','correo','presencial')),
    [resultado] NVARCHAR(300) NULL,
    [estatus] NVARCHAR(10) NOT NULL CONSTRAINT [DF_seguimientos_cliente_estatus] DEFAULT 'abierto' CONSTRAINT [CK_seguimientos_cliente_estatus] CHECK (estatus IN ('abierto','cerrado','escalado')),
    [fecha_contacto] DATETIME2(0) NOT NULL CONSTRAINT [DF_seguimientos_cliente_fecha_contacto] DEFAULT CURRENT_TIMESTAMP,
    [fecha_proximo_contacto] DATE NULL
);
GO

-- Tabla 57: tiempos_trabajo | Modulo 6 | Transaccional
CREATE TABLE [tiempos_trabajo] (
    [id_tiempo_trabajo] INT IDENTITY(1,1) NOT NULL,
    [id_tarea_empleado] INT NOT NULL,
    [tipo_registro] NVARCHAR(20) NOT NULL CONSTRAINT [CK_tiempos_trabajo_tipo_registro] CHECK (tipo_registro IN ('trabajo','pausa','espera_refaccion','espera_autorizacion')),
    [hora_inicio] DATETIME2(0) NOT NULL,
    [hora_fin] DATETIME2(0) NULL,
    [observacion] NVARCHAR(200) NULL
);
GO

