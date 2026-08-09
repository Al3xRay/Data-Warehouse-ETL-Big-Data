-- ============================================================
-- SCRIPT: 01_Auditoria_DW.sql
-- CAPA   : DW — Auditoría
-- PROPÓSITO: Tabla de control de cargas al DW
-- ============================================================

USE DW_SistemaVentas;
GO

IF OBJECT_ID('audit.CargaDW', 'U') IS NOT NULL DROP TABLE audit.CargaDW;
GO

CREATE TABLE audit.CargaDW (
    IdCargaDW            INT IDENTITY(1,1)  NOT NULL,
    FechaInicio          DATETIME2(3)       NOT NULL DEFAULT SYSDATETIME(),
    FechaFin             DATETIME2(3)       NULL,
    TablaDestino         NVARCHAR(128)      NOT NULL,
    TipoOperacion        VARCHAR(20)        NOT NULL,
    -- 'INSERT' | 'UPDATE_SCD2' | 'MERGE' | 'TRUNCATE_INSERT'
    RegistrosInsertados  INT                NOT NULL DEFAULT 0,
    RegistrosActualizados INT               NOT NULL DEFAULT 0,
    RegistrosRechazados  INT                NOT NULL DEFAULT 0,
    Estado               VARCHAR(20)        NOT NULL DEFAULT 'EN_PROCESO',
    -- 'EN_PROCESO' | 'COMPLETADA' | 'FALLIDA'
    MensajeError         NVARCHAR(MAX)      NULL,
    IdCargaODS           INT                NULL,
    -- Columna calculada: duración en segundos
    DuracionSegundos     AS DATEDIFF(SECOND, FechaInicio, ISNULL(FechaFin, SYSDATETIME())),
    CONSTRAINT PK_AuditCargaDW PRIMARY KEY CLUSTERED (IdCargaDW)
);

CREATE NONCLUSTERED INDEX IX_CargaDW_Fecha
    ON audit.CargaDW(FechaInicio DESC)
    INCLUDE (TablaDestino, Estado, RegistrosInsertados);
GO

PRINT 'audit.CargaDW creada.';
GO
