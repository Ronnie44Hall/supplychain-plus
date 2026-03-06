import { Router } from "express";
import { prisma } from "../../infrastructure/prisma/prisma";
import { requireAuth, requireRole } from "../../shared/middleware/auth";
import { ok } from "../../shared/http/api-response";

const router = Router();

router.get("/me/dashboard", requireAuth, requireRole("VENDOR"), async (request, response) => {
  const vendor = await prisma.vendor.findUnique({
    where: { userId: request.auth!.sub },
    include: {
      products: true
    }
  });

  return response.json(
    ok({
      store: vendor?.storeName,
      verificationStatus: vendor?.verificationStatus,
      totalProducts: vendor?.products.length ?? 0
    })
  );
});

export default router;

