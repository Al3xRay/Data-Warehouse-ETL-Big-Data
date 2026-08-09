-- ============================================================
-- SCRIPT: 03_SP_Validacion_ODS.sql
-- CAPA   : ODS — Procedimientos de Validación y Limpieza
-- PROPÓSITO: Validar datos staging antes de pasarlos al DW
-- ============================================================

USE ODS_SistemaVentas;
GO

-- ============================================================
-- SP: stg.ValidarClientes
-- ============================================================
CREATE OR ALTER PROCEDURE stg.ValidarClientes
    @IdCarga INT
AS
BEGIN
    SET NOCOUNT ON;

    -- 1. CustomerID nulo o vacío (CRITICO)
    INSERT INTO stg.ErroresValidacion
        (IdCarga, TablaOrigen, IdRegistroOrigen, CampoError, ValorOriginal, TipoError, DescripcionError, Severidad)
    SELECT @IdCarga, 'stg.Clientes', IdRegistro, 'CustomerID',
           CustomerID, 'NULO_REQUERIDO', 'CustomerID es requerido', 'CRITICO'
    FROM stg.Clientes
    WHERE IdCarga = @IdCarga
      AND (CustomerID IS NULL OR LTRIM(RTRIM(CustomerID)) = '');

    UPDATE stg.Clientes
    SET ErrorValidacion = 'CustomerID requerido'
    WHERE IdCarga = @IdCarga
      AND (CustomerID IS NULL OR LTRIM(RTRIM(CustomerID)) = '');

    -- 2. Email con formato inválido (ADVERTENCIA)
    INSERT INTO stg.ErroresValidacion
        (IdCarga, TablaOrigen, IdRegistroOrigen, CampoError, ValorOriginal, TipoError, DescripcionError, Severidad)
    SELECT @IdCarga, 'stg.Clientes', IdRegistro, 'Email',
           Email, 'FORMATO_INVALIDO', 'Email no contiene @', 'ADVERTENCIA'
    FROM stg.Clientes
    WHERE IdCarga = @IdCarga
      AND Email IS NOT NULL
      AND Email NOT LIKE '%@%.%'
      AND ErrorValidacion IS NULL;

    -- 3. Duplicados dentro de la misma carga (ERROR)
    ;WITH Duplicados AS (
        SELECT IdRegistro,
               ROW_NUMBER() OVER (PARTITION BY CustomerID ORDER BY IdRegistro) AS rn
        FROM stg.Clientes
        WHERE IdCarga = @IdCarga AND ErrorValidacion IS NULL
    )
    UPDATE stg.Clientes
    SET ErrorValidacion = 'CustomerID duplicado en la misma carga'
    WHERE IdRegistro IN (SELECT IdRegistro FROM Duplicados WHERE rn > 1);

    INSERT INTO stg.ErroresValidacion
        (IdCarga, TablaOrigen, IdRegistroOrigen, CampoError, ValorOriginal, TipoError, DescripcionError, Severidad)
    SELECT @IdCarga, 'stg.Clientes', IdRegistro, 'CustomerID',
           CustomerID, 'DUPLICADO', 'CustomerID duplicado en la misma carga', 'ERROR'
    FROM stg.Clientes
    WHERE IdCarga = @IdCarga
      AND ErrorValidacion = 'CustomerID duplicado en la misma carga';

    -- 4. Marcar registros válidos
    UPDATE stg.Clientes
    SET EsProcesado = 1, FechaProcesamiento = SYSDATETIME()
    WHERE IdCarga = @IdCarga
      AND ErrorValidacion IS NULL
      AND (CustomerID IS NOT NULL AND LTRIM(RTRIM(CustomerID)) <> '');

    -- Reporte
    DECLARE @Validos INT = (SELECT COUNT(*) FROM stg.Clientes WHERE IdCarga = @IdCarga AND EsProcesado = 1);
    DECLARE @Rechazados INT = (SELECT COUNT(*) FROM stg.Clientes WHERE IdCarga = @IdCarga AND ErrorValidacion IS NOT NULL);
    PRINT 'Clientes válidos: ' + CAST(@Validos AS VARCHAR) + ' | Rechazados: ' + CAST(@Rechazados AS VARCHAR);
END;
GO

-- ============================================================
-- SP: stg.ValidarProductos
-- ============================================================
CREATE OR ALTER PROCEDURE stg.ValidarProductos
    @IdCarga INT
AS
BEGIN
    SET NOCOUNT ON;

    -- 1. ProductID nulo
    INSERT INTO stg.ErroresValidacion
        (IdCarga, TablaOrigen, IdRegistroOrigen, CampoError, ValorOriginal, TipoError, DescripcionError, Severidad)
    SELECT @IdCarga, 'stg.Productos', IdRegistro, 'ProductID',
           ProductID, 'NULO_REQUERIDO', 'ProductID es requerido', 'CRITICO'
    FROM stg.Productos
    WHERE IdCarga = @IdCarga
      AND (ProductID IS NULL OR LTRIM(RTRIM(ProductID)) = '');

    UPDATE stg.Productos SET ErrorValidacion = 'ProductID requerido'
    WHERE IdCarga = @IdCarga AND (ProductID IS NULL OR LTRIM(RTRIM(ProductID)) = '');

    -- 2. Precio negativo o nulo
    INSERT INTO stg.ErroresValidacion
        (IdCarga, TablaOrigen, IdRegistroOrigen, CampoError, ValorOriginal, TipoError, DescripcionError, Severidad)
    SELECT @IdCarga, 'stg.Productos', IdRegistro, 'Price',
           CAST(Price AS NVARCHAR), 'RANGO_FUERA', 'Price debe ser >= 0', 'ERROR'
    FROM stg.Productos
    WHERE IdCarga = @IdCarga AND ErrorValidacion IS NULL
      AND (Price IS NULL OR Price < 0);

    UPDATE stg.Productos SET ErrorValidacion = 'Price inválido'
    WHERE IdCarga = @IdCarga AND ErrorValidacion IS NULL
      AND (Price IS NULL OR Price < 0);

    -- 3. Duplicados
    ;WITH Dup AS (
        SELECT IdRegistro, ROW_NUMBER() OVER (PARTITION BY ProductID ORDER BY IdRegistro) AS rn
        FROM stg.Productos WHERE IdCarga = @IdCarga AND ErrorValidacion IS NULL
    )
    UPDATE stg.Productos SET ErrorValidacion = 'ProductID duplicado'
    WHERE IdRegistro IN (SELECT IdRegistro FROM Dup WHERE rn > 1);

    -- 4. Marcar válidos
    UPDATE stg.Productos
    SET EsProcesado = 1, FechaProcesamiento = SYSDATETIME()
    WHERE IdCarga = @IdCarga AND ErrorValidacion IS NULL
      AND (ProductID IS NOT NULL AND LTRIM(RTRIM(ProductID)) <> '');

    DECLARE @V INT = (SELECT COUNT(*) FROM stg.Productos WHERE IdCarga = @IdCarga AND EsProcesado = 1);
    PRINT 'Productos válidos: ' + CAST(@V AS VARCHAR);
END;
GO

-- ============================================================
-- SP: stg.ValidarOrdenes
-- ============================================================
CREATE OR ALTER PROCEDURE stg.ValidarOrdenes
    @IdCarga INT
AS
BEGIN
    SET NOCOUNT ON;

    -- 1. OrderID nulo
    UPDATE stg.Ordenes SET ErrorValidacion = 'OrderID requerido'
    WHERE IdCarga = @IdCarga AND (OrderID IS NULL OR LTRIM(RTRIM(OrderID)) = '');

    -- 2. Fecha inválida
    UPDATE stg.Ordenes
    SET ErrorValidacion = 'OrderDate formato inválido'
    WHERE IdCarga = @IdCarga AND ErrorValidacion IS NULL
      AND TRY_CAST(OrderDate AS DATE) IS NULL
      AND OrderDate IS NOT NULL;

    -- 3. CustomerID nulo
    UPDATE stg.Ordenes SET ErrorValidacion = 'CustomerID requerido'
    WHERE IdCarga = @IdCarga AND ErrorValidacion IS NULL
      AND (CustomerID IS NULL OR LTRIM(RTRIM(CustomerID)) = '');

    -- 4. Marcar válidos
    UPDATE stg.Ordenes
    SET EsProcesado = 1, FechaProcesamiento = SYSDATETIME()
    WHERE IdCarga = @IdCarga AND ErrorValidacion IS NULL;

    DECLARE @V INT = (SELECT COUNT(*) FROM stg.Ordenes WHERE IdCarga = @IdCarga AND EsProcesado = 1);
    PRINT 'Ordenes válidas: ' + CAST(@V AS VARCHAR);
END;
GO

-- ============================================================
-- SP: stg.ValidarDetalleOrdenes
-- ============================================================
CREATE OR ALTER PROCEDURE stg.ValidarDetalleOrdenes
    @IdCarga INT
AS
BEGIN
    SET NOCOUNT ON;

    -- 1. OrderID o ProductID nulos
    UPDATE stg.DetalleOrdenes SET ErrorValidacion = 'OrderID o ProductID requerido'
    WHERE IdCarga = @IdCarga
      AND (OrderID IS NULL OR ProductID IS NULL);

    -- 2. Quantity <= 0
    UPDATE stg.DetalleOrdenes SET ErrorValidacion = 'Quantity debe ser > 0'
    WHERE IdCarga = @IdCarga AND ErrorValidacion IS NULL
      AND (Quantity IS NULL OR Quantity <= 0);

    -- 3. TotalPrice negativo
    UPDATE stg.DetalleOrdenes SET ErrorValidacion = 'TotalPrice debe ser >= 0'
    WHERE IdCarga = @IdCarga AND ErrorValidacion IS NULL
      AND (TotalPrice IS NULL OR TotalPrice < 0);

    -- 4. Calcular PrecioUnitario
    UPDATE stg.DetalleOrdenes
    SET PrecioUnitarioCalculado = CASE
            WHEN Quantity > 0 THEN ROUND(TotalPrice / Quantity, 4)
            ELSE 0
        END
    WHERE IdCarga = @IdCarga AND ErrorValidacion IS NULL;

    -- 5. Marcar válidos
    UPDATE stg.DetalleOrdenes
    SET EsProcesado = 1, FechaProcesamiento = SYSDATETIME()
    WHERE IdCarga = @IdCarga AND ErrorValidacion IS NULL;

    DECLARE @V INT = (SELECT COUNT(*) FROM stg.DetalleOrdenes WHERE IdCarga = @IdCarga AND EsProcesado = 1);
    PRINT 'DetalleOrdenes válidos: ' + CAST(@V AS VARCHAR);
END;
GO

-- ============================================================
-- SP: stg.EjecutarValidacionCompleta
-- Orquesta la validación de una carga completa
-- ============================================================
CREATE OR ALTER PROCEDURE stg.EjecutarValidacionCompleta
    @IdCarga INT
AS
BEGIN
    SET NOCOUNT ON;
    PRINT '=== Iniciando validación de carga #' + CAST(@IdCarga AS VARCHAR) + ' ===';

    EXEC stg.ValidarClientes      @IdCarga;
    EXEC stg.ValidarProductos     @IdCarga;
    EXEC stg.ValidarOrdenes       @IdCarga;
    EXEC stg.ValidarDetalleOrdenes @IdCarga;

    -- Actualizar contadores en ControlCarga
    UPDATE stg.ControlCarga
    SET RegistrosValidos = (
            SELECT COUNT(*) FROM stg.Clientes       WHERE IdCarga = @IdCarga AND EsProcesado = 1
        ) + (
            SELECT COUNT(*) FROM stg.Productos      WHERE IdCarga = @IdCarga AND EsProcesado = 1
        ) + (
            SELECT COUNT(*) FROM stg.Ordenes        WHERE IdCarga = @IdCarga AND EsProcesado = 1
        ) + (
            SELECT COUNT(*) FROM stg.DetalleOrdenes WHERE IdCarga = @IdCarga AND EsProcesado = 1
        ),
        RegistrosRechazados = (
            SELECT COUNT(*) FROM stg.ErroresValidacion WHERE IdCarga = @IdCarga
        ),
        EstadoCarga = 'COMPLETADA',
        FechaFinCarga = SYSDATETIME()
    WHERE IdCarga = @IdCarga;

    PRINT '=== Validación completada ===';
END;
GO

PRINT 'Procedimientos de validación ODS creados correctamente.';
GO
