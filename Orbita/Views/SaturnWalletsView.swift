import SwiftUI
import SwiftData

struct SaturnWalletsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.openURL) private var openURL

    @State private var isMercadoPagoConnected = false
    @State private var isSyncing = false
    @State private var autoSync = true
    @State private var syncMessage: String? = nil

    var body: some View {
        NavigationStack {
            ZStack {
                SpaceBackground(accent: SpaceTheme.primary)

                ScrollView {
                    VStack(spacing: 16) {
                        // Header
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Billeteras & Bancos")
                                    .font(.title2.bold())
                                    .foregroundStyle(SpaceTheme.onSurface)
                                Text("Sincronización automática de movimientos")
                                    .font(.caption)
                                    .foregroundStyle(SpaceTheme.onSurfaceVariant)
                            }
                            Spacer()
                            Button {
                                Task {
                                    isMercadoPagoConnected = await BackendSyncService.shared.fetchMercadoPagoStatus()
                                }
                            } label: {
                                Image(systemName: "arrow.triangle.2.circlepath")
                                    .font(.subheadline)
                                    .frame(width: 40, height: 40)
                                    .background(SpaceTheme.surfaceHigh)
                                    .foregroundStyle(SpaceTheme.primary)
                                    .clipShape(Circle())
                            }
                        }

                        // Featured Integration Card: Mercado Pago Argentina
                        VStack(alignment: .leading, spacing: 14) {
                            HStack {
                                HStack(spacing: 12) {
                                    ZStack {
                                        Circle()
                                            .fill(SpaceTheme.primary.opacity(0.18))
                                            .frame(width: 44, height: 44)
                                        Image(systemName: "creditcard.fill")
                                            .foregroundStyle(SpaceTheme.primary)
                                    }
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text("Mercado Pago Argentina")
                                            .font(.headline.weight(.medium))
                                            .foregroundStyle(SpaceTheme.onSurface)
                                        HStack(spacing: 6) {
                                            Circle()
                                                .fill(isMercadoPagoConnected ? SpaceTheme.positiveGreen : SpaceTheme.outline)
                                                .frame(width: 7, height: 7)
                                            Text(isMercadoPagoConnected ? "Conectado · Sincronización activa" : "Desconectado")
                                                .font(.system(size: 11, design: .monospaced))
                                                .foregroundStyle(SpaceTheme.onSurfaceVariant)
                                        }
                                    }
                                }
                                Spacer()
                                Image(systemName: "checkmark.seal.fill")
                                    .foregroundStyle(SpaceTheme.primary)
                            }

                            if isMercadoPagoConnected {
                                Button {
                                    Task {
                                        isSyncing = true
                                        syncMessage = await BackendSyncService.shared.syncMercadoPago(into: modelContext)
                                        isSyncing = false
                                    }
                                } label: {
                                    HStack(spacing: 8) {
                                        if isSyncing {
                                            ProgressView().tint(SpaceTheme.onPrimary)
                                        } else {
                                            Image(systemName: "arrow.triangle.2.circlepath")
                                        }
                                        Text(isSyncing ? "Sincronizando..." : "Sincronizar movimientos ahora")
                                            .font(.subheadline.weight(.semibold))
                                    }
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 46)
                                    .background(SpaceTheme.primary)
                                    .foregroundStyle(SpaceTheme.onPrimary)
                                    .clipShape(Capsule())
                                }

                                if let syncMessage {
                                    Text(syncMessage)
                                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                                        .foregroundStyle(SpaceTheme.positiveGreen)
                                }
                            } else {
                                Button {
                                    Task {
                                        if let authURL = await BackendSyncService.shared.fetchMercadoPagoAuthURL() {
                                            openURL(authURL)
                                        }
                                    }
                                } label: {
                                    Text("Conectar Mercado Pago")
                                        .font(.subheadline.weight(.semibold))
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 46)
                                        .background(SpaceTheme.primary)
                                        .foregroundStyle(SpaceTheme.onPrimary)
                                        .clipShape(Capsule())
                                }
                            }

                            Toggle(isOn: $autoSync) {
                                Label("Auto-importar gastos diarios", systemImage: "bolt.horizontal.circle")
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(SpaceTheme.onSurface)
                            }
                            .tint(SpaceTheme.positiveGreen)
                        }
                        .stitchSurface(color: SpaceTheme.surfaceContainer, highlight: SpaceTheme.primary)

                        // Próximas Integraciones Roadmap Card
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Label("Próximas Integraciones", systemImage: "dot.radiowaves.left.and.right")
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(SpaceTheme.onSurface)
                                Spacer()
                                Text("Roadmap")
                                    .font(.system(size: 11, design: .monospaced))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(SpaceTheme.surfaceHigh)
                                    .foregroundStyle(SpaceTheme.onSurfaceVariant)
                                    .clipShape(Capsule())
                            }

                            RoadmapRow(icon: "bitcoinsign.circle.fill", title: "Binance & Lemon", subtitle: "Criptoactivos & Custodia", badge: "Beta", color: SpaceTheme.tertiary)
                            RoadmapRow(icon: "building.columns.fill", title: "Santander / Galicia", subtitle: "Open Banking AR", badge: "Próximamente", color: SpaceTheme.onSurfaceVariant)
                            RoadmapRow(icon: "globe", title: "Revolut / Wise", subtitle: "Cuentas Multidivisa", badge: "Próximamente", color: SpaceTheme.primary)
                        }
                        .spaceCard()
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 10)
                    .padding(.bottom, 96)
                }
                .refreshable {
                    isMercadoPagoConnected = await BackendSyncService.shared.fetchMercadoPagoStatus()
                }
            }
            .task {
                isMercadoPagoConnected = await BackendSyncService.shared.fetchMercadoPagoStatus()
            }
        }
    }
}

private struct RoadmapRow: View {
    let icon: String
    let title: String
    let subtitle: String
    let badge: String
    let color: Color

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.14))
                    .frame(width: 36, height: 36)
                Image(systemName: icon)
                    .font(.subheadline)
                    .foregroundStyle(color)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(SpaceTheme.onSurface)
                Text(subtitle)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(SpaceTheme.onSurfaceVariant)
            }
            Spacer()
            Text(badge)
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(SpaceTheme.surfaceHigh)
                .foregroundStyle(color)
                .clipShape(Capsule())
        }
        .padding(10)
        .background(SpaceTheme.surfaceContainer.opacity(0.7))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}
