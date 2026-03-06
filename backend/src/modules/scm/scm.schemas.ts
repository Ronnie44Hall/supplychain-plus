import { z } from "zod";

export const scmRegisterSchema = z.object({
  body: z.object({
    name: z.string().min(2),
    email: z.string().email(),
    phone: z.string().min(10),
    organization: z.string().min(2),
    role: z.enum(["Operations Admin", "Supplier", "Retailer", "Warehouse Officer"]),
    password: z.string().min(8)
  })
});

export const scmLoginSchema = z.object({
  body: z.object({
    email: z.string().email(),
    password: z.string().min(8),
    role: z.enum(["Operations Admin", "Supplier", "Retailer", "Warehouse Officer"])
  })
});

export const updateInventorySchema = z.object({
  body: z.object({
    stockLevel: z.number().int().nonnegative(),
    reorderPoint: z.number().int().positive(),
    location: z.string().min(2).optional()
  }),
  params: z.object({
    id: z.string().min(1)
  })
});

export const createOrderSchema = z.object({
  body: z.object({
    partnerName: z.string().min(2),
    product: z.string().min(2),
    quantity: z.number().int().positive(),
    fulfillmentLocation: z.string().min(2)
  })
});

export const checkoutOrderSchema = z.object({
  body: z.object({
    deliveryLocation: z.string().min(2),
    receivingContact: z.string().min(5),
    settlementMethod: z.enum(["Bank Transfer", "M-Pesa", "Invoice Terms"]),
    priorityDispatch: z.boolean().default(false)
  }),
  params: z.object({
    id: z.string().min(1)
  })
});

export const createPartnerSchema = z.object({
  body: z.object({
    name: z.string().min(2),
    type: z.enum(["Supplier", "Retailer"]),
    region: z.string().min(2),
    contact: z.string().min(5)
  })
});

export const partnerMessageSchema = z.object({
  body: z.object({
    partner: z.string().min(2),
    subject: z.string().min(2),
    message: z.string().min(5)
  })
});

export const cashoutSchema = z.object({
  body: z.object({
    method: z.enum(["Dummy M-Pesa", "Bank Transfer"]),
    amountKsh: z.number().positive(),
    accountName: z.string().min(2),
    destination: z.string().min(5),
    note: z.string().min(2)
  })
});

