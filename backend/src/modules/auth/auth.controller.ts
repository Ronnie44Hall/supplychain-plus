import { Request, Response } from "express";
import { ok } from "../../shared/http/api-response";
import { AuthService } from "./auth.service";

const authService = new AuthService();

export class AuthController {
  async register(request: Request, response: Response) {
    const result = await authService.register(request.body);
    return response.status(201).json(ok(result, "Registration successful."));
  }

  async login(request: Request, response: Response) {
    const result = await authService.login(request.body);
    return response.status(200).json(ok(result, "Login successful."));
  }
}

