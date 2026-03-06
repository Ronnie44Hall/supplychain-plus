import { Router } from "express";
import scmRoutes from "../modules/scm/scm.routes";

const router = Router();

router.use("/scm", scmRoutes);

export default router;
