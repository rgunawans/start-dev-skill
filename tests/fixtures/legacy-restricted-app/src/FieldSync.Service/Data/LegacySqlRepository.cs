using System.Data;
using System.Data.SqlClient;

namespace FieldSync.Service.Data
{
    public class LegacySqlRepository
    {
        // Service account has EXECUTE on dbo.usp_InsertReading and SELECT on dbo.MeterReadings only (no DDL / ALTER TABLE permissions).
        public void SyncPendingReadings()
        {
            using var cmd = new SqlCommand("dbo.usp_InsertReading") { CommandType = CommandType.StoredProcedure };
            _ = cmd;
        }
    }
}
