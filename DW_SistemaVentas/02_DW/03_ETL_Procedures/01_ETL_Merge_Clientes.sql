-- ============================================================
-- SCRIPT: 01_ETL_Merge_Clientes.sql
-- CAPA   : DW — Procedimientos ETL
-- PROPÓSITO: Cargar dim.Cliente desde ODS con SCD Tipo 2
-- PATRÓN SCD Tipo 2:
--   - Si el cliente NO existe → INSERT nueva fila (versión actual)
--   - Si el cliente EXISTE y cambió → cerrar fila vieja + INSERT nueva versión
--   - Si no cambió → ignorar (no se toca nada)
-- ============================================================

USE DW_SistemaVentas;
GO

SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE etl.MergeClientes
    @IdCargaODS INT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @IdCargaDW    INT;
    DECLARE @Insertados   INT = 0;
    DECLARE @Actualizados INT = 0;

    -- Registrar inicio de carga en auditoría
    INSERT INTO audit.CargaDW (TablaDestino, TipoOperacion, IdCargaODS)
    VALUES ('dim.Cliente', 'MERGE_SCD2', @IdCargaODS);
    SET @IdCargaDW = SCOPE_IDENTITY();

    BEGIN TRY
        BEGIN TRANSACTION;

        -- ===================================================
        -- PASO 1: Cerrar versiones vigentes que cambiaron
        -- (SCD Tipo 2: expire la fila actual)
        -- ===================================================
        UPDATE dw_cli
        SET dw_cli.FechaFinVigencia = CAST(DATEADD(DAY, -1, GETDATE()) AS DATE),
            dw_cli.EsActual = 0
        FROM dim.Cliente dw_cli
        INNER JOIN ODS_SistemaVentas.stg.Clientes ods
            ON dw_cli.CustomerID = ods.CustomerID
            AND ods.EsProcesado  = 1
            AND ods.IdCarga      = @IdCargaODS
        WHERE dw_cli.EsActual = 1
          AND (
              ISNULL(dw_cli.City,        'Desconocida')  <> ISNULL(ods.City,        'Desconocida')
           OR ISNULL(dw_cli.Country,     'Desconocido')  <> ISNULL(ods.Country,     'Desconocido')
           OR ISNULL(dw_cli.Region,      'Desconocida')  <> ISNULL(ods.Region,      'Desconocida')
           OR ISNULL(dw_cli.TipoCliente, 'Desconocido')  <> ISNULL(ods.TipoCliente, 'Desconocido')
          );

        SET @Actualizados = @@ROWCOUNT;

        -- ===================================================
        -- PASO 2: Insertar nuevas versiones o nuevos clientes
        -- Se inserta si:
        --   a) El CustomerID no existe aún en dim.Cliente, O
        --   b) La fila vigente fue cerrada en el PASO 1
        -- ===================================================
        INSERT INTO dim.Cliente (
            CustomerID, NombreCompleto, Email, Telefono,
            City, Country, Region, TipoCliente, RangoEdad, Genero,
            FechaInicioVigencia, FechaFinVigencia, EsActual, FechaCarga
        )
        SELECT
            ods.CustomerID,
            ISNULL(LTRIM(RTRIM(ods.FirstName)) + ' ' + LTRIM(RTRIM(ods.LastName)),
                   'Desconocido'),
            NULLIF(LTRIM(RTRIM(ods.Email)), ''),
            NULLIF(LTRIM(RTRIM(ods.Phone)), ''),
            ISNULL(NULLIF(LTRIM(RTRIM(ods.City)),        ''), 'Desconocida'),
            ISNULL(NULLIF(LTRIM(RTRIM(ods.Country)),     ''), 'Desconocido'),
            ISNULL(NULLIF(LTRIM(RTRIM(ods.Region)),      ''), 'Desconocida'),
            ISNULL(NULLIF(LTRIM(RTRIM(ods.TipoCliente)), ''), 'Desconocido'),
            -- Derivar RangoEdad desde campo Edad
            CASE
                WHEN ods.Edad BETWEEN 18 AND 25 THEN '18-25'
                WHEN ods.Edad BETWEEN 26 AND 35 THEN '26-35'
                WHEN ods.Edad BETWEEN 36 AND 45 THEN '36-45'
                WHEN ods.Edad BETWEEN 46 AND 55 THEN '46-55'
                WHEN ods.Edad > 55 THEN '56+'
                ELSE 'Desconocido'
            END,
            ISNULL(NULLIF(LTRIM(RTRIM(ods.Genero)), ''), 'Desconocido'),
            CAST(GETDATE() AS DATE),  -- FechaInicioVigencia
            '9999-12-31',             -- FechaFinVigencia
            1,                        -- EsActual
            SYSDATETIME()
        FROM ODS_SistemaVentas.stg.Clientes ods
        WHERE ods.EsProcesado = 1
          AND ods.IdCarga = @IdCargaODS
          -- No existe versión actual en el DW
          AND NOT EXISTS (
              SELECT 1
              FROM dim.Cliente dw_cli
              WHERE dw_cli.CustomerID = ods.CustomerID
                AND dw_cli.EsActual   = 1
          );

        SET @Insertados = @@ROWCOUNT;

        COMMIT TRANSACTION;

        -- Registrar éxito
        UPDATE audit.CargaDW
        SET FechaFin             = SYSDATETIME(),
            RegistrosInsertados  = @Insertados,
            RegistrosActualizados = @Actualizados,
            Estado               = 'COMPLETADA'
        WHERE IdCargaDW = @IdCargaDW;

        PRINT 'etl.MergeClientes: Insertados=' + CAST(@Insertados AS VARCHAR)
            + ' | Versiones cerradas=' + CAST(@Actualizados AS VARCHAR);

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;

        UPDATE audit.CargaDW
        SET FechaFin     = SYSDATETIME(),
            Estado       = 'FALLIDA',
            MensajeError = ERROR_MESSAGE()
        WHERE IdCargaDW = @IdCargaDW;

        THROW;
    END CATCH
END;
GO

PRINT 'SP etl.MergeClientes creado.';
GO
