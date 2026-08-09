-- ============================================================
-- SCRIPT: 01_Crear_DW_Database.sql
-- CAPA   : Data Warehouse Central
-- PROPÓSITO: Crear la base de datos DW con filegroups,
--            esquemas y configuración óptima para OLAP
-- ============================================================

USE master;
GO

-- Eliminar si existe (solo para desarrollo/testing)
IF EXISTS (SELECT name FROM sys.databases WHERE name = N'DW_SistemaVentas')
BEGIN
    ALTER DATABASE DW_SistemaVentas SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE DW_SistemaVentas;
    PRINT 'Base de datos DW_SistemaVentas eliminada.';
END
GO

-- ============================================================
-- Crear base de datos DW
-- Recovery FULL: se necesita historial completo de transacciones
-- ============================================================
CREATE DATABASE DW_SistemaVentas
    COLLATE Modern_Spanish_CI_AI;
GO

ALTER DATABASE DW_SistemaVentas SET RECOVERY FULL;
ALTER DATABASE DW_SistemaVentas SET AUTO_SHRINK OFF;
ALTER DATABASE DW_SistemaVentas SET AUTO_CREATE_STATISTICS ON;
ALTER DATABASE DW_SistemaVentas SET AUTO_UPDATE_STATISTICS ON;
-- Query Store: captura historial de planes de ejecución para optimización
ALTER DATABASE DW_SistemaVentas SET QUERY_STORE = ON;
ALTER DATABASE DW_SistemaVentas SET QUERY_STORE (
    OPERATION_MODE = READ_WRITE,
    CLEANUP_POLICY = (STALE_QUERY_THRESHOLD_DAYS = 90),
    DATA_FLUSH_INTERVAL_SECONDS = 900,
    MAX_STORAGE_SIZE_MB = 256
);
GO

USE DW_SistemaVentas;
GO

-- ============================================================
-- ESQUEMAS LÓGICOS
-- Separan claramente las responsabilidades del DW
-- ============================================================
CREATE SCHEMA dim;   -- Dimensiones conformadas
GO
CREATE SCHEMA fact;  -- Tablas de hechos
GO
CREATE SCHEMA etl;   -- Procedimientos de carga ETL
GO
CREATE SCHEMA audit; -- Auditoría y trazabilidad de cargas
GO

PRINT 'DW_SistemaVentas creada con esquemas: dim, fact, etl, audit';
GO
