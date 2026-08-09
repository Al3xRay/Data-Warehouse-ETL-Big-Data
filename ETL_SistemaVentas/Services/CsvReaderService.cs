using System.Text;
using ETL_SistemaVentas.Models;

namespace ETL_SistemaVentas.Services
{
    public class CsvReaderService
    {
        public static List<string[]> ReadCsvLines(string filePath)
        {
            var rows = new List<string[]>();
            if (!File.Exists(filePath))
                throw new FileNotFoundException($"El archivo CSV no fue encontrado: {filePath}");

            using var reader = new StreamReader(filePath, Encoding.UTF8);
            string? line;
            bool isFirstLine = true;

            while ((line = reader.ReadLine()) != null)
            {
                if (string.IsNullOrWhiteSpace(line)) continue;
                
                if (isFirstLine)
                {
                    isFirstLine = false;
                    continue;
                }

                var fields = ParseCsvLine(line);
                rows.Add(fields);
            }

            return rows;
        }

        private static string[] ParseCsvLine(string line)
        {
            var result = new List<string>();
            var sb = new StringBuilder();
            bool inQuotes = false;

            for (int i = 0; i < line.Length; i++)
            {
                char c = line[i];
                if (c == '"')
                {
                    if (inQuotes && i + 1 < line.Length && line[i + 1] == '"')
                    {
                        sb.Append('"');
                        i++;
                    }
                    else
                    {
                        inQuotes = !inQuotes;
                    }
                }
                else if (c == ',' && !inQuotes)
                {
                    result.Add(sb.ToString().Trim());
                    sb.Clear();
                }
                else
                {
                    sb.Append(c);
                }
            }
            result.Add(sb.ToString().Trim());
            return result.ToArray();
        }

        public List<CustomerCsvRecord> LoadCustomers(string filePath)
        {
            var rawRows = ReadCsvLines(filePath);
            var list = new List<CustomerCsvRecord>();
            int lineNum = 2;

            foreach (var fields in rawRows)
            {
                var rec = new CustomerCsvRecord { LineNumber = lineNum++ };
                if (fields.Length > 0) rec.CustomerID = fields[0];
                if (fields.Length > 1) rec.FirstName = fields[1];
                if (fields.Length > 2) rec.LastName = fields[2];
                if (fields.Length > 3) rec.Email = fields[3];
                if (fields.Length > 4) rec.Phone = fields[4];
                if (fields.Length > 5) rec.City = fields[5];
                if (fields.Length > 6) rec.Country = fields[6];
                list.Add(rec);
            }
            return list;
        }

        public List<ProductCsvRecord> LoadProducts(string filePath)
        {
            var rawRows = ReadCsvLines(filePath);
            var list = new List<ProductCsvRecord>();
            int lineNum = 2;

            foreach (var fields in rawRows)
            {
                var rec = new ProductCsvRecord { LineNumber = lineNum++ };
                if (fields.Length > 0) rec.ProductID = fields[0];
                if (fields.Length > 1) rec.ProductName = fields[1];
                if (fields.Length > 2) rec.Category = fields[2];
                if (fields.Length > 3) rec.Price = fields[3];
                if (fields.Length > 4) rec.Stock = fields[4];
                list.Add(rec);
            }
            return list;
        }

        public List<OrderCsvRecord> LoadOrders(string filePath)
        {
            var rawRows = ReadCsvLines(filePath);
            var list = new List<OrderCsvRecord>();
            int lineNum = 2;

            foreach (var fields in rawRows)
            {
                var rec = new OrderCsvRecord { LineNumber = lineNum++ };
                if (fields.Length > 0) rec.OrderID = fields[0];
                if (fields.Length > 1) rec.CustomerID = fields[1];
                if (fields.Length > 2) rec.OrderDate = fields[2];
                if (fields.Length > 3) rec.OrderStatus = fields[3]; // Columna 3 es Status en orders.csv real
                list.Add(rec);
            }
            return list;
        }

        public List<OrderDetailCsvRecord> LoadOrderDetails(string filePath)
        {
            var rawRows = ReadCsvLines(filePath);
            var list = new List<OrderDetailCsvRecord>();
            int lineNum = 2;

            foreach (var fields in rawRows)
            {
                var rec = new OrderDetailCsvRecord { LineNumber = lineNum++ };
                if (fields.Length > 0) rec.OrderID = fields[0];
                if (fields.Length > 1) rec.ProductID = fields[1];
                if (fields.Length > 2) rec.Quantity = fields[2];
                if (fields.Length > 3) rec.TotalAmount = fields[3]; // Columna 3 es TotalPrice en order_details.csv real
                list.Add(rec);
            }
            return list;
        }
    }
}
