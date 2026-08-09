-- ============================================================
-- SCRIPT: 01_Dim_Tiempo.sql
-- CAPA   : DW — Dimensiones
-- PROPÓSITO: Crear y poblar dim.Tiempo (10 años: 2020-2030)
-- NOTA: Esta es una "role-playing dimension" — se usa como
--       FechaKey en todos los hechos que tengan fecha
-- ============================================================

USE DW_SistemaVentas;
GO

-- ============================================================
-- CREAR TABLA dim.Tiempo
-- ============================================================
IF OBJECT_ID('dim.Tiempo', 'U') IS NOT NULL DROP TABLE dim.Tiempo;
GO

CREATE TABLE dim.Tiempo (
    FechaKey             INT          NOT NULL,  -- YYYYMMDD (ej: 20250115)
    Fecha                DATE         NOT NULL,
    Anio                 SMALLINT     NOT NULL,
    Trimestre            TINYINT      NOT NULL,  -- 1-4
    NombreTrimestre      VARCHAR(10)  NOT NULL,  -- 'Q1-2025'
    Mes                  TINYINT      NOT NULL,  -- 1-12
    NombreMes            NVARCHAR(20) NOT NULL,  -- 'Enero', 'Febrero', ...
    NombreMesCorto       CHAR(3)      NOT NULL,  -- 'Ene', 'Feb', ...
    DiaMes               TINYINT      NOT NULL,  -- 1-31
    DiaSemana            TINYINT      NOT NULL,  -- 1=Lunes, 7=Domingo
    NombreDia            NVARCHAR(20) NOT NULL,  -- 'Lunes', 'Martes', ...
    NombreDiaCorto       NVARCHAR(5)  NOT NULL,  -- 'Lun', 'Mar', ...
    Semana               TINYINT      NOT NULL,  -- Semana ISO del año
    EsFinSemana          BIT          NOT NULL DEFAULT 0,
    EsFeriado            BIT          NOT NULL DEFAULT 0,
    NombreFeriado        NVARCHAR(100) NULL,
    -- Año fiscal (asume año fiscal = año calendario; ajustar si aplica)
    AnioFiscal           SMALLINT     NOT NULL,
    TrimestreFiscal      TINYINT      NOT NULL,
    MesFiscal            TINYINT      NOT NULL,
    -- Campos adicionales para análisis
    PrimerDiaMes         DATE         NOT NULL,
    UltimoDiaMes         DATE         NOT NULL,
    CONSTRAINT PK_DimTiempo PRIMARY KEY CLUSTERED (FechaKey)
);
GO

-- ============================================================
-- POBLAR dim.Tiempo: 2019-01-01 hasta 2030-12-31
-- Usando un generador de fechas recursivo con CTE
-- ============================================================
;WITH Fechas AS (
    SELECT CAST('2019-01-01' AS DATE) AS Fecha
    UNION ALL
    SELECT DATEADD(DAY, 1, Fecha)
    FROM Fechas
    WHERE DATEADD(DAY, 1, Fecha) <= '2030-12-31'
)
INSERT INTO dim.Tiempo (
    FechaKey, Fecha, Anio, Trimestre, NombreTrimestre, Mes,
    NombreMes, NombreMesCorto, DiaMes, DiaSemana, NombreDia, NombreDiaCorto,
    Semana, EsFinSemana, EsFeriado, NombreFeriado,
    AnioFiscal, TrimestreFiscal, MesFiscal, PrimerDiaMes, UltimoDiaMes
)
SELECT
    -- FechaKey como integer YYYYMMDD
    CONVERT(INT, FORMAT(Fecha, 'yyyyMMdd')),
    Fecha,
    YEAR(Fecha),
    DATEPART(QUARTER, Fecha),
    'Q' + CAST(DATEPART(QUARTER, Fecha) AS VARCHAR) + '-' + CAST(YEAR(Fecha) AS VARCHAR),
    MONTH(Fecha),
    -- Nombre mes en español
    CASE MONTH(Fecha)
        WHEN 1  THEN 'Enero'     WHEN 2  THEN 'Febrero'
        WHEN 3  THEN 'Marzo'     WHEN 4  THEN 'Abril'
        WHEN 5  THEN 'Mayo'      WHEN 6  THEN 'Junio'
        WHEN 7  THEN 'Julio'     WHEN 8  THEN 'Agosto'
        WHEN 9  THEN 'Septiembre' WHEN 10 THEN 'Octubre'
        WHEN 11 THEN 'Noviembre' WHEN 12 THEN 'Diciembre'
    END,
    -- Nombre mes corto
    CASE MONTH(Fecha)
        WHEN 1  THEN 'Ene' WHEN 2  THEN 'Feb' WHEN 3  THEN 'Mar'
        WHEN 4  THEN 'Abr' WHEN 5  THEN 'May' WHEN 6  THEN 'Jun'
        WHEN 7  THEN 'Jul' WHEN 8  THEN 'Ago' WHEN 9  THEN 'Sep'
        WHEN 10 THEN 'Oct' WHEN 11 THEN 'Nov' WHEN 12 THEN 'Dic'
    END,
    DAY(Fecha),
    -- DiaSemana: 1=Lunes ... 7=Domingo
    CASE DATEPART(WEEKDAY, Fecha)
        WHEN 1 THEN 7  -- Domingo ISO → 7
        ELSE DATEPART(WEEKDAY, Fecha) - 1
    END,
    -- Nombre día en español
    CASE DATEPART(WEEKDAY, Fecha)
        WHEN 1 THEN 'Domingo'   WHEN 2 THEN 'Lunes'
        WHEN 3 THEN 'Martes'    WHEN 4 THEN 'Miércoles'
        WHEN 5 THEN 'Jueves'    WHEN 6 THEN 'Viernes'
        WHEN 7 THEN 'Sábado'
    END,
    -- Nombre día corto
    CASE DATEPART(WEEKDAY, Fecha)
        WHEN 1 THEN 'Dom' WHEN 2 THEN 'Lun' WHEN 3 THEN 'Mar'
        WHEN 4 THEN 'Mié' WHEN 5 THEN 'Jue' WHEN 6 THEN 'Vie' WHEN 7 THEN 'Sáb'
    END,
    DATEPART(ISO_WEEK, Fecha),
    -- EsFinSemana
    CASE WHEN DATEPART(WEEKDAY, Fecha) IN (1, 7) THEN 1 ELSE 0 END,
    0,  -- EsFeriado (se actualiza manualmente según país)
    NULL,
    -- Año fiscal = año calendario (ajustar si el año fiscal empieza en otro mes)
    YEAR(Fecha),
    DATEPART(QUARTER, Fecha),
    MONTH(Fecha),
    -- Primer y último día del mes
    DATEFROMPARTS(YEAR(Fecha), MONTH(Fecha), 1),
    EOMONTH(Fecha)
FROM Fechas
OPTION (MAXRECURSION 5000);
GO

-- ============================================================
-- REGISTRO ESPECIAL: Fecha desconocida
-- ============================================================


INSERT INTO dim.Tiempo (FechaKey, Fecha, Anio, Trimestre, NombreTrimestre, Mes,
    NombreMes, NombreMesCorto, DiaMes, DiaSemana, NombreDia, NombreDiaCorto,
    Semana, EsFinSemana, EsFeriado, AnioFiscal, TrimestreFiscal, MesFiscal,
    PrimerDiaMes, UltimoDiaMes)
VALUES (19000101, '1900-01-01', 1900, 1, 'Q1-1900', 1,
        'Desconocido', 'N/A', 1, 1, 'Desconocido', 'N/A',
        1, 0, 0, 1900, 1, 1,
        '1900-01-01', '1900-01-31');
GO

DECLARE @Filas INT = (SELECT COUNT(*) FROM dim.Tiempo);
PRINT 'dim.Tiempo poblada con ' + CAST(@Filas AS VARCHAR) + ' registros (2019-2030 + especiales).';
GO
