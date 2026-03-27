import { DashboardShell } from "../components/dashboard-shell";
import { fetchScmDashboardData } from "../lib/api";

const money = new Intl.NumberFormat("en-KE", {
  style: "currency",
  currency: "KES",
  maximumFractionDigits: 0
});

export default async function DashboardPage() {
  const data = await fetchScmDashboardData().catch(() => null);

  if (!data) {
    return (
      <DashboardShell>
        <section className="hero">
          <article className="card">
            <p className="muted">Connection Issue</p>
            <h2>SCM backend is not reachable</h2>
            <p className="muted">
              Start the backend and database, then refresh the admin dashboard to load live inventory,
              orders, partners, alerts, and simulated cashouts.
            </p>
          </article>
          <article className="card">
            <p className="muted">Expected API</p>
            <h3>`/api/v1/scm/*`</h3>
            <p>Set `NEXT_PUBLIC_API_URL` if the backend is running on another host.</p>
          </article>
        </section>
      </DashboardShell>
    );
  }

  const lowStockItems = data.inventory.filter((item) => item.stockLevel <= item.reorderPoint).slice(0, 4);
  const recentOrders = data.orders.slice(0, 4);
  const recentPartners = data.partners.slice(0, 4);
  const recentCashouts = data.cashouts.slice(0, 4);
  const recentStaff = data.staff.slice(0, 4);
  const recentActivity = data.activity.slice(0, 5);

  const metrics = [
    { label: "Stock Units", value: data.metrics.totalUnits.toLocaleString() },
    { label: "Inventory Value", value: money.format(data.metrics.inventoryValue) },
    { label: "Open Orders", value: data.metrics.openOrders.toString() },
    { label: "Simulated Cashouts", value: data.cashouts.length.toString() }
  ];

  return (
    <DashboardShell>
      <section className="hero">
        <article className="card">
          <p className="muted">Live Operations Snapshot</p>
          <h2>SupplyChain-Plus control room</h2>
          <p className="muted">
            This dashboard now reads from the backend and reflects the current SCM state across stock,
            partner activity, order flow, alerts, and simulated finance actions.
          </p>
        </article>
        <article className="card">
          <p className="muted">Immediate attention</p>
          <h3>{data.metrics.lowStockAlerts} low-stock alerts</h3>
          <p>{recentOrders.filter((order) => order.status !== "Delivered").length} recent orders still need handling.</p>
          <p>{data.cashouts.filter((cashout) => cashout.status !== "Completed").length} simulated cashouts are pending review.</p>
        </article>
      </section>

      <section className="kpis">
        {metrics.map((metric) => (
          <article key={metric.label} className="card">
            <p className="muted">{metric.label}</p>
            <div className="kpi-value">{metric.value}</div>
          </article>
        ))}
      </section>

      <section className="dashboard-grid">
        <article className="card">
          <div className="section-heading">
            <div>
              <p className="muted">Alerts</p>
              <h3>Low-stock items</h3>
            </div>
            <span className="pill warn">{data.metrics.lowStockAlerts} active</span>
          </div>
          <div className="list">
            {lowStockItems.map((item) => (
              <div key={item.id} className="list-row">
                <div>
                  <strong>{item.name}</strong>
                  <p className="muted">{item.location} • Reorder at {item.reorderPoint}</p>
                </div>
                <span className={`pill ${item.stockLevel < item.reorderPoint / 2 ? "danger" : "warn"}`}>
                  {item.stockLevel} left
                </span>
              </div>
            ))}
          </div>
        </article>

        <article className="card">
          <div className="section-heading">
            <div>
              <p className="muted">Orders</p>
              <h3>Recent replenishment flow</h3>
            </div>
            <span className="pill">{data.orders.length} total</span>
          </div>
          <div className="list">
            {recentOrders.map((order) => (
              <div key={order.id} className="list-row">
                <div>
                  <strong>{order.orderNumber}</strong>
                  <p className="muted">{order.partnerName} • {order.product}</p>
                </div>
                <span className="pill">{order.status}</span>
              </div>
            ))}
          </div>
        </article>

        <article className="card">
          <div className="section-heading">
            <div>
              <p className="muted">Partners</p>
              <h3>Supplier and retailer network</h3>
            </div>
            <span className="pill">{data.partners.length} active</span>
          </div>
          <div className="list">
            {recentPartners.map((partner) => (
              <div key={partner.id} className="list-row">
                <div>
                  <strong>{partner.name}</strong>
                  <p className="muted">{partner.region} • {partner.contact}</p>
                </div>
                <span className="pill">{partner.type}</span>
              </div>
            ))}
          </div>
        </article>

        <article className="card">
          <div className="section-heading">
            <div>
              <p className="muted">Finance Simulation</p>
              <h3>Recent cashout activity</h3>
            </div>
            <span className="pill">Demo only</span>
          </div>
          <div className="list">
            {recentCashouts.map((cashout) => (
              <div key={cashout.id} className="list-row">
                <div>
                  <strong>{cashout.method}</strong>
                  <p className="muted">{cashout.reference} • {cashout.createdAt}</p>
                </div>
                <span className={`pill ${cashout.status === "Completed" ? "success" : "warn"}`}>
                  {money.format(cashout.amountKsh)}
                </span>
              </div>
            ))}
          </div>
        </article>

        <article className="card">
          <div className="section-heading">
            <div>
              <p className="muted">Staff</p>
              <h3>Role-based team access</h3>
            </div>
            <span className="pill">{data.staff.length} accounts</span>
          </div>
          <div className="list">
            {recentStaff.map((staff) => (
              <div key={staff.id} className="list-row">
                <div>
                  <strong>{staff.name}</strong>
                  <p className="muted">{staff.role} • {staff.organization}</p>
                </div>
                <span className={`pill ${staff.active ? "success" : "danger"}`}>
                  {staff.active ? "Active" : "Inactive"}
                </span>
              </div>
            ))}
          </div>
        </article>

        <article className="card">
          <div className="section-heading">
            <div>
              <p className="muted">Audit Trail</p>
              <h3>Recent operational activity</h3>
            </div>
            <span className="pill">{data.activity.length} events</span>
          </div>
          <div className="list">
            {recentActivity.map((entry) => (
              <div key={entry.id} className="list-row">
                <div>
                  <strong>{entry.description}</strong>
                  <p className="muted">{entry.actor} • {entry.createdAt}</p>
                </div>
                <span className="pill">{entry.entityType}</span>
              </div>
            ))}
          </div>
        </article>

        <article className="card">
          <div className="section-heading">
            <div>
              <p className="muted">Reports</p>
              <h3>Export lecturer-ready CSV files</h3>
            </div>
            <span className="pill">Download</span>
          </div>
          <div className="report-links">
            {data.reportLinks.map((report) => (
              <a key={report.label} className="report-link" href={report.href}>
                {report.label}
              </a>
            ))}
          </div>
          <p className="muted">
            These exports are generated from the live SCM backend and stay aligned with the current
            inventory, orders, staff, and simulated payout records.
          </p>
        </article>
      </section>
    </DashboardShell>
  );
}
