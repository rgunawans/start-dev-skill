import { Router } from "express";
import { z } from "zod";
import { createOrder } from "../services/orderService.js";

const createOrderSchema = z.object({
  customerId: z.string().min(1),
  amount: z.number().positive(),
  discountCode: z.string().min(3).optional()
});

export const ordersRouter = Router();

ordersRouter.post("/", async (req, res, next) => {
  try {
    const parsed = createOrderSchema.parse(req.body);
    const order = await createOrder(parsed);
    res.status(201).json(order);
  } catch (err) {
    next(err);
  }
});
