var builder = WebApplication.CreateBuilder(args);
var app = builder.Build();
app.MapGet("/admin/health", () => Results.Ok());
app.Run();
