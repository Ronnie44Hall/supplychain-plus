import express, { Router } from "express";
import { requireAuth, requireRole } from "../../shared/middleware/auth";
import { PaymentController } from "./payment.controller";

const router = Router();
const controller = new PaymentController();

router.post("/:orderId/intent", requireAuth, requireRole("CUSTOMER"), controller.createIntent.bind(controller));
router.post("/webhooks/stripe", express.raw({ type: "application/json" }), controller.webhook.bind(controller));

export default router;

