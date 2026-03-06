import { DashboardShell } from "../components/dashboard-shell";

const metrics = [
  { label: "Daily Revenue", value: "$84,200" },
  { label: "Active Users", value: "18,492" },
  { label: "Pending Refunds", value: "37" },
  { label: "Vendor Approvals", value: "12" }
];

export default function DashboardPage() {
  return (
    <DashboardShell>
      <section className="hero">
        <article className="card">
          <p className="muted">Operations Snapshot</p>
          <h2>Enterprise marketplace control room</h2>
          <p className="muted">
            Designed for vendor governance, promotions, dispute management, fulfillment visibility,
            fraud controls, and revenue analytics.
          </p>
        </article>
        <article className="card">
          <p className="muted">Alerts</p>
          <h3>Immediate attention</h3>
          <p>7 high-risk orders flagged</p>
          <p>19 low-stock vendor SKUs</p>
          <p>3 payment webhook retries</p>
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
    </DashboardShell>
  );
}

