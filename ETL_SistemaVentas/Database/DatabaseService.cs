using System.Data;
using System.Globalization;
using Microsoft.Data.SqlClient;
using ETL_SistemaVentas.Models;

namespace ETL_SistemaVentas.Database
{
    public class DatabaseService
    {
        private readonly string _connectionString;

        public DatabaseService(string connectionString)
        {
            _connectionString = connectionString;
        }

        public bool TestConnection()
        {
            try
            {
                using var conn = new SqlConnection(_connectionString);
                conn.Open();
                return true;
            }
            catch
            {
                return false;
            }
        }

        public int InsertCustomers(int idCarga, List<CustomerCsvRecord> customers, List<RejectionLog> rejections)
        {
            using var conn = new SqlConnection(_connectionString);
            conn.Open();
            using var tran = conn.BeginTransaction();

            try
            {
                bool isStgSchema = CheckTableExists(conn, tran, "stg", "Clientes");
                string tableName = isStgSchema ? "stg.Clientes" : "ODS_Customers";

                using var bulk = new SqlBulkCopy(conn, SqlBulkCopyOptions.Default, tran)
                {
                    DestinationTableName = tableName,
                    BatchSize = 5000
                };

                var dt = new DataTable();
                if (isStgSchema)
                {
                    dt.Columns.Add("IdCarga", typeof(int));
                    dt.Columns.Add("CustomerID", typeof(string));
                    dt.Columns.Add("FirstName", typeof(string));
                    dt.Columns.Add("LastName", typeof(string));
                    dt.Columns.Add("Email", typeof(string));
                    dt.Columns.Add("Phone", typeof(string));
                    dt.Columns.Add("City", typeof(string));
                    dt.Columns.Add("Country", typeof(string));
                    dt.Columns.Add("OrigenDatos", typeof(string));

                    foreach (var colName in new[] { "IdCarga", "CustomerID", "FirstName", "LastName", "Email", "Phone", "City", "Country", "OrigenDatos" })
                    {
                        bulk.ColumnMappings.Add(colName, colName);
                    }

                    foreach (var c in customers)
                    {
                        dt.Rows.Add(idCarga, c.CustomerID, c.FirstName, c.LastName, c.Email, c.Phone, c.City, c.Country, "CSV");
                    }
                }
                else
                {
                    dt.Columns.Add("CustomerID", typeof(int));
                    dt.Columns.Add("FirstName", typeof(string));
                    dt.Columns.Add("LastName", typeof(string));
                    dt.Columns.Add("Email", typeof(string));
                    dt.Columns.Add("Phone", typeof(string));
                    dt.Columns.Add("Address", typeof(string));
                    dt.Columns.Add("City", typeof(string));
                    dt.Columns.Add("State", typeof(string));
                    dt.Columns.Add("ZipCode", typeof(string));
                    dt.Columns.Add("Country", typeof(string));
                    dt.Columns.Add("OrigenDatos", typeof(string));

                    foreach (var colName in new[] { "CustomerID", "FirstName", "LastName", "Email", "Phone", "Address", "City", "State", "ZipCode", "Country", "OrigenDatos" })
                    {
                        bulk.ColumnMappings.Add(colName, colName);
                    }

                    foreach (var c in customers)
                    {
                        dt.Rows.Add(int.Parse(c.CustomerID), c.FirstName, c.LastName, c.Email, c.Phone, c.Address, c.City, c.State, c.ZipCode, c.Country, "CSV");
                    }
                }

                bulk.WriteToServer(dt);
                tran.Commit();
                return customers.Count;
            }
            catch (Exception ex)
            {
                tran.Rollback();
                throw new Exception($"Error en inserción masiva de Clientes: {ex.Message}", ex);
            }
        }

        public int InsertProducts(int idCarga, List<ProductCsvRecord> products, List<RejectionLog> rejections)
        {
            using var conn = new SqlConnection(_connectionString);
            conn.Open();
            using var tran = conn.BeginTransaction();

            try
            {
                bool isStgSchema = CheckTableExists(conn, tran, "stg", "Productos");
                string tableName = isStgSchema ? "stg.Productos" : "ODS_Products";

                using var bulk = new SqlBulkCopy(conn, SqlBulkCopyOptions.Default, tran)
                {
                    DestinationTableName = tableName,
                    BatchSize = 5000
                };

                var dt = new DataTable();
                if (isStgSchema)
                {
                    dt.Columns.Add("IdCarga", typeof(int));
                    dt.Columns.Add("ProductID", typeof(string));
                    dt.Columns.Add("ProductName", typeof(string));
                    dt.Columns.Add("Category", typeof(string));
                    dt.Columns.Add("Price", typeof(decimal));
                    dt.Columns.Add("Stock", typeof(int));
                    dt.Columns.Add("OrigenDatos", typeof(string));

                    foreach (var colName in new[] { "IdCarga", "ProductID", "ProductName", "Category", "Price", "Stock", "OrigenDatos" })
                    {
                        bulk.ColumnMappings.Add(colName, colName);
                    }

                    foreach (var p in products)
                    {
                        decimal.TryParse(p.Price, NumberStyles.Any, CultureInfo.InvariantCulture, out decimal price);
                        int.TryParse(p.Stock, out int stock);
                        dt.Rows.Add(idCarga, p.ProductID, p.ProductName, p.Category, price, stock, "CSV");
                    }
                }
                else
                {
                    dt.Columns.Add("ProductID", typeof(int));
                    dt.Columns.Add("ProductName", typeof(string));
                    dt.Columns.Add("Category", typeof(string));
                    dt.Columns.Add("Price", typeof(decimal));
                    dt.Columns.Add("OrigenDatos", typeof(string));

                    foreach (var colName in new[] { "ProductID", "ProductName", "Category", "Price", "OrigenDatos" })
                    {
                        bulk.ColumnMappings.Add(colName, colName);
                    }

                    foreach (var p in products)
                    {
                        decimal.TryParse(p.Price, NumberStyles.Any, CultureInfo.InvariantCulture, out decimal price);
                        dt.Rows.Add(int.Parse(p.ProductID), p.ProductName, p.Category, price, "CSV");
                    }
                }

                bulk.WriteToServer(dt);
                tran.Commit();
                return products.Count;
            }
            catch (Exception ex)
            {
                tran.Rollback();
                throw new Exception($"Error en inserción masiva de Productos: {ex.Message}", ex);
            }
        }

        public int InsertOrders(int idCarga, List<OrderCsvRecord> orders, List<RejectionLog> rejections)
        {
            using var conn = new SqlConnection(_connectionString);
            conn.Open();
            using var tran = conn.BeginTransaction();

            try
            {
                bool isStgSchema = CheckTableExists(conn, tran, "stg", "Ordenes");
                string tableName = isStgSchema ? "stg.Ordenes" : "ODS_Orders";

                using var bulk = new SqlBulkCopy(conn, SqlBulkCopyOptions.Default, tran)
                {
                    DestinationTableName = tableName,
                    BatchSize = 5000
                };

                var dt = new DataTable();
                if (isStgSchema)
                {
                    dt.Columns.Add("IdCarga", typeof(int));
                    dt.Columns.Add("OrderID", typeof(string));
                    dt.Columns.Add("CustomerID", typeof(string));
                    dt.Columns.Add("OrderDate", typeof(string));
                    dt.Columns.Add("Status", typeof(string));
                    dt.Columns.Add("OrigenDatos", typeof(string));

                    foreach (var colName in new[] { "IdCarga", "OrderID", "CustomerID", "OrderDate", "Status", "OrigenDatos" })
                    {
                        bulk.ColumnMappings.Add(colName, colName);
                    }

                    foreach (var o in orders)
                    {
                        dt.Rows.Add(idCarga, o.OrderID, o.CustomerID, o.OrderDate, o.OrderStatus, "CSV");
                    }
                }
                else
                {
                    dt.Columns.Add("OrderID", typeof(int));
                    dt.Columns.Add("CustomerID", typeof(int));
                    dt.Columns.Add("OrderDate", typeof(DateTime));
                    dt.Columns.Add("OrderStatus", typeof(string));
                    dt.Columns.Add("OrigenDatos", typeof(string));

                    foreach (var colName in new[] { "OrderID", "CustomerID", "OrderDate", "OrderStatus", "OrigenDatos" })
                    {
                        bulk.ColumnMappings.Add(colName, colName);
                    }

                    foreach (var o in orders)
                    {
                        DateTime.TryParse(o.OrderDate, CultureInfo.InvariantCulture, DateTimeStyles.None, out DateTime oDate);

                        dt.Rows.Add(
                            int.Parse(o.OrderID),
                            int.Parse(o.CustomerID),
                            oDate == DateTime.MinValue ? DBNull.Value : oDate,
                            o.OrderStatus, "CSV"
                        );
                    }
                }

                bulk.WriteToServer(dt);
                tran.Commit();
                return orders.Count;
            }
            catch (Exception ex)
            {
                tran.Rollback();
                throw new Exception($"Error en inserción masiva de Órdenes: {ex.Message}", ex);
            }
        }

        public int InsertOrderDetails(int idCarga, List<OrderDetailCsvRecord> details, List<RejectionLog> rejections)
        {
            using var conn = new SqlConnection(_connectionString);
            conn.Open();
            using var tran = conn.BeginTransaction();

            try
            {
                bool isStgSchema = CheckTableExists(conn, tran, "stg", "DetalleOrdenes");
                string tableName = isStgSchema ? "stg.DetalleOrdenes" : "ODS_OrderDetails";

                using var bulk = new SqlBulkCopy(conn, SqlBulkCopyOptions.Default, tran)
                {
                    DestinationTableName = tableName,
                    BatchSize = 10000
                };

                var dt = new DataTable();
                if (isStgSchema)
                {
                    dt.Columns.Add("IdCarga", typeof(int));
                    dt.Columns.Add("OrderID", typeof(string));
                    dt.Columns.Add("ProductID", typeof(string));
                    dt.Columns.Add("Quantity", typeof(int));
                    dt.Columns.Add("TotalPrice", typeof(decimal));
                    dt.Columns.Add("OrigenDatos", typeof(string));

                    foreach (var colName in new[] { "IdCarga", "OrderID", "ProductID", "Quantity", "TotalPrice", "OrigenDatos" })
                    {
                        bulk.ColumnMappings.Add(colName, colName);
                    }

                    foreach (var d in details)
                    {
                        int.TryParse(d.Quantity, out int qty);
                        decimal.TryParse(d.TotalAmount, NumberStyles.Any, CultureInfo.InvariantCulture, out decimal total);
                        dt.Rows.Add(idCarga, d.OrderID, d.ProductID, qty, total, "CSV");
                    }
                }
                else
                {
                    dt.Columns.Add("OrderID", typeof(int));
                    dt.Columns.Add("ProductID", typeof(int));
                    dt.Columns.Add("Quantity", typeof(int));
                    dt.Columns.Add("TotalAmount", typeof(decimal));
                    dt.Columns.Add("OrigenDatos", typeof(string));

                    foreach (var colName in new[] { "OrderID", "ProductID", "Quantity", "TotalAmount", "OrigenDatos" })
                    {
                        bulk.ColumnMappings.Add(colName, colName);
                    }

                    foreach (var d in details)
                    {
                        int.TryParse(d.Quantity, out int qty);
                        decimal.TryParse(d.TotalAmount, NumberStyles.Any, CultureInfo.InvariantCulture, out decimal total);

                        dt.Rows.Add(int.Parse(d.OrderID), int.Parse(d.ProductID), qty, total, "CSV");
                    }
                }

                bulk.WriteToServer(dt);
                tran.Commit();
                return details.Count;
            }
            catch (Exception ex)
            {
                tran.Rollback();
                throw new Exception($"Error en inserción masiva de Detalles de Orden: {ex.Message}", ex);
            }
        }

        public void SaveRejections(List<RejectionLog> rejections, int idCarga)
        {
            if (rejections.Count == 0) return;

            using var conn = new SqlConnection(_connectionString);
            conn.Open();

            bool isStgSchema = CheckTableExists(conn, null, "stg", "ErroresValidacion");
            bool isOdsRechazos = CheckTableExists(conn, null, "dbo", "ODS_Registros_Rechazados");

            if (isStgSchema)
            {
                using var bulk = new SqlBulkCopy(conn) { DestinationTableName = "stg.ErroresValidacion" };
                foreach (var colName in new[] { "IdCarga", "TablaOrigen", "IdRegistroOrigen", "CampoError", "ValorOriginal", "TipoError", "DescripcionError", "Severidad" })
                {
                    bulk.ColumnMappings.Add(colName, colName);
                }

                var dt = new DataTable();
                dt.Columns.Add("IdCarga", typeof(int));
                dt.Columns.Add("TablaOrigen", typeof(string));
                dt.Columns.Add("IdRegistroOrigen", typeof(long));
                dt.Columns.Add("CampoError", typeof(string));
                dt.Columns.Add("ValorOriginal", typeof(string));
                dt.Columns.Add("TipoError", typeof(string));
                dt.Columns.Add("DescripcionError", typeof(string));
                dt.Columns.Add("Severidad", typeof(string));

                foreach (var r in rejections)
                {
                    dt.Rows.Add(idCarga, r.TableName, r.LineNumber, "VALIDACION", r.RecordData, "ERROR_CALIDAD", r.Reason, "ERROR");
                }
                bulk.WriteToServer(dt);
            }
            else if (isOdsRechazos)
            {
                using var bulk = new SqlBulkCopy(conn) { DestinationTableName = "ODS_Registros_Rechazados" };
                foreach (var colName in new[] { "TablaOrigen", "DatosRegistro", "MotivoRechazo" })
                {
                    bulk.ColumnMappings.Add(colName, colName);
                }

                var dt = new DataTable();
                dt.Columns.Add("TablaOrigen", typeof(string));
                dt.Columns.Add("DatosRegistro", typeof(string));
                dt.Columns.Add("MotivoRechazo", typeof(string));

                foreach (var r in rejections)
                {
                    dt.Rows.Add(r.TableName, r.RecordData, $"Línea {r.LineNumber}: {r.Reason}");
                }
                bulk.WriteToServer(dt);
            }
        }

        private bool CheckTableExists(SqlConnection conn, SqlTransaction? tran, string schema, string table)
        {
            string query = "SELECT COUNT(*) FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = @schema AND TABLE_NAME = @table";
            using var cmd = new SqlCommand(query, conn, tran);
            cmd.Parameters.AddWithValue("@schema", schema);
            cmd.Parameters.AddWithValue("@table", table);
            int count = (int)cmd.ExecuteScalar()!;
            return count > 0;
        }

        public int StartControlCarga(string fuente)
        {
            try
            {
                using var conn = new SqlConnection(_connectionString);
                conn.Open();
                if (!CheckTableExists(conn, null, "stg", "ControlCarga")) return 1;

                string sql = "INSERT INTO stg.ControlCarga (TipoFuente, NombreFuente, EstadoCarga) OUTPUT INSERTED.IdCarga VALUES ('CSV', @fuente, 'EN_PROCESO')";
                using var cmd = new SqlCommand(sql, conn);
                cmd.Parameters.AddWithValue("@fuente", fuente);
                return (int)cmd.ExecuteScalar()!;
            }
            catch
            {
                return 1;
            }
        }

        public void FinishControlCarga(int idCarga, int total, int valid, int rejected)
        {
            try
            {
                using var conn = new SqlConnection(_connectionString);
                conn.Open();
                if (!CheckTableExists(conn, null, "stg", "ControlCarga")) return;

                string sql = @"UPDATE stg.ControlCarga 
                               SET FechaFinCarga = SYSDATETIME(), 
                                   EstadoCarga = 'COMPLETADO', 
                                   RegistrosTotales = @total, 
                                   RegistrosValidos = @valid, 
                                   RegistrosRechazados = @rejected 
                               WHERE IdCarga = @idCarga";
                using var cmd = new SqlCommand(sql, conn);
                cmd.Parameters.AddWithValue("@total", total);
                cmd.Parameters.AddWithValue("@valid", valid);
                cmd.Parameters.AddWithValue("@rejected", rejected);
                cmd.Parameters.AddWithValue("@idCarga", idCarga);
                cmd.ExecuteNonQuery();
            }
            catch
            {
                // Non-blocking
            }
        }
    }
}
