-- ============================================================
-- SCRIPT: 01_Crear_DM_Ventas.sql
-- CAPA   : Data Mart — Ventas
-- PROPÓSITO: Crear la base de datos DM_Ventas con tablas
--            pre-agregadas por período para consultas rápidas
-- SE ALIMENTA: Exclusivamente desde DW_SistemaVentas
-- ============================================================

USE master;
GO

IF EXISTS (SELECT name FROM sys.databases WHERE name = N'DM_Ventas')
BEGIN
    ALTER DATABASE DM_Ventas SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE DM_Ventas;
END
GO

CREATE DATABASE DM_Ventas COLLATE Modern_Spanish_CI_AI;
GO
ALTER DATABASE DM_Ventas SET RECOVERY SIMPLE;
GO

USE DM_Ventas;
GO

CREATE SCHEMA mart;
GO

-- ============================================================
-- TABLA: mart.VentasMensualesPorProducto
-- Responde: ¿Cuáles son los productos más vendidos? (mensual)
-- ============================================================
IF OBJECT_ID('mart.VentasMensualesPorProducto', 'U') IS NOT NULL
    DROP TABLE mart.VentasMensualesPorProducto;
GO

CREATE TABLE mart.VentasMensualesPorProducto (
    FechaKey_Mes          INT               NOT NULL,  -- YYYYMM01
    ProductoKey           INT               NOT NULL,
    NombreProducto        NVARCHAR(200)     NOT NULL,
    Category              NVARCHAR(100)     NOT NULL,
    SubCategory           NVARCHAR(100)     NOT NULL,
    Anio                  SMALLINT          NOT NULL,
    Mes                   TINYINT           NOT NULL,
    NombreMes             NVARCHAR(20)      NOT NULL,
    NombreTrimestre       VARCHAR(10)       NOT NULL,
    -- Medidas
    TotalVentas           DECIMAL(18,4)     NOT NULL DEFAULT 0,
    TotalCantidad         INT               NOT NULL DEFAULT 0,
    TotalTransacciones    INT               NOT NULL DEFAULT 0,
    PrecioPromedioVenta   DECIMAL(18,4)     NOT NULL DEFAULT 0,
    MargenBrutoTotal      DECIMAL(18,4)     NOT NULL DEFAULT 0,
    PorcentajeMargen      DECIMAL(5,2)      NOT NULL DEFAULT 0,
    -- Ranking mensual
    RankingVentasMes      INT               NULL,
    RankingCantidadMes    INT               NULL,
    -- Acumulado año (YTD)
    VentasYTD             DECIMAL(18,4)     NOT NULL DEFAULT 0,
    -- Auditoría
    FechaActualizacion    DATETIME2(3)      NOT NULL DEFAULT SYSDATETIME(),
    CONSTRAINT PK_VentasMensProd
        PRIMARY KEY CLUSTERED (FechaKey_Mes, ProductoKey)
);
GO

-- ============================================================
-- TABLA: mart.VentasMensualesPorCliente
-- Responde: ¿Qué clientes realizan más compras? Top 5
-- ============================================================
IF OBJECT_ID('mart.VentasMensualesPorCliente', 'U') IS NOT NULL
    DROP TABLE mart.VentasMensualesPorCliente;
GO

CREATE TABLE mart.VentasMensualesPorCliente (
    FechaKey_Mes          INT               NOT NULL,
    ClienteKey            INT               NOT NULL,
    NombreCliente         NVARCHAR(200)     NOT NULL,
    Country               NVARCHAR(100)     NOT NULL,
    City                  NVARCHAR(100)     NOT NULL,
    TipoCliente           NVARCHAR(50)      NOT NULL,
    Anio                  SMALLINT          NOT NULL,
    Mes                   TINYINT           NOT NULL,
    NombreMes             NVARCHAR(20)      NOT NULL,
    -- Medidas
    TotalVentas           DECIMAL(18,4)     NOT NULL DEFAULT 0,
    TotalCantidad         INT               NOT NULL DEFAULT 0,
    TotalTransacciones    INT               NOT NULL DEFAULT 0,
    ProductosDistintos    INT               NOT NULL DEFAULT 0,
    PromedioVentaPorTx    DECIMAL(18,4)     NOT NULL DEFAULT 0,
    -- Ranking
    RankingClientesMes    INT               NULL,
    FechaActualizacion    DATETIME2(3)      NOT NULL DEFAULT SYSDATETIME(),
    CONSTRAINT PK_VentasMensCli
        PRIMARY KEY CLUSTERED (FechaKey_Mes, ClienteKey)
);
GO

-- ============================================================
-- TABLA: mart.VentasPorRegion
-- Responde: ¿Cuál es el volumen de ventas por país/ciudad?
-- ============================================================
IF OBJECT_ID('mart.VentasPorRegion', 'U') IS NOT NULL
    DROP TABLE mart.VentasPorRegion;
GO

CREATE TABLE mart.VentasPorRegion (
    FechaKey_Mes          INT               NOT NULL,
    Country               NVARCHAR(100)     NOT NULL,
    City                  NVARCHAR(100)     NOT NULL,
    Anio                  SMALLINT          NOT NULL,
    Mes                   TINYINT           NOT NULL,
    NombreMes             NVARCHAR(20)      NOT NULL,
    -- Medidas
    TotalVentas           DECIMAL(18,4)     NOT NULL DEFAULT 0,
    TotalTransacciones    INT               NOT NULL DEFAULT 0,
    ClientesUnicos        INT               NOT NULL DEFAULT 0,
    TicketPromedio        DECIMAL(18,4)     NOT NULL DEFAULT 0,
    FechaActualizacion    DATETIME2(3)      NOT NULL DEFAULT SYSDATETIME(),
    CONSTRAINT PK_VentasRegion
        PRIMARY KEY CLUSTERED (FechaKey_Mes, Country, City)
);
GO

-- ============================================================
-- TABLA: mart.VentasPorCategoria
-- Responde: ¿Qué % de ventas representa cada categoría?
-- ============================================================
IF OBJECT_ID('mart.VentasPorCategoria', 'U') IS NOT NULL
    DROP TABLE mart.VentasPorCategoria;
GO

CREATE TABLE mart.VentasPorCategoria (
    FechaKey_Mes          INT               NOT NULL,
    Category              NVARCHAR(100)     NOT NULL,
    SubCategory           NVARCHAR(100)     NOT NULL,
    Anio                  SMALLINT          NOT NULL,
    Mes                   TINYINT           NOT NULL,
    -- Medidas
    TotalVentas           DECIMAL(18,4)     NOT NULL DEFAULT 0,
    TotalCantidad         INT               NOT NULL DEFAULT 0,
    TotalTransacciones    INT               NOT NULL DEFAULT 0,
    PorcentajeDelTotal    DECIMAL(5,2)      NOT NULL DEFAULT 0,
    FechaActualizacion    DATETIME2(3)      NOT NULL DEFAULT SYSDATETIME(),
    CONSTRAINT PK_VentasCategoria
        PRIMARY KEY CLUSTERED (FechaKey_Mes, Category, SubCategory)
);
GO

-- ============================================================
-- TABLA: mart.KPIsVentas  ← TABLA MAESTRA DE KPIs
-- Responde: Todos los indicadores clave mensuales del negocio
-- ============================================================
IF OBJECT_ID('mart.KPIsVentas', 'U') IS NOT NULL
    DROP TABLE mart.KPIsVentas;
GO

CREATE TABLE mart.KPIsVentas (
    FechaKey_Mes              INT               NOT NULL,
    Anio                      SMALLINT          NOT NULL,
    Mes                       TINYINT           NOT NULL,
    NombreMes                 NVARCHAR(20)      NOT NULL,
    NombreTrimestre           VARCHAR(10)       NOT NULL,
    -- KPIs de Volumen
    VentasTotales             DECIMAL(18,4)     NOT NULL DEFAULT 0,
    TransaccionesTotales      INT               NOT NULL DEFAULT 0,
    ClientesActivos           INT               NOT NULL DEFAULT 0,
    ProductosVendidos         INT               NOT NULL DEFAULT 0,
    TicketPromedio            DECIMAL(18,4)     NOT NULL DEFAULT 0,
    -- KPIs de Tendencia
    VentasMesAnterior         DECIMAL(18,4)     NOT NULL DEFAULT 0,
    CrecimientoMoM_Pct        DECIMAL(7,4)      NOT NULL DEFAULT 0,  -- % mes a mes
    VentasMismoMesAnioAnt     DECIMAL(18,4)     NOT NULL DEFAULT 0,
    CrecimientoYoY_Pct        DECIMAL(7,4)      NOT NULL DEFAULT 0,  -- % año a año
    -- KPIs Acumulados
    VentasYTD                 DECIMAL(18,4)     NOT NULL DEFAULT 0,  -- Year to date
    TransaccionesYTD          INT               NOT NULL DEFAULT 0,
    -- Top 5 (almacenados como JSON para flexibilidad en dashboards)
    Top5ProductosJSON         NVARCHAR(MAX)     NULL,
    Top5ClientesJSON          NVARCHAR(MAX)     NULL,
    Top3CategoriasJSON        NVARCHAR(MAX)     NULL,
    Top3PaisesJSON            NVARCHAR(MAX)     NULL,
    FechaActualizacion        DATETIME2(3)      NOT NULL DEFAULT SYSDATETIME(),
    CONSTRAINT PK_KPIsVentas PRIMARY KEY CLUSTERED (FechaKey_Mes)
);
GO

PRINT 'DM_Ventas creado con tablas: VentasMensualesPorProducto, VentasMensualesPorCliente, VentasPorRegion, VentasPorCategoria, KPIsVentas';
GO
