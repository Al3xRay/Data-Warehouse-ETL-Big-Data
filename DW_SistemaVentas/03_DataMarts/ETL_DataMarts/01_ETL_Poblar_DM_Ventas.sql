-- ============================================================
-- SCRIPT: 01_ETL_Poblar_DM_Ventas.sql
-- CAPA   : Data Marts — ETL de Poblamiento
-- PROPÓSITO: Poblar todas las tablas de DM_Ventas desde DW
-- PATRÓN: DELETE + INSERT por período (idempotente — se puede
--         volver a ejecutar sin duplicar datos)
-- ============================================================

USE DW_SistemaVentas;
GO

-- ============================================================
-- SP: etl.PoblarDM_VentasMensualesPorProducto
-- ============================================================
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE etl.PoblarDM_VentasMensualesPorProducto
    @Anio SMALLINT = NULL,
    @Mes  TINYINT  = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SET @Anio = ISNULL(@Anio, YEAR(GETDATE()));
    SET @Mes  = ISNULL(@Mes,  MONTH(GETDATE()));

    DECLARE @FechaKeyMes INT = (@Anio * 10000) + (@Mes * 100) + 1;

    -- Eliminar período existente (idempotente)
    DELETE FROM DM_Ventas.mart.VentasMensualesPorProducto
    WHERE FechaKey_Mes = @FechaKeyMes;

    -- Calcular VentasYTD (acumulado del año hasta el mes actual)
    ;WITH VentasYTD AS (
        SELECT
            fv.ProductoKey,
            SUM(fv.MontoVenta) AS VentasAcumAnio
        FROM fact.Ventas fv
        INNER JOIN dim.Tiempo dt ON fv.FechaKey = dt.FechaKey
        WHERE dt.Anio = @Anio AND dt.Mes <= @Mes
          AND fv.ProductoKey > 0  -- Excluir registros especiales
        GROUP BY fv.ProductoKey
    ),
    -- Calcular ranking dentro del período mensual
    VentasMes AS (
        SELECT
            dp.ProductoKey,
            dp.NombreProducto,
            dp.Category,
            dp.SubCategory,
            dt.NombreMes,
            dt.NombreTrimestre,
            SUM(fv.MontoVenta)      AS TotalVentas,
            SUM(fv.Cantidad)        AS TotalCantidad,
            COUNT(*)                AS TotalTransacciones,
            AVG(fv.PrecioUnitario)  AS PrecioPromedio,
            SUM(fv.MargenBruto)     AS MargenBrutoTotal
        FROM fact.Ventas fv
        INNER JOIN dim.Producto dp ON fv.ProductoKey = dp.ProductoKey AND dp.EsActual = 1
        INNER JOIN dim.Tiempo   dt ON fv.FechaKey    = dt.FechaKey
        WHERE dt.Anio = @Anio AND dt.Mes = @Mes
          AND fv.ProductoKey > 0
        GROUP BY dp.ProductoKey, dp.NombreProducto, dp.Category, dp.SubCategory,
                 dt.NombreMes, dt.NombreTrimestre
    )
    INSERT INTO DM_Ventas.mart.VentasMensualesPorProducto (
        FechaKey_Mes, ProductoKey, NombreProducto, Category, SubCategory,
        Anio, Mes, NombreMes, NombreTrimestre,
        TotalVentas, TotalCantidad, TotalTransacciones,
        PrecioPromedioVenta, MargenBrutoTotal, PorcentajeMargen,
        RankingVentasMes, RankingCantidadMes, VentasYTD
    )
    SELECT
        @FechaKeyMes,
        vm.ProductoKey,
        vm.NombreProducto,
        vm.Category,
        vm.SubCategory,
        @Anio,
        @Mes,
        vm.NombreMes,
        vm.NombreTrimestre,
        vm.TotalVentas,
        vm.TotalCantidad,
        vm.TotalTransacciones,
        vm.PrecioPromedio,
        vm.MargenBrutoTotal,
        CASE
            WHEN vm.TotalVentas = 0 THEN 0
            ELSE ROUND(vm.MargenBrutoTotal / vm.TotalVentas * 100, 2)
        END,
        ROW_NUMBER() OVER (ORDER BY vm.TotalVentas DESC),
        ROW_NUMBER() OVER (ORDER BY vm.TotalCantidad DESC),
        ISNULL(ytd.VentasAcumAnio, 0)
    FROM VentasMes vm
    LEFT JOIN VentasYTD ytd ON vm.ProductoKey = ytd.ProductoKey;

    PRINT 'DM_Ventas.VentasMensualesPorProducto poblado para '
        + CAST(@Anio AS VARCHAR) + '-' + CAST(@Mes AS VARCHAR);
END;
GO

-- ============================================================
-- SP: etl.PoblarDM_VentasMensualesPorCliente
-- ============================================================
