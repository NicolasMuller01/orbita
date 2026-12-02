import "dotenv/config";
import express from "express";
import { randomUUID } from "node:crypto";
import { parseExpenseWithGemini } from "./geminiParser.js";
import { downloadWhatsAppMedia, sendWhatsAppReply } from "./whatsapp.js";
import {
  disconnectMercadoPago,
  exchangeMercadoPagoCode,
  fetchMercadoPagoPayments,
  getMercadoPagoAuthURL,
  isMercadoPagoConnected,
} from "./mercadopago.js";
import {
  deleteExpenseById,
  deleteInvestmentById,
  findUserIdByPhone,
  getUserIdFromBearer,
  isSupabaseEnabled,
  listExpenses,
  listInvestments,
  saveExpense,
  saveInvestment,
  saveWhatsAppLink,
} from "./supabase.js";
import type { StoredExpense } from "./types.js";

const app = express();
app.use(express.json());

const PORT = process.env.PORT ?? 3000;
const VERIFY_TOKEN = process.env.WHATSAPP_VERIFY_TOKEN ?? "orbita_verify_token";

app.get("/", (_req, res) => {
  res.send(`<!doctype html>
<html>
  <head><meta charset="utf-8"><title>Órbita</title></head>
  <body>
    <p>Volviendo a Órbita...</p>
    <script>
      window.location.href = "orbita://auth-callback" + window.location.hash + window.location.search;
    </script>
  </body>
</html>`);
});

app.get("/privacy", (_req, res) => {
  res.send(`<!doctype html>
<html lang="es">
  <head>
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>Política de Privacidad — Órbita</title>
    <style>
      body { font-family: -apple-system, BlinkMacSystemFont, sans-serif; background: #10131d; color: #e1e1f1; max-width: 720px; margin: 40px auto; padding: 0 20px; line-height: 1.6; }
      h1, h2 { color: #9acbff; }
    </style>
  </head>
  <body>
    <h1>Política de Privacidad — Órbita</h1>
    <p>Última actualización: Diciembre 2026</p>
    <h2>1. Datos que recopilamos</h2>
    <p>Órbita recopila únicamente los datos necesarios para gestionar tus finanzas personales: correo electrónico de inicio de sesión (Google o Apple), movimientos financieros que cargues manualmente o sincronices voluntariamente desde Mercado Pago o WhatsApp, y tus posiciones de inversión.</p>
    <h2>2. Uso de la información</h2>
    <p>Tus datos se utilizan exclusivamente para mostrarte tu resumen financiero dentro de la app. No vendemos ni compartimos tu información con terceros.</p>
    <h2>3. Eliminación de datos</h2>
    <p>Podés eliminar tus movimientos, desconectar tus billeteras o solicitar la eliminación total de tu cuenta en cualquier momento escribiendo a soporte.</p>
  </body>
</html>`);
});

app.get("/health", (_req, res) => {
  res.json({ ok: true, service: "orbita-backend", supabase: isSupabaseEnabled() });
});

// Endpoint para que la app iOS sincronice los gastos cargados por WhatsApp, Mercado Pago o Manuales
app.get("/api/expenses", async (req, res) => {
  try {
    const userId = await getUserIdFromBearer(req.headers.authorization);
    const expenses = await listExpenses(userId);
    res.json({ expenses });
  } catch (err) {
    res.status(500).json({ error: (err as Error).message });
  }
});

app.post("/api/expenses", async (req, res) => {
  try {
    const userId = await getUserIdFromBearer(req.headers.authorization);
    const body = req.body;
    await saveExpense(
      {
        id: body.id,
        title: body.title,
        amount: Number(body.amount),
        currency: body.currency === "USD" ? "USD" : "ARS",
        category: body.category ?? "Otros",
        source: body.source ?? "Manual",
        note: body.note ?? "",
        date: body.date ?? new Date().toISOString(),
      },
      userId
    );
    res.json({ ok: true });
  } catch (err) {
    res.status(400).json({ error: (err as Error).message });
  }
});

app.delete("/api/expenses/:id", async (req, res) => {
  try {
    const userId = await getUserIdFromBearer(req.headers.authorization);
    await deleteExpenseById(req.params.id, userId);
    res.json({ ok: true });
  } catch (err) {
    res.status(500).json({ error: (err as Error).message });
  }
});

// Inversiones CRUD en Supabase
app.get("/api/investments", async (req, res) => {
  try {
    const userId = await getUserIdFromBearer(req.headers.authorization);
    const investments = await listInvestments(userId);
    res.json({ investments });
  } catch (err) {
    res.status(500).json({ error: (err as Error).message });
  }
});

app.post("/api/investments", async (req, res) => {
  try {
    const userId = await getUserIdFromBearer(req.headers.authorization);
    const body = req.body;
    await saveInvestment(
      {
        id: body.id,
        symbol: String(body.symbol).toUpperCase(),
        name: body.name,
        assetType: body.assetType,
        quantity: Number(body.quantity),
        averageBuyPriceUSD: Number(body.averageBuyPriceUSD),
        lastKnownPriceUSD: Number(body.lastKnownPriceUSD ?? body.averageBuyPriceUSD),
        lastUpdated: body.lastUpdated ?? new Date().toISOString(),
      },
      userId
    );
    res.json({ ok: true });
  } catch (err) {
    res.status(400).json({ error: (err as Error).message });
  }
});

app.delete("/api/investments/:id", async (req, res) => {
  try {
    const userId = await getUserIdFromBearer(req.headers.authorization);
    await deleteInvestmentById(req.params.id, userId);
    res.json({ ok: true });
  } catch (err) {
    res.status(500).json({ error: (err as Error).message });
  }
});

// Mercado Pago OAuth & Sync
app.get("/api/mercadopago/status", async (req, res) => {
  const userId = await getUserIdFromBearer(req.headers.authorization);
  const connected = await isMercadoPagoConnected(userId);
  res.json({ connected });
});

app.get("/api/mercadopago/auth-url", async (req, res) => {
  const userId = await getUserIdFromBearer(req.headers.authorization);
  res.json({ url: getMercadoPagoAuthURL(userId) });
});

app.get("/api/mercadopago/callback", async (req, res) => {
  const code = req.query.code as string | undefined;
  const stateUserId = req.query.state as string | undefined;
  if (!code) {
    res.status(400).send("Falta el código de autorización.");
    return;
  }
  try {
    await exchangeMercadoPagoCode(code, stateUserId);
    res.send("Mercado Pago conectado a Órbita. Ya podés volver a la app.");
  } catch (err) {
    console.error("Error en callback de Mercado Pago:", err);
    res.status(500).send("Error conectando Mercado Pago.");
  }
});

app.post("/api/mercadopago/disconnect", async (req, res) => {
  const userId = await getUserIdFromBearer(req.headers.authorization);
  await disconnectMercadoPago(userId);
  res.json({ connected: false });
});

app.post("/api/mercadopago/sync", async (req, res) => {
  try {
    const userId = await getUserIdFromBearer(req.headers.authorization);
    const payments = await fetchMercadoPagoPayments(userId);
    for (const payment of payments) {
      await saveExpense(payment, userId);
    }

    res.json({ synced: payments.length });
  } catch (err) {
    res.status(400).json({ error: (err as Error).message });
  }
});

app.post("/api/whatsapp/link", async (req, res) => {
  const phoneNumber = req.body?.phoneNumber as string | undefined;
  if (!phoneNumber || phoneNumber.trim().length < 6) {
    res.status(400).json({ error: "Número de teléfono inválido" });
    return;
  }
  try {
    const userId = await getUserIdFromBearer(req.headers.authorization);
    await saveWhatsAppLink(phoneNumber, userId);
    res.json({ linked: true, phoneNumber });
  } catch (err) {
    res.status(500).json({ error: (err as Error).message });
  }
});

// Verificación del webhook de Meta (WhatsApp Cloud API)
app.get("/webhook/whatsapp", (req, res) => {
  const mode = req.query["hub.mode"];
  const token = req.query["hub.verify_token"];
  const challenge = req.query["hub.challenge"];

  if (mode === "subscribe" && token === VERIFY_TOKEN) {
    res.status(200).send(challenge);
    return;
  }
  res.sendStatus(403);
});

// Recepción de mensajes de WhatsApp (texto, imagen, audio)
app.post("/webhook/whatsapp", async (req, res) => {
  res.sendStatus(200);

  try {
    const entry = req.body?.entry?.[0];
    const change = entry?.changes?.[0]?.value;
    const message = change?.messages?.[0];
    if (!message) return;

    const from: string = message.from;
    console.log(`[WhatsApp] Mensaje recibido de ${from} (tipo: ${message.type})`);
    let parsed = null;

    if (message.type === "text") {
      parsed = await parseExpenseWithGemini({ text: message.text?.body });
    } else if (message.type === "image" && message.image?.id) {
      const media = await downloadWhatsAppMedia(message.image.id);
      parsed = await parseExpenseWithGemini({
        text: message.image.caption,
        mediaBuffer: media.buffer,
        mimeType: media.mimeType,
      });
    } else if (message.type === "audio" && message.audio?.id) {
      const media = await downloadWhatsAppMedia(message.audio.id);
      parsed = await parseExpenseWithGemini({
        mediaBuffer: media.buffer,
        mimeType: media.mimeType,
      });
    }

    if (!parsed) {
      await sendWhatsAppReply(
        from,
        "No pude detectar un gasto claro. Probá con algo como: \"Gasté 15000 en café\" o mandame una foto del ticket."
      );
      return;
    }

    const stored: StoredExpense = {
      id: randomUUID(),
      phoneNumber: from,
      source: "WhatsApp",
      date: new Date().toISOString(),
      ...parsed,
    };

    const userId = await findUserIdByPhone(from);
    await saveExpense(stored, userId);
    console.log(`[WhatsApp] Gasto guardado: ${stored.title} (${stored.amount} ${stored.currency}) user=${userId ?? "unlinked"}`);

    await sendWhatsAppReply(
      from,
      `Gasto guardado en Órbita:\n• ${stored.title}: ${stored.amount} ${stored.currency}\n• Categoría: ${stored.category}`
    );
  } catch (err) {
    console.error("Error procesando webhook de WhatsApp:", err);
  }
});

app.listen(PORT, () => {
  console.log(`Órbita backend escuchando en http://localhost:${PORT}`);
});
