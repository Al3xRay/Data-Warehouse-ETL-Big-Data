using System.Globalization;
using System.Text.RegularExpressions;
using ETL_SistemaVentas.Models;

namespace ETL_SistemaVentas.Validators
{
    public class DataValidator
    {
        private static readonly Regex EmailRegex = new Regex(@"^[^@\s]+@[^@\s]+\.[^@\s]+$", RegexOptions.Compiled);

        public ValidationResult<CustomerCsvRecord> ValidateCustomers(List<CustomerCsvRecord> rawCustomers)
        {
            var result = new ValidationResult<CustomerCsvRecord>();
            var seenCustomerIds = new HashSet<int>();

            foreach (var item in rawCustomers)
            {
                string rawData = $"CustomerID={item.CustomerID}, Name={item.FirstName} {item.LastName}, Email={item.Email}";

                if (string.IsNullOrWhiteSpace(item.CustomerID))
                {
                    result.RejectedRecords.Add(CreateRejection("Customers", item.LineNumber, rawData, "Campo obligatorio nulo: CustomerID"));
                    continue;
                }
                if (string.IsNullOrWhiteSpace(item.FirstName))
                {
                    result.RejectedRecords.Add(CreateRejection("Customers", item.LineNumber, rawData, "Campo obligatorio nulo: FirstName"));
                    continue;
                }
                if (string.IsNullOrWhiteSpace(item.LastName))
                {
                    result.RejectedRecords.Add(CreateRejection("Customers", item.LineNumber, rawData, "Campo obligatorio nulo: LastName"));
                    continue;
                }

                if (!int.TryParse(item.CustomerID, out int customerId) || customerId <= 0)
                {
                    result.RejectedRecords.Add(CreateRejection("Customers", item.LineNumber, rawData, $"CustomerID inválido: '{item.CustomerID}'"));
                    continue;
                }

                if (!seenCustomerIds.Add(customerId))
                {
                    result.RejectedRecords.Add(CreateRejection("Customers", item.LineNumber, rawData, $"CustomerID duplicado: {customerId}"));
                    continue;
                }

                if (!string.IsNullOrWhiteSpace(item.Email) && !EmailRegex.IsMatch(item.Email))
                {
                    result.RejectedRecords.Add(CreateRejection("Customers", item.LineNumber, rawData, $"Formato de Email inválido: '{item.Email}'"));
                    continue;
                }

                result.ValidRecords.Add(item);
            }

            return result;
        }

        public ValidationResult<ProductCsvRecord> ValidateProducts(List<ProductCsvRecord> rawProducts)
        {
            var result = new ValidationResult<ProductCsvRecord>();
            var seenProductIds = new HashSet<int>();

            foreach (var item in rawProducts)
            {
                string rawData = $"ProductID={item.ProductID}, ProductName={item.ProductName}, Price={item.Price}";

                if (string.IsNullOrWhiteSpace(item.ProductID))
                {
                    result.RejectedRecords.Add(CreateRejection("Products", item.LineNumber, rawData, "Campo obligatorio nulo: ProductID"));
                    continue;
                }
                if (string.IsNullOrWhiteSpace(item.ProductName))
                {
                    result.RejectedRecords.Add(CreateRejection("Products", item.LineNumber, rawData, "Campo obligatorio nulo: ProductName"));
                    continue;
                }

                if (!int.TryParse(item.ProductID, out int productId) || productId <= 0)
                {
                    result.RejectedRecords.Add(CreateRejection("Products", item.LineNumber, rawData, $"ProductID inválido: '{item.ProductID}'"));
                    continue;
                }

                if (!seenProductIds.Add(productId))
                {
                    result.RejectedRecords.Add(CreateRejection("Products", item.LineNumber, rawData, $"ProductID duplicado: {productId}"));
                    continue;
                }

                if (!string.IsNullOrWhiteSpace(item.Price) && (!decimal.TryParse(item.Price, NumberStyles.Any, CultureInfo.InvariantCulture, out decimal price) || price < 0))
                {
                    result.RejectedRecords.Add(CreateRejection("Products", item.LineNumber, rawData, $"Precio inválido: '{item.Price}'"));
                    continue;
                }

                result.ValidRecords.Add(item);
            }

            return result;
        }

        public ValidationResult<OrderCsvRecord> ValidateOrders(List<OrderCsvRecord> rawOrders, HashSet<int> validCustomerIds)
        {
            var result = new ValidationResult<OrderCsvRecord>();
            var seenOrderIds = new HashSet<int>();

            foreach (var item in rawOrders)
            {
                string rawData = $"OrderID={item.OrderID}, CustomerID={item.CustomerID}, OrderDate={item.OrderDate}, Status={item.OrderStatus}";

                if (string.IsNullOrWhiteSpace(item.OrderID))
                {
                    result.RejectedRecords.Add(CreateRejection("Orders", item.LineNumber, rawData, "Campo obligatorio nulo: OrderID"));
                    continue;
                }
                if (string.IsNullOrWhiteSpace(item.CustomerID))
                {
                    result.RejectedRecords.Add(CreateRejection("Orders", item.LineNumber, rawData, "Campo obligatorio nulo: CustomerID"));
                    continue;
                }

                if (!int.TryParse(item.OrderID, out int orderId) || orderId <= 0)
                {
                    result.RejectedRecords.Add(CreateRejection("Orders", item.LineNumber, rawData, $"OrderID inválido: '{item.OrderID}'"));
                    continue;
                }
                if (!int.TryParse(item.CustomerID, out int customerId) || customerId <= 0)
                {
                    result.RejectedRecords.Add(CreateRejection("Orders", item.LineNumber, rawData, $"CustomerID inválido: '{item.CustomerID}'"));
                    continue;
                }

                if (!seenOrderIds.Add(orderId))
                {
                    result.RejectedRecords.Add(CreateRejection("Orders", item.LineNumber, rawData, $"OrderID duplicado: {orderId}"));
                    continue;
                }

                // Integridad Referencial
                if (!validCustomerIds.Contains(customerId))
                {
                    result.RejectedRecords.Add(CreateRejection("Orders", item.LineNumber, rawData, $"Integridad Referencial: CustomerID {customerId} no existe en Customers válidos"));
                    continue;
                }

                // Validar Fecha de la orden
                if (!string.IsNullOrWhiteSpace(item.OrderDate) && !DateTime.TryParse(item.OrderDate.Trim(), CultureInfo.InvariantCulture, DateTimeStyles.None, out _) && !DateTime.TryParse(item.OrderDate.Trim(), out _))
                {
                    result.RejectedRecords.Add(CreateRejection("Orders", item.LineNumber, rawData, $"Formato de fecha inválido en OrderDate: '{item.OrderDate}'"));
                    continue;
                }

                result.ValidRecords.Add(item);
            }

            return result;
        }

        public ValidationResult<OrderDetailCsvRecord> ValidateOrderDetails(
            List<OrderDetailCsvRecord> rawDetails, 
            HashSet<int> validOrderIds, 
            HashSet<int> validProductIds)
        {
            var result = new ValidationResult<OrderDetailCsvRecord>();
            var seenOrderProductPairs = new HashSet<(int, int)>();

            foreach (var item in rawDetails)
            {
                string rawData = $"OrderID={item.OrderID}, ProductID={item.ProductID}, Quantity={item.Quantity}, TotalAmount={item.TotalAmount}";

                if (string.IsNullOrWhiteSpace(item.OrderID) || string.IsNullOrWhiteSpace(item.ProductID))
                {
                    result.RejectedRecords.Add(CreateRejection("OrderDetails", item.LineNumber, rawData, "Campos clave OrderID o ProductID nulos"));
                    continue;
                }

                if (!int.TryParse(item.OrderID, out int orderId) || orderId <= 0)
                {
                    result.RejectedRecords.Add(CreateRejection("OrderDetails", item.LineNumber, rawData, $"OrderID inválido: '{item.OrderID}'"));
                    continue;
                }
                if (!int.TryParse(item.ProductID, out int productId) || productId <= 0)
                {
                    result.RejectedRecords.Add(CreateRejection("OrderDetails", item.LineNumber, rawData, $"ProductID inválido: '{item.ProductID}'"));
                    continue;
                }
                if (!int.TryParse(item.Quantity, out int qty) || qty <= 0)
                {
                    result.RejectedRecords.Add(CreateRejection("OrderDetails", item.LineNumber, rawData, $"Quantity inválida: '{item.Quantity}'"));
                    continue;
                }

                if (!seenOrderProductPairs.Add((orderId, productId)))
                {
                    result.RejectedRecords.Add(CreateRejection("OrderDetails", item.LineNumber, rawData, $"Duplicado tupla (OrderID: {orderId}, ProductID: {productId})"));
                    continue;
                }

                // Integridad Referencial
                if (!validOrderIds.Contains(orderId))
                {
                    result.RejectedRecords.Add(CreateRejection("OrderDetails", item.LineNumber, rawData, $"Integridad Referencial: OrderID {orderId} no existe en Orders válidos"));
                    continue;
                }
                if (!validProductIds.Contains(productId))
                {
                    result.RejectedRecords.Add(CreateRejection("OrderDetails", item.LineNumber, rawData, $"Integridad Referencial: ProductID {productId} no existe en Products válidos"));
                    continue;
                }

                if (!string.IsNullOrWhiteSpace(item.TotalAmount) && (!decimal.TryParse(item.TotalAmount, NumberStyles.Any, CultureInfo.InvariantCulture, out decimal tAmount) || tAmount < 0))
                {
                    result.RejectedRecords.Add(CreateRejection("OrderDetails", item.LineNumber, rawData, $"TotalAmount inválido: '{item.TotalAmount}'"));
                    continue;
                }

                result.ValidRecords.Add(item);
            }

            return result;
        }

        private RejectionLog CreateRejection(string table, int lineNum, string recordData, string reason)
        {
            return new RejectionLog
            {
                TableName = table,
                LineNumber = lineNum,
                RecordData = recordData,
                Reason = reason
            };
        }
    }
}
