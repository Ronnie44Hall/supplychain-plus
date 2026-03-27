import { NextFunction, Request, Response, Router } from "express";
import { ok } from "../../shared/http/api-response";
import { requireScmAuth, requireScmRole } from "../../shared/middleware/auth";
import { validate } from "../../shared/middleware/validate";
import {
  cashoutSchema,
  checkoutOrderSchema,
  createInventorySchema,
  createOrderSchema,
  createPartnerSchema,
  idParamSchema,
  partnerMessageSchema,
  reviewCashoutSchema,
  scmLoginSchema,
  scmRegisterSchema,
  updateInventorySchema,
  updateOrderStatusSchema,
  updateStaffStatusSchema
} from "./scm.schemas";
import { ScmService } from "./scm.service";

const router = Router();
const scmService = new ScmService();
type AsyncRouteHandler = (request: Request, response: Response, next: NextFunction) => Promise<unknown>;

function asyncHandler(handler: AsyncRouteHandler) {
  return (request: Request, response: Response, next: NextFunction) => {
    void Promise.resolve(handler(request, response, next)).catch(next);
  };
}

router.post("/auth/register", validate(scmRegisterSchema), asyncHandler(async (request, response) => {
  const result = await scmService.register(request.body, request.scmAuth);
  response.status(201).json(ok(result, "SCM account registered."));
}));

router.post("/auth/login", validate(scmLoginSchema), asyncHandler(async (request, response) => {
  const result = await scmService.login(request.body);
  response.json(ok(result, "SCM login successful."));
}));

router.get("/auth/me", requireScmAuth, asyncHandler(async (request, response) => {
  response.json(ok(await scmService.getProfile(request.scmAuth!.sub)));
}));

router.get("/dashboard", requireScmAuth, asyncHandler(async (_request, response) => {
  response.json(ok(await scmService.getDashboard()));
}));

router.get("/staff", requireScmAuth, requireScmRole("Operations Admin"), asyncHandler(async (_request, response) => {
  response.json(ok(await scmService.listStaff()));
}));

router.patch("/staff/:id/status", requireScmAuth, requireScmRole("Operations Admin"), validate(updateStaffStatusSchema), asyncHandler(async (request, response) => {
  response.json(ok(await scmService.updateStaffStatus(request.params.id as string, request.body.active, request.scmAuth!), "Staff status updated."));
}));

router.get("/activity", requireScmAuth, requireScmRole("Operations Admin", "Warehouse Officer"), asyncHandler(async (request, response) => {
  const limit = Number(request.query.limit ?? 30);
  response.json(ok(await scmService.getActivityLog(limit)));
}));

router.get("/inventory", requireScmAuth, asyncHandler(async (request, response) => {
  const search = typeof request.query.search === "string" ? request.query.search : undefined;
  response.json(ok(await scmService.getInventory(search)));
}));

router.post("/inventory", requireScmAuth, requireScmRole("Operations Admin", "Supplier", "Warehouse Officer"), validate(createInventorySchema), asyncHandler(async (request, response) => {
  response.status(201).json(ok(await scmService.createInventoryItem(request.body, request.scmAuth!), "Inventory item created."));
}));

router.patch("/inventory/:id", requireScmAuth, requireScmRole("Operations Admin", "Supplier", "Warehouse Officer"), validate(updateInventorySchema), asyncHandler(async (request, response) => {
  response.json(ok(await scmService.updateInventory(request.params.id as string, request.body, request.scmAuth), "Inventory updated."));
}));

router.get("/orders", requireScmAuth, asyncHandler(async (request, response) => {
  const status = typeof request.query.status === "string" ? request.query.status : undefined;
  response.json(ok(await scmService.getOrders(status)));
}));

router.post("/orders", requireScmAuth, requireScmRole("Operations Admin", "Retailer", "Supplier"), validate(createOrderSchema), asyncHandler(async (request, response) => {
  response.status(201).json(ok(await scmService.createOrder(request.body, request.scmAuth), "Order created."));
}));

router.patch("/orders/:id/status", requireScmAuth, requireScmRole("Operations Admin", "Supplier", "Warehouse Officer"), validate(updateOrderStatusSchema), asyncHandler(async (request, response) => {
  response.json(ok(await scmService.updateOrderStatus(request.params.id as string, request.body.status, request.scmAuth!), "Order status updated."));
}));

router.get("/orders/:id/tracking", requireScmAuth, validate(idParamSchema), asyncHandler(async (request, response) => {
  response.json(ok(await scmService.getOrderTracking(request.params.id as string)));
}));

router.post("/orders/:id/checkout", requireScmAuth, requireScmRole("Operations Admin", "Retailer", "Warehouse Officer"), validate(checkoutOrderSchema), asyncHandler(async (request, response) => {
  response.json(ok(await scmService.checkoutOrder(request.params.id as string, request.body, request.scmAuth), "Checkout approved."));
}));

router.get("/partners", requireScmAuth, asyncHandler(async (_request, response) => {
  response.json(ok(await scmService.getPartners()));
}));

router.post("/partners", requireScmAuth, requireScmRole("Operations Admin", "Retailer"), validate(createPartnerSchema), asyncHandler(async (request, response) => {
  response.status(201).json(ok(await scmService.createPartner(request.body, request.scmAuth), "Partner created."));
}));

router.post("/partners/message", requireScmAuth, validate(partnerMessageSchema), asyncHandler(async (request, response) => {
  response.json(ok(await scmService.sendPartnerMessage(request.body, request.scmAuth), "Partner message simulated."));
}));

router.get("/alerts", requireScmAuth, asyncHandler(async (_request, response) => {
  response.json(ok(await scmService.getAlerts()));
}));

router.get("/notifications", requireScmAuth, asyncHandler(async (_request, response) => {
  response.json(ok(await scmService.getNotifications()));
}));

router.patch("/notifications/:id/read", requireScmAuth, validate(idParamSchema), asyncHandler(async (request, response) => {
  response.json(ok(await scmService.markNotificationRead(request.params.id as string), "Notification marked as read."));
}));

router.get("/cashouts", requireScmAuth, asyncHandler(async (_request, response) => {
  response.json(ok(await scmService.getCashouts()));
}));

router.get("/cashout-options", requireScmAuth, asyncHandler(async (_request, response) => {
  response.json(ok(scmService.getCashoutOptions()));
}));

router.post("/cashouts", requireScmAuth, requireScmRole("Operations Admin", "Supplier"), validate(cashoutSchema), asyncHandler(async (request, response) => {
  response.status(201).json(ok(await scmService.createCashout(request.body, request.scmAuth), "Cashout simulated."));
}));

router.patch("/cashouts/:id/review", requireScmAuth, requireScmRole("Operations Admin"), validate(reviewCashoutSchema), asyncHandler(async (request, response) => {
  response.json(ok(await scmService.reviewCashout(request.params.id as string, request.body, request.scmAuth!), "Cashout review updated."));
}));

router.get("/reports/:type.csv", requireScmAuth, requireScmRole("Operations Admin"), asyncHandler(async (request, response) => {
  const report = await scmService.exportReport(request.params.type as never);
  response.setHeader("Content-Type", "text/csv; charset=utf-8");
  response.setHeader("Content-Disposition", `attachment; filename=\"${request.params.type}.csv\"`);
  response.send(report);
}));

export default router;
