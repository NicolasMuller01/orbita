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

export async function listExpenses(): Promise<StoredExpense[]> {
  if (!supabase) {
    return memoryExpenses;
  }

  const { data, error } = await supabase
    .from("expenses")
    .select("id, title, amount, currency, category, source, note, phone_number, date")
    .order("date", { ascending: false })
    .limit(100);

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

export async function saveExpense(expense: StoredExpense): Promise<void> {
  if (!supabase) {
    if (!memoryExpenses.some((e) => e.id === expense.id)) {
      memoryExpenses.unshift(expense);
    }
    return;
  }

  const { error } = await supabase.from("expenses").upsert(
    {
      id: expense.id,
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

export async function saveWhatsAppLink(phoneNumber: string): Promise<void> {
  if (!supabase) return;

  const clean = phoneNumber.replace(/[^\d+]/g, "");
  const { error } = await supabase
    .from("whatsapp_links")
    .upsert({ phone_number: clean, verified: true }, { onConflict: "phone_number" });

  if (error) {
    throw new Error(`Error vinculando WhatsApp en Supabase: ${error.message}`);
  }
}
