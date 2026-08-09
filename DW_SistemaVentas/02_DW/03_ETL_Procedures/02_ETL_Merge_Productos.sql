-- ============================================================
-- SCRIPT: 02_ETL_Merge_Productos.sql
-- CAPA   : DW — Procedimientos ETL
-- PROPÓSITO: Cargar dim.Producto desde ODS con SCD Tipo 2
-- Los cambios en Price o Category generan nueva versión
-- ============================================================

USE DW_SistemaVentas;
GO

SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE etl.MergeProductos
    @IdCargaODS INT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @IdCargaDW    INT;
    DECLARE @Insertados   INT = 0;
    DECLARE @Actualizados INT = 0;

    INSERT INTO audit.CargaDW (TablaDestino, TipoOperacion, IdCargaODS)
    VALUES ('dim.Producto', 'MERGE_SCD2', @IdCargaODS);
    SET @IdCargaDW = SCOPE_IDENTITY();

    BEGIN TRY
        BEGIN TRANSACTION;

        -- PASO 1: Cerrar versiones vigentes que cambiaron
        UPDATE dw_p
        SET dw_p.FechaFinVigencia = CAST(DATEADD(DAY, -1, GETDATE()) AS DATE),
            dw_p.EsActual = 0
        FROM dim.Producto dw_p
        INNER JOIN ODS_SistemaVentas.stg.Productos ods
            ON dw_p.ProductID   = ods.ProductID
            AND ods.EsProcesado = 1
            AND ods.IdCarga     = @IdCargaODS
        WHERE dw_p.EsActual = 1
          AND (
              ISNULL(dw_p.Category,    'Sin Categoría') <> ISNULL(ods.Category,    'Sin Categoría')
           OR ISNULL(dw_p.SubCategory, 'Sin SubCategoría') <> ISNULL(ods.SubCategory, 'Sin SubCategoría')
           OR dw_p.PrecioLista <> ISNULL(ods.Price, 0)
           OR ISNULL(dw_p.Estado, 'Activo') <> ISNULL(ods.Estado, 'Activo')
          );

        SET @Actualizados = @@ROWCOUNT;

        -- PASO 2: Insertar nuevos o nuevas versiones
        INSERT INTO dim.Producto (
            ProductID, NombreProducto, Category, SubCategory,
            PrecioLista, Stock, Moneda, Estado,
            FechaInicioVigencia, FechaFinVigencia, EsActual, FechaCarga
        )
        SELECT
            ods.ProductID,
            ISNULL(NULLIF(LTRIM(RTRIM(ods.ProductName)), ''), 'Desconocido'),
            ISNULL(NULLIF(LTRIM(RTRIM(ods.Category)),    ''), 'Sin Categoría'),
            ISNULL(NULLIF(LTRIM(RTRIM(ods.SubCategory)), ''), 'Sin SubCategoría'),
            ISNULL(ods.Price, 0),
            ods.Stock,
            ISNULL(NULLIF(LTRIM(RTRIM(ods.Moneda)), ''), 'USD'),
            ISNULL(NULLIF(LTRIM(RTRIM(ods.Estado)), ''), 'Activo'),
            CAST(GETDATE() AS DATE),
            '9999-12-31',
            1,
            SYSDATETIME()
        FROM ODS_SistemaVentas.stg.Productos ods
        WHERE ods.EsProcesado = 1
          AND ods.IdCarga     = @IdCargaODS
          AND NOT EXISTS (
              SELECT 1 FROM dim.Producto dw_p
              WHERE dw_p.ProductID = ods.ProductID
                AND dw_p.EsActual  = 1
          );

        SET @Insertados = @@ROWCOUNT;

        COMMIT TRANSACTION;

        UPDATE audit.CargaDW
        SET FechaFin              = SYSDATETIME(),
            RegistrosInsertados   = @Insertados,
            RegistrosActualizados = @Actualizados,
            Estado                = 'COMPLETADA'
        WHERE IdCargaDW = @IdCargaDW;

        PRINT 'etl.MergeProductos: Insertados=' + CAST(@Insertados AS VARCHAR)
            + ' | Versiones cerradas=' + CAST(@Actualizados AS VARCHAR);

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

PRINT 'SP etl.MergeProductos creado.';
GO
