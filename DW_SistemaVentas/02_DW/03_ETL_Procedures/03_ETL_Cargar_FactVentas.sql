-- ============================================================
-- SCRIPT: 03_ETL_Cargar_FactVentas.sql
-- CAPA   : DW — Procedimientos ETL
-- PROPÓSITO: Cargar fact.Ventas desde ODS (ODS → DW)
-- GRANO: Uno por línea de detalle de orden (order_details)
-- JOIN con orders para fecha, cliente, estado de la orden
-- LOOKUPS: dim.Tiempo, dim.Cliente, dim.Producto, dim.EstadoOrden,
--          dim.MetodoPago, dim.FuenteDatos
-- ============================================================

USE DW_SistemaVentas;
GO

SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE etl.CargarFactVentas
    @IdCargaODS INT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @IdCargaDW  INT;
    DECLARE @Insertados INT = 0;

    INSERT INTO audit.CargaDW (TablaDestino, TipoOperacion, IdCargaODS)
    VALUES ('fact.Ventas', 'INSERT', @IdCargaODS);
    SET @IdCargaDW = SCOPE_IDENTITY();

    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO fact.Ventas (
            FechaKey, ClienteKey, ProductoKey, EstadoOrdenKey,
            MetodoPagoKey, FuenteDatosKey, OrderID,
            Cantidad, PrecioUnitario, MontoDescuento, PorcentajeDescuento,
            MontoImpuesto, MontoVenta, MontoVentaConImpuesto,
            CostoProducto, MargenBruto, IdCargaOrigen
        )
        SELECT
            -- =====================================================
            -- LOOKUP: dim.Tiempo
            -- =====================================================
            ISNULL(
                t.FechaKey,
                19000101  -- Fecha desconocida
            )                                               AS FechaKey,

            -- =====================================================
            -- LOOKUP: dim.Cliente (versión activa SCD Tipo 2)
            -- =====================================================
            ISNULL(dc.ClienteKey, -1)                       AS ClienteKey,

            -- =====================================================
            -- LOOKUP: dim.Producto (versión activa SCD Tipo 2)
            -- =====================================================
            ISNULL(dp.ProductoKey, -1)                      AS ProductoKey,

            -- =====================================================
            -- LOOKUP: dim.EstadoOrden
            -- =====================================================
            ISNULL(deo.EstadoOrdenKey, -1)                  AS EstadoOrdenKey,

            -- =====================================================
            -- LOOKUP: dim.MetodoPago (desde campo de orden o defecto)
            -- =====================================================
            ISNULL(dmp.MetodoPagoKey, -1)                   AS MetodoPagoKey,

            -- =====================================================
            -- LOOKUP: dim.FuenteDatos
            -- =====================================================
            CASE ord.OrigenDatos
                WHEN 'CSV'        THEN 4  -- order_details.csv
                WHEN 'BD_EXTERNA' THEN 8  -- BD Historial Ventas
                ELSE -1
            END                                             AS FuenteDatosKey,

            -- =====================================================
            -- DIMENSIÓN DEGENERADA
            -- =====================================================
            det.OrderID,

            -- =====================================================
            -- MEDIDAS CALCULADAS
            -- =====================================================
            ISNULL(det.Quantity, 0),

            -- PrecioUnitario = TotalPrice / Quantity (ya calculado en validación ODS)
            ISNULL(det.PrecioUnitarioCalculado, 0),

            -- Descuento monetario
            ISNULL(det.Quantity * det.PrecioUnitarioCalculado
                   * ISNULL(det.Descuento, 0) / 100.0, 0)  AS MontoDescuento,

            ISNULL(det.Descuento, 0)                        AS PorcentajeDescuento,

            -- Impuesto
            ISNULL(det.Impuesto, 0)                         AS MontoImpuesto,

            -- MontoVenta = TotalPrice del CSV (precio ya calculado en el origen)
            ISNULL(det.TotalPrice, 0)                       AS MontoVenta,

            -- MontoVentaConImpuesto
            ISNULL(det.TotalPrice, 0) + ISNULL(det.Impuesto, 0) AS MontoVentaConImpuesto,

            -- CostoProducto: 0 por ahora, se enriquece con BD externa
            0                                               AS CostoProducto,

            -- MargenBruto = MontoVenta - Costo (0 hasta enriquecimiento)
            ISNULL(det.TotalPrice, 0)                       AS MargenBruto,

            @IdCargaDW                                      AS IdCargaOrigen

        FROM ODS_SistemaVentas.stg.DetalleOrdenes det
        -- JOIN con Ordenes para obtener fecha, cliente, estado
        INNER JOIN ODS_SistemaVentas.stg.Ordenes ord
            ON det.OrderID  = ord.OrderID
            AND ord.IdCarga = @IdCargaODS
            AND ord.EsProcesado = 1

        -- LOOKUP: Tiempo (convertir fecha string a YYYYMMDD INT)
        LEFT JOIN dim.Tiempo t
            ON t.FechaKey = CONVERT(INT, FORMAT(TRY_CAST(ord.OrderDate AS DATE), 'yyyyMMdd'))

        -- LOOKUP: Cliente (versión activa)
        LEFT JOIN dim.Cliente dc
            ON dc.CustomerID = ord.CustomerID
            AND dc.EsActual  = 1

        -- LOOKUP: Producto (versión activa)
        LEFT JOIN dim.Producto dp
            ON dp.ProductID = det.ProductID
            AND dp.EsActual = 1

        -- LOOKUP: EstadoOrden
        LEFT JOIN dim.EstadoOrden deo
            ON deo.EstadoOrden = ord.Status

        -- LOOKUP: MetodoPago (desde campo enriquecido de la orden)
        LEFT JOIN dim.MetodoPago dmp
            ON dmp.MetodoPago = ISNULL(ord.MetodoPago, 'Desconocido')

        -- Solo registros válidos
        WHERE det.EsProcesado = 1
          AND det.IdCarga     = @IdCargaODS
          -- Evitar duplicados (idempotencia): no insertar OrderID + ProductID ya cargados
          AND NOT EXISTS (
              SELECT 1 FROM fact.Ventas fv
              WHERE fv.OrderID   = det.OrderID
                AND fv.ProductoKey = ISNULL(dp.ProductoKey, -1)
          );

        SET @Insertados = @@ROWCOUNT;
        COMMIT TRANSACTION;

        UPDATE audit.CargaDW
        SET FechaFin            = SYSDATETIME(),
            RegistrosInsertados = @Insertados,
            Estado              = 'COMPLETADA'
        WHERE IdCargaDW = @IdCargaDW;

        PRINT 'etl.CargarFactVentas: ' + CAST(@Insertados AS VARCHAR) + ' filas insertadas.';

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        UPDATE audit.CargaDW
        SET FechaFin = SYSDATETIME(), Estado = 'FALLIDA', MensajeError = ERROR_MESSAGE()
        WHERE IdCargaDW = @IdCargaDW;
        THROW;
    END CATCH
END;
GO

PRINT 'SP etl.CargarFactVentas creado.';
GO
