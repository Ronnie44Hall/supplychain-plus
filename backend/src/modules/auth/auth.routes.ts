import { Router } from "express";
import { authRateLimit } from "../../shared/middleware/rate-limit";
import { validate } from "../../shared/middleware/validate";
import { AuthController } from "./auth.controller";
import { loginSchema, registerSchema } from "./auth.schemas";

const router = Router();
const controller = new AuthController();

router.post("/register", authRateLimit, validate(registerSchema), controller.register.bind(controller));
router.post("/login", authRateLimit, validate(loginSchema), controller.login.bind(controller));

export default router;

