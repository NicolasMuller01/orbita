import { GoogleGenAI, Type } from "@google/genai";
import type { ParsedExpense } from "./types.js";

const SYSTEM_PROMPT = `Sos el asistente financiero de la app Órbita.
Tu tarea es extraer un gasto a partir de un mensaje de texto, una foto de un ticket/factura o un audio.
Reglas:
- Si no se especifica la moneda, asumí "ARS" (pesos argentinos), salvo que mencione dólares, USD, US$ o similar.
- Elegí la categoría más adecuada entre: Comida, Transporte, Hogar, Ocio, Salud, Compras, Otros.
- En "title" poné un nombre corto y claro del comercio o concepto (ej: "Café", "Supermercado Coto", "Uber").
- En "amount" devolvé solo el número positivo.
- En "note" poné un breve detalle si hace falta, o string vacío.`;

const responseSchema = {
  type: Type.OBJECT,
  properties: {
    title: { type: Type.STRING },
    amount: { type: Type.NUMBER },
    currency: { type: Type.STRING, enum: ["ARS", "USD"] },
    category: {
      type: Type.STRING,
      enum: ["Comida", "Transporte", "Hogar", "Ocio", "Salud", "Compras", "Otros"],
    },
    note: { type: Type.STRING },
  },
  required: ["title", "amount", "currency", "category", "note"],
};

export async function parseExpenseWithGemini(input: {
  text?: string;
  mediaBuffer?: Buffer;
  mimeType?: string;
}): Promise<ParsedExpense | null> {
  const apiKey = process.env.GEMINI_API_KEY;
  if (!apiKey) {
    throw new Error("Falta configurar GEMINI_API_KEY en .env");
  }

  const ai = new GoogleGenAI({ apiKey });
  const parts: Array<{ text: string } | { inlineData: { data: string; mimeType: string } }> = [];

  if (input.mediaBuffer && input.mimeType) {
    parts.push({
      inlineData: {
        data: input.mediaBuffer.toString("base64"),
        mimeType: input.mimeType,
      },
    });
  }

  if (input.text) {
    parts.push({ text: input.text });
  } else {
    parts.push({ text: "Extraé el gasto de este archivo." });
  }

  const candidateModels = [
    "gemini-2.5-flash-lite",
    "gemini-3.8-flash-lite",
    "gemini-3.8-flash",
  ];

  let raw: string | undefined;
  let lastError: unknown;

  for (const model of candidateModels) {
    try {
      const response = await ai.models.generateContent({
        model,
        contents: [{ role: "user", parts }],
        config: {
          systemInstruction: SYSTEM_PROMPT,
          responseMimeType: "application/json",
          responseSchema,
        },
      });
      raw = response.text;
      if (raw) break;
    } catch (err) {
      lastError = err;
    }
  }

  if (!raw) {
    if (lastError) throw lastError;
    return null;
  }

  const parsed = JSON.parse(raw) as ParsedExpense;
  if (!parsed.amount || parsed.amount <= 0) return null;
  return parsed;
}
