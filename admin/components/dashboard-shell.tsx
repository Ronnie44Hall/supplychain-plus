type DashboardShellProps = {
  children: React.ReactNode;
};

const navItems = [
  "Overview",
  "Staff",
  "Inventory",
  "Orders",
  "Partners",
  "Cashouts",
  "Alerts"
];

export function DashboardShell({ children }: DashboardShellProps) {
  return (
    <div className="shell">
      <aside className="sidebar">
        <p className="muted">SupplyChain-Plus</p>
        <h1>Operations Console</h1>
        <nav>
          {navItems.map((item) => (
            <p key={item}>{item}</p>
          ))}
        </nav>
      </aside>
      <main className="content">{children}</main>
    </div>
  );
}
