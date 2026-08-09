-- ============================================================
-- SCRIPT: 02_Consultas_Prueba_DW.sql
-- PROPÓSITO: Consultas analíticas para probar y demostrar el 
--            funcionamiento del Data Warehouse y los Data Marts.
-- ============================================================

-- ------------------------------------------------------------
-- 1. CONSULTAR LOS INDICADORES CLAVE (KPIs) GENERALES
-- ------------------------------------------------------------
-- Esta consulta nos muestra el rendimiento del negocio mes a mes
USE DM_Ventas;
GO

PRINT '--- 1. KPIs MENSUALES DE VENTAS ---';
SELECT 
    Anio, 
    NombreMes,
    VentasTotales,
    TransaccionesTotales,
    ClientesActivos,
    TicketPromedio
FROM mart.KPIsVentas
ORDER BY FechaKey_Mes DESC;
GO

-- ------------------------------------------------------------
-- 2. TOP 5 DE PRODUCTOS MÁS VENDIDOS (POR MES)
-- ------------------------------------------------------------
-- Consulta directamente el Data Mart pre-agregado
USE DM_Ventas;
GO

PRINT '--- 2. TOP 5 PRODUCTOS MÁS VENDIDOS ---';
SELECT 
    Anio,
    NombreMes,
    RankingVentasMes,
    NombreProducto,
    Category,
    TotalVentas,
    TotalCantidad
FROM mart.VentasMensualesPorProducto
WHERE RankingVentasMes <= 5
ORDER BY FechaKey_Mes DESC, RankingVentasMes ASC;
GO

-- ------------------------------------------------------------
-- 3. VENTAS POR REGIÓN (PAÍS Y CIUDAD)
-- ------------------------------------------------------------
-- Ideal para visualizar en un mapa en Power BI o Tableau
USE DM_Ventas;
GO

PRINT '--- 3. VENTAS POR PAÍS Y CIUDAD ---';
SELECT TOP 20
    Country AS Pais,
    City AS Ciudad,
    SUM(TotalVentas) AS VentasHistoricas,
    SUM(TotalTransacciones) AS TotalOrdenes,
    SUM(ClientesUnicos) AS TotalClientesDistintos
FROM mart.VentasPorRegion
GROUP BY Country, City
ORDER BY VentasHistoricas DESC;
GO

-- ------------------------------------------------------------
-- 4. CONSULTA AD-HOC SOBRE EL DATA WAREHOUSE (ESQUEMA ESTRELLA)
-- ------------------------------------------------------------
-- ¿Cómo nos fue en ventas divididas por Método de Pago y Estado?
-- (Esto hace uso de la tabla de Hechos y las Dimensiones)
USE DW_SistemaVentas;
GO

PRINT '--- 4. ANALÍTICA CRUZADA: MÉTODO DE PAGO VS ESTADO ---';
SELECT 
    dmp.MetodoPago,
    deo.EstadoOrden,
    COUNT(fv.OrderID) AS CantidadLineasVendidas,
    SUM(fv.MontoVenta) AS TotalIngresos,
    SUM(fv.MontoDescuento) AS TotalDescuentosOtorgados
FROM fact.Ventas fv
INNER JOIN dim.MetodoPago dmp ON fv.MetodoPagoKey = dmp.MetodoPagoKey
INNER JOIN dim.EstadoOrden deo ON fv.EstadoOrdenKey = deo.EstadoOrdenKey
GROUP BY dmp.MetodoPago, deo.EstadoOrden
ORDER BY TotalIngresos DESC;
GO

-- ------------------------------------------------------------
-- 5. AUDITORÍA: ¿CUÁNTO TARDÓ EL PIPELINE EN CARGAR?
-- ------------------------------------------------------------
-- Muestra el historial de cargas del Data Warehouse
USE DW_SistemaVentas;
GO

PRINT '--- 5. TIEMPOS DE CARGA DEL PIPELINE ---';
SELECT 
    IdCargaDW,
    TablaDestino,
    TipoOperacion,
    Estado,
    RegistrosInsertados,
    RegistrosActualizados,
    DATEDIFF(MILLISECOND, FechaInicio, FechaFin) AS DuracionMilisegundos
FROM audit.CargaDW
ORDER BY IdCargaDW DESC;
GO
