import bcrypt from "bcryptjs";
import jwt, { SignOptions } from "jsonwebtoken";
import {
  ScmAccountRole,
  ScmCashoutMethod,
  ScmCashoutStatus,
  ScmOrderStatus,
  ScmPartnerType,
  Prisma
} from "@prisma/client";
import { env } from "../../config/env";
import { prisma } from "../../infrastructure/prisma/prisma";
import { ApiError } from "../../shared/http/api-response";
import { ScmAuthUser } from "../../shared/middleware/auth";

export type ScmRole = "Operations Admin" | "Supplier" | "Retailer" | "Warehouse Officer";

type DbScmRole =
  | "OPERATIONS_ADMIN"
  | "SUPPLIER"
  | "RETAILER"
  | "WAREHOUSE_OFFICER";

type CashoutLabel =
  | "M-Pesa Paybill"
  | "M-Pesa Till Number"
  | "KCB Bank"
  | "Equity Bank"
  | "Family Bank";

const roleToDbRole: Record<ScmRole, DbScmRole> = {
  "Operations Admin": "OPERATIONS_ADMIN",
  Supplier: "SUPPLIER",
  Retailer: "RETAILER",
  "Warehouse Officer": "WAREHOUSE_OFFICER"
};

const dbRoleToRole: Record<DbScmRole, ScmRole> = {
  OPERATIONS_ADMIN: "Operations Admin",
  SUPPLIER: "Supplier",
  RETAILER: "Retailer",
  WAREHOUSE_OFFICER: "Warehouse Officer"
};

const cashoutMethodMeta = {
  MPESA_PAYBILL: {
    label: "M-Pesa Paybill",
    channel: "M-Pesa",
    destinationHint: "Paybill number + account number",
    instructions: "Simulation only. A paybill receipt is generated for lecturer demo use."
  },
  MPESA_TILL: {
    label: "M-Pesa Till Number",
    channel: "M-Pesa",
    destinationHint: "Till number",
    instructions: "Simulation only. The app records a mock till settlement request."
  },
  BANK_KCB: {
    label: "KCB Bank",
    channel: "Bank",
    destinationHint: "KCB account number",
    instructions: "Simulation only. No real KCB transfer is initiated."
  },
  BANK_EQUITY: {
    label: "Equity Bank",
    channel: "Bank",
    destinationHint: "Equity account number",
    instructions: "Simulation only. A mock Equity Bank payout receipt is stored."
  },
  BANK_FAMILY: {
    label: "Family Bank",
    channel: "Bank",
    destinationHint: "Family Bank account number",
    instructions: "Simulation only. No real Family Bank payout is made."
  }
} satisfies Record<
  ScmCashoutMethod,
  { label: CashoutLabel; channel: string; destinationHint: string; instructions: string }
>;

function formatDate(value: Date) {
  return value.toLocaleDateString("en-KE", {
    month: "short",
    day: "numeric",
    year: "numeric"
  });
}

function formatDateTime(value: Date) {
  return value.toLocaleString("en-KE", {
    month: "short",
    day: "numeric",
    year: "numeric",
    hour: "2-digit",
    minute: "2-digit"
  });
}

function formatOrderStatus(status: ScmOrderStatus) {
  switch (status) {
    case "PROCESSING":
      return "Processing";
    case "AWAITING_DISPATCH":
      return "Awaiting Dispatch";
    case "DISPATCHED":
      return "Dispatched";
    case "DELIVERED":
      return "Delivered";
  }
}

function parseOrderStatus(status: "Processing" | "Awaiting Dispatch" | "Dispatched" | "Delivered") {
  switch (status) {
    case "Processing":
      return ScmOrderStatus.PROCESSING;
    case "Awaiting Dispatch":
      return ScmOrderStatus.AWAITING_DISPATCH;
    case "Dispatched":
      return ScmOrderStatus.DISPATCHED;
    case "Delivered":
      return ScmOrderStatus.DELIVERED;
  }
}

function formatCashoutStatus(status: ScmCashoutStatus) {
  switch (status) {
    case "SUBMITTED":
      return "Submitted";
    case "REVIEWED":
      return "Reviewed";
    case "COMPLETED":
      return "Completed";
    case "REJECTED":
      return "Rejected";
  }
}

function parseCashoutMethod(method: CashoutLabel) {
  switch (method) {
    case "M-Pesa Paybill":
      return ScmCashoutMethod.MPESA_PAYBILL;
    case "M-Pesa Till Number":
      return ScmCashoutMethod.MPESA_TILL;
    case "KCB Bank":
      return ScmCashoutMethod.BANK_KCB;
    case "Equity Bank":
      return ScmCashoutMethod.BANK_EQUITY;
    case "Family Bank":
      return ScmCashoutMethod.BANK_FAMILY;
  }
}

export class ScmService {
  private readonly accessTokenOptions: SignOptions = {
    expiresIn: env.JWT_ACCESS_TTL as SignOptions["expiresIn"]
  };

  private readonly refreshTokenOptions: SignOptions = {
    expiresIn: env.JWT_REFRESH_TTL as SignOptions["expiresIn"]
  };

  async register(
    input: {
      name: string;
      email: string;
      phone: string;
      organization: string;
      role: ScmRole;
      password: string;
    },
    actor?: ScmAuthUser
  ) {
    const normalizedEmail = input.email.toLowerCase();
    const existing = await prisma.scmAccount.findUnique({
      where: { email: normalizedEmail }
    });

    if (existing) {
      throw new ApiError(409, "EMAIL_IN_USE", "Email address already exists.");
    }

    const account = await prisma.scmAccount.create({
      data: {
        name: input.name,
        email: normalizedEmail,
        phone: input.phone,
        organization: input.organization,
        role: roleToDbRole[input.role] as ScmAccountRole,
        passwordHash: await bcrypt.hash(input.password, 10)
      }
    });

    await this.logActivity({
      actorId: actor?.sub ?? account.id,
      action: "STAFF_CREATED",
      entityType: "ScmAccount",
      entityId: account.id,
      description: `${account.name} was created as ${input.role}.`,
      metadata: {
        createdBy: actor?.email ?? "self-registration",
        role: input.role
      }
    });

    return this.issueAuth(account);
  }

  async login(input: { email: string; password: string; role: ScmRole }) {
    const normalizedEmail = input.email.toLowerCase();
    const account = await prisma.scmAccount.findFirst({
      where: {
        email: normalizedEmail,
        role: roleToDbRole[input.role] as ScmAccountRole
      }
    });

    if (!account || !account.active || !(await bcrypt.compare(input.password, account.passwordHash))) {
      throw new ApiError(401, "INVALID_CREDENTIALS", "Invalid email, password, role, or inactive account.");
    }

    await this.logActivity({
      actorId: account.id,
      action: "LOGIN",
      entityType: "ScmAccount",
      entityId: account.id,
      description: `${account.name} signed into SupplyChain-Plus.`
    });

    return this.issueAuth(account);
  }

  async getProfile(userId: string) {
    const account = await this.requireAccount(userId);
    return this.mapStaff(account);
  }

  async listStaff() {
    const staff = await prisma.scmAccount.findMany({
      orderBy: { createdAt: "desc" }
    });

    return staff.map((account) => this.mapStaff(account));
  }

  async updateStaffStatus(id: string, active: boolean, actor: ScmAuthUser) {
    const account = await prisma.scmAccount.update({
      where: { id },
      data: { active }
    });

    await this.logActivity({
      actorId: actor.sub,
      action: active ? "STAFF_REACTIVATED" : "STAFF_DEACTIVATED",
      entityType: "ScmAccount",
      entityId: account.id,
      description: `${account.name} was ${active ? "reactivated" : "deactivated"}.`,
      metadata: { actor: actor.email }
    });

    return this.mapStaff(account);
  }

  async getDashboard() {
    const [inventory, orders, cashouts, activity, notifications] = await Promise.all([
      prisma.scmInventoryItem.findMany(),
      prisma.scmOrder.findMany(),
      prisma.scmCashout.findMany({
        orderBy: { createdAt: "desc" },
        take: 5
      }),
      prisma.scmActivityLog.findMany({
        orderBy: { createdAt: "desc" },
        take: 6
      }),
      prisma.scmNotification.count({
        where: { read: false }
      })
    ]);

    const totalUnits = inventory.reduce((sum, item) => sum + item.stockLevel, 0);
    const inventoryValue = inventory.reduce(
      (sum, item) => sum + item.stockLevel * Number(item.priceKsh),
      0
    );
    const lowStockAlerts = inventory.filter((item) => item.stockLevel <= item.reorderPoint).length;

    return {
      metrics: {
        totalUnits,
        inventoryValue,
        lowStockAlerts,
        openOrders: orders.filter((order) => order.status !== "DELIVERED").length,
        recentCashouts: cashouts.length,
        unreadNotifications: notifications
      },
      alerts: inventory
        .filter((item) => item.stockLevel <= item.reorderPoint)
        .map((item) => ({
          itemName: item.name,
          currentStock: item.stockLevel,
          reorderPoint: item.reorderPoint,
          severity: item.stockLevel < item.reorderPoint / 2 ? "critical" : "warning"
        })),
      activity: activity.map((entry) => this.mapActivity(entry))
    };
  }

  async getInventory(search?: string) {
    const inventory = await prisma.scmInventoryItem.findMany({
      where: search
        ? {
            OR: [
              { name: { contains: search, mode: "insensitive" } },
              { sku: { contains: search, mode: "insensitive" } },
              { category: { contains: search, mode: "insensitive" } },
              { location: { contains: search, mode: "insensitive" } }
            ]
          }
        : undefined,
      orderBy: { updatedAt: "desc" }
    });

    return inventory.map((item) => this.mapInventory(item));
  }

  async createInventoryItem(
    input: {
      name: string;
      sku: string;
      category: string;
      stockLevel: number;
      reorderPoint: number;
      priceKsh: number;
      location: string;
      imageUrl: string;
    },
    actor: ScmAuthUser
  ) {
    const existing = await prisma.scmInventoryItem.findUnique({
      where: { sku: input.sku }
    });
    if (existing) {
      throw new ApiError(409, "SKU_IN_USE", "An inventory item with this SKU already exists.");
    }

    const item = await prisma.scmInventoryItem.create({
      data: {
        ...input,
        updatedById: actor.sub,
        lastUpdated: new Date()
      }
    });

    await this.logActivity({
      actorId: actor.sub,
      action: "INVENTORY_CREATED",
      entityType: "ScmInventoryItem",
      entityId: item.id,
      description: `${item.name} was added to inventory.`,
      metadata: { sku: item.sku, location: item.location }
    });

    return this.mapInventory(item);
  }

  async updateInventory(
    id: string,
    input: { stockLevel: number; reorderPoint: number; location?: string },
    actor?: ScmAuthUser
  ) {
    const existing = await prisma.scmInventoryItem.findUnique({ where: { id } });
    if (!existing) {
      throw new ApiError(404, "INVENTORY_NOT_FOUND", "Inventory item not found.");
    }

    const item = await prisma.scmInventoryItem.update({
      where: { id },
      data: {
        stockLevel: input.stockLevel,
        reorderPoint: input.reorderPoint,
        location: input.location ?? existing.location,
        updatedById: actor?.sub,
        lastUpdated: new Date()
      }
    });

    await this.logActivity({
      actorId: actor?.sub,
      action: "INVENTORY_UPDATED",
      entityType: "ScmInventoryItem",
      entityId: item.id,
      description: `${item.name} inventory was updated.`,
      metadata: {
        previousStockLevel: existing.stockLevel,
        newStockLevel: item.stockLevel,
        previousReorderPoint: existing.reorderPoint,
        newReorderPoint: item.reorderPoint
      }
    });

    if (item.stockLevel <= item.reorderPoint) {
      await this.createNotification({
        title: "Automatic reorder alert",
        message: `${item.name} has reached ${item.stockLevel} units, below the reorder point of ${item.reorderPoint}.`,
        type: "inventory",
        severity: item.stockLevel < item.reorderPoint / 2 ? "critical" : "warning",
        metadata: {
          inventoryId: item.id,
          sku: item.sku,
          stockLevel: item.stockLevel,
          reorderPoint: item.reorderPoint
        }
      });
    }

    return this.mapInventory(item);
  }

  async getOrders(status?: string) {
    const orders = await prisma.scmOrder.findMany({
      where: status ? { status: parseOrderStatus(status as never) } : undefined,
      include: { partner: true },
      orderBy: { requestedAt: "desc" }
    });

    return orders.map((order) => this.mapOrder(order));
  }

  async createOrder(
    input: {
      partnerName: string;
      product: string;
      quantity: number;
      fulfillmentLocation: string;
    },
    actor?: ScmAuthUser
  ) {
    const partner = await prisma.scmPartner.findFirst({
      where: {
        name: {
          equals: input.partnerName,
          mode: "insensitive"
        }
      }
    });

    if (!partner) {
      throw new ApiError(404, "PARTNER_NOT_FOUND", "Partner not found. Create the partner first.");
    }

    const inventoryMatch = await prisma.scmInventoryItem.findFirst({
      where: {
        OR: [
          { name: { equals: input.product, mode: "insensitive" } },
          { sku: { equals: input.product, mode: "insensitive" } }
        ]
      }
    });

    const unitPrice = inventoryMatch ? Number(inventoryMatch.priceKsh) : 850;
    const routing = this.buildRoutePlan(partner.region, input.fulfillmentLocation, input.quantity);
    const order = await prisma.scmOrder.create({
      data: {
        orderNumber: await this.nextOrderNumber(),
        partnerId: partner.id,
        product: input.product,
        quantity: input.quantity,
        totalKsh: unitPrice * input.quantity,
        fulfillmentLocation: input.fulfillmentLocation,
        routeCode: routing.routeCode,
        distributionStage: routing.distributionStage,
        assignedCourier: routing.assignedCourier,
        estimatedDeliveryAt: routing.estimatedDeliveryAt,
        lastTrackedAt: new Date(),
        createdById: actor?.sub
      },
      include: { partner: true }
    });

    await prisma.scmPartner.update({
      where: { id: partner.id },
      data: {
        activeOrders: {
          increment: 1
        }
      }
    });

    await this.logActivity({
      actorId: actor?.sub,
      action: "ORDER_CREATED",
      entityType: "ScmOrder",
      entityId: order.id,
      description: `${order.orderNumber} was created for ${order.partner.name}.`,
      metadata: {
        product: order.product,
        quantity: order.quantity,
        totalKsh: Number(order.totalKsh),
        routeCode: order.routeCode
      }
    });

    await this.createNotification({
      title: "Automated routing assigned",
      message: `${order.orderNumber} was routed to ${partner.region} via ${order.routeCode}.`,
      type: "order",
      severity: "info",
      metadata: {
        orderId: order.id,
        orderNumber: order.orderNumber,
        routeCode: order.routeCode,
        assignedCourier: order.assignedCourier
      }
    });

    return this.mapOrder(order);
  }

  async checkoutOrder(
    id: string,
    input: {
      deliveryLocation: string;
      receivingContact: string;
      settlementMethod: "Bank Transfer" | "M-Pesa" | "Invoice Terms";
      priorityDispatch: boolean;
    },
    actor?: ScmAuthUser
  ) {
    const existing = await prisma.scmOrder.findUnique({
      where: { id },
      include: { partner: true }
    });

    if (!existing) {
      throw new ApiError(404, "ORDER_NOT_FOUND", "Order not found.");
    }

    const order = await prisma.scmOrder.update({
      where: { id },
      data: {
        deliveryLocation: input.deliveryLocation,
        receivingContact: input.receivingContact,
        settlementMethod: input.settlementMethod,
        priorityDispatch: input.priorityDispatch,
        status: input.priorityDispatch ? ScmOrderStatus.AWAITING_DISPATCH : existing.status,
        distributionStage: input.priorityDispatch ? "Priority dispatch approved" : existing.distributionStage,
        lastTrackedAt: new Date()
      }
    });

    await this.logActivity({
      actorId: actor?.sub,
      action: "ORDER_CHECKOUT_APPROVED",
      entityType: "ScmOrder",
      entityId: order.id,
      description: `${existing.orderNumber} checkout was approved.`,
      metadata: {
        deliveryLocation: input.deliveryLocation,
        receivingContact: input.receivingContact,
        settlementMethod: input.settlementMethod
      }
    });

    await this.createNotification({
      title: "Delivery status update",
      message: `${existing.orderNumber} is ${input.priorityDispatch ? "awaiting dispatch" : "being processed"} for ${input.deliveryLocation}.`,
      type: "order",
      severity: "info",
      metadata: {
        orderId: order.id,
        orderNumber: existing.orderNumber,
        deliveryLocation: input.deliveryLocation
      }
    });

    return {
      orderId: order.id,
      orderNumber: existing.orderNumber,
      approved: true,
      simulated: true,
      deliveryLocation: input.deliveryLocation,
      receivingContact: input.receivingContact,
      settlementMethod: input.settlementMethod
    };
  }

  async updateOrderStatus(
    id: string,
    status: "Processing" | "Awaiting Dispatch" | "Dispatched" | "Delivered",
    actor: ScmAuthUser
  ) {
    const existing = await prisma.scmOrder.findUnique({
      where: { id },
      include: { partner: true }
    });
    if (!existing) {
      throw new ApiError(404, "ORDER_NOT_FOUND", "Order not found.");
    }

    const updated = await prisma.scmOrder.update({
      where: { id },
      data: {
        status: parseOrderStatus(status),
        distributionStage: this.stageForStatus(status),
        lastTrackedAt: new Date()
      },
      include: { partner: true }
    });

    await this.logActivity({
      actorId: actor.sub,
      action: "ORDER_STATUS_UPDATED",
      entityType: "ScmOrder",
      entityId: updated.id,
      description: `${updated.orderNumber} moved to ${status}.`,
      metadata: { previousStatus: existing.status, newStatus: updated.status }
    });

    await this.createNotification({
      title: "Live delivery status",
      message: `${updated.orderNumber} is now ${status}.`,
      type: "order",
      severity: status == "Delivered" ? "success" : "info",
      metadata: {
        orderId: updated.id,
        orderNumber: updated.orderNumber,
        status,
        routeCode: updated.routeCode
      }
    });

    return this.mapOrder(updated);
  }

  async getPartners() {
    const partners = await prisma.scmPartner.findMany({
      orderBy: { createdAt: "desc" }
    });

    return partners.map((partner) => ({
      id: partner.id,
      name: partner.name,
      type: partner.type === ScmPartnerType.SUPPLIER ? "Supplier" : "Retailer",
      region: partner.region,
      activeOrders: partner.activeOrders,
      contact: partner.contact
    }));
  }

  async createPartner(
    input: { name: string; type: "Supplier" | "Retailer"; region: string; contact: string },
    actor?: ScmAuthUser
  ) {
    const partner = await prisma.scmPartner.create({
      data: {
        name: input.name,
        type: input.type === "Supplier" ? ScmPartnerType.SUPPLIER : ScmPartnerType.RETAILER,
        region: input.region,
        contact: input.contact,
        createdById: actor?.sub
      }
    });

    await this.logActivity({
      actorId: actor?.sub,
      action: "PARTNER_CREATED",
      entityType: "ScmPartner",
      entityId: partner.id,
      description: `${partner.name} was added as a ${input.type}.`
    });

    return {
      id: partner.id,
      name: partner.name,
      type: input.type,
      region: partner.region,
      activeOrders: partner.activeOrders,
      contact: partner.contact
    };
  }

  async sendPartnerMessage(input: { partner: string; subject: string; message: string }, actor?: ScmAuthUser) {
    await this.logActivity({
      actorId: actor?.sub,
      action: "PARTNER_MESSAGE_SIMULATED",
      entityType: "ScmPartner",
      entityId: input.partner,
      description: `A simulated message was sent to ${input.partner}.`,
      metadata: {
        subject: input.subject
      }
    });

    return {
      delivered: true,
      simulated: true,
      queuedAt: formatDateTime(new Date()),
      ...input
    };
  }

  async getAlerts() {
    const inventory = await prisma.scmInventoryItem.findMany();

    return inventory
      .map((item) => ({
        itemName: item.name,
        currentStock: item.stockLevel,
        reorderPoint: item.reorderPoint,
        severity: item.stockLevel < item.reorderPoint / 2 ? "critical" : "warning"
      }))
      .filter((item) => item.currentStock <= item.reorderPoint);
  }

  async getNotifications() {
    const notifications = await prisma.scmNotification.findMany({
      orderBy: { createdAt: "desc" },
      take: 20
    });

    return notifications.map((notification) => ({
      id: notification.id,
      title: notification.title,
      message: notification.message,
      type: notification.type,
      severity: notification.severity,
      read: notification.read,
      createdAt: formatDateTime(notification.createdAt)
    }));
  }

  async markNotificationRead(id: string) {
    const notification = await prisma.scmNotification.update({
      where: { id },
      data: { read: true }
    });

    return {
      id: notification.id,
      read: notification.read
    };
  }

  async getOrderTracking(id: string) {
    const order = await prisma.scmOrder.findUnique({
      where: { id },
      include: { partner: true }
    });

    if (!order) {
      throw new ApiError(404, "ORDER_NOT_FOUND", "Order not found.");
    }

    return {
      orderId: order.id,
      orderNumber: order.orderNumber,
      partnerName: order.partner.name,
      status: formatOrderStatus(order.status),
      routeCode: order.routeCode,
      distributionStage: order.distributionStage,
      assignedCourier: order.assignedCourier,
      estimatedDeliveryAt: order.estimatedDeliveryAt ? formatDateTime(order.estimatedDeliveryAt) : null,
      lastTrackedAt: order.lastTrackedAt ? formatDateTime(order.lastTrackedAt) : null
    };
  }

  getCashoutOptions() {
    return Object.entries(cashoutMethodMeta).map(([value, meta]) => ({
      value,
      label: meta.label,
      channel: meta.channel,
      destinationHint: meta.destinationHint,
      instructions: meta.instructions,
      simulated: true
    }));
  }

  async getCashouts() {
    const cashouts = await prisma.scmCashout.findMany({
      orderBy: { createdAt: "desc" }
    });

    return cashouts.map((cashout) => this.mapCashout(cashout));
  }

  async createCashout(
    input: {
      method: CashoutLabel;
      amountKsh: number;
      accountName: string;
      destination: string;
      note: string;
    },
    actor?: ScmAuthUser
  ) {
    const method = parseCashoutMethod(input.method);
    const cashout = await prisma.scmCashout.create({
      data: {
        reference: await this.nextCashoutReference(method),
        method,
        amountKsh: input.amountKsh,
        accountName: input.accountName,
        destination: input.destination,
        note: input.note,
        status: ScmCashoutStatus.SUBMITTED,
        simulated: true,
        createdById: actor?.sub
      }
    });

    await this.logActivity({
      actorId: actor?.sub,
      action: "CASHOUT_SUBMITTED",
      entityType: "ScmCashout",
      entityId: cashout.id,
      description: `${cashout.reference} was submitted as a simulated ${cashoutMethodMeta[cashout.method].label} payout.`,
      metadata: {
        amountKsh: Number(cashout.amountKsh),
        destination: cashout.destination
      }
    });

    return {
      ...this.mapCashout(cashout),
      simulation: {
        title: `${cashoutMethodMeta[cashout.method].label} simulation`,
        message: `${cashoutMethodMeta[cashout.method].instructions} Reference ${cashout.reference} was generated for demo use.`
      },
      receipt: this.buildCashoutReceipt(cashout)
    };
  }

  async reviewCashout(
    id: string,
    input: { decision: "reviewed" | "completed" | "rejected"; note?: string },
    actor: ScmAuthUser
  ) {
    const existing = await prisma.scmCashout.findUnique({
      where: { id }
    });
    if (!existing) {
      throw new ApiError(404, "CASHOUT_NOT_FOUND", "Cashout request not found.");
    }

    const nextStatus =
      input.decision === "reviewed"
        ? ScmCashoutStatus.REVIEWED
        : input.decision === "completed"
          ? ScmCashoutStatus.COMPLETED
          : ScmCashoutStatus.REJECTED;

    const cashout = await prisma.scmCashout.update({
      where: { id },
      data: {
        status: nextStatus,
        note: input.note ? `${existing.note}\nReview note: ${input.note}` : existing.note
      }
    });

    await this.logActivity({
      actorId: actor.sub,
      action: "CASHOUT_STATUS_UPDATED",
      entityType: "ScmCashout",
      entityId: cashout.id,
      description: `${cashout.reference} moved to ${formatCashoutStatus(nextStatus)}.`,
      metadata: {
        previousStatus: existing.status,
        newStatus: nextStatus,
        reviewNote: input.note ?? null
      }
    });

    return {
      ...this.mapCashout(cashout),
      receipt: this.buildCashoutReceipt(cashout)
    };
  }

  async getActivityLog(limit = 30) {
    const entries = await prisma.scmActivityLog.findMany({
      include: { actor: true },
      orderBy: { createdAt: "desc" },
      take: limit
    });

    return entries.map((entry) => this.mapActivity(entry));
  }

  async exportReport(type: "inventory" | "orders" | "cashouts" | "alerts" | "staff") {
    switch (type) {
      case "inventory":
        return this.toCsv(
          ["name", "sku", "category", "stockLevel", "reorderPoint", "location"],
          (await this.getInventory()).map((item) => ({
            name: item.name,
            sku: item.sku,
            category: item.category,
            stockLevel: item.stockLevel,
            reorderPoint: item.reorderPoint,
            location: item.location
          }))
        );
      case "orders":
        return this.toCsv(
          ["orderNumber", "partnerName", "product", "status", "totalKsh", "requestedAt"],
          (await this.getOrders()).map((order) => ({
            orderNumber: order.orderNumber,
            partnerName: order.partnerName,
            product: order.product,
            status: order.status,
            totalKsh: order.totalKsh,
            requestedAt: order.requestedAt
          }))
        );
      case "cashouts":
        return this.toCsv(
          ["reference", "method", "status", "amountKsh", "destination", "createdAt"],
          (await this.getCashouts()).map((cashout) => ({
            reference: cashout.reference,
            method: cashout.method,
            status: cashout.status,
            amountKsh: cashout.amountKsh,
            destination: cashout.destination,
            createdAt: cashout.createdAt
          }))
        );
      case "alerts":
        return this.toCsv(
          ["itemName", "currentStock", "reorderPoint", "severity"],
          await this.getAlerts()
        );
      case "staff":
        return this.toCsv(
          ["name", "email", "role", "organization", "active", "createdAt"],
          (await this.listStaff()).map((staff) => ({
            name: staff.name,
            email: staff.email,
            role: staff.role,
            organization: staff.organization,
            active: staff.active,
            createdAt: staff.createdAt
          }))
        );
    }
  }

  private issueAuth(account: {
    id: string;
    name: string;
    email: string;
    phone: string | null;
    organization: string;
    role: ScmAccountRole;
    active: boolean;
  }) {
    const role = dbRoleToRole[account.role as DbScmRole];
    const payload = {
      sub: account.id,
      email: account.email,
      role,
      scope: "SCM" as const
    };

    return {
      accessToken: jwt.sign(payload, env.JWT_ACCESS_SECRET, {
        ...this.accessTokenOptions
      }),
      refreshToken: jwt.sign(payload, env.JWT_REFRESH_SECRET, {
        ...this.refreshTokenOptions
      }),
      user: {
        id: account.id,
        name: account.name,
        email: account.email,
        phone: account.phone ?? "",
        organization: account.organization,
        role,
        active: account.active
      }
    };
  }

  private async requireAccount(userId: string) {
    const account = await prisma.scmAccount.findUnique({
      where: { id: userId }
    });
    if (!account) {
      throw new ApiError(404, "ACCOUNT_NOT_FOUND", "SCM account not found.");
    }
    return account;
  }

  private mapStaff(account: {
    id: string;
    name: string;
    email: string;
    phone: string | null;
    organization: string;
    role: ScmAccountRole;
    active: boolean;
    createdAt: Date;
  }) {
    return {
      id: account.id,
      name: account.name,
      email: account.email,
      phone: account.phone ?? "",
      organization: account.organization,
      role: dbRoleToRole[account.role as DbScmRole],
      active: account.active,
      createdAt: formatDate(account.createdAt)
    };
  }

  private mapInventory(item: {
    id: string;
    name: string;
    sku: string;
    category: string;
    stockLevel: number;
    reorderPoint: number;
    priceKsh: Prisma.Decimal;
    location: string;
    imageUrl: string;
    updatedAt: Date;
  }) {
    return {
      id: item.id,
      name: item.name,
      sku: item.sku,
      category: item.category,
      stockLevel: item.stockLevel,
      reorderPoint: item.reorderPoint,
      priceKsh: Number(item.priceKsh),
      location: item.location,
      imageUrl: item.imageUrl,
      lastUpdated: formatDateTime(item.updatedAt)
    };
  }

  private mapOrder(order: {
    id: string;
    orderNumber: string;
    product: string;
    status: ScmOrderStatus;
    totalKsh: Prisma.Decimal;
    requestedAt: Date;
    quantity: number;
    fulfillmentLocation: string;
    routeCode: string | null;
    distributionStage: string;
    assignedCourier: string | null;
    estimatedDeliveryAt: Date | null;
    lastTrackedAt: Date | null;
    partner: { name: string };
  }) {
    return {
      id: order.id,
      orderNumber: order.orderNumber,
      partnerName: order.partner.name,
      product: order.product,
      status: formatOrderStatus(order.status),
      totalKsh: Number(order.totalKsh),
      requestedAt: formatDate(order.requestedAt),
      items: order.quantity,
      fulfillmentLocation: order.fulfillmentLocation,
      routeCode: order.routeCode,
      distributionStage: order.distributionStage,
      assignedCourier: order.assignedCourier,
      estimatedDeliveryAt: order.estimatedDeliveryAt ? formatDateTime(order.estimatedDeliveryAt) : null,
      lastTrackedAt: order.lastTrackedAt ? formatDateTime(order.lastTrackedAt) : null
    };
  }

  private mapCashout(cashout: {
    id: string;
    reference: string;
    method: ScmCashoutMethod;
    amountKsh: Prisma.Decimal;
    accountName: string;
    destination: string;
    note: string;
    status: ScmCashoutStatus;
    createdAt: Date;
    simulated: boolean;
  }) {
    return {
      id: cashout.id,
      reference: cashout.reference,
      method: cashoutMethodMeta[cashout.method].label,
      amountKsh: Number(cashout.amountKsh),
      accountName: cashout.accountName,
      destination: cashout.destination,
      note: cashout.note,
      status: formatCashoutStatus(cashout.status),
      createdAt: formatDate(cashout.createdAt),
      simulated: cashout.simulated
    };
  }

  private mapActivity(entry: {
    id: string;
    action: string;
    entityType: string;
    entityId: string;
    description: string;
    createdAt: Date;
    actorId?: string | null;
    actor?: { name: string; role: ScmAccountRole } | null;
  }) {
    return {
      id: entry.id,
      action: entry.action,
      entityType: entry.entityType,
      entityId: entry.entityId,
      description: entry.description,
      actor: entry.actor ? `${entry.actor.name} (${dbRoleToRole[entry.actor.role as DbScmRole]})` : "System",
      createdAt: formatDateTime(entry.createdAt)
    };
  }

  private buildCashoutReceipt(cashout: {
    reference: string;
    method: ScmCashoutMethod;
    amountKsh: Prisma.Decimal;
    accountName: string;
    destination: string;
    status: ScmCashoutStatus;
    createdAt: Date;
  }) {
    return {
      receiptTitle: "SupplyChain-Plus Simulated Payout Receipt",
      reference: cashout.reference,
      method: cashoutMethodMeta[cashout.method].label,
      amountKsh: Number(cashout.amountKsh),
      accountName: cashout.accountName,
      destination: cashout.destination,
      status: formatCashoutStatus(cashout.status),
      createdAt: formatDateTime(cashout.createdAt),
      disclaimer: "Simulation only. No real mobile money or bank transaction was initiated."
    };
  }

  private async logActivity(entry: {
    actorId?: string;
    action: string;
    entityType: string;
    entityId: string;
    description: string;
    metadata?: Prisma.JsonValue;
  }) {
    await prisma.scmActivityLog.create({
      data: {
        actorId: entry.actorId,
        action: entry.action,
        entityType: entry.entityType,
        entityId: entry.entityId,
        description: entry.description,
        metadata: entry.metadata === undefined ? Prisma.JsonNull : (entry.metadata as Prisma.InputJsonValue)
      }
    });
  }

  private async createNotification(entry: {
    accountId?: string;
    title: string;
    message: string;
    type: string;
    severity: string;
    metadata?: Prisma.JsonValue;
  }) {
    await prisma.scmNotification.create({
      data: {
        accountId: entry.accountId,
        title: entry.title,
        message: entry.message,
        type: entry.type,
        severity: entry.severity,
        metadata: entry.metadata === undefined ? Prisma.JsonNull : (entry.metadata as Prisma.InputJsonValue)
      }
    });
  }

  private buildRoutePlan(region: string, fulfillmentLocation: string, quantity: number) {
    const regionCode = region.slice(0, 3).toUpperCase();
    const warehouseCode = fulfillmentLocation.replace(/[^A-Za-z0-9]/g, "").slice(0, 4).toUpperCase() || "HUB";
    const routeCode = `RT-${warehouseCode}-${regionCode}-${Math.max(1, quantity)}`;
    const assignedCourier = region.toLowerCase().includes("nairobi")
      ? "Metro Dispatch Unit"
      : region.toLowerCase().includes("mombasa")
        ? "Coastline Logistics"
        : "Regional Fleet Desk";

    return {
      routeCode,
      assignedCourier,
      distributionStage: "Routed to dispatch queue",
      estimatedDeliveryAt: new Date(Date.now() + 1000 * 60 * 60 * 8)
    };
  }

  private stageForStatus(status: "Processing" | "Awaiting Dispatch" | "Dispatched" | "Delivered") {
    switch (status) {
      case "Processing":
        return "Processing at fulfillment hub";
      case "Awaiting Dispatch":
        return "Queued for dispatch";
      case "Dispatched":
        return "In transit to delivery point";
      case "Delivered":
        return "Delivered and confirmed";
    }
  }

  private toCsv<T extends Record<string, unknown>>(headers: string[], rows: T[]) {
    const csvRows = [
      headers.join(","),
      ...rows.map((row) =>
        headers
          .map((header) => {
            const value = row[header];
            const serialized = value == null ? "" : String(value).replaceAll("\"", "\"\"");
            return `"${serialized}"`;
          })
          .join(",")
      )
    ];

    return csvRows.join("\n");
  }

  private async nextOrderNumber() {
    const latest = await prisma.scmOrder.findFirst({
      orderBy: { createdAt: "desc" }
    });
    const lastNumeric = latest?.orderNumber.match(/\d+/)?.[0];
    const next = lastNumeric ? Number(lastNumeric) + 1 : 1050;
    return `PO-${next}`;
  }

  private async nextCashoutReference(method: ScmCashoutMethod) {
    const count = await prisma.scmCashout.count();
    const prefix = method === ScmCashoutMethod.MPESA_PAYBILL
      ? "PB"
      : method === ScmCashoutMethod.MPESA_TILL
        ? "TL"
        : method === ScmCashoutMethod.BANK_KCB
          ? "KCB"
          : method === ScmCashoutMethod.BANK_EQUITY
            ? "EQT"
            : "FAM";
    return `SIM-${prefix}-${String(count + 1).padStart(3, "0")}`;
  }
}
