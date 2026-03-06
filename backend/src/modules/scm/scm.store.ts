import bcrypt from "bcryptjs";

export type ScmRole = "Operations Admin" | "Supplier" | "Retailer" | "Warehouse Officer";

export type ScmUser = {
  id: string;
  name: string;
  email: string;
  phone: string;
  organization: string;
  role: ScmRole;
  passwordHash: string;
};

export type InventoryRecord = {
  id: string;
  name: string;
  sku: string;
  category: string;
  stockLevel: number;
  reorderPoint: number;
  priceKsh: number;
  location: string;
  imageUrl: string;
  lastUpdated: string;
};

export type OrderRecord = {
  id: string;
  partnerName: string;
  status: "Processing" | "Awaiting Dispatch" | "Delivered";
  totalKsh: number;
  requestedAt: string;
  items: number;
  fulfillmentLocation: string;
};

export type PartnerRecord = {
  id: string;
  name: string;
  type: "Supplier" | "Retailer";
  region: string;
  activeOrders: number;
  contact: string;
};

export type CashoutRecord = {
  id: string;
  method: "Dummy M-Pesa" | "Bank Transfer";
  amountKsh: number;
  accountName: string;
  destination: string;
  note: string;
  status: "Pending" | "Completed";
  createdAt: string;
  simulated: true;
};

const staffPassword = bcrypt.hashSync("SupplySync@2026", 10);

export const scmStore: {
  users: ScmUser[];
  inventory: InventoryRecord[];
  orders: OrderRecord[];
  partners: PartnerRecord[];
  cashouts: CashoutRecord[];
} = {
  users: [
    {
      id: "scm-user-1",
      name: "Operations Admin",
      email: "operations@supplysync.co.ke",
      phone: "+254700100200",
      organization: "SupplySync SCM",
      role: "Operations Admin" as ScmRole,
      passwordHash: staffPassword
    }
  ],
  inventory: [
    {
      id: "inv-001",
      name: "Cooking Oil 5L",
      sku: "SKU-COOK-5L",
      category: "Groceries",
      stockLevel: 24,
      reorderPoint: 30,
      priceKsh: 1320,
      location: "Warehouse A",
      imageUrl: "https://images.unsplash.com/photo-1474979266404-7eaacbcd87c5?auto=format&fit=crop&w=900&q=80",
      lastUpdated: "Today, 08:14"
    },
    {
      id: "inv-002",
      name: "Rice 2KG Pack",
      sku: "SKU-RICE-2KG",
      category: "Staples",
      stockLevel: 118,
      reorderPoint: 45,
      priceKsh: 340,
      location: "Warehouse B",
      imageUrl: "https://images.unsplash.com/photo-1586201375761-83865001e31c?auto=format&fit=crop&w=900&q=80",
      lastUpdated: "Today, 09:05"
    },
    {
      id: "inv-003",
      name: "Soda Crate 300ml",
      sku: "SKU-SODA-CRT",
      category: "Beverages",
      stockLevel: 12,
      reorderPoint: 20,
      priceKsh: 980,
      location: "Store Front",
      imageUrl: "https://images.unsplash.com/photo-1622483767028-3f66f32aef97?auto=format&fit=crop&w=900&q=80",
      lastUpdated: "Today, 10:42"
    }
  ],
  orders: [
    {
      id: "PO-1048",
      partnerName: "Nairobi Retail Hub",
      status: "Processing" as const,
      totalKsh: 48500,
      requestedAt: "Mar 6, 2026",
      items: 14,
      fulfillmentLocation: "Warehouse A"
    },
    {
      id: "PO-1049",
      partnerName: "Metro Wholesalers",
      status: "Awaiting Dispatch" as const,
      totalKsh: 72900,
      requestedAt: "Mar 6, 2026",
      items: 21,
      fulfillmentLocation: "Warehouse B"
    }
  ],
  partners: [
    {
      id: "pt-001",
      name: "Nairobi Retail Hub",
      type: "Retailer" as const,
      region: "Nairobi",
      activeOrders: 4,
      contact: "+254 700 111 222"
    },
    {
      id: "pt-002",
      name: "Fresh Farm Supplies",
      type: "Supplier" as const,
      region: "Kiambu",
      activeOrders: 2,
      contact: "+254 711 333 444"
    }
  ],
  cashouts: [
    {
      id: "co-001",
      method: "Dummy M-Pesa" as const,
      amountKsh: 12000,
      accountName: "SupplySync Operations",
      destination: "+254700123456",
      note: "Demo payout request",
      status: "Completed" as const,
      createdAt: "Mar 6, 2026",
      simulated: true as const
    }
  ]
};
