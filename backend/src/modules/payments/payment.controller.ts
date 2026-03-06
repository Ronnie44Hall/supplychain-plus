import { Request, Response } from "express";
import { ok } from "../../shared/http/api-response";
import { PaymentService } from "./payment.service";

const paymentService = new PaymentService();

export class PaymentController {
  async createIntent(request: Request, response: Response) {
    const intent = await paymentService.createCardIntent(request.params.orderId);
    return response.json(ok({ clientSecret: intent.client_secret }));
  }

  async webhook(request: Request, response: Response) {
    const result = await paymentService.handleWebhook(request.headers["stripe-signature"] as string | undefined, request.body);
    return response.json(ok(result, "Webhook processed."));
  }
}

