import { createClient, type SupabaseClient } from "@supabase/supabase-js";
import WebSocket from "ws";
import type { StoredExpense } from "./types.js";

const supabaseUrl = process.env.SUPABASE_URL;
const supabaseKey = process.env.SUPABASE_SERVICE_ROLE_KEY;

const supabase: SupabaseClient | null =
  supabaseUrl && supabaseKey
    ? createClient(supabaseUrl, supabaseKey, {
        realtime: { transport: WebSocket as never },
      })
    : null;

// Fallback en memoria si todavía no se configuró Supabase en .env
const memoryExpenses: StoredExpense[] = [];

export function isSupabaseEnabled(): boolean {
  return supabase !== null;
}

export async function getUserIdFromBearer(authHeader?: string): Promise<string | null> {
  if (!supabase || !authHeader?.startsWith("Bearer ")) return null;
  const token = authHeader.slice(7).trim();
  if (!token) return null;

  const { data, error } = await supabase.auth.getUser(token);
  if (error || !data.user) return null;
  return data.user.id;
}

export async function listExpenses(userId?: string | null): Promise<StoredExpense[]> {
  if (!supabase) {
    return memoryExpenses;
  }

  let query = supabase
    .from("expenses")
    .select("id, title, amount, currency, category, source, note, phone_number, date")
    .order("date", { ascending: false })
    .limit(100);

  if (userId) {
    query = query.or(`user_id.eq.${userId},user_id.is.null`);
  }

  const { data, error } = await query;

  if (error) {
    throw new Error(`Error leyendo gastos de Supabase: ${error.message}`);
  }

  return (data ?? []).map((row) => ({
    id: row.id,
    title: row.title,
    amount: row.amount,
    currency: row.currency,
    category: row.category,
    source: row.source,
    note: row.note ?? "",
    phoneNumber: row.phone_number ?? undefined,
    date: row.date,
  }));
}

export async function saveExpense(expense: StoredExpense, userId?: string | null): Promise<void> {
  if (!supabase) {
    if (!memoryExpenses.some((e) => e.id === expense.id)) {
      memoryExpenses.unshift(expense);
    }
    return;
  }

  const { error } = await supabase.from("expenses").upsert(
    {
      id: expense.id,
      user_id: userId ?? null,
      title: expense.title,
      amount: expense.amount,
      currency: expense.currency,
      category: expense.category,
      source: expense.source,
      note: expense.note,
      phone_number: expense.phoneNumber ?? null,
      date: expense.date,
    },
    { onConflict: "id" }
  );

  if (error) {
    throw new Error(`Error guardando gasto en Supabase: ${error.message}`);
  }
}

export async function saveWhatsAppLink(phoneNumber: string, userId?: string | null): Promise<void> {
  if (!supabase) return;

  const clean = phoneNumber.replace(/[^\d+]/g, "");
  const { error } = await supabase
    .from("whatsapp_links")
    .upsert(
      { phone_number: clean, user_id: userId ?? null, verified: true },
      { onConflict: "phone_number" }
    );

  if (error) {
    throw new Error(`Error vinculando WhatsApp en Supabase: ${error.message}`);
  }
}

export async function findUserIdByPhone(phoneNumber: string): Promise<string | null> {
  if (!supabase) return null;
  const digits = phoneNumber.replace(/\D/g, "");
  const candidates = [digits, `+${digits}`];
  if (digits.startsWith("549")) {
    candidates.push(`54${digits.slice(3)}`, `+54${digits.slice(3)}`);
  }

  const { data } = await supabase
    .from("whatsapp_links")
    .select("user_id")
    .in("phone_number", candidates)
    .limit(1);

  return data?.[0]?.user_id ?? null;
}

export async function saveWalletConnection(
  userId: string,
  provider: string,
  accessToken: string,
  refreshToken?: string
): Promise<void> {
  if (!supabase) return;
  const key = `${provider}:${userId}`;
  const { error } = await supabase.from("wallet_connections").upsert(
    {
      provider: key,
      user_id: userId,
      access_token: accessToken,
      refresh_token: refreshToken ?? null,
      updated_at: new Date().toISOString(),
    },
    { onConflict: "provider" }
  );
  if (error) {
    throw new Error(`Error guardando conexión de billetera: ${error.message}`);
  }
}

export async function getWalletAccessToken(userId: string, provider: string): Promise<string | null> {
  if (!supabase) return null;
  const key = `${provider}:${userId}`;
  const { data } = await supabase
    .from("wallet_connections")
    .select("access_token")
    .eq("provider", key)
    .limit(1);
  return data?.[0]?.access_token ?? null;
}

export async function deleteWalletConnection(userId: string, provider: string): Promise<void> {
  if (!supabase) return;
  const key = `${provider}:${userId}`;
  await supabase.from("wallet_connections").delete().eq("provider", key);
}

export async function deleteExpenseById(id: string, userId?: string | null): Promise<void> {
  if (!supabase) return;
  let query = supabase.from("expenses").delete().eq("id", id);
  if (userId) query = query.eq("user_id", userId);
  await query;
}

export interface StoredInvestment {
  id: string;
  symbol: string;
  name: string;
  assetType: string;
  quantity: number;
  averageBuyPriceUSD: number;
  lastKnownPriceUSD: number;
  lastUpdated: string;
}

export async function listInvestments(userId?: string | null): Promise<StoredInvestment[]> {
  if (!supabase) return [];
  let query = supabase
    .from("investments")
    .select("id, symbol, name, asset_type, quantity, average_buy_price_usd, last_known_price_usd, last_updated")
    .order("symbol", { ascending: true });

  if (userId) {
    query = query.or(`user_id.eq.${userId},user_id.is.null`);
  }

  const { data, error } = await query;
  if (error) throw new Error(`Error leyendo inversiones: ${error.message}`);

  return (data ?? []).map((row) => ({
    id: row.id,
    symbol: row.symbol,
    name: row.name,
    assetType: row.asset_type,
    quantity: row.quantity,
    averageBuyPriceUSD: row.average_buy_price_usd,
    lastKnownPriceUSD: row.last_known_price_usd,
    lastUpdated: row.last_updated,
  }));
}

export async function saveInvestment(inv: StoredInvestment, userId?: string | null): Promise<void> {
  if (!supabase) return;
  const { error } = await supabase.from("investments").upsert(
    {
      id: inv.id,
      user_id: userId ?? null,
      symbol: inv.symbol,
      name: inv.name,
      asset_type: inv.assetType,
      quantity: inv.quantity,
      average_buy_price_usd: inv.averageBuyPriceUSD,
      last_known_price_usd: inv.lastKnownPriceUSD,
      last_updated: inv.lastUpdated,
    },
    { onConflict: "id" }
  );
  if (error) throw new Error(`Error guardando inversión: ${error.message}`);
}

export async function deleteInvestmentById(id: string, userId?: string | null): Promise<void> {
  if (!supabase) return;
  let query = supabase.from("investments").delete().eq("id", id);
  if (userId) query = query.eq("user_id", userId);
  await query;
}
