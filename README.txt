INSTRUCCIONES DE EJECUCION - SQL Server Management Studio (SSMS)
================================================================

Base de datos: TallerAutomotrizDB
Motor: Microsoft SQL Server 2016 o superior (probado en SQL Server 2025 Express).
Autenticacion: Windows o SQL Server con permisos CREATE DATABASE.

OPCION A (recomendada): script maestro
--------------------------------------
1. Abrir SSMS y conectarse a la instancia deseada.
2. Archivo > Abrir > TallerAutomotriz_Completo.sql
3. Ejecutar (F5). El script crea la base si no existe, crea las 100 tablas,
   claves, indices, datos de prueba y ejecuta las consultas de validacion.
   No requiere activar el modo SQLCMD.

OPCION B: archivos individuales, en este orden estricto
-------------------------------------------------------
01_CrearBaseDatos.sql
02_CrearTablas.sql
03_ClavesYRelaciones.sql
04_Indices.sql
05_DatosPrueba.sql
06_ConsultasValidacion.sql

Cada archivo inicia con USE [TallerAutomotrizDB]; por eso deben ejecutarse
en una sola sesion de SSMS o seleccionando esa base en el cuadro desplegable.

SEGURIDAD
---------
El script 01 usa IF DB_ID(N'TallerAutomotrizDB') IS NULL. No elimina ni
sobrescribe bases de datos existentes. Si la base ya existe con otro diseno,
los scripts siguientes pueden fallar: puede elegir una instancia de prueba o
cambia el nombre de la base en todos los archivos antes de ejecutar.

VALIDACION
----------
Las consultas de 06_ConsultasValidacion.sql deben mostrar:
- tablas_reales = 100
- columnas_totales = 807
- primary_keys = 100
- foreign_keys = 198
- check_constraints = 173
- unique_constraints = 62 y unique_indexes_filtrados = 7
- 100 filas (una por tabla)
- 0 filas huerfanas en la consulta V10
- DBCC CHECKCONSTRAINTS sin filas de error

NOTAS
-----
- Los datos son ficticios; no contienen informacion personal real.
- La hoja de asignacion de integrantes del Excel esta pendiente; consulta el
  reporte tecnico antes de entregar la parte administrativa del proyecto.
- El script maestro incluye las consultas de validacion al final; si solo
  quieres crear la estructura, ejecuta hasta 05_DatosPrueba.sql.