-- ============================================================
-- SCRIPT: 01_Crear_ODS_Database.sql
-- CAPA   : Operational Data Store (ODS)
-- PROPÓSITO: Crear la base de datos ODS y sus esquemas
-- EJECUTAR: Una sola vez en el servidor SQL Server destino
-- ============================================================

USE master;
GO

-- Eliminar si existe (solo para desarrollo/testing)
IF EXISTS (SELECT name FROM sys.databases WHERE name = N'ODS_SistemaVentas')
BEGIN
    ALTER DATABASE ODS_SistemaVentas SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE ODS_SistemaVentas;
    PRINT 'Base de datos ODS_SistemaVentas eliminada.';
END
GO

-- Crear base de datos ODS
-- Recovery model SIMPLE: no necesita historial de transacciones completo,
-- se trunca/recarga en cada ciclo ETL
CREATE DATABASE ODS_SistemaVentas
    COLLATE Modern_Spanish_CI_AI;
GO

ALTER DATABASE ODS_SistemaVentas SET RECOVERY SIMPLE;
ALTER DATABASE ODS_SistemaVentas SET AUTO_SHRINK OFF;
ALTER DATABASE ODS_SistemaVentas SET AUTO_CREATE_STATISTICS ON;
ALTER DATABASE ODS_SistemaVentas SET AUTO_UPDATE_STATISTICS ON;
GO

USE ODS_SistemaVentas;
GO

-- ============================================================
-- ESQUEMAS
-- ============================================================

-- stg: datos crudos de entrada (staging)
CREATE SCHEMA stg;
GO

PRINT 'ODS_SistemaVentas creada correctamente con esquema stg.';
GO
