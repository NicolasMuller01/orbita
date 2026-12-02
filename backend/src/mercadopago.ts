import { deleteWalletConnection, getWalletAccessToken, saveWalletConnection } from "./supabase.js";
import type { StoredExpense } from "./types.js";

let fallbackToken: string | null = process.env.MERCADOPAGO_ACCESS_TOKEN ?? null;

export async function isMercadoPagoConnected(userId?: string | null): Promise<boolean> {
  if (userId) {
    const token = await getWalletAccessToken(userId, "mercadopago");
    if (token) return true;
  }
  return Boolean(fallbackToken || process.env.MERCADOPAGO_ACCESS_TOKEN);
}

export async function disconnectMercadoPago(userId?: string | null): Promise<void> {
  if (userId) {
    await deleteWalletConnection(userId, "mercadopago");
  } else {
    fallbackToken = null;
  }
}

export function getMercadoPagoAuthURL(userId?: string | null): string {
  const clientId = process.env.MERCADOPAGO_CLIENT_ID ?? "";
  const redirectUri = encodeURIComponent(
    process.env.MERCADOPAGO_REDIRECT_URI ?? "https://orbita-w3y6.onrender.com/api/mercadopago/callback"
  );
  const state = userId ? `&state=${encodeURIComponent(userId)}` : "";
  return `https://auth.mercadopago.com/authorization?client_id=${clientId}&response_type=code&platform_id=mp&redirect_uri=${redirectUri}${state}`;
}

export async function exchangeMercadoPagoCode(code: string, userId?: string | null): Promise<void> {
  const clientId = process.env.MERCADOPAGO_CLIENT_ID;
  const clientSecret = process.env.MERCADOPAGO_CLIENT_SECRET;
  const redirectUri =
    process.env.MERCADOPAGO_REDIRECT_URI ?? "https://orbita-w3y6.onrender.com/api/mercadopago/callback";

  if (!clientId || !clientSecret) {
    throw new Error("Faltan MERCADOPAGO_CLIENT_ID o MERCADOPAGO_CLIENT_SECRET en .env");
  }

  const res = await fetch("https://api.mercadopago.com/oauth/token", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({
      client_id: clientId,
      client_secret: clientSecret,
      grant_type: "authorization_code",
      code,
      redirect_uri: redirectUri,
    }),
  });

  if (!res.ok) {
    throw new Error(`Error OAuth Mercado Pago: ${res.status}`);
  }

  const data = (await res.json()) as { access_token: string; refresh_token?: string };
  if (userId) {
    await saveWalletConnection(userId, "mercadopago", data.access_token, data.refresh_token);
  } else {
    fallbackToken = data.access_token;
  }
}

interface MPPayment {
  id: number;
  description?: string;
  transaction_amount: number;
  currency_id: string;
  date_created: string;
  status: string;
  collector_id?: number;
}

export async function fetchMercadoPagoPayments(userId?: string | null): Promise<StoredExpense[]> {
  let token: string | null = null;
  if (userId) {
    token = await getWalletAccessToken(userId, "mercadopago");
  }
  if (!token) {
    token = fallbackToken || process.env.MERCADOPAGO_ACCESS_TOKEN || null;
  }
  if (!token) {
    throw new Error("Mercado Pago no está conectado");
  }

  const myUserId = token.split("-").pop() ?? "";

  const res = await fetch(
    "https://api.mercadopago.com/v1/payments/search?sort=date_created&criteria=desc&limit=20",
    {
      headers: { Authorization: `Bearer ${token}` },
    }
  );

  if (!res.ok) {
    throw new Error(`Error consultando pagos de Mercado Pago: ${res.status}`);
  }

  const data = (await res.json()) as { results?: MPPayment[] };
  const payments = data.results ?? [];

  return payments
    .filter((p) => p.status === "approved" && p.transaction_amount > 0)
    .map((p) => {
      const isIncome = myUserId !== "" && String(p.collector_id ?? "") === myUserId;
      return {
        id: `mp_${p.id}`,
        title: p.description?.trim() || (isIncome ? "Ingreso Mercado Pago" : "Pago Mercado Pago"),
        amount: p.transaction_amount,
        currency: p.currency_id === "USD" ? "USD" : "ARS",
        category: (isIncome ? "Ingreso" : "Compras") as StoredExpense["category"],
        note: isIncome ? "Ingreso importado desde Mercado Pago" : "Gasto importado desde Mercado Pago",
        source: "Mercado Pago",
        date: p.date_created,
      };
    });
}
