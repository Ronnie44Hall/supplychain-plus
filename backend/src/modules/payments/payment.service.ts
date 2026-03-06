import Stripe from "stripe";
import { OrderStatus, PaymentStatus } from "@prisma/client";
import { env } from "../../config/env";
import { prisma } from "../../infrastructure/prisma/prisma";
import { ApiError } from "../../shared/http/api-response";

const stripe = new Stripe(env.STRIPE_SECRET_KEY);

export class PaymentService {
  async createCardIntent(orderId: string) {
    const order = await prisma.order.findUnique({
      where: { id: orderId },
      include: { payments: true }
    });

    if (!order) {
      throw new ApiError(404, "ORDER_NOT_FOUND", "Order not found.");
    }

    const paymentIntent = await stripe.paymentIntents.create({
      amount: Math.round(Number(order.totalAmount) * 100),
      currency: "usd",
      metadata: {
        orderId: order.id
      }
    });

    await prisma.payment.updateMany({
      where: { orderId: order.id },
      data: {
        transactionReference: paymentIntent.id
      }
    });

    return paymentIntent;
  }

  async handleWebhook(signature: string | undefined, payload: Buffer) {
    if (!signature) {
      throw new ApiError(400, "INVALID_WEBHOOK", "Missing Stripe signature.");
    }

    const event = stripe.webhooks.constructEvent(payload, signature, env.STRIPE_WEBHOOK_SECRET);
    if (event.type !== "payment_intent.succeeded") {
      return { ignored: true };
    }

    const intent = event.data.object as Stripe.PaymentIntent;
    const orderId = intent.metadata.orderId;

    await prisma.order.update({
      where: { id: orderId },
      data: {
        paymentStatus: PaymentStatus.PAID,
        status: OrderStatus.CONFIRMED
      }
    });

    await prisma.payment.updateMany({
      where: { orderId },
      data: {
        status: PaymentStatus.PAID,
        paidAt: new Date()
      }
    });

    return { processed: true, orderId };
  }
}
