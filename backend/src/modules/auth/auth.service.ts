import bcrypt from "bcryptjs";
import jwt from "jsonwebtoken";
import { UserRole } from "@prisma/client";
import { env } from "../../config/env";
import { prisma } from "../../infrastructure/prisma/prisma";
import { ApiError } from "../../shared/http/api-response";

export class AuthService {
  async register(input: { name: string; email: string; password: string; role: "CUSTOMER" | "VENDOR" }) {
    const existingUser = await prisma.user.findUnique({ where: { email: input.email } });
    if (existingUser) {
      throw new ApiError(409, "EMAIL_IN_USE", "Email address already exists.");
    }

    const passwordHash = await bcrypt.hash(input.password, 12);
    const user = await prisma.user.create({
      data: {
        name: input.name,
        email: input.email,
        passwordHash,
        role: input.role as UserRole
      }
    });

    if (input.role === "VENDOR") {
      await prisma.vendor.create({
        data: {
          userId: user.id,
          storeName: `${input.name} Store`
        }
      });
    }

    return this.issueTokens(user.id, user.email, user.role);
  }

  async login(input: { email: string; password: string }) {
    const user = await prisma.user.findUnique({ where: { email: input.email } });
    if (!user || !(await bcrypt.compare(input.password, user.passwordHash))) {
      throw new ApiError(401, "INVALID_CREDENTIALS", "Invalid email or password.");
    }

    return this.issueTokens(user.id, user.email, user.role);
  }

  private issueTokens(userId: string, email: string, role: UserRole) {
    const payload = { sub: userId, email, role };
    const accessToken = jwt.sign(payload, env.JWT_ACCESS_SECRET, { expiresIn: env.JWT_ACCESS_TTL });
    const refreshToken = jwt.sign(payload, env.JWT_REFRESH_SECRET, { expiresIn: env.JWT_REFRESH_TTL });

    return {
      accessToken,
      refreshToken,
      user: payload
    };
  }
}

