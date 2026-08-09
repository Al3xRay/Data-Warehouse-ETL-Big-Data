-- =============================================================================
-- PROCESO ETL: CONSULTAS DE VALIDACIÓN DE INTEGRIDAD Y CARGA (ACTIVIDAD 4)
-- Proyecto: Sistema de Análisis de Ventas
-- =============================================================================

USE DW_SistemaVentas;
GO

-- -----------------------------------------------------------------------------
-- 1. Validar Conteo Total de Registros Procesados e Insertados por Entidad
-- -----------------------------------------------------------------------------
SELECT 'DimCliente' AS Tabla, COUNT(*) AS TotalRegistros FROM DW_SistemaVentas.dim.Cliente
UNION ALL
SELECT 'DimProducto', COUNT(*) FROM DW_SistemaVentas.dim.Producto
UNION ALL
SELECT 'DimTiempo', COUNT(*) FROM DW_SistemaVentas.dim.Tiempo
UNION ALL
SELECT 'FactVentas', COUNT(*) FROM DW_SistemaVentas.fact.Ventas;
GO

-- -----------------------------------------------------------------------------
-- 2. Validar Integridad Referencial: Ventas sin Cliente Asociado (Debe ser 0)
-- -----------------------------------------------------------------------------
SELECT COUNT(*) AS Ventas_Orfanas_Cliente
FROM DW_SistemaVentas.fact.Ventas f
LEFT JOIN DW_SistemaVentas.dim.Cliente c ON f.ClienteKey = c.ClienteKey
WHERE c.ClienteKey IS NULL OR f.ClienteKey = -1;
GO

-- -----------------------------------------------------------------------------
-- 3. Validar Integridad Referencial: Ventas sin Producto Asociado (Debe ser 0)
-- -----------------------------------------------------------------------------
SELECT COUNT(*) AS Ventas_Orfanas_Producto
FROM DW_SistemaVentas.fact.Ventas f
LEFT JOIN DW_SistemaVentas.dim.Producto p ON f.ProductoKey = p.ProductoKey
WHERE p.ProductoKey IS NULL OR f.ProductoKey = -1;
GO

-- -----------------------------------------------------------------------------
-- 4. Validar Consistencia de Importes y Cuadrante de Totales
-- -----------------------------------------------------------------------------
SELECT 
    f.OrderID,
    c.NombreCompleto AS Cliente,
    COUNT(f.ProductoKey) AS TotalItems,
    SUM(f.MontoVenta) AS MontoTotalOrden,
    SUM(f.MargenBruto) AS MargenTotalOrden
FROM DW_SistemaVentas.fact.Ventas f
JOIN DW_SistemaVentas.dim.Cliente c ON f.ClienteKey = c.ClienteKey
GROUP BY f.OrderID, c.NombreCompleto
HAVING SUM(f.MontoVenta) <= 0;
GO

-- -----------------------------------------------------------------------------
-- 5. Resumen de Control de Cargas y Registro de Rechazos en ODS y DW
-- -----------------------------------------------------------------------------
SELECT 
    IdCarga,
    TipoFuente,
    NombreFuente,
    EstadoCarga,
    RegistrosTotales,
    RegistrosValidos,
    RegistrosRechazados,
    FechaInicioCarga,
    FechaFinCarga
FROM ODS_SistemaVentas.stg.ControlCarga
ORDER BY IdCarga DESC;
GO
