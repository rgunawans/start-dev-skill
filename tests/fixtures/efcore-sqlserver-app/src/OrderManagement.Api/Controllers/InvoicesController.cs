using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using OrderManagement.Api.Data;

namespace OrderManagement.Api.Controllers;

[ApiController]
[Route("api/[controller]")]
public class InvoicesController(SalesDbContext db) : ControllerBase
{
    [HttpGet("{orderId:int}")]
    [Authorize(Policy = "FinanceRead")]
    public async Task<ActionResult<InvoiceSummaryDto>> GetByOrderId(int orderId, CancellationToken ct)
    {
        var dto = await db.Orders.AsNoTracking()
            .Where(o => o.Id == orderId)
            .Select(o => new InvoiceSummaryDto(o.Id, o.Customer.AccountCode, o.TotalAmount, o.CreatedAtUtc))
            .FirstOrDefaultAsync(ct);

        return dto is null ? NotFound() : Ok(dto);
    }
}

public record InvoiceSummaryDto(int OrderId, string AccountCode, decimal TotalAmount, DateTime CreatedAtUtc);
