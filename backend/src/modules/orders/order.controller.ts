import { PaymentMethod } from "@prisma/client";
import { Request, Response } from "express";
import { ok } from "../../shared/http/api-response";
import { OrderService } from "./order.service";

const orderService = new OrderService();

export class OrderController {
  async create(request: Request, response: Response) {
    const order = await orderService.createOrder(
      request.auth!.sub,
      request.body.items,
      request.body.address,
      request.body.paymentMethod as PaymentMethod
    );

    return response.status(201).json(ok(order, "Order placed successfully."));
  }
}

