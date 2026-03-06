import bcrypt from "bcryptjs";
import jwt, { SignOptions } from "jsonwebtoken";
import { env } from "../../config/env";
import { ApiError } from "../../shared/http/api-response";
import {
  CashoutRecord,
  InventoryRecord,
  PartnerRecord,
  ScmRole,
  ScmUser,
  scmStore
} from "./scm.store";

export class ScmService {
  private readonly accessTokenOptions: SignOptions = {
    expiresIn: env.JWT_ACCESS_TTL as SignOptions["expiresIn"]
  };

  private readonly refreshTokenOptions: SignOptions = {
    expiresIn: env.JWT_REFRESH_TTL as SignOptions["expiresIn"]
  };

  async register(input: {
    name: string;
    email: string;
    phone: string;
    organization: string;
    role: ScmRole;
    password: string;
  }) {
    const existing = scmStore.users.find(
      (user) => user.email.toLowerCase() === input.email.toLowerCase()
    );

    if (existing) {
      throw new ApiError(409, "EMAIL_IN_USE", "Email address already exists.");
    }

    const user: ScmUser = {
      id: `scm-user-${scmStore.users.length + 1}`,
      name: input.name,
      email: input.email,
      phone: input.phone,
      organization: input.organization,
      role: input.role,
      passwordHash: await bcrypt.hash(input.password, 10)
    };

    scmStore.users.push(user);
    return this.issueAuth(user);
  }

  async login(input: { email: string; password: string; role: ScmRole }) {
    const user = scmStore.users.find(
      (entry) =>
        entry.email.toLowerCase() === input.email.toLowerCase() &&
        entry.role === input.role
    );

    if (!user || !(await bcrypt.compare(input.password, user.passwordHash))) {
      throw new ApiError(401, "INVALID_CREDENTIALS", "Invalid email, password, or role.");
    }

    return this.issueAuth(user);
  }

  getDashboard() {
    const totalUnits = scmStore.inventory.reduce((sum, item) => sum + item.stockLevel, 0);
    const inventoryValue = scmStore.inventory.reduce(
      (sum, item) => sum + item.stockLevel * item.priceKsh,
      0
    );
    const lowStockAlerts = scmStore.inventory.filter(
      (item) => item.stockLevel <= item.reorderPoint
    ).length;

    return {
      metrics: {
        totalUnits,
        inventoryValue,
        lowStockAlerts,
        openOrders: scmStore.orders.length
      },
      alerts: this.getAlerts()
    };
  }

  getInventory() {
    return scmStore.inventory;
  }

  updateInventory(id: string, input: { stockLevel: number; reorderPoint: number; location?: string }) {
    const item = scmStore.inventory.find((entry) => entry.id === id);
    if (!item) {
      throw new ApiError(404, "INVENTORY_NOT_FOUND", "Inventory item not found.");
    }

    item.stockLevel = input.stockLevel;
    item.reorderPoint = input.reorderPoint;
    item.location = input.location ?? item.location;
    item.lastUpdated = "Just now";

    return item;
  }

  getOrders() {
    return scmStore.orders;
  }

  createOrder(input: {
    partnerName: string;
    product: string;
    quantity: number;
    fulfillmentLocation: string;
  }) {
    const order = {
      id: `PO-${1050 + scmStore.orders.length + 1}`,
      partnerName: input.partnerName,
      status: "Processing" as const,
      totalKsh: input.quantity * 850,
      requestedAt: "Mar 6, 2026",
      items: input.quantity,
      fulfillmentLocation: input.fulfillmentLocation
    };

    scmStore.orders.unshift(order);
    return order;
  }

  checkoutOrder(id: string, input: {
    deliveryLocation: string;
    receivingContact: string;
    settlementMethod: "Bank Transfer" | "M-Pesa" | "Invoice Terms";
    priorityDispatch: boolean;
  }) {
    const order = scmStore.orders.find((entry) => entry.id === id);
    if (!order) {
      throw new ApiError(404, "ORDER_NOT_FOUND", "Order not found.");
    }

    order.status = input.priorityDispatch ? "Awaiting Dispatch" : order.status;

    return {
      orderId: order.id,
      approved: true,
      simulated: true,
      deliveryLocation: input.deliveryLocation,
      receivingContact: input.receivingContact,
      settlementMethod: input.settlementMethod
    };
  }

  getPartners() {
    return scmStore.partners;
  }

  createPartner(input: { name: string; type: "Supplier" | "Retailer"; region: string; contact: string }) {
    const partner: PartnerRecord = {
      id: `pt-${scmStore.partners.length + 100}`,
      name: input.name,
      type: input.type,
      region: input.region,
      activeOrders: 0,
      contact: input.contact
    };

    scmStore.partners.unshift(partner);
    return partner;
  }

  sendPartnerMessage(input: { partner: string; subject: string; message: string }) {
    return {
      delivered: true,
      simulated: true,
      ...input
    };
  }

  getCashouts() {
    return scmStore.cashouts;
  }

  createCashout(input: {
    method: "Dummy M-Pesa" | "Bank Transfer";
    amountKsh: number;
    accountName: string;
    destination: string;
    note: string;
  }) {
    const cashout: CashoutRecord = {
      id: `co-${scmStore.cashouts.length + 1}`,
      status: input.method === "Dummy M-Pesa" ? "Completed" : "Pending",
      createdAt: "Mar 6, 2026",
      simulated: true,
      ...input
    };

    scmStore.cashouts.unshift(cashout);
    return {
      ...cashout,
      mpesaSimulation:
        input.method === "Dummy M-Pesa"
          ? {
              message: "Dummy M-Pesa payout processed successfully. No real transaction occurred."
            }
          : null
    };
  }

  getAlerts() {
    return scmStore.inventory
      .filter((item) => item.stockLevel <= item.reorderPoint)
      .map((item) => ({
        itemName: item.name,
        currentStock: item.stockLevel,
        reorderPoint: item.reorderPoint,
        severity: item.stockLevel < item.reorderPoint / 2 ? "critical" : "warning"
      }));
  }

  private issueAuth(user: ScmUser) {
    const payload = {
      sub: user.id,
      email: user.email,
      role: user.role
    };

    return {
      accessToken: jwt.sign(payload, env.JWT_ACCESS_SECRET, {
        ...this.accessTokenOptions
      }),
      refreshToken: jwt.sign(payload, env.JWT_REFRESH_SECRET, {
        ...this.refreshTokenOptions
      }),
      user: {
        id: user.id,
        name: user.name,
        email: user.email,
        phone: user.phone,
        organization: user.organization,
        role: user.role
      }
    };
  }
}
