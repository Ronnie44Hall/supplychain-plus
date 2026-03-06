import { Router } from "express";
import { ok } from "../../shared/http/api-response";
import { validate } from "../../shared/middleware/validate";
import {
  cashoutSchema,
  checkoutOrderSchema,
  createOrderSchema,
  createPartnerSchema,
  partnerMessageSchema,
  scmLoginSchema,
  scmRegisterSchema,
  updateInventorySchema
} from "./scm.schemas";
import { ScmService } from "./scm.service";

const router = Router();
const scmService = new ScmService();

router.post("/auth/register", validate(scmRegisterSchema), async (request, response) => {
  const result = await scmService.register(request.body);
  response.status(201).json(ok(result, "SCM account registered."));
});

router.post("/auth/login", validate(scmLoginSchema), async (request, response) => {
  const result = await scmService.login(request.body);
  response.json(ok(result, "SCM login successful."));
});

router.get("/dashboard", async (_request, response) => {
  response.json(ok(scmService.getDashboard()));
});

router.get("/inventory", async (_request, response) => {
  response.json(ok(scmService.getInventory()));
});

router.patch("/inventory/:id", validate(updateInventorySchema), async (request, response) => {
  response.json(ok(scmService.updateInventory(request.params.id as string, request.body), "Inventory updated."));
});

router.get("/orders", async (_request, response) => {
  response.json(ok(scmService.getOrders()));
});

router.post("/orders", validate(createOrderSchema), async (request, response) => {
  response.status(201).json(ok(scmService.createOrder(request.body), "Order created."));
});

router.post("/orders/:id/checkout", validate(checkoutOrderSchema), async (request, response) => {
  response.json(ok(scmService.checkoutOrder(request.params.id as string, request.body), "Checkout approved."));
});

router.get("/partners", async (_request, response) => {
  response.json(ok(scmService.getPartners()));
});

router.post("/partners", validate(createPartnerSchema), async (request, response) => {
  response.status(201).json(ok(scmService.createPartner(request.body), "Partner created."));
});

router.post("/partners/message", validate(partnerMessageSchema), async (request, response) => {
  response.json(ok(scmService.sendPartnerMessage(request.body), "Partner message simulated."));
});

router.get("/alerts", async (_request, response) => {
  response.json(ok(scmService.getAlerts()));
});

router.get("/cashouts", async (_request, response) => {
  response.json(ok(scmService.getCashouts()));
});

router.post("/cashouts", validate(cashoutSchema), async (request, response) => {
  response.status(201).json(ok(scmService.createCashout(request.body), "Cashout simulated."));
});

export default router;
