-- ============================================================
-- SCRIPT: 04_Dim_EstadoOrden_MetodoPago_FuenteDatos_Canal_Sentimiento.sql
-- CAPA   : DW — Dimensiones de dominio fijo
-- PROPÓSITO: Dimensiones pequeñas precargadas con valores estáticos
--            y datos enriquecidos
-- ============================================================

USE DW_SistemaVentas;
GO
SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================
-- DIMENSIÓN: EstadoOrden
-- Basada en valores reales del CSV: 'Shipped','Delivered','Cancelled','Pending'
-- ============================================================
IF OBJECT_ID('dim.EstadoOrden', 'U') IS NOT NULL DROP TABLE dim.EstadoOrden;
GO

CREATE TABLE dim.EstadoOrden (
    EstadoOrdenKey        INT IDENTITY(1,1)  NOT NULL,
    EstadoOrden           NVARCHAR(50)       NOT NULL,  -- Valor original del CSV
    EstadoOrdenES         NVARCHAR(50)       NOT NULL,  -- Traducción español
    EsEstadoFinal         BIT                NOT NULL DEFAULT 0,  -- Shipped/Delivered/Cancelled
    EsEstadoExitoso       BIT                NOT NULL DEFAULT 0,  -- Delivered/Shipped
    OrdenVisualizacion    TINYINT            NOT NULL DEFAULT 0,
    CONSTRAINT PK_DimEstadoOrden PRIMARY KEY CLUSTERED (EstadoOrdenKey)
);

SET IDENTITY_INSERT dim.EstadoOrden ON;
INSERT INTO dim.EstadoOrden (EstadoOrdenKey, EstadoOrden, EstadoOrdenES, EsEstadoFinal, EsEstadoExitoso, OrdenVisualizacion)
VALUES
    (-1, 'Unknown',   'Desconocido', 0, 0, 0),
    (0,  'NA',        'No Aplica',   0, 0, 0),
    (1,  'Pending',   'Pendiente',   0, 0, 1),
    (2,  'Shipped',   'Enviado',     1, 1, 2),
    (3,  'Delivered', 'Entregado',   1, 1, 3),
    (4,  'Cancelled', 'Cancelado',   1, 0, 4),
    (5,  'Returned',  'Devuelto',    1, 0, 5);
SET IDENTITY_INSERT dim.EstadoOrden OFF;
GO

-- ============================================================
-- DIMENSIÓN: MetodoPago
-- ============================================================
IF OBJECT_ID('dim.MetodoPago', 'U') IS NOT NULL DROP TABLE dim.MetodoPago;
GO

CREATE TABLE dim.MetodoPago (
    MetodoPagoKey         INT IDENTITY(1,1)  NOT NULL,
    MetodoPago            NVARCHAR(50)       NOT NULL,
    TipoMetodo            NVARCHAR(50)       NOT NULL DEFAULT 'Desconocido',
    -- 'Digital' | 'Efectivo' | 'Crédito' | 'Débito' | 'Transferencia'
    CONSTRAINT PK_DimMetodoPago PRIMARY KEY CLUSTERED (MetodoPagoKey)
);

SET IDENTITY_INSERT dim.MetodoPago ON;
INSERT INTO dim.MetodoPago (MetodoPagoKey, MetodoPago, TipoMetodo)
VALUES
    (-1, 'Desconocido',        'Desconocido'),
    (0,  'No Aplica',          'No Aplica'),
    (1,  'Tarjeta de Crédito', 'Crédito'),
    (2,  'Tarjeta de Débito',  'Débito'),
    (3,  'Efectivo',           'Efectivo'),
    (4,  'Transferencia',      'Transferencia'),
    (5,  'PayPal',             'Digital'),
    (6,  'Criptomoneda',       'Digital'),
    (7,  'Cheque',             'Transferencia');
SET IDENTITY_INSERT dim.MetodoPago OFF;
GO

-- ============================================================
-- DIMENSIÓN: FuenteDatos
-- Registra el origen de cada registro en las tablas de hechos
-- ============================================================
IF OBJECT_ID('dim.FuenteDatos', 'U') IS NOT NULL DROP TABLE dim.FuenteDatos;
GO

CREATE TABLE dim.FuenteDatos (
    FuenteDatosKey        INT IDENTITY(1,1)  NOT NULL,
    TipoFuente            NVARCHAR(50)       NOT NULL,
    -- 'Archivo CSV' | 'API REST' | 'Base de Datos Externa' | 'Manual'
    NombreFuente          NVARCHAR(200)      NOT NULL,
    Descripcion           NVARCHAR(500)      NULL,
    EsActiva              BIT                NOT NULL DEFAULT 1,
    CONSTRAINT PK_DimFuenteDatos PRIMARY KEY CLUSTERED (FuenteDatosKey)
);

SET IDENTITY_INSERT dim.FuenteDatos ON;
INSERT INTO dim.FuenteDatos (FuenteDatosKey, TipoFuente, NombreFuente, Descripcion, EsActiva)
VALUES
    (-1, 'Desconocido',       'Fuente Desconocida',        'Origen no identificado', 1),
    (0,  'No Aplica',         'No Aplica',                 'No aplica fuente', 1),
    (1,  'Archivo CSV',       'customers.csv',             'Clientes desde archivo CSV', 1),
    (2,  'Archivo CSV',       'products.csv',              'Productos desde archivo CSV', 1),
    (3,  'Archivo CSV',       'orders.csv',                'Órdenes desde archivo CSV', 1),
    (4,  'Archivo CSV',       'order_details.csv',         'Detalles de órdenes CSV', 1),
    (5,  'API REST',          'api/clientes',              'Clientes actualizados via API', 1),
    (6,  'API REST',          'api/productos',             'Productos actualizados via API', 1),
    (8,  'Base de Datos Externa', 'BD Historial Ventas',   'Historial SQL Server/MySQL', 1);
SET IDENTITY_INSERT dim.FuenteDatos OFF;
GO



PRINT 'Dimensiones de dominio creadas: EstadoOrden, MetodoPago, FuenteDatos.';
GO
