import cookieParser from "cookie-parser";
import cors from "cors";
import express from "express";
import helmet from "helmet";
import morgan from "morgan";
import client from "prom-client";
import { env } from "./config/env";
import routes from "./routes";
import { errorHandler } from "./shared/middleware/error-handler";

const register = new client.Registry();
client.collectDefaultMetrics({ register });

export function createApp() {
  const app = express();

  app.use(helmet());
  app.use(cors({ origin: true, credentials: true }));
  app.use(cookieParser());
  app.use(express.json());
  app.use(morgan("combined"));

  app.get("/health", (_request, response) => {
    response.json({
      status: "ok",
      environment: env.NODE_ENV
    });
  });

  app.get("/metrics", async (_request, response) => {
    response.set("Content-Type", register.contentType);
    response.end(await register.metrics());
  });

  app.use(env.API_PREFIX, routes);
  app.use(errorHandler);

  return app;
}

