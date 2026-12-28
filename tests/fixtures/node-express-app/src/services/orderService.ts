import { PrismaClient } from "@prisma/client";

const prisma = new PrismaClient();

export interface CreateOrderInput {
  customerId: string;
  amount: number;
  discountCode?: string;
}

export async function createOrder(input: CreateOrderInput) {
  const discount = input.discountCode ? 0.1 : 0;
  return prisma.order.create({
    data: {
      customerId: input.customerId,
      total: input.amount * (1 - discount)
    }
  });
}
