using InventoryPortal.Web.Data;
using Microsoft.EntityFrameworkCore;

namespace InventoryPortal.Web.Services;

public class ProductService(AppDbContext db, ILogger<ProductService> logger)
{
    public async Task<List<ProductSummary>> GetProductsAsync(string? search, bool lowStockOnly, CancellationToken ct = default)
    {
        var query = db.Products.AsNoTracking();
        if (!string.IsNullOrWhiteSpace(search))
            query = query.Where(p => p.Name.Contains(search) || p.Sku.Contains(search));
        if (lowStockOnly)
            query = query.Where(p => p.StockQuantity <= 10);

        var items = await query.OrderBy(p => p.Name).ToListAsync(ct);
        logger.LogInformation("Loaded {Count} products", items.Count);

        return items.Select(p => new ProductSummary(
            p.Id,
            p.Sku,
            p.Name,
            p.StockQuantity,
            p.IsTaxExempt ? p.UnitPrice : Math.Round(p.UnitPrice * 1.11m, 2)
        )).ToList();
    }
}

public record ProductSummary(int Id, string Sku, string Name, int StockQuantity, decimal FinalPrice);
