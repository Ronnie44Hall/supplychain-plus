import { Router } from "express";
import { prisma } from "../../infrastructure/prisma/prisma";
import { requireAuth, requireRole } from "../../shared/middleware/auth";
import { ok } from "../../shared/http/api-response";

const router = Router();

router.get("/dashboard", requireAuth, requireRole("ADMIN", "SUPPORT"), async (_request, response) => {
  const [users, vendors, orders, products] = await Promise.all([
    prisma.user.count(),
    prisma.vendor.count(),
    prisma.order.count(),
    prisma.product.count()
  ]);

  return response.json(
    ok({
      users,
      vendors,
      orders,
      products
    })
  );
});

export default router;

