-- ============================================================
-- SCRIPT: 03_Dim_Producto.sql
-- CAPA   : DW — Dimensiones
-- PROPÓSITO: Crear dim.Producto con soporte SCD Tipo 2
-- FUENTE REAL: products.csv
--   ProductID, ProductName, Category, Price, Stock
-- ============================================================

USE DW_SistemaVentas;
GO
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dim.Producto', 'U') IS NOT NULL DROP TABLE dim.Producto;
GO

CREATE TABLE dim.Producto (
    -- Surrogate Key
    ProductoKey           INT IDENTITY(1,1)  NOT NULL,
    -- Business Key
    ProductID             NVARCHAR(50)       NOT NULL,
    -- Atributos (de products.csv)
    NombreProducto        NVARCHAR(200)      NOT NULL DEFAULT 'Desconocido',
    Category              NVARCHAR(100)      NOT NULL DEFAULT 'Sin Categoría',
    -- SubCategory enriquecida desde API
    SubCategory           NVARCHAR(100)      NOT NULL DEFAULT 'Sin SubCategoría',
    PrecioLista           DECIMAL(18,4)      NOT NULL DEFAULT 0,
    Stock                 INT                NULL,
    Moneda                VARCHAR(10)        NOT NULL DEFAULT 'USD',
    Estado                NVARCHAR(20)       NOT NULL DEFAULT 'Activo',
    -- SCD Tipo 2
    FechaInicioVigencia   DATE               NOT NULL DEFAULT '1900-01-01',
    FechaFinVigencia      DATE               NOT NULL DEFAULT '9999-12-31',
    EsActual              BIT                NOT NULL DEFAULT 1,
    -- Auditoría
    FechaCarga            DATETIME2(3)       NOT NULL DEFAULT SYSDATETIME(),
    CONSTRAINT PK_DimProducto PRIMARY KEY CLUSTERED (ProductoKey)
);

CREATE NONCLUSTERED INDEX IX_DimProducto_ProductID
    ON dim.Producto(ProductID, EsActual)
    INCLUDE (ProductoKey, NombreProducto, Category, PrecioLista);

CREATE NONCLUSTERED INDEX IX_DimProducto_Categoria
    ON dim.Producto(Category, SubCategory)
    INCLUDE (ProductoKey, NombreProducto, PrecioLista)
    WHERE EsActual = 1;
GO

-- ============================================================
-- REGISTROS ESPECIALES
-- ============================================================
SET IDENTITY_INSERT dim.Producto ON;

INSERT INTO dim.Producto (ProductoKey, ProductID, NombreProducto, Category, SubCategory,
    PrecioLista, Stock, Estado, FechaInicioVigencia, FechaFinVigencia, EsActual)
VALUES
    (-1, 'UNKNOWN', 'Producto Desconocido', 'Desconocida', 'Desconocida',
     0, NULL, 'Desconocido', '1900-01-01', '9999-12-31', 1),
    (0, 'NA', 'No Aplica', 'No Aplica', 'No Aplica',
     0, NULL, 'No Aplica', '1900-01-01', '9999-12-31', 1);

SET IDENTITY_INSERT dim.Producto OFF;
GO

PRINT 'dim.Producto creada con SCD Tipo 2 y registros especiales.';
GO
