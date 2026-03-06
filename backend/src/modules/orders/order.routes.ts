import { Router } from "express";
import { requireAuth, requireRole } from "../../shared/middleware/auth";
import { validate } from "../../shared/middleware/validate";
import { OrderController } from "./order.controller";
import { createOrderSchema } from "./order.schemas";

const router = Router();
const controller = new OrderController();

router.post("/", requireAuth, requireRole("CUSTOMER"), validate(createOrderSchema), controller.create.bind(controller));

export default router;

