export async function downloadWhatsAppMedia(mediaId: string): Promise<{ buffer: Buffer; mimeType: string }> {
  const token = process.env.WHATSAPP_ACCESS_TOKEN;
  if (!token) throw new Error("Falta WHATSAPP_ACCESS_TOKEN");

  const metaRes = await fetch(`https://graph.facebook.com/v21.0/${mediaId}`, {
    headers: { Authorization: `Bearer ${token}` },
  });
  if (!metaRes.ok) {
    throw new Error(`Error obteniendo metadata de media: ${metaRes.status}`);
  }
  const meta = (await metaRes.json()) as { url: string; mime_type: string };

  const fileRes = await fetch(meta.url, {
    headers: { Authorization: `Bearer ${token}` },
  });
  if (!fileRes.ok) {
    throw new Error(`Error descargando media: ${fileRes.status}`);
  }

  const arrayBuffer = await fileRes.arrayBuffer();
  return {
    buffer: Buffer.from(arrayBuffer),
    mimeType: meta.mime_type,
  };
}

export async function sendWhatsAppReply(to: string, body: string): Promise<void> {
  const token = process.env.WHATSAPP_ACCESS_TOKEN;
  const phoneNumberId = process.env.WHATSAPP_PHONE_NUMBER_ID;
  if (!token || !phoneNumberId) return;

  const send = async (recipient: string) =>
    fetch(`https://graph.facebook.com/v21.0/${phoneNumberId}/messages`, {
      method: "POST",
      headers: {
        Authorization: `Bearer ${token}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        messaging_product: "whatsapp",
        to: recipient,
        type: "text",
        text: { body },
      }),
    });

  const res = await send(to);
  if (!res.ok) {
    const errText = await res.text();
    console.error(`[WhatsApp] Error enviando respuesta a ${to} (${res.status}): ${errText}`);
    // En Argentina, Meta a veces exige responder sin el "9" (54...) en el número de prueba
    if (to.startsWith("549")) {
      const alt = `54${to.slice(3)}`;
      const res2 = await send(alt);
      if (!res2.ok) {
        const errText2 = await res2.text();
        console.error(`[WhatsApp] Error reintento a ${alt} (${res2.status}): ${errText2}`);
      } else {
        console.log(`[WhatsApp] Respuesta enviada OK a ${alt}`);
      }
    }
  } else {
    console.log(`[WhatsApp] Respuesta enviada OK a ${to}`);
  }
}
