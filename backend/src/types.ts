export type CurrencyCode = "ARS" | "USD";

export type ExpenseCategory =
  | "Comida"
  | "Transporte"
  | "Hogar"
  | "Ocio"
  | "Salud"
  | "Compras"
  | "Otros";

export interface ParsedExpense {
  title: string;
  amount: number;
  currency: CurrencyCode;
  category: ExpenseCategory;
  note: string;
}

export interface StoredExpense extends ParsedExpense {
  id: string;
  phoneNumber?: string;
  source: "WhatsApp" | "Mercado Pago";
  date: string;
}
