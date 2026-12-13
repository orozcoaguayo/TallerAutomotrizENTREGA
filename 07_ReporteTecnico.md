# Reporte tecnico - Base de datos TallerAutomotrizDB

## 1. Alcance y fuente

La fuente oficial es el archivo **Diccionario_Datos_100_Tablas.xlsx** contenido en `diccionario taller.zip`. Se revisaron las 12 hojas: Portada, Resumen general, Diccionario de datos, Relaciones PK y FK, Catalogos, Normalizacion, Reglas de negocio, Asignacion de integrantes, Normalizacion - Ejemplos, Datos personales, Observaciones de diseno y Validacion.

No se agregaron, renombraron ni eliminaron tablas o campos. No se inventaron relaciones: las 198 foreign keys y sus acciones ON DELETE/ON UPDATE se tomaron de la hoja *Relaciones PK y FK*.

## 2. Inventario validado

| Concepto | Cantidad |
|---|---:|
| Tablas | 100 |
| Campos | 807 |
| Primary keys | 100 (96 simples IDENTITY + 4 compuestas) |
| Foreign keys | 198 |
| CHECK de columna | 167 |
| CHECK de tabla documentados en Observaciones | 6 |
| Definiciones UNIQUE del diccionario | 68 (62 constraints + 6 indices unicos filtrados) |
| Indices unicos filtrados derivados de reglas de negocio | 1 |
| Catalogos | 17 (17% del total; limite de la rubrica 25%) |
| Niveles de creacion por dependencia | 15 |

Las 4 primary keys compuestas son: `usuario_rol`, `rol_permiso`, `empleado_especialidad` y `cita_servicios`.

Distribucion por modulo: 9, 9, 10, 13, 10, 11, 14, 9, 9 y 6 tablas (total 100).

## 3. Motor y compatibilidad

Se genero **unicamente T-SQL para Microsoft SQL Server** (SSMS). La columna `Tipo PostgreSQL` del Excel se ignore deliberadamente porque el requisito del proyecto exige un solo motor. La portada del diccionario menciona "Microsoft SQL Server y PostgreSQL"; este documento queda como observacion pendiente de confirmacion academica (ver seccion 8).

Se usan tipos exactos del diccionario: `INT IDENTITY(1,1)`, `BIGINT IDENTITY(1,1)`, `INT`, `BIGINT`, `SMALLINT`, `TINYINT`, `BIT`, `DATE`, `TIME(0)`, `DATETIME2(0)`, `DECIMAL(p,s)`, `CHAR(n)`, `NVARCHAR(n)`, `NVARCHAR(MAX)` y `VARBINARY(MAX)`.

## 4. Decisiones tecnicas

1. **PK y FK separadas (archivo 03).** Las tablas se crean primero con columnas, nulabilidad, DEFAULT, CHECK de columna y UNIQUE no filtrado. Despues se agregan las llaves. Esto evita errores por orden de dependencias y permite usar los niveles 1..15 del Resumen general para insertar datos.
2. **UNIQUE sobre columnas nullable (OB-15).** SQL Server permite un solo NULL en una restriccion UNIQUE, mientras el diccionario exige varios. Por eso `usuarios.id_empleado`, `empleados.correo_institucional`, `clientes.rfc`, `vehiculos.placas`, `recepciones.id_cita` y `facturas.uuid_cfdi` se implementan como **indices unicos filtrados** (`WHERE campo IS NOT NULL`) en `04_Indices.sql`, conservando el nombre `uq_...` del diccionario.
3. **CHECK de tabla (OB-16).** Seis reglas estaban descritas solo en la columna Observaciones y se declararon como CHECK de tabla: vigencia de sesion, tabulador de puestos, rango de vacaciones, exclusividad servicio/refaccion en cotizacion, origen unico en movimientos de caja y fecha o kilometraje en mantenimientos.
4. **ON DELETE / ON UPDATE.** Se respetaron las 198 relaciones del diccionario, con una unica excepcion tecnica: `diagnostico_fallas.id_diagnostico` paso de `ON DELETE CASCADE` a `ON DELETE NO ACTION` porque SQL Server rechaza la doble ruta desde `diagnosticos` (directa y via `resultados_pruebas`). Se conservo `ON DELETE SET NULL` en `diagnostico_fallas.id_resultado_prueba`. Conteo final: NO ACTION=162, CASCADE=27, SET NULL=9; todas las acciones ON UPDATE son NO ACTION. No se uso CASCADE indiscriminadamente.
5. **Indices.** Se crearon indices no agrupados para cada FK que no ya estaba cubierta como primera columna de PK o UNIQUE, mas cinco indices de fecha para consultas operativas. Adicionalmente se creo el indice unico filtrado `UQ_historial_propietarios_vigente` derivado de RN-14/OB-05 para garantizar un solo propietario vigente por vehiculo.
6. **Datos de prueba.** Una fila ficticia por tabla, con `IDENTITY_INSERT` para asignar el valor 1 a cada llave sustituta y respetar todas las FK. No se usa informacion personal real.
7. **Script maestro.** `TallerAutomotriz_Completo.sql` contiene los scripts 01 a 06 concatenados en orden; no requiere modo SQLCMD ni archivos externos.

## 5. Normalizacion

- **1FN:** las 100 tablas tienen atributos atomicos; los atributos multivaluados del taller (contactos, direcciones, telefonos, especialidades, roles, permisos, fallas, pruebas, servicios por orden, refacciones por movimiento) se resolvieron en tablas separadas o intermedias, tal como indica el diccionario.
- **2FN:** 96 tablas tienen PK simple, por lo que no hay dependencias parciales. Las 4 tablas con PK compuesta tienen atributos no clave que dependen de la clave completa (`fecha_asignacion`, `id_usuario_asigno`, `nivel_dominio`, `anios_experiencia`, `fecha_registro`, `observaciones`, `fecha_asignacion`). Las tablas con PK sustituta y clave candidata compuesta documentan que la candidata determina los mismos atributos que la PK.
- **3FN:** no se copiaron atributos descriptivos de otras entidades; se obtienen por FK. Las excepciones documentadas son instantaneas historicas/fiscales (`versiones_cotizacion`, `detalle_cotizacion.precio_unitario`, `detalle_factura.descripcion/precio`, `detalle_movimiento.costo_unitario`, totales de facturas y ordenes de compra) y saldos materializados (`existencias`, `versiones_cotizacion`), que dependen de su propia clave y se validan contra los movimientos. `ordenes_trabajo.id_estado_orden` conserva el estado vigente por rendimiento y se actualiza en la misma transaccion que `historial_estado_orden` (OB-07).
- **BCNF:** con base en las dependencias funcionales declaradas en la hoja *Normalizacion*, el unico determinante de cada tabla es su PK o una de sus claves candidatas documentadas (por ejemplo `id_usuario`, `id_empleado`, `nombre_usuario`, `correo_electronico` en `usuarios`; `(id_orden_trabajo, id_servicio)` en `orden_servicios`). Por lo tanto no existen determinantes que no sean superclave y el diseno cumple BCNF segun la documentacion revisada. Las redundancias anteriores son instantaneas o derivadas y no introducen dependencias funcionales nuevas entre atributos no clave.

## 6. Reglas de negocio cubiertas por restricciones

Las 50 reglas de negocio se documentaron en el diseno. Las que se implementan directamente en DDL son: unicidad de folios y UUID (UNIQUE), estatus y catalogos cerrados (CHECK IN), rangos numericos y fechas (CHECK), no negatividad de existencias y montos (CHECK), empleado que no es su propio jefe (FK autorreferencial + CHECK implicito de integridad), asistencia diaria unica, horario por dia/vigencia, inspeccion por punto, partida de cotizacion servicio o refaccion (CHECK de tabla), secuencias unicas por operacion/tarea (UNIQUE compuesto), garantia vigente, una encuesta por orden (UNIQUE) y propietario vigente unico (indice filtrado).

Las reglas que requieren logica transaccional o de aplicacion (por ejemplo bloqueo por intentos fallidos, no traslape de tiempos, suma de detalle_pago = total del pago, aprobacion previa a ejecucion, cierre con calidad) se documentan pero **no** se simulan con restricciones incorrectas; deben implementarse en stored procedures o en la API C#.

## 7. Validacion realizada

Se ejecutaron los scripts el 2026-11-26 contra una instancia real de **Microsoft SQL Server 2025 Express (17.0.1000.7)**, sobre la base `TallerAutomotrizDB`. Se verificaron: 100 tablas, 807 columnas, 100 PK (104 columnas PK), 198 FK, 173 CHECK, 62 UNIQUE constraints, 7 indices unicos filtrados, 100 filas de datos de prueba, 0 filas huerfanas en las 198 relaciones y `DBCC CHECKCONSTRAINTS` sin errores. Las consultas de `06_ConsultasValidacion.sql` reproducen esas comprobaciones.

No se elimino ninguna base de datos existente: el script 01 usa `IF DB_ID(...) IS NULL`.

## 8. Observaciones que requieren confirmacion

| ID | Observacion | Decision tomada | Confirmacion requerida |
|---|---|---|---|
| OBS-01 | La portada indica dos motores objetivo (SQL Server y PostgreSQL), pero el encargo exige solo SQL Server. | Se genero unicamente T-SQL. | Confirmar que la entrega academica no requiere el script PostgreSQL. |
| OBS-02 | La hoja *Asignacion de integrantes* tiene las 100 tablas como `PENDIENTE DE ASIGNAR`; Kevin tiene 0, el segundo integrante 0 y 100 pendientes; el nombre del segundo integrante y del docente tambien estan pendientes. | No se modifico el Excel. Para cumplir la rubrica se propone asignar tablas 1-50 al integrante 1 y 51-100 al integrante 2 (division contigua exacta). | Confirmar nombres y aceptar la propuesta 50/50 antes de llenar la hoja oficial. |
| OBS-03 | No hay tabla de series/folios (OB-11). | Cada folio es UNIQUE; el consecutivo se dejara a SEQUENCE/procedimiento de la API. | Confirmar si se requiere un procedimiento de consecutivos en una entrega posterior (no se agrego tabla). |
| OBS-04 | No hay catalogos de paises/estados (OB-14). | Se conservan como texto libre. | Confirmar si la rubrica exige normalizarlos ( implicaria agregar tablas fuera del diccionario). |
| OBS-05 | LFPDPPP: la hoja senala confirmar la version vigente de la ley con el docente de TLI. | Se marcaron los datos personales y sensibles segun el diccionario. | Confirmar la version normativa que se citara en el Aviso de Privacidad. |
| OBS-06 | Nombres ambiguos: `turnos` vs `turnos_caja`, `recepciones` vs `recepciones_compra` (OB-01). | Se conservaron los nombres oficiales y se documentaron en comentarios. | Confirmar si se autoriza renamed `recepciones` a `recepciones_vehiculo` (NO aplicado). |
| OBS-07 | Existen saldos y totales materializados (OB-08). | Se conservaron como excepciones documentadas. | Confirmar que se mantiene la instantanea fiscal/historica y no se recalcula en lectura. |
| OBS-08 | SQL Server rechaza la doble ruta de cascada desde `diagnosticos` hacia `diagnostico_fallas`. | Se cambio unicamente `diagnostico_fallas.id_diagnostico` a `ON DELETE NO ACTION`; se conservo `SET NULL` en `id_resultado_prueba`. | Confirmar que la restriccion tecnica de SQL Server es aceptable frente a la accion CASCADE original del diccionario. |

## 9. Archivos entregados

- `01_CrearBaseDatos.sql` - creacion no destructiva de `TallerAutomotrizDB`.
- `02_CrearTablas.sql` - 100 tablas, columnas, DEFAULT, CHECK de columna y UNIQUE no filtrado.
- `03_ClavesYRelaciones.sql` - 100 PK, 198 FK y 6 CHECK de tabla.
- `04_Indices.sql` - indices unicos filtrados, indices de FK e indices de consulta.
- `05_DatosPrueba.sql` - 100 filas ficticias.
- `06_ConsultasValidacion.sql` - verificacion de estructura, restricciones, datos e integridad.
- `07_ReporteTecnico.md` - este documento.
- `README.txt` - instrucciones de ejecucion en SSMS.
- `TallerAutomotriz_Completo.sql` - script maestro (01 a 06 concatenados).