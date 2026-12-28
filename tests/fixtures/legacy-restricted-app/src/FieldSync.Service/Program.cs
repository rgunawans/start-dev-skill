using System;
using FieldSync.Service.Data;

namespace FieldSync.Service
{
    public static class Program
    {
        public static void Main(string[] args)
        {
            var repo = new LegacySqlRepository();
            repo.SyncPendingReadings();
            Console.WriteLine("FieldSync batch completed.");
        }
    }
}
