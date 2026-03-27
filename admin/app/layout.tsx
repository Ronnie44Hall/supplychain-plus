import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: "SupplyChain-Plus Admin",
  description: "Admin operations console for SupplyChain-Plus"
};

export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) {
  return (
    <html lang="en">
      <body>{children}</body>
    </html>
  );
}
