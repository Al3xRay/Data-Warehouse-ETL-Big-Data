using ETL_SistemaVentas.Services;

namespace ETL_SistemaVentas
{
    internal class Program
    {
        static void Main(string[] args)
        {
            string defaultCsvPath = @"C:\Users\alexa\OneDrive\Desktop\Big Data\Archivo CSV Análisis de Ventas-20260603";
            string csvFolder = args.Length > 0 ? args[0] : defaultCsvPath;

            string connectionString = args.Length > 1 
                ? args[1] 
                : GetConnectionString();

            if (!Directory.Exists(csvFolder))
            {
                Console.WriteLine($"[ERROR] La carpeta especificada de CSVs no existe: {csvFolder}");
                return;
            }

            var etlEngine = new EtlEngine(connectionString);
            etlEngine.RunPipeline(csvFolder);
        }

        private static string GetConnectionString()
        {
            string[] candidates = new[]
            {
                @"Server=(localdb)\MSSQLLocalDB;Database=ODS_SistemaVentas;Integrated Security=True;TrustServerCertificate=True;",
                @"Server=localhost;Database=ODS_SistemaVentas;Integrated Security=True;TrustServerCertificate=True;",
                @"Server=.\SQLEXPRESS;Database=ODS_SistemaVentas;Integrated Security=True;TrustServerCertificate=True;",
                @"Server=(local);Database=ODS_SistemaVentas;Integrated Security=True;TrustServerCertificate=True;"
            };

            foreach (var connStr in candidates)
            {
                var dbService = new ETL_SistemaVentas.Database.DatabaseService(connStr);
                if (dbService.TestConnection())
                {
                    Console.WriteLine($"[CONEXIÓN ESTABLECIDA] Conectado exitosamente a SQL Server local.\n");
                    return connStr;
                }
            }

            return candidates[0];
        }
    }
}
