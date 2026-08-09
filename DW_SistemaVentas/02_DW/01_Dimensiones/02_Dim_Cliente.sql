-- ============================================================
-- SCRIPT: 02_Dim_Cliente.sql
-- CAPA   : DW — Dimensiones
-- PROPÓSITO: Crear dim.Cliente con soporte SCD Tipo 2
-- FUENTE REAL: customers.csv
--   CustomerID, FirstName, LastName, Email, Phone, City, Country
-- ============================================================

USE DW_SistemaVentas;
GO
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dim.Cliente', 'U') IS NOT NULL DROP TABLE dim.Cliente;
GO

CREATE TABLE dim.Cliente (
    -- Surrogate Key (PK del DW — independiente de la fuente)
    ClienteKey            INT IDENTITY(1,1)  NOT NULL,
    -- Business Key (Alternate Key — clave del sistema origen)
    CustomerID            NVARCHAR(50)       NOT NULL,
    -- Atributos del cliente (de customers.csv)
    NombreCompleto        NVARCHAR(200)      NOT NULL DEFAULT 'Desconocido',
    Email                 NVARCHAR(200)      NULL,
    Telefono              NVARCHAR(50)       NULL,
    City                  NVARCHAR(100)      NOT NULL DEFAULT 'Desconocida',
    Country               NVARCHAR(100)      NOT NULL DEFAULT 'Desconocido',
    -- Atributos enriquecidos (API REST)
    Region                NVARCHAR(100)      NOT NULL DEFAULT 'Desconocida',
    TipoCliente           NVARCHAR(50)       NOT NULL DEFAULT 'Desconocido',
    RangoEdad             NVARCHAR(20)       NOT NULL DEFAULT 'Desconocido',
    Genero                NVARCHAR(20)       NOT NULL DEFAULT 'Desconocido',
    -- SCD Tipo 2: Control de versiones históricas
    FechaInicioVigencia   DATE               NOT NULL DEFAULT '1900-01-01',
    FechaFinVigencia      DATE               NOT NULL DEFAULT '9999-12-31',
    EsActual              BIT                NOT NULL DEFAULT 1,
    -- Auditoría
    FechaCarga            DATETIME2(3)       NOT NULL DEFAULT SYSDATETIME(),
    CONSTRAINT PK_DimCliente PRIMARY KEY CLUSTERED (ClienteKey)
);

-- Índice para lookups ETL (buscar por ID de negocio)
CREATE NONCLUSTERED INDEX IX_DimCliente_CustomerID
    ON dim.Cliente(CustomerID, EsActual)
    INCLUDE (ClienteKey, NombreCompleto, City, Country);

-- Índice para análisis por geografía
CREATE NONCLUSTERED INDEX IX_DimCliente_Geo
    ON dim.Cliente(Country, Region, City)
    INCLUDE (ClienteKey, NombreCompleto, TipoCliente)
    WHERE EsActual = 1;
GO

-- ============================================================
-- REGISTROS ESPECIALES (eliminan NULLs en tabla de hechos)
-- ============================================================
SET IDENTITY_INSERT dim.Cliente ON;

INSERT INTO dim.Cliente (ClienteKey, CustomerID, NombreCompleto, Email, Telefono,
    City, Country, Region, TipoCliente, RangoEdad, Genero,
    FechaInicioVigencia, FechaFinVigencia, EsActual)
VALUES
    -- ID = -1: Cliente desconocido (no se pudo identificar)
    (-1, 'UNKNOWN', 'Cliente Desconocido', NULL, NULL,
     'Desconocida', 'Desconocido', 'Desconocida', 'Desconocido', 'Desconocido', 'Desconocido',
     '1900-01-01', '9999-12-31', 1),
    -- ID = 0: No aplica (ventas sin cliente asignado)
    (0, 'NA', 'No Aplica', NULL, NULL,
     'No Aplica', 'No Aplica', 'No Aplica', 'No Aplica', 'No Aplica', 'No Aplica',
     '1900-01-01', '9999-12-31', 1);

SET IDENTITY_INSERT dim.Cliente OFF;
GO

PRINT 'dim.Cliente creada con SCD Tipo 2 y registros especiales (-1, 0).';
GO
