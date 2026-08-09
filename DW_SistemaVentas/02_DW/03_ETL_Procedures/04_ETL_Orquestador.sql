-- ============================================================
-- SCRIPT: 04_ETL_Orquestador.sql
-- CAPA   : DW (Data Warehouse)
-- PROPÓSITO: Procedimiento maestro que ejecuta todo el pipeline ETL
--            (DW -> Data Marts)
-- ============================================================

USE DW_SistemaVentas;
GO

SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE etl.EjecutarPipelineCompleto
    @IdCargaODS INT,
    @Anio SMALLINT = NULL,
    @Mes  TINYINT  = NULL
AS
BEGIN
    SET NOCOUNT ON;
    
    PRINT '==============================================';
    PRINT ' INICIANDO PIPELINE ETL DE VENTAS';
    PRINT ' ID Carga ODS: ' + CAST(@IdCargaODS AS VARCHAR);
    PRINT '==============================================';
    
    BEGIN TRY
        -- 1. Cargar Dimensiones
        PRINT '>> Ejecutando MERGE dim.Cliente...';
        EXEC etl.MergeClientes @IdCargaODS;
        
        PRINT '>> Ejecutando MERGE dim.Producto...';
        EXEC etl.MergeProductos @IdCargaODS;
        
        -- 2. Cargar Hechos
        PRINT '>> Ejecutando INSERT fact.Ventas...';
        EXEC etl.CargarFactVentas @IdCargaODS;
        
        -- 3. Poblar Data Marts
        PRINT '>> Ejecutando poblamiento de Data Marts de Ventas...';
        EXEC etl.PoblarTodosDM_Ventas @Anio, @Mes;
        
        PRINT '==============================================';
        PRINT ' PIPELINE COMPLETADO EXITOSAMENTE';
        PRINT '==============================================';
        
    END TRY
    BEGIN CATCH
        PRINT 'ERROR EN EL PIPELINE: ' + ERROR_MESSAGE();
        THROW;
    END CATCH
END;
GO
