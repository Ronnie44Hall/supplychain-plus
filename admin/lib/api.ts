const API_BASE_URL = process.env.NEXT_PUBLIC_API_URL ?? "http://localhost:4000/api/v1";
const SCM_ADMIN_EMAIL = process.env.SCM_ADMIN_EMAIL ?? "operations@supplysync.co.ke";
const SCM_ADMIN_PASSWORD = process.env.SCM_ADMIN_PASSWORD ?? "SupplySync@2026";
const SCM_ADMIN_ROLE = "Operations Admin";

async function getScmAdminToken() {
  const response = await fetch(`${API_BASE_URL}/scm/auth/login`, {
    method: "POST",
    headers: {
      "Content-Type": "application/json"
    },
    cache: "no-store",
    body: JSON.stringify({
      email: SCM_ADMIN_EMAIL,
      password: SCM_ADMIN_PASSWORD,
      role: SCM_ADMIN_ROLE
    })
  });

  if (!response.ok) {
    throw new Error("Failed to authenticate SCM admin");
  }

  const payload = (await response.json()) as {
    data: {
      accessToken: string;
    };
  };

  return payload.data.accessToken;
}

async function fetchScmResource<T>(path: string, token: string): Promise<T> {
  const response = await fetch(`${API_BASE_URL}${path}`, {
    cache: "no-store",
    headers: {
      Authorization: `Bearer ${token}`
    }
  });

  if (!response.ok) {
    throw new Error(`Failed to load ${path}`);
  }

  const payload = (await response.json()) as { data: T };
  return payload.data;
}

export type DashboardMetrics = {
  totalUnits: number;
  inventoryValue: number;
  lowStockAlerts: number;
  openOrders: number;
  recentCashouts: number;
};

export type StockAlert = {
  itemName: string;
  currentStock: number;
  reorderPoint: number;
  severity: "critical" | "warning";
};

export type InventoryItem = {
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

export type SupplyOrder = {
  id: string;
  orderNumber: string;
  partnerName: string;
  product: string;
  status: string;
  totalKsh: number;
  requestedAt: string;
  items: number;
  fulfillmentLocation: string;
};

export type Partner = {
  id: string;
  name: string;
  type: "Supplier" | "Retailer";
  region: string;
  activeOrders: number;
  contact: string;
};

export type CashoutRecord = {
  id: string;
  reference: string;
  method: string;
  amountKsh: number;
  accountName: string;
  destination: string;
  note: string;
  status: string;
  createdAt: string;
  simulated: boolean;
};

export type StaffAccount = {
  id: string;
  name: string;
  email: string;
  phone: string;
  organization: string;
  role: string;
  active: boolean;
  createdAt: string;
};

export type ActivityEntry = {
  id: string;
  action: string;
  entityType: string;
  entityId: string;
  description: string;
  actor: string;
  createdAt: string;
};

export type AdminScmData = {
  metrics: DashboardMetrics;
  alerts: StockAlert[];
  inventory: InventoryItem[];
  orders: SupplyOrder[];
  partners: Partner[];
  cashouts: CashoutRecord[];
  staff: StaffAccount[];
  activity: ActivityEntry[];
  reportLinks: Array<{ label: string; href: string }>;
};

export async function fetchScmDashboardData(): Promise<AdminScmData> {
  const token = await getScmAdminToken();
  const [dashboard, inventory, orders, partners, alerts, cashouts, staff, activity] = await Promise.all([
    fetchScmResource<{ metrics: DashboardMetrics; alerts: StockAlert[] }>("/scm/dashboard", token),
    fetchScmResource<InventoryItem[]>("/scm/inventory", token),
    fetchScmResource<SupplyOrder[]>("/scm/orders", token),
    fetchScmResource<Partner[]>("/scm/partners", token),
    fetchScmResource<StockAlert[]>("/scm/alerts", token),
    fetchScmResource<CashoutRecord[]>("/scm/cashouts", token),
    fetchScmResource<StaffAccount[]>("/scm/staff", token),
    fetchScmResource<ActivityEntry[]>("/scm/activity?limit=8", token)
  ]);

  return {
    metrics: dashboard.metrics,
    alerts: alerts.length > 0 ? alerts : dashboard.alerts,
    inventory,
    orders,
    partners,
    cashouts,
    staff,
    activity,
    reportLinks: [
      { label: "Inventory CSV", href: "/reports/inventory" },
      { label: "Orders CSV", href: "/reports/orders" },
      { label: "Cashouts CSV", href: "/reports/cashouts" },
      { label: "Staff CSV", href: "/reports/staff" }
    ]
  };
}
