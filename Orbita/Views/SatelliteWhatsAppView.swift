import SwiftUI

struct SatelliteWhatsAppView: View {
    @Environment(\.openURL) private var openURL

    @State private var phoneNumber = ""
    @State private var isLinked = false
    @State private var statusMessage: String? = nil

    private let botWhatsAppURL = URL(string: "https://wa.me/15551584842?text=Hola%20Orbita")!

    var body: some View {
        NavigationStack {
            ZStack {
                SpaceBackground(accent: SpaceTheme.satelliteTeal)

                ScrollView {
                    VStack(spacing: 18) {
                        PlanetHeader(
                            title: "WhatsApp",
                            subtitle: "Cargá gastos por mensaje, foto o audio",
                            color: SpaceTheme.satelliteTeal,
                            systemImage: "message.fill"
                        )

                        VStack(alignment: .leading, spacing: 12) {
                            Text("1. Vinculá tu número")
                                .font(.headline)
                                .foregroundStyle(.white)

                            TextField("Ej: +54 9 11 1234 5678", text: $phoneNumber)
                                .keyboardType(.phonePad)
                                .padding(12)
                                .background(Color.white.opacity(0.08))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .foregroundStyle(.white)

                            Button {
                                Task {
                                    let ok = await BackendSyncService.shared.linkWhatsApp(phoneNumber: phoneNumber)
                                    if ok {
                                        isLinked = true
                                        statusMessage = "Número vinculado en Supabase ✓"
                                    } else {
                                        statusMessage = "Ingresá un número válido y verificá que el servidor esté encendido."
                                    }
                                }
                            } label: {
                                Text(isLinked ? "Número vinculado ✓" : "Vincular WhatsApp")
                                    .font(.subheadline.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(isLinked ? SpaceTheme.positiveGreen : SpaceTheme.satelliteTeal)
                                    .foregroundStyle(.black)
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }

                            if let statusMessage {
                                Text(statusMessage)
                                    .font(.caption)
                                    .foregroundStyle(isLinked ? SpaceTheme.positiveGreen : SpaceTheme.negativeRed)
                            }
                        }
                        .spaceCard(accentGlow: SpaceTheme.satelliteTeal)

                        // Bot link card
                        VStack(alignment: .leading, spacing: 12) {
                            Text("2. Escribile al bot de Órbita")
                                .font(.headline)
                                .foregroundStyle(.white)

                            Text("Número del bot: +1 (555) 158-4842")
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.7))

                            Button {
                                openURL(botWhatsAppURL)
                            } label: {
                                Label("Abrir chat en WhatsApp", systemImage: "arrow.up.right.square.fill")
                                    .font(.subheadline.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(Color.white.opacity(0.14))
                                    .foregroundStyle(.white)
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }
                        }
                        .spaceCard()

                        VStack(alignment: .leading, spacing: 12) {
                            Text("¿Qué podés enviarle al bot?")
                                .font(.headline)
                                .foregroundStyle(.white)

                            WhatsAppExampleRow(icon: "text.bubble.fill", title: "Texto", detail: "\"Gasté 12.500 en almuerzo\"")
                            WhatsAppExampleRow(icon: "camera.fill", title: "Foto de ticket", detail: "Le sacás foto a la factura y extrae el total")
                            WhatsAppExampleRow(icon: "mic.fill", title: "Audio", detail: "\"Anotá 40 dólares de hosting\"")
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .spaceCard()
                    }
                    .padding()
                }
            }
        }
    }
}

private struct WhatsAppExampleRow: View {
    let icon: String
    let title: String
    let detail: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(SpaceTheme.satelliteTeal)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.65))
            }
        }
    }
}
