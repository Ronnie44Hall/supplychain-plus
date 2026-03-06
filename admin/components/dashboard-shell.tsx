type DashboardShellProps = {
  children: React.ReactNode;
};

const navItems = [
  "Overview",
  "Users",
  "Vendors",
  "Catalog",
  "Orders",
  "Refunds",
  "Promotions",
  "Support"
];

export function DashboardShell({ children }: DashboardShellProps) {
  return (
    <div className="shell">
      <aside className="sidebar">
        <p className="muted">Marketplace Control</p>
        <h1>Admin Console</h1>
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

