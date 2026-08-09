-- ============================================================
-- SCRIPT: 01_Consultas_KPIs_Ventas.sql
-- CAPA   : Consultas Analíticas — Sistema de Ventas
-- PROPÓSITO: Queries listos para conectar a Power BI / ASP.NET
-- FUENTE: Data Marts (DM_Ventas) — No tocar el DW directamente
-- ============================================================

-- ============================================================
-- KPI 1: Total de ventas global
-- ============================================================
SELECT SUM(VentasTotales) AS TotalVentasGlobal
FROM DM_Ventas.mart.KPIsVentas;

-- ============================================================
-- KPI 2: Promedio de ventas por transacción (ticket promedio global)
-- ============================================================
SELECT ROUND(AVG(TicketPromedio), 2) AS TicketPromedioGlobal
FROM DM_Ventas.mart.KPIsVentas;

-- ============================================================
-- KPI 3: Total de ventas por mes
-- ============================================================
SELECT
    Anio,
    NombreMes,
    Mes,
    VentasTotales,
    CrecimientoMoM_Pct  AS CrecimientoMesMes_Pct,
    CrecimientoYoY_Pct  AS CrecimientoAnioAnio_Pct,
    VentasYTD           AS VentasAcumuladasAnio
FROM DM_Ventas.mart.KPIsVentas
ORDER BY Anio, Mes;

-- ============================================================
-- KPI 4: Ventas por país y ciudad
-- ============================================================
SELECT
    Country AS Pais,
    City    AS Ciudad,
    SUM(TotalVentas)       AS VentasTotales,
    SUM(TotalTransacciones) AS Transacciones,
    SUM(ClientesUnicos)    AS ClientesUnicos,
    ROUND(AVG(TicketPromedio), 2) AS TicketPromedio
FROM DM_Ventas.mart.VentasPorRegion
GROUP BY Country, City
ORDER BY SUM(TotalVentas) DESC;

-- ============================================================
-- KPI 5: Top 5 productos más vendidos (acumulado total)
-- ============================================================
SELECT TOP 5
    NombreProducto,
    Category,
    SUM(TotalVentas)      AS VentasTotales,
    SUM(TotalCantidad)    AS CantidadTotal,
    SUM(TotalTransacciones) AS NumTransacciones,
    ROUND(AVG(PrecioPromedioVenta), 2) AS PrecioPromedio
FROM DM_Ventas.mart.VentasMensualesPorProducto
GROUP BY NombreProducto, Category
ORDER BY SUM(TotalVentas) DESC;

-- ============================================================
-- KPI 6: Top 5 clientes con más compras (acumulado total)
-- ============================================================
SELECT TOP 5
    NombreCliente,
    Country AS Pais,
    TipoCliente,
    SUM(TotalVentas)        AS TotalCompras,
    SUM(TotalTransacciones) AS NumTransacciones,
    SUM(ProductosDistintos) AS VariedadProductos
FROM DM_Ventas.mart.VentasMensualesPorCliente
GROUP BY NombreCliente, Country, TipoCliente
ORDER BY SUM(TotalVentas) DESC;

-- ============================================================
-- KPI 7: Tendencia mensual de ventas
-- ============================================================
SELECT
    Anio,
    Mes,
    NombreMes,
    NombreTrimestre,
    VentasTotales,
    TransaccionesTotales,
    CrecimientoMoM_Pct,
    CrecimientoYoY_Pct,
    VentasYTD
FROM DM_Ventas.mart.KPIsVentas
ORDER BY Anio, Mes;

-- ============================================================
-- KPI 8: Ventas por categoría y participación de mercado
-- ============================================================
SELECT
    Category,
    SubCategory,
    SUM(TotalVentas)       AS VentasTotales,
    SUM(TotalCantidad)     AS CantidadTotal,
    ROUND(AVG(PorcentajeDelTotal), 2) AS PorcentajePromedio
FROM DM_Ventas.mart.VentasPorCategoria
GROUP BY Category, SubCategory
ORDER BY SUM(TotalVentas) DESC;

-- ============================================================
-- KPI 9: Evolución de demanda de un producto específico
-- (reemplazar 'Electronics' por el producto deseado)
-- ============================================================
SELECT
    Anio,
    Mes,
    NombreMes,
    NombreProducto,
    TotalVentas,
    TotalCantidad,
    PrecioPromedioVenta,
    RankingVentasMes
FROM DM_Ventas.mart.VentasMensualesPorProducto
WHERE Category = 'Electronics'  -- Filtrar por categoría o nombre
ORDER BY Anio, Mes;

-- ============================================================
-- KPI 10: Comparativa ventas entre categorías
-- ============================================================
SELECT
    Category,
    SUM(TotalVentas) AS VentasTotales,
    ROUND(SUM(TotalVentas) * 100.0 / SUM(SUM(TotalVentas)) OVER(), 2) AS PctDelTotal
FROM DM_Ventas.mart.VentasMensualesPorProducto
GROUP BY Category
ORDER BY SUM(TotalVentas) DESC;

-- ============================================================
-- CONSULTA AUXILIAR: Auditoría — Estado de todas las cargas
-- ============================================================
SELECT
    cw.TablaDestino,
    cw.TipoOperacion,
    cw.FechaInicio,
    cw.Estado,
    cw.RegistrosInsertados,
    cw.RegistrosActualizados,
    cw.DuracionSegundos
FROM DW_SistemaVentas.audit.CargaDW cw
ORDER BY cw.FechaInicio DESC;
