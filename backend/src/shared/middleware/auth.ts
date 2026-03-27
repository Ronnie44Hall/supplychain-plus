import { NextFunction, Request, Response } from "express";
import jwt from "jsonwebtoken";
import { env } from "../../config/env";
import { ApiError } from "../http/api-response";

export type AuthUser = {
  sub: string;
  role: "CUSTOMER" | "VENDOR" | "ADMIN" | "SUPPORT" | "COURIER";
  email: string;
};

export type ScmAuthUser = {
  sub: string;
  role: "Operations Admin" | "Supplier" | "Retailer" | "Warehouse Officer";
  email: string;
  scope: "SCM";
};

declare global {
  namespace Express {
    interface Request {
      auth?: AuthUser;
      scmAuth?: ScmAuthUser;
    }
  }
}

export function requireAuth(request: Request, _response: Response, next: NextFunction) {
  const header = request.headers.authorization;
  if (!header?.startsWith("Bearer ")) {
    return next(new ApiError(401, "UNAUTHENTICATED", "Missing bearer token."));
  }

  try {
    request.auth = jwt.verify(header.replace("Bearer ", ""), env.JWT_ACCESS_SECRET) as AuthUser;
    return next();
  } catch {
    return next(new ApiError(401, "INVALID_TOKEN", "Access token is invalid or expired."));
  }
}

export function requireRole(...roles: AuthUser["role"][]) {
  return (request: Request, _response: Response, next: NextFunction) => {
    if (!request.auth || !roles.includes(request.auth.role)) {
      return next(new ApiError(403, "FORBIDDEN", "You do not have permission to perform this action."));
    }

    return next();
  };
}

export function requireScmAuth(request: Request, _response: Response, next: NextFunction) {
  const header = request.headers.authorization;
  if (!header?.startsWith("Bearer ")) {
    return next(new ApiError(401, "UNAUTHENTICATED", "Missing bearer token."));
  }

  try {
    const payload = jwt.verify(header.replace("Bearer ", ""), env.JWT_ACCESS_SECRET) as ScmAuthUser;
    if (payload.scope !== "SCM") {
      return next(new ApiError(401, "INVALID_TOKEN", "SCM access token is invalid."));
    }

    request.scmAuth = payload;
    return next();
  } catch {
    return next(new ApiError(401, "INVALID_TOKEN", "Access token is invalid or expired."));
  }
}

export function requireScmRole(...roles: ScmAuthUser["role"][]) {
  return (request: Request, _response: Response, next: NextFunction) => {
    if (!request.scmAuth || !roles.includes(request.scmAuth.role)) {
      return next(new ApiError(403, "FORBIDDEN", "You do not have permission to perform this action."));
    }

    return next();
  };
}
