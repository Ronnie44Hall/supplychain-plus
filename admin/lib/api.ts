const API_BASE_URL = process.env.NEXT_PUBLIC_API_URL ?? "http://localhost:4000/api/v1";

export async function fetchDashboard(token?: string) {
  const response = await fetch(`${API_BASE_URL}/admin/dashboard`, {
    headers: token ? { Authorization: `Bearer ${token}` } : {}
  });

  if (!response.ok) {
    throw new Error("Failed to load admin dashboard");
  }

  return response.json();
}

