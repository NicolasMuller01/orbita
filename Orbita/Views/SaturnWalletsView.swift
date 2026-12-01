import SwiftUI
import SwiftData

struct SaturnWalletsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.openURL) private var openURL

    @State private var isMercadoPagoConnected = false
    @State private var isSyncing = false
    @State private var syncMessage: String? = nil

    var body: some View {
        NavigationStack {
            ZStack {
                SpaceBackground(accent: SpaceTheme.saturnGold)

                ScrollView {
                    VStack(spacing: 18) {
                        PlanetHeader(
                            title: "Billeteras",
                            subtitle: "Conectá tus cuentas para importar gastos",
                            color: SpaceTheme.saturnGold,
                            systemImage: "creditcard.fill"
                        )

                        // Mercado Pago Card
                        VStack(alignment: .leading, spacing: 14) {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Mercado Pago")
                                        .font(.headline)
                                        .foregroundStyle(.white)
                                    Text(isMercadoPagoConnected ? "Conectada · Lista para sincronizar" : "Desconectada")
                                        .font(.caption)
                                        .foregroundStyle(isMercadoPagoConnected ? SpaceTheme.positiveGreen : .white.opacity(0.6))
                                }
                                Spacer()
                                Image(systemName: isMercadoPagoConnected ? "checkmark.seal.fill" : "link.circle")
                                    .font(.title2)
                                    .foregroundStyle(isMercadoPagoConnected ? SpaceTheme.positiveGreen : SpaceTheme.saturnGold)
                            }

                            Text("Importa tus pagos con QR, transferencias salientes y débitos automáticamente a tu pestaña Gastos.")
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.7))

                            if isMercadoPagoConnected {
                                Button {
                                    Task {
                                        isSyncing = true
                                        syncMessage = await BackendSyncService.shared.syncMercadoPago(into: modelContext)
                                        isSyncing = false
                                    }
                                } label: {
                                    HStack {
                                        if isSyncing {
                                            ProgressView().tint(.black)
                                        }
                                        Text(isSyncing ? "Sincronizando..." : "Sincronizar movimientos")
                                    }
                                    .font(.subheadline.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(SpaceTheme.saturnGold)
                                    .foregroundStyle(.black)
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                }

                                if let syncMessage {
                                    Text(syncMessage)
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(SpaceTheme.positiveGreen)
                                }
                            }

                            Button {
                                Task {
                                    if isMercadoPagoConnected {
                                        await BackendSyncService.shared.disconnectMercadoPago()
                                        isMercadoPagoConnected = false
                                    } else if let authURL = await BackendSyncService.shared.fetchMercadoPagoAuthURL() {
                                        openURL(authURL)
                                    }
                                }
                            } label: {
                                Text(isMercadoPagoConnected ? "Desconectar Mercado Pago" : "Conectar Mercado Pago")
                                    .font(.subheadline.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(isMercadoPagoConnected ? Color.white.opacity(0.12) : SpaceTheme.saturnGold)
                                    .foregroundStyle(isMercadoPagoConnected ? .white : .black)
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }
                        }
                        .spaceCard()

                        // Future wallets placeholder
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Próximamente en órbita")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                            Text("Ualá, Lemon, Belo y bancos tradicionales se irán sumando con la misma arquitectura.")
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.6))
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .spaceCard()
                    }
                    .padding()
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
