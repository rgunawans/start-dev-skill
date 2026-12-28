namespace BillingWorker;

public class WebhookDeliveryWorker(HttpClient httpClient)
{
    public async Task<bool> DeliverInvoiceWebhookAsync(string targetUrl, string payload, CancellationToken ct)
    {
        using var content = new StringContent(payload);
        var response = await httpClient.PostAsync(targetUrl, content, ct);
        return response.IsSuccessStatusCode;
    }
}
