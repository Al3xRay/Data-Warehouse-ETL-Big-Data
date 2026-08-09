-- ============================================================
-- SCRIPT: 01_Carga_Manual_CSV.sql
-- CAPA   : Utilidades
-- PROPÓSITO: Cargar los datos reales de los CSV del proyecto
--            directamente a ODS para pruebas sin el Worker Service
-- ARCHIVOS:
--   customers.csv    → 5,000 registros
--   products.csv     → 2,000 registros
--   orders.csv       → 20,000 registros
--   order_details.csv → 60,161 registros
--
-- ⚠️ AJUSTAR: Cambiar la ruta BULK INSERT según tu servidor SQL
-- ============================================================

USE ODS_SistemaVentas;
GO

DECLARE @RutaBase NVARCHAR(500) =
    N'C:\Users\alexa\OneDrive\Desktop\Big Data\Archivo CSV Análisis de Ventas-20260603\';

-- ============================================================
-- PASO 1: Registrar la carga en ControlCarga
-- ============================================================
DECLARE @IdCarga INT;

INSERT INTO stg.ControlCarga (TipoFuente, NombreFuente, RegistrosTotales)
VALUES ('CSV', 'Carga inicial - todos los CSV del proyecto', 87161);
-- 5000 + 2000 + 20000 + 60161 = 87161 registros totales

SET @IdCarga = SCOPE_IDENTITY();
PRINT 'Carga registrada con IdCarga = ' + CAST(@IdCarga AS VARCHAR);

-- ============================================================
-- PASO 2: Cargar customers.csv → stg.Clientes
-- ============================================================
PRINT 'Cargando customers.csv...';

CREATE TABLE #ClientesCSV (
    CustomerID NVARCHAR(50),
    FirstName NVARCHAR(100),
    LastName NVARCHAR(100),
    Email NVARCHAR(200),
    Phone NVARCHAR(50),
    City NVARCHAR(100),
    Country NVARCHAR(100)
);

BULK INSERT #ClientesCSV
FROM 'C:\Users\alexa\OneDrive\Desktop\Big Data\Archivo CSV Análisis de Ventas-20260603\customers.csv'
WITH (
    FIRSTROW = 2,
    FIELDTERMINATOR = ',',
    ROWTERMINATOR = '0x0a',
    CODEPAGE = '65001',
    TABLOCK
);

INSERT INTO stg.Clientes (IdCarga, CustomerID, FirstName, LastName, Email, Phone, City, Country)
SELECT @IdCarga, CustomerID, FirstName, LastName, Email, Phone, City, Country FROM #ClientesCSV;

DECLARE @FilasClientes INT = @@ROWCOUNT;
PRINT 'customers.csv: ' + CAST(@FilasClientes AS VARCHAR) + ' registros cargados.';
DROP TABLE #ClientesCSV;

-- ============================================================
-- PASO 3: Cargar products.csv → stg.Productos
-- ============================================================
PRINT 'Cargando products.csv...';

CREATE TABLE #ProductosCSV (
    ProductID NVARCHAR(50),
    ProductName NVARCHAR(200),
    Category NVARCHAR(100),
    Price NVARCHAR(100),
    Stock NVARCHAR(100)
);

BULK INSERT #ProductosCSV
FROM 'C:\Users\alexa\OneDrive\Desktop\Big Data\Archivo CSV Análisis de Ventas-20260603\products.csv'
WITH (
    FIRSTROW = 2,
    FIELDTERMINATOR = ',',
    ROWTERMINATOR = '0x0a',
    CODEPAGE = '65001',
    TABLOCK
);

INSERT INTO stg.Productos (IdCarga, ProductID, ProductName, Category, Price, Stock)
SELECT @IdCarga, ProductID, ProductName, Category, Price, Stock FROM #ProductosCSV;

DECLARE @FilasProductos INT = @@ROWCOUNT;
PRINT 'products.csv: ' + CAST(@FilasProductos AS VARCHAR) + ' registros cargados.';
DROP TABLE #ProductosCSV;

-- ============================================================
-- PASO 4: Cargar orders.csv → stg.Ordenes
-- ============================================================
PRINT 'Cargando orders.csv...';

CREATE TABLE #OrdenesCSV (
    OrderID NVARCHAR(50),
    CustomerID NVARCHAR(50),
    OrderDate NVARCHAR(50),
    Status NVARCHAR(50)
);

BULK INSERT #OrdenesCSV
FROM 'C:\Users\alexa\OneDrive\Desktop\Big Data\Archivo CSV Análisis de Ventas-20260603\orders.csv'
WITH (
    FIRSTROW = 2,
    FIELDTERMINATOR = ',',
    ROWTERMINATOR = '0x0a',
    CODEPAGE = '65001',
    TABLOCK
);

INSERT INTO stg.Ordenes (IdCarga, OrderID, CustomerID, OrderDate, Status)
SELECT @IdCarga, OrderID, CustomerID, OrderDate, Status FROM #OrdenesCSV;

DECLARE @FilasOrdenes INT = @@ROWCOUNT;
PRINT 'orders.csv: ' + CAST(@FilasOrdenes AS VARCHAR) + ' registros cargados.';
DROP TABLE #OrdenesCSV;

-- ============================================================
-- PASO 5: Cargar order_details.csv → stg.DetalleOrdenes
-- ============================================================
PRINT 'Cargando order_details.csv...';

CREATE TABLE #DetalleOrdenesCSV (
    OrderID NVARCHAR(50),
    ProductID NVARCHAR(50),
    Quantity NVARCHAR(100),
    TotalPrice NVARCHAR(100)
);

BULK INSERT #DetalleOrdenesCSV
FROM 'C:\Users\alexa\OneDrive\Desktop\Big Data\Archivo CSV Análisis de Ventas-20260603\order_details.csv'
WITH (
    FIRSTROW = 2,
    FIELDTERMINATOR = ',',
    ROWTERMINATOR = '0x0a',
    CODEPAGE = '65001',
    TABLOCK
);

INSERT INTO stg.DetalleOrdenes (IdCarga, OrderID, ProductID, Quantity, TotalPrice)
SELECT @IdCarga, OrderID, ProductID, Quantity, TotalPrice FROM #DetalleOrdenesCSV;

DECLARE @FilasDetalle INT = @@ROWCOUNT;
PRINT 'order_details.csv: ' + CAST(@FilasDetalle AS VARCHAR) + ' registros cargados.';
DROP TABLE #DetalleOrdenesCSV;

-- ============================================================
-- PASO 6: Ejecutar validación completa en ODS
-- ============================================================
PRINT 'Ejecutando validación...';
EXEC stg.EjecutarValidacionCompleta @IdCarga;

-- ============================================================
-- PASO 7: Verificar resultados
-- ============================================================
SELECT
    'stg.Clientes'       AS Tabla, COUNT(*) AS Total,
    SUM(CASE WHEN EsProcesado = 1 THEN 1 ELSE 0 END) AS Validos,
    SUM(CASE WHEN ErrorValidacion IS NOT NULL THEN 1 ELSE 0 END) AS ConError
FROM stg.Clientes WHERE IdCarga = @IdCarga
UNION ALL
SELECT 'stg.Productos', COUNT(*),
    SUM(CASE WHEN EsProcesado = 1 THEN 1 ELSE 0 END),
    SUM(CASE WHEN ErrorValidacion IS NOT NULL THEN 1 ELSE 0 END)
FROM stg.Productos WHERE IdCarga = @IdCarga
UNION ALL
SELECT 'stg.Ordenes', COUNT(*),
    SUM(CASE WHEN EsProcesado = 1 THEN 1 ELSE 0 END),
    SUM(CASE WHEN ErrorValidacion IS NOT NULL THEN 1 ELSE 0 END)
FROM stg.Ordenes WHERE IdCarga = @IdCarga
UNION ALL
SELECT 'stg.DetalleOrdenes', COUNT(*),
    SUM(CASE WHEN EsProcesado = 1 THEN 1 ELSE 0 END),
    SUM(CASE WHEN ErrorValidacion IS NOT NULL THEN 1 ELSE 0 END)
FROM stg.DetalleOrdenes WHERE IdCarga = @IdCarga;

-- ============================================================
-- PASO 8: Ejecutar pipeline completo DW + Data Marts
-- ============================================================
PRINT '';
PRINT 'Ejecutando pipeline DW...';

-- Detectar el período de datos (mes/año más frecuente en orders.csv)
DECLARE @Anio SMALLINT = 2025;
DECLARE @Mes  TINYINT  = 1;  -- Ajustar según datos

SELECT TOP 1
    @Anio = YEAR(TRY_CAST(OrderDate AS DATE)),
    @Mes  = MONTH(TRY_CAST(OrderDate AS DATE))
FROM stg.Ordenes
WHERE IdCarga = @IdCarga AND TRY_CAST(OrderDate AS DATE) IS NOT NULL
GROUP BY YEAR(TRY_CAST(OrderDate AS DATE)), MONTH(TRY_CAST(OrderDate AS DATE))
ORDER BY COUNT(*) DESC;

PRINT 'Período detectado: ' + CAST(@Anio AS VARCHAR) + '-' + CAST(@Mes AS VARCHAR);

EXEC DW_SistemaVentas.etl.EjecutarPipelineCompleto
    @IdCargaODS = @IdCarga,
    @Anio       = @Anio,
    @Mes        = @Mes;

PRINT '';
PRINT '✅ Carga inicial completada. Verificar con las consultas de 05_Consultas_KPIs\';
GO

-- ============================================================
-- VERIFICACIÓN RÁPIDA POST-CARGA
-- ============================================================
PRINT '';
PRINT '--- RESUMEN POST-CARGA ---';

SELECT 'DW - dim.Cliente'  AS Objeto, COUNT(*) AS Filas FROM DW_SistemaVentas.dim.Cliente
UNION ALL
SELECT 'DW - dim.Producto',    COUNT(*) FROM DW_SistemaVentas.dim.Producto
UNION ALL
SELECT 'DW - fact.Ventas',     COUNT(*) FROM DW_SistemaVentas.fact.Ventas
UNION ALL
SELECT 'DM_Ventas - KPIs',     COUNT(*) FROM DM_Ventas.mart.KPIsVentas
UNION ALL
SELECT 'DM_Ventas - Por Producto', COUNT(*) FROM DM_Ventas.mart.VentasMensualesPorProducto;
GO
