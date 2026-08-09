using System.Diagnostics;
using ETL_SistemaVentas.Database;
using ETL_SistemaVentas.Models;
using ETL_SistemaVentas.Validators;

namespace ETL_SistemaVentas.Services
{
    public class EtlEngine
    {
        private readonly CsvReaderService _csvReader;
        private readonly DataValidator _validator;
        private readonly DatabaseService _dbService;

        public EtlEngine(string connectionString)
        {
            _csvReader = new CsvReaderService();
            _validator = new DataValidator();
            _dbService = new DatabaseService(connectionString);
        }

        public EtlSummary RunPipeline(string csvFolder)
        {
            var summary = new EtlSummary { StartTime = DateTime.Now };
            var stopwatch = Stopwatch.StartNew();

            Console.WriteLine("=========================================================================");
            Console.WriteLine("        SISTEMA DE ANÁLISIS DE VENTAS - PROCESO ETL AUTOMÁTICO          ");
            Console.WriteLine("=========================================================================");
            Console.WriteLine($"[1/5] Iniciando lectura y validación desde: {csvFolder}\n");

            try
            {
                int idCarga = _dbService.StartControlCarga("Archivos CSV Ventas");

                // --- 1. PROCESAR CLIENTES (customers.csv) ---
                string custFile = Path.Combine(csvFolder, "customers.csv");
                Console.WriteLine("--> Extrayendo Customers...");
                var rawCustomers = _csvReader.LoadCustomers(custFile);
                Console.WriteLine($"    Registros leídos: {rawCustomers.Count}");

                var custVal = _validator.ValidateCustomers(rawCustomers);
                Console.WriteLine($"    Clientes válidos: {custVal.ValidRecords.Count} | Rechazados: {custVal.RejectedRecords.Count}");

                var validCustIds = new HashSet<int>(custVal.ValidRecords.Select(c => int.Parse(c.CustomerID)));

                // --- 2. PROCESAR PRODUCTOS (products.csv) ---
                string prodFile = Path.Combine(csvFolder, "products.csv");
                Console.WriteLine("\n--> Extrayendo Products...");
                var rawProducts = _csvReader.LoadProducts(prodFile);
                Console.WriteLine($"    Registros leídos: {rawProducts.Count}");

                var prodVal = _validator.ValidateProducts(rawProducts);
                Console.WriteLine($"    Productos válidos: {prodVal.ValidRecords.Count} | Rechazados: {prodVal.RejectedRecords.Count}");

                var validProdIds = new HashSet<int>(prodVal.ValidRecords.Select(p => int.Parse(p.ProductID)));

                // --- 3. PROCESAR ÓRDENES (orders.csv) ---
                string ordFile = Path.Combine(csvFolder, "orders.csv");
                Console.WriteLine("\n--> Extrayendo Orders...");
                var rawOrders = _csvReader.LoadOrders(ordFile);
                Console.WriteLine($"    Registros leídos: {rawOrders.Count}");

                var ordVal = _validator.ValidateOrders(rawOrders, validCustIds);
                Console.WriteLine($"    Órdenes válidas: {ordVal.ValidRecords.Count} | Rechazadas (Integridad/Duplicados/Formato): {ordVal.RejectedRecords.Count}");

                var validOrderIds = new HashSet<int>(ordVal.ValidRecords.Select(o => int.Parse(o.OrderID)));

                // --- 4. PROCESAR DETALLE ÓRDENES (order_details.csv) ---
                string detFile = Path.Combine(csvFolder, "order_details.csv");
                Console.WriteLine("\n--> Extrayendo Order Details...");
                var rawDetails = _csvReader.LoadOrderDetails(detFile);
                Console.WriteLine($"    Registros leídos: {rawDetails.Count}");

                var detVal = _validator.ValidateOrderDetails(rawDetails, validOrderIds, validProdIds);
                Console.WriteLine($"    Detalles válidos: {detVal.ValidRecords.Count} | Rechazados (Integridad/Tipos): {detVal.RejectedRecords.Count}");

                // --- 5. CARGA EN LA BASE DE DATOS (ODS / TRANSACCIONAL) ---
                Console.WriteLine("\n[2/5] Cargando registros en la base de datos (ODS)...");
                
                int insertedCust = _dbService.InsertCustomers(idCarga, custVal.ValidRecords, custVal.RejectedRecords);
                int insertedProd = _dbService.InsertProducts(idCarga, prodVal.ValidRecords, prodVal.RejectedRecords);
                int insertedOrd = _dbService.InsertOrders(idCarga, ordVal.ValidRecords, ordVal.RejectedRecords);
                int insertedDet = _dbService.InsertOrderDetails(idCarga, detVal.ValidRecords, detVal.RejectedRecords);

                // Guardar log de rechazados
                var allRejections = custVal.RejectedRecords
                    .Concat(prodVal.RejectedRecords)
                    .Concat(ordVal.RejectedRecords)
                    .Concat(detVal.RejectedRecords)
                    .ToList();

                _dbService.SaveRejections(allRejections, idCarga);

                int totalProcessed = custVal.TotalProcessed + prodVal.TotalProcessed + ordVal.TotalProcessed + detVal.TotalProcessed;
                int totalInserted = insertedCust + insertedProd + insertedOrd + insertedDet;
                int totalRejected = allRejections.Count;

                _dbService.FinishControlCarga(idCarga, totalProcessed, totalInserted, totalRejected);

                summary.TableSummaries["Customers"] = new TableSummary { Processed = custVal.TotalProcessed, Inserted = insertedCust, Rejected = custVal.RejectedRecords.Count };
                summary.TableSummaries["Products"] = new TableSummary { Processed = prodVal.TotalProcessed, Inserted = insertedProd, Rejected = prodVal.RejectedRecords.Count };
                summary.TableSummaries["Orders"] = new TableSummary { Processed = ordVal.TotalProcessed, Inserted = insertedOrd, Rejected = ordVal.RejectedRecords.Count };
                summary.TableSummaries["OrderDetails"] = new TableSummary { Processed = detVal.TotalProcessed, Inserted = insertedDet, Rejected = detVal.RejectedRecords.Count };

                stopwatch.Stop();
                summary.EndTime = DateTime.Now;
                summary.Success = true;

                PrintSummary(summary, totalProcessed, totalInserted, totalRejected);
            }
            catch (Exception ex)
            {
                summary.Success = false;
                summary.ErrorMessage = ex.Message;
                Console.ForegroundColor = ConsoleColor.Red;
                Console.WriteLine($"\n[ERROR CRÍTICO ETL] Ocurrió una excepción durante la ejecución: {ex.Message}");
                Console.ResetColor();
            }

            return summary;
        }

        private void PrintSummary(EtlSummary summary, int totalProcessed, int totalInserted, int totalRejected)
        {
            Console.WriteLine("\n=========================================================================");
            Console.WriteLine("                     RESUMEN FINAL DE EJECUCIÓN ETL                      ");
            Console.WriteLine("=========================================================================");
            Console.WriteLine($"Estado:              {(summary.Success ? "EXITOSO" : "FALLIDO")}");
            Console.WriteLine($"Fecha / Hora Inicio: {summary.StartTime:yyyy-MM-dd HH:mm:ss}");
            Console.WriteLine($"Fecha / Hora Fin:    {summary.EndTime:yyyy-MM-dd HH:mm:ss}");
            Console.WriteLine($"Tiempo Transcurrido: {summary.Duration.TotalSeconds:N2} segundos");
            Console.WriteLine("-------------------------------------------------------------------------");
            Console.WriteLine(string.Format("{0,-18} | {1,10} | {2,10} | {3,10}", "Tabla / Fuente", "Procesados", "Insertados", "Rechazados"));
            Console.WriteLine("-------------------------------------------------------------------------");

            foreach (var kvp in summary.TableSummaries)
            {
                Console.WriteLine(string.Format("{0,-18} | {1,10:N0} | {2,10:N0} | {3,10:N0}", 
                    kvp.Key, kvp.Value.Processed, kvp.Value.Inserted, kvp.Value.Rejected));
            }

            Console.WriteLine("-------------------------------------------------------------------------");
            Console.WriteLine(string.Format("{0,-18} | {1,10:N0} | {2,10:N0} | {3,10:N0}", 
                "TOTAL GENERAL", totalProcessed, totalInserted, totalRejected));
            Console.WriteLine("=========================================================================\n");
        }
    }
}
