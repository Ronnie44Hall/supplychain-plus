import { z } from "zod";

export const createOrderSchema = z.object({
  body: z.object({
    items: z.array(
      z.object({
        productId: z.string().min(1),
        quantity: z.number().int().positive()
      })
    ).min(1),
    address: z.record(z.any()),
    paymentMethod: z.enum(["MPESA", "CARD", "WALLET", "CASH_ON_DELIVERY"])
  })
});

