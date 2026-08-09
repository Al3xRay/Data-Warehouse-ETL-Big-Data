-- ============================================================
-- SCRIPT: 02_Crear_Tablas_ODS.sql
-- CAPA   : Operational Data Store (ODS)
-- PROPÓSITO: Crear tablas de staging y control de carga
-- ESTRUCTURA REAL basada en CSVs del proyecto:
--   customers.csv  → CustomerID, FirstName, LastName, Email, Phone, City, Country
--   products.csv   → ProductID, ProductName, Category, Price, Stock
--   orders.csv     → OrderID, CustomerID, OrderDate, Status
--   order_details  → OrderID, ProductID, Quantity, TotalPrice
-- ============================================================

USE ODS_SistemaVentas;
GO

-- ============================================================
-- TABLA: stg.ControlCarga
-- Control y trazabilidad de cada ciclo ETL
-- ============================================================
IF OBJECT_ID('stg.ControlCarga', 'U') IS NOT NULL DROP TABLE stg.ControlCarga;
GO

CREATE TABLE stg.ControlCarga (
    IdCarga              INT IDENTITY(1,1)   NOT NULL,
    FechaInicioCarga     DATETIME2(3)        NOT NULL DEFAULT SYSDATETIME(),
    FechaFinCarga        DATETIME2(3)        NULL,
    TipoFuente           VARCHAR(30)         NOT NULL,   -- 'CSV', 'API_REST', 'BD_EXTERNA'
    NombreFuente         NVARCHAR(200)       NOT NULL,   -- 'customers.csv', 'api/products', etc.
    EstadoCarga          VARCHAR(20)         NOT NULL DEFAULT 'EN_PROCESO',
                         -- 'EN_PROCESO' | 'COMPLETADA' | 'FALLIDA' | 'PARCIAL'
    RegistrosTotales     INT                 NULL,
    RegistrosValidos     INT                 NULL,
    RegistrosRechazados  INT                 NULL,
    MensajeError         NVARCHAR(MAX)       NULL,
    UsuarioEjecucion     NVARCHAR(128)       NOT NULL DEFAULT SYSTEM_USER,
    CONSTRAINT PK_ControlCarga PRIMARY KEY CLUSTERED (IdCarga)
);

CREATE NONCLUSTERED INDEX IX_ControlCarga_Fecha
    ON stg.ControlCarga(FechaInicioCarga DESC)
    INCLUDE (EstadoCarga, TipoFuente, NombreFuente);
GO

-- ============================================================
-- TABLA: stg.Clientes
-- Staging para customers.csv y API REST de clientes
-- ============================================================
IF OBJECT_ID('stg.Clientes', 'U') IS NOT NULL DROP TABLE stg.Clientes;
GO

CREATE TABLE stg.Clientes (
    IdRegistro           BIGINT IDENTITY(1,1) NOT NULL,
    IdCarga              INT                  NOT NULL,
    -- Columnas del CSV (nombres originales respetados)
    CustomerID           NVARCHAR(50)         NULL,   -- Clave de negocio
    FirstName            NVARCHAR(100)        NULL,
    LastName             NVARCHAR(100)        NULL,
    Email                NVARCHAR(200)        NULL,
    Phone                NVARCHAR(50)         NULL,
    City                 NVARCHAR(100)        NULL,
    Country              NVARCHAR(100)        NULL,
    -- Columnas adicionales para API REST (enriquecimiento)
    Region               NVARCHAR(100)        NULL,
    TipoCliente          NVARCHAR(50)         NULL,   -- 'Mayorista','Minorista','Online'
    Edad                 INT                  NULL,
    Genero               NVARCHAR(20)         NULL,
    -- Metadatos de carga
    OrigenDatos          VARCHAR(30)          NOT NULL DEFAULT 'CSV',
    EsProcesado          BIT                  NOT NULL DEFAULT 0,
    FechaProcesamiento   DATETIME2(3)         NULL,
    ErrorValidacion      NVARCHAR(500)        NULL,
    CONSTRAINT PK_stg_Clientes        PRIMARY KEY CLUSTERED (IdRegistro),
    CONSTRAINT FK_stgClientes_Carga   FOREIGN KEY (IdCarga)
        REFERENCES stg.ControlCarga(IdCarga)
);

CREATE NONCLUSTERED INDEX IX_stg_Clientes_Carga
    ON stg.Clientes(IdCarga, EsProcesado)
    INCLUDE (CustomerID);
GO

-- ============================================================
-- TABLA: stg.Productos
-- Staging para products.csv y API REST de productos
-- ============================================================
IF OBJECT_ID('stg.Productos', 'U') IS NOT NULL DROP TABLE stg.Productos;
GO

CREATE TABLE stg.Productos (
    IdRegistro           BIGINT IDENTITY(1,1) NOT NULL,
    IdCarga              INT                  NOT NULL,
    -- Columnas del CSV
    ProductID            NVARCHAR(50)         NULL,   -- Clave de negocio
    ProductName          NVARCHAR(200)        NULL,
    Category             NVARCHAR(100)        NULL,
    Price                DECIMAL(18,4)        NULL,
    Stock                INT                  NULL,
    -- Columnas adicionales para API REST (enriquecimiento)
    SubCategory          NVARCHAR(100)        NULL,
    Moneda               VARCHAR(10)          NULL DEFAULT 'USD',
    Estado               NVARCHAR(20)         NULL DEFAULT 'Activo',
    -- Metadatos de carga
    OrigenDatos          VARCHAR(30)          NOT NULL DEFAULT 'CSV',
    EsProcesado          BIT                  NOT NULL DEFAULT 0,
    FechaProcesamiento   DATETIME2(3)         NULL,
    ErrorValidacion      NVARCHAR(500)        NULL,
    CONSTRAINT PK_stg_Productos       PRIMARY KEY CLUSTERED (IdRegistro),
    CONSTRAINT FK_stgProductos_Carga  FOREIGN KEY (IdCarga)
        REFERENCES stg.ControlCarga(IdCarga)
);

CREATE NONCLUSTERED INDEX IX_stg_Productos_Carga
    ON stg.Productos(IdCarga, EsProcesado)
    INCLUDE (ProductID);
GO

-- ============================================================
-- TABLA: stg.Ordenes
-- Staging para orders.csv y BD externa de historial
-- ============================================================
IF OBJECT_ID('stg.Ordenes', 'U') IS NOT NULL DROP TABLE stg.Ordenes;
GO

CREATE TABLE stg.Ordenes (
    IdRegistro           BIGINT IDENTITY(1,1) NOT NULL,
    IdCarga              INT                  NOT NULL,
    -- Columnas del CSV
    OrderID              NVARCHAR(50)         NULL,   -- Clave de negocio
    CustomerID           NVARCHAR(50)         NULL,
    OrderDate            NVARCHAR(50)         NULL,   -- VARCHAR para aceptar formatos sucios
    Status               NVARCHAR(50)         NULL,   -- 'Shipped','Delivered','Cancelled','Pending'
    -- Columnas adicionales (API / BD externa)
    MetodoPago           NVARCHAR(50)         NULL,
    IdVendedor           NVARCHAR(50)         NULL,
    NumeroFactura        NVARCHAR(50)         NULL,
    -- Metadatos de carga
    OrigenDatos          VARCHAR(30)          NOT NULL DEFAULT 'CSV',
    EsProcesado          BIT                  NOT NULL DEFAULT 0,
    FechaProcesamiento   DATETIME2(3)         NULL,
    ErrorValidacion      NVARCHAR(500)        NULL,
    CONSTRAINT PK_stg_Ordenes       PRIMARY KEY CLUSTERED (IdRegistro),
    CONSTRAINT FK_stgOrdenes_Carga  FOREIGN KEY (IdCarga)
        REFERENCES stg.ControlCarga(IdCarga)
);

CREATE NONCLUSTERED INDEX IX_stg_Ordenes_Carga
    ON stg.Ordenes(IdCarga, EsProcesado)
    INCLUDE (OrderID, CustomerID);
GO

-- ============================================================
-- TABLA: stg.DetalleOrdenes
-- Staging para order_details.csv — grano real de la venta
-- ============================================================
IF OBJECT_ID('stg.DetalleOrdenes', 'U') IS NOT NULL DROP TABLE stg.DetalleOrdenes;
GO

CREATE TABLE stg.DetalleOrdenes (
    IdRegistro           BIGINT IDENTITY(1,1) NOT NULL,
    IdCarga              INT                  NOT NULL,
    -- Columnas del CSV
    OrderID              NVARCHAR(50)         NULL,
    ProductID            NVARCHAR(50)         NULL,
    Quantity             INT                  NULL,
    TotalPrice           DECIMAL(18,4)        NULL,
    -- Columnas calculadas durante transformación
    PrecioUnitarioCalculado DECIMAL(18,4)     NULL,   -- TotalPrice / Quantity
    Descuento            DECIMAL(5,2)         NULL DEFAULT 0,
    Impuesto             DECIMAL(18,4)        NULL DEFAULT 0,
    -- Metadatos de carga
    OrigenDatos          VARCHAR(30)          NOT NULL DEFAULT 'CSV',
    EsProcesado          BIT                  NOT NULL DEFAULT 0,
    FechaProcesamiento   DATETIME2(3)         NULL,
    ErrorValidacion      NVARCHAR(500)        NULL,
    CONSTRAINT PK_stg_DetalleOrdenes       PRIMARY KEY CLUSTERED (IdRegistro),
    CONSTRAINT FK_stgDetalleOrdenes_Carga  FOREIGN KEY (IdCarga)
        REFERENCES stg.ControlCarga(IdCarga)
);

CREATE NONCLUSTERED INDEX IX_stg_DetalleOrdenes_Carga
    ON stg.DetalleOrdenes(IdCarga, EsProcesado)
    INCLUDE (OrderID, ProductID);
GO



-- ============================================================
-- TABLA: stg.ErroresValidacion
-- Registro detallado de registros rechazados
-- ============================================================
IF OBJECT_ID('stg.ErroresValidacion', 'U') IS NOT NULL DROP TABLE stg.ErroresValidacion;
GO

CREATE TABLE stg.ErroresValidacion (
    IdError              BIGINT IDENTITY(1,1) NOT NULL,
    IdCarga              INT                  NOT NULL,
    TablaOrigen          VARCHAR(50)          NOT NULL,  -- 'stg.Clientes', 'stg.Ordenes', etc.
    IdRegistroOrigen     BIGINT               NOT NULL,
    CampoError           NVARCHAR(100)        NOT NULL,
    ValorOriginal        NVARCHAR(500)        NULL,
    TipoError            VARCHAR(50)          NOT NULL,
        -- 'NULO_REQUERIDO' | 'FORMATO_INVALIDO' | 'RANGO_FUERA' | 'DUPLICADO' | 'FK_INVALIDA'
    DescripcionError     NVARCHAR(500)        NOT NULL,
    Severidad            VARCHAR(20)          NOT NULL DEFAULT 'ERROR',
        -- 'ADVERTENCIA' | 'ERROR' | 'CRITICO'
    FechaDeteccion       DATETIME2(3)         NOT NULL DEFAULT SYSDATETIME(),
    CONSTRAINT PK_ErroresValidacion       PRIMARY KEY CLUSTERED (IdError),
    CONSTRAINT FK_Errores_Carga           FOREIGN KEY (IdCarga)
        REFERENCES stg.ControlCarga(IdCarga)
);
GO

PRINT 'Tablas ODS creadas correctamente: ControlCarga, Clientes, Productos, Ordenes, DetalleOrdenes, ErroresValidacion';
GO
