/*
  01_CrearBaseDatos.sql
  Base de datos: TallerAutomotrizDB
  Motor: Microsoft SQL Server (T-SQL).
  No se elimina ni se sobrescribe ninguna base de datos existente.
*/
IF DB_ID(N'TallerAutomotrizDB') IS NULL
BEGIN
    CREATE DATABASE [TallerAutomotrizDB];
    PRINT N'Base de datos TallerAutomotrizDB creada.';
END
ELSE
BEGIN
    PRINT N'TallerAutomotrizDB ya existe; no se elimina ni se modifica.';
END
GO
USE [TallerAutomotrizDB];
GO
PRINT N'Base de datos activa: ' + DB_NAME();
GO