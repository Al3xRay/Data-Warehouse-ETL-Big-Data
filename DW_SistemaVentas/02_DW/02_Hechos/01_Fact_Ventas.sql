-- ============================================================
-- SCRIPT: 01_Fact_Ventas.sql
-- CAPA   : DW — Tablas de Hechos
-- PROPÓSITO: Crear fact.Ventas — tabla de hechos central
-- GRANO: Una fila por línea de detalle de orden (order_details)
--        JOIN con orders para obtener fecha, cliente, estado
-- FUENTES REALES:
--   order_details.csv → OrderID, ProductID, Quantity, TotalPrice
--   orders.csv        → OrderID, CustomerID, OrderDate, Status
-- ============================================================

USE DW_SistemaVentas;
GO

IF OBJECT_ID('fact.Ventas', 'U') IS NOT NULL DROP TABLE fact.Ventas;
GO

CREATE TABLE fact.Ventas (
    -- Surrogate Key de la tabla de hechos
    FactVentaId           BIGINT IDENTITY(1,1) NOT NULL,

    -- ========================
    -- CLAVES DIMENSIONALES (FK → surrogate keys)
    -- ========================
    FechaKey              INT               NOT NULL DEFAULT 19000101,
    ClienteKey            INT               NOT NULL DEFAULT -1,
    ProductoKey           INT               NOT NULL DEFAULT -1,
    EstadoOrdenKey        INT               NOT NULL DEFAULT -1,
    MetodoPagoKey         INT               NOT NULL DEFAULT -1,
    FuenteDatosKey        INT               NOT NULL DEFAULT -1,

    -- ========================
    -- DIMENSIÓN DEGENERADA
    -- (Clave de negocio sin tabla propia — ahorra un JOIN)
    -- ========================
    OrderID               NVARCHAR(50)      NULL,  -- ID de la orden origen

    -- ========================
    -- MEDIDAS (númericas, aditivas)
    -- ========================
    Cantidad              INT               NOT NULL DEFAULT 0,
    PrecioUnitario        DECIMAL(18,4)     NOT NULL DEFAULT 0,
    -- PrecioUnitario = TotalPrice / Quantity (calculado en ETL)
    MontoDescuento        DECIMAL(18,4)     NOT NULL DEFAULT 0,
    PorcentajeDescuento   DECIMAL(5,2)      NOT NULL DEFAULT 0,
    MontoImpuesto         DECIMAL(18,4)     NOT NULL DEFAULT 0,
    MontoVenta            DECIMAL(18,4)     NOT NULL DEFAULT 0,
    -- MontoVenta = TotalPrice del CSV (ya incluye precio final)
    MontoVentaConImpuesto DECIMAL(18,4)     NOT NULL DEFAULT 0,
    CostoProducto         DECIMAL(18,4)     NOT NULL DEFAULT 0,
    -- CostoProducto: si está disponible en la BD externa / API
    MargenBruto           DECIMAL(18,4)     NOT NULL DEFAULT 0,
    -- MargenBruto = MontoVenta - CostoProducto

    -- ========================
    -- AUDITORÍA
    -- ========================
    FechaCargaDW          DATETIME2(3)      NOT NULL DEFAULT SYSDATETIME(),
    IdCargaOrigen         INT               NULL,  -- Referencia a audit.CargaDW

    -- ========================
    -- CONSTRAINTS
    -- ========================
    CONSTRAINT PK_FactVentas PRIMARY KEY NONCLUSTERED (FactVentaId),
    CONSTRAINT FK_FactVentas_Tiempo FOREIGN KEY (FechaKey)
        REFERENCES dim.Tiempo(FechaKey),
    CONSTRAINT FK_FactVentas_Cliente FOREIGN KEY (ClienteKey)
        REFERENCES dim.Cliente(ClienteKey),
    CONSTRAINT FK_FactVentas_Producto FOREIGN KEY (ProductoKey)
        REFERENCES dim.Producto(ProductoKey),
    CONSTRAINT FK_FactVentas_EstadoOrden FOREIGN KEY (EstadoOrdenKey)
        REFERENCES dim.EstadoOrden(EstadoOrdenKey),
    CONSTRAINT FK_FactVentas_MetodoPago FOREIGN KEY (MetodoPagoKey)
        REFERENCES dim.MetodoPago(MetodoPagoKey),
    CONSTRAINT FK_FactVentas_FuenteDatos FOREIGN KEY (FuenteDatosKey)
        REFERENCES dim.FuenteDatos(FuenteDatosKey)
);
GO

-- ============================================================
-- CLUSTERED COLUMNSTORE INDEX
-- Reemplaza el clustered rowstore; optimiza SCANs analíticos
-- Compresión ~10x y rendimiento ~10x para aggregaciones (SUM/COUNT/AVG)
-- ============================================================
CREATE CLUSTERED COLUMNSTORE INDEX CCI_FactVentas
    ON fact.Ventas;
GO

-- ============================================================
-- ÍNDICES NONCLUSTERED (B-Tree sobre el Columnstore)
-- SQL Server 2016+ permite combinar ambos tipos
-- ============================================================

-- Consultas por fecha (tendencias temporales)
CREATE NONCLUSTERED INDEX IX_FactVentas_Fecha
    ON fact.Ventas(FechaKey)
    INCLUDE (MontoVenta, Cantidad, ProductoKey, ClienteKey);

-- Consultas por producto (ranking, categorías)
CREATE NONCLUSTERED INDEX IX_FactVentas_Producto
    ON fact.Ventas(ProductoKey, FechaKey)
    INCLUDE (MontoVenta, Cantidad, MargenBruto);

-- Consultas por cliente (Top 5, segmentación)
CREATE NONCLUSTERED INDEX IX_FactVentas_Cliente
    ON fact.Ventas(ClienteKey, FechaKey)
    INCLUDE (MontoVenta, Cantidad);

-- Búsqueda por OrderID (drill-through a orden específica)
CREATE NONCLUSTERED INDEX IX_FactVentas_OrderID
    ON fact.Ventas(OrderID)
    INCLUDE (FechaKey, ClienteKey, ProductoKey, MontoVenta);
GO

PRINT 'fact.Ventas creada con Clustered Columnstore Index y 4 índices nonclustered.';
GO
