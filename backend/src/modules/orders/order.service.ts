import { PaymentMethod, PaymentStatus } from "@prisma/client";
import { prisma } from "../../infrastructure/prisma/prisma";
import { ApiError } from "../../shared/http/api-response";

type CreateOrderItem = {
  productId: string;
  quantity: number;
};

export class OrderService {
  async createOrder(userId: string, items: CreateOrderItem[], address: Record<string, unknown>, method: PaymentMethod) {
    const products = await prisma.product.findMany({
      where: {
        id: { in: items.map((item) => item.productId) }
      }
    });

    if (products.length !== items.length) {
      throw new ApiError(404, "PRODUCT_NOT_FOUND", "One or more products do not exist.");
    }

    const totalAmount = items.reduce((sum, item) => {
      const product = products.find((entry) => entry.id === item.productId)!;
      const unitPrice = Number(product.discountPrice ?? product.price);
      return sum + unitPrice * item.quantity;
    }, 0);

    return prisma.order.create({
      data: {
        userId,
        totalAmount,
        address,
        items: {
          create: items.map((item) => {
            const product = products.find((entry) => entry.id === item.productId)!;
            return {
              productId: item.productId,
              quantity: item.quantity,
              price: product.discountPrice ?? product.price
            };
          })
        },
        payments: {
          create: {
            paymentMethod: method,
            status: method === PaymentMethod.CASH_ON_DELIVERY ? PaymentStatus.PENDING : PaymentStatus.AUTHORIZED
          }
        }
      },
      include: {
        items: true,
        payments: true
      }
    });
  }
}

