import { NextRequest } from "next/server";

const API_BASE_URL = process.env.NEXT_PUBLIC_API_URL ?? "http://localhost:4000/api/v1";
const SCM_ADMIN_EMAIL = process.env.SCM_ADMIN_EMAIL ?? "operations@supplysync.co.ke";
const SCM_ADMIN_PASSWORD = process.env.SCM_ADMIN_PASSWORD ?? "SupplySync@2026";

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
      role: "Operations Admin"
    })
  });

  if (!response.ok) {
    throw new Error("Failed to authenticate admin report export");
  }

  const payload = (await response.json()) as {
    data: {
      accessToken: string;
    };
  };

  return payload.data.accessToken;
}

export async function GET(_request: NextRequest, context: { params: Promise<{ type: string }> }) {
  const { type } = await context.params;
  const allowed = new Set(["inventory", "orders", "cashouts", "staff"]);
  if (!allowed.has(type)) {
    return new Response("Unknown report type.", { status: 404 });
  }

  const token = await getScmAdminToken();
  const response = await fetch(`${API_BASE_URL}/scm/reports/${type}.csv`, {
    headers: {
      Authorization: `Bearer ${token}`
    },
    cache: "no-store"
  });

  if (!response.ok) {
    return new Response("Failed to generate report.", { status: response.status });
  }

  return new Response(await response.text(), {
    headers: {
      "Content-Type": "text/csv; charset=utf-8",
      "Content-Disposition": `attachment; filename=\"${type}.csv\"`
    }
  });
}
