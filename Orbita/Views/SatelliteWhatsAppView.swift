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
                SpaceBackground(accent: SpaceTheme.mint)

                ScrollView {
                    VStack(spacing: 16) {
                        // Header Section
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("Asistente WhatsApp")
                                    .font(.title2.bold())
                                    .foregroundStyle(SpaceTheme.onSurface)
                                Spacer()
                                HStack(spacing: 5) {
                                    Circle().fill(SpaceTheme.mint).frame(width: 6, height: 6)
                                    Text("IA ÓRBITA 2.0")
                                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(SpaceTheme.mint)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(SpaceTheme.surfaceHigh)
                                .clipShape(Capsule())
                            }
                            Text("Registrá tus gastos por audio, foto de ticket o mensaje de texto sin abrir la app.")
                                .font(.subheadline)
                                .foregroundStyle(SpaceTheme.onSurfaceVariant)
                        }

                        // Card 1: Paso 1 — Vincula tu número
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                HStack(spacing: 8) {
                                    Text("1")
                                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                                        .frame(width: 22, height: 22)
                                        .background(SpaceTheme.surfaceHighest)
                                        .foregroundStyle(SpaceTheme.primary)
                                        .clipShape(Circle())
                                    Text("Vinculá tu número")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(SpaceTheme.onSurface)
                                }
                                Spacer()
                                if isLinked {
                                    Label("Verificado", systemImage: "checkmark.circle.fill")
                                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(SpaceTheme.mint.opacity(0.15))
                                        .foregroundStyle(SpaceTheme.mint)
                                        .clipShape(Capsule())
                                }
                            }

                            HStack(spacing: 8) {
                                Text("🇦🇷 +54 9")
                                    .font(.system(size: 13, weight: .semibold, design: .monospaced))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 10)
                                    .background(SpaceTheme.surfaceContainer)
                                    .foregroundStyle(SpaceTheme.onSurface)
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                                TextField("342 508-7767", text: $phoneNumber)
                                    .keyboardType(.phonePad)
                                    .font(.system(size: 14, weight: .medium, design: .monospaced))
                                    .foregroundStyle(SpaceTheme.onSurface)

                                Button {
                                    Task {
                                        let full = phoneNumber.hasPrefix("+") ? phoneNumber : "+549\(phoneNumber)"
                                        let ok = await BackendSyncService.shared.linkWhatsApp(phoneNumber: full)
                                        if ok {
                                            isLinked = true
                                            statusMessage = "Número vinculado en Supabase ✓"
                                        } else {
                                            statusMessage = "Ingresá un número válido."
                                        }
                                    }
                                } label: {
                                    Image(systemName: "checkmark.shield.fill")
                                        .font(.title3)
                                        .foregroundStyle(SpaceTheme.mint)
                                }
                            }
                            .padding(8)
                            .background(SpaceTheme.surfaceLowest)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                            if let statusMessage {
                                Text(statusMessage)
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundStyle(isLinked ? SpaceTheme.mint : SpaceTheme.negativeRed)
                            }
                        }
                        .spaceCard()

                        // Card 2: Paso 2 — Acceso Directo
                        VStack(alignment: .leading, spacing: 14) {
                            HStack {
                                HStack(spacing: 8) {
                                    Text("2")
                                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                                        .frame(width: 22, height: 22)
                                        .background(SpaceTheme.surfaceHighest)
                                        .foregroundStyle(SpaceTheme.primary)
                                        .clipShape(Circle())
                                    Text("Acceso Directo")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(SpaceTheme.onSurface)
                                }
                                Spacer()
                                Image(systemName: "message.fill")
                                    .frame(width: 36, height: 36)
                                    .background(SpaceTheme.mint.opacity(0.18))
                                    .foregroundStyle(SpaceTheme.mint)
                                    .clipShape(Circle())
                            }

                            // Micro Contact Preview
                            HStack(spacing: 12) {
                                Image(systemName: "infinity")
                                    .frame(width: 38, height: 38)
                                    .background(SpaceTheme.surfaceHighest)
                                    .foregroundStyle(SpaceTheme.mint)
                                    .clipShape(Circle())
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack(spacing: 4) {
                                        Text("Órbita Finanzas IA")
                                            .font(.subheadline.weight(.medium))
                                            .foregroundStyle(SpaceTheme.onSurface)
                                        Image(systemName: "checkmark.seal.fill")
                                            .font(.caption)
                                            .foregroundStyle(SpaceTheme.mint)
                                    }
                                    Text("+1 (555) 158-4842 · Bot oficial")
                                        .font(.system(size: 11, design: .monospaced))
                                        .foregroundStyle(SpaceTheme.onSurfaceVariant)
                                }
                                Spacer()
                                Circle().fill(SpaceTheme.mint).frame(width: 8, height: 8)
                            }
                            .padding(10)
                            .background(SpaceTheme.surfaceLowest.opacity(0.85))
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                            Button {
                                openURL(botWhatsAppURL)
                            } label: {
                                HStack(spacing: 8) {
                                    Text("Abrir chat")
                                        .font(.subheadline.weight(.semibold))
                                    Image(systemName: "arrow.right")
                                }
                                .frame(maxWidth: .infinity)
                                .frame(height: 46)
                                .background(SpaceTheme.onSurface)
                                .foregroundStyle(SpaceTheme.background)
                                .clipShape(Capsule())
                            }
                        }
                        .stitchSurface(color: SpaceTheme.surfaceHigh, highlight: SpaceTheme.mint)

                        // Card 3: Ejemplos en vivo (Chat bubbles)
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Label("Cómo funciona", systemImage: "sparkles")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(SpaceTheme.onSurface)
                                Spacer()
                                Text("3 métodos")
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundStyle(SpaceTheme.onSurfaceVariant)
                            }

                            ChatExampleCard(
                                userText: "\"Almuerzo 8.500 con débito\"",
                                botTitle: "Gasto Registrado",
                                botDetail: "Comida · $8.500 ARS"
                            )
                            ChatExampleCard(
                                userText: "📷 Foto de Ticket_Jumbo.jpg",
                                botTitle: "Escaneado exitoso",
                                botDetail: "Supermercado · $18.450 ARS"
                            )
                            ChatExampleCard(
                                userText: "🎙️ \"30 mil super\"",
                                botTitle: "Audio interpretado",
                                botDetail: "Super · $30.000 ARS"
                            )
                        }
                        .spaceCard()
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 10)
                    .padding(.bottom, 96)
                }
            }
        }
    }
}

private struct ChatExampleCard: View {
    let userText: String
    let botTitle: String
    let botDetail: String

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Spacer()
                Text(userText)
                    .font(.caption)
                    .foregroundStyle(SpaceTheme.onSurface)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(SpaceTheme.surfaceHighest)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Label(botTitle, systemImage: "checkmark.circle.fill")
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundStyle(SpaceTheme.mint)
                    Text(botDetail)
                        .font(.caption)
                        .foregroundStyle(SpaceTheme.onSurface)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(SpaceTheme.mint.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                Spacer()
            }
        }
        .padding(10)
        .background(SpaceTheme.surfaceContainer)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}
