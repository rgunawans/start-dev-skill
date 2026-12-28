import express, { Request, Response, NextFunction } from "express";
import { ordersRouter } from "./routes/orders.js";

const app = express();
app.use(express.json());
app.use("/api/orders", ordersRouter);

app.use((err: Error, _req: Request, res: Response, _next: NextFunction) => {
  console.error(err.message);
  res.status(500).json({ error: "Internal server error" });
});

app.listen(3000);
