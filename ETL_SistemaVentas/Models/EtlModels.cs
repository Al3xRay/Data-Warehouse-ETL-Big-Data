namespace ETL_SistemaVentas.Models
{
    public class CustomerCsvRecord
    {
        public string CustomerID { get; set; } = string.Empty;
        public string FirstName { get; set; } = string.Empty;
        public string LastName { get; set; } = string.Empty;
        public string Email { get; set; } = string.Empty;
        public string Phone { get; set; } = string.Empty;
        public string City { get; set; } = string.Empty;
        public string Country { get; set; } = string.Empty;
        public string Address { get; set; } = string.Empty;
        public string State { get; set; } = string.Empty;
        public string ZipCode { get; set; } = string.Empty;
        public string CreatedDate { get; set; } = string.Empty;
        public int LineNumber { get; set; }
    }

    public class ProductCsvRecord
    {
        public string ProductID { get; set; } = string.Empty;
        public string ProductName { get; set; } = string.Empty;
        public string Category { get; set; } = string.Empty;
        public string SubCategory { get; set; } = string.Empty;
        public string Brand { get; set; } = string.Empty;
        public string Price { get; set; } = string.Empty;
        public string Cost { get; set; } = string.Empty;
        public string Stock { get; set; } = string.Empty;
        public string Description { get; set; } = string.Empty;
        public int LineNumber { get; set; }
    }

    public class OrderCsvRecord
    {
        public string OrderID { get; set; } = string.Empty;
        public string CustomerID { get; set; } = string.Empty;
        public string OrderDate { get; set; } = string.Empty;
        public string ShipDate { get; set; } = string.Empty;
        public string ShipMode { get; set; } = string.Empty;
        public string ShipCity { get; set; } = string.Empty;
        public string ShipState { get; set; } = string.Empty;
        public string ShipCountry { get; set; } = string.Empty;
        public string ShipPostalCode { get; set; } = string.Empty;
        public string OrderStatus { get; set; } = string.Empty;
        public int LineNumber { get; set; }
    }

    public class OrderDetailCsvRecord
    {
        public string OrderID { get; set; } = string.Empty;
        public string ProductID { get; set; } = string.Empty;
        public string Quantity { get; set; } = string.Empty;
        public string UnitPrice { get; set; } = string.Empty;
        public string Discount { get; set; } = string.Empty;
        public string TotalAmount { get; set; } = string.Empty;
        public int LineNumber { get; set; }
    }

    public class ValidationResult<T>
    {
        public List<T> ValidRecords { get; set; } = new List<T>();
        public List<RejectionLog> RejectedRecords { get; set; } = new List<RejectionLog>();
        public int TotalProcessed => ValidRecords.Count + RejectedRecords.Count;
    }

    public class RejectionLog
    {
        public string TableName { get; set; } = string.Empty;
        public int LineNumber { get; set; }
        public string RecordData { get; set; } = string.Empty;
        public string Reason { get; set; } = string.Empty;
    }

    public class EtlSummary
    {
        public DateTime StartTime { get; set; }
        public DateTime EndTime { get; set; }
        public TimeSpan Duration => EndTime - StartTime;

        public Dictionary<string, TableSummary> TableSummaries { get; set; } = new Dictionary<string, TableSummary>();
        public bool Success { get; set; } = true;
        public string ErrorMessage { get; set; } = string.Empty;
    }

    public class TableSummary
    {
        public int Processed { get; set; }
        public int Inserted { get; set; }
        public int Rejected { get; set; }
    }
}
