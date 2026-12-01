import SwiftUI
import SwiftData
import Charts

struct MarsInvestmentsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Investment.symbol) private var investments: [Investment]

    @State private var showingAddInvestment = false
    @State private var isRefreshing = false

    private var totalValueUSD: Double {
        investments.reduce(0) { $0 + $1.currentValueUSD }
    }

    private var totalInvestedUSD: Double {
        investments.reduce(0) { $0 + $1.totalInvestedUSD }
    }

    private var totalProfitLossUSD: Double {
        totalValueUSD - totalInvestedUSD
    }

    private var totalProfitLossPercent: Double {
        guard totalInvestedUSD > 0 else { return 0 }
        return (totalProfitLossUSD / totalInvestedUSD) * 100
    }

    var body: some View {
        NavigationStack {
            ZStack {
                SpaceBackground(accent: SpaceTheme.marsRed)

                ScrollView {
                    VStack(spacing: 18) {
                        PlanetHeader(
                            title: "Inversiones",
                            subtitle: "Seguimiento de activos en vivo",
                            color: SpaceTheme.marsRed,
                            systemImage: "chart.line.uptrend.xyaxis"
                        )

                        // Portfolio Summary
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Valor Total del Portafolio")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.white.opacity(0.7))

                            Text(totalValueUSD, format: .currency(code: "USD"))
                                .font(.system(size: 34, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)

                            let isPositive = totalProfitLossUSD >= 0
                            HStack(spacing: 6) {
                                Image(systemName: isPositive ? "arrow.up.right" : "arrow.down.right")
                                Text(totalProfitLossUSD, format: .currency(code: "USD"))
                                Text(String(format: "(%.2f%%)", totalProfitLossPercent))
                            }
                            .font(.caption.weight(.bold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background((isPositive ? SpaceTheme.positiveGreen : SpaceTheme.negativeRed).opacity(0.18))
                            .foregroundStyle(isPositive ? SpaceTheme.positiveGreen : SpaceTheme.negativeRed)
                            .clipShape(Capsule())
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .spaceCard(accentGlow: SpaceTheme.marsRed)

                        if !investments.isEmpty {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Distribución del portafolio")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.white)

                                Chart(investments) { item in
                                    BarMark(
                                        x: .value("Activo", item.symbol),
                                        y: .value("USD", item.currentValueUSD)
                                    )
                                    .foregroundStyle(SpaceTheme.marsRed.gradient)
                                    .cornerRadius(6)
                                }
                                .frame(height: 150)
                            }
                            .spaceCard()
                        }

                        if investments.isEmpty {
                            VStack(spacing: 10) {
                                Image(systemName: "bitcoinsign.circle")
                                    .font(.largeTitle)
                                    .foregroundStyle(.white.opacity(0.4))
                                Text("Agregá BTC, SPY o acciones para seguir su valor")
                                    .font(.subheadline)
                                    .foregroundStyle(.white.opacity(0.65))
                                    .multilineTextAlignment(.center)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 40)
                            .spaceCard()
                        } else {
                            VStack(spacing: 10) {
                                ForEach(investments) { item in
                                    InvestmentRow(investment: item)
                                        .contextMenu {
                                            Button(role: .destructive) {
                                                modelContext.delete(item)
                                            } label: {
                                                Label("Eliminar", systemImage: "trash")
                                            }
                                        }
                                }
                            }
                        }
                    }
                    .padding()
                }
                .refreshable {
                    await refreshPrices()
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        Task { await refreshPrices() }
                    } label: {
                        if isRefreshing {
                            ProgressView().tint(.white)
                        } else {
                            Image(systemName: "arrow.clockwise")
                                .foregroundStyle(.white)
                        }
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingAddInvestment = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                            .foregroundStyle(SpaceTheme.marsRed)
                    }
                }
            }
            .sheet(isPresented: $showingAddInvestment) {
                AddInvestmentSheet()
            }
            .task {
                await refreshPrices()
            }
        }
    }

    private func refreshPrices() async {
        guard !investments.isEmpty else { return }
        isRefreshing = true
        for item in investments {
            if let livePrice = await PriceService.shared.fetchPriceUSD(symbol: item.symbol, type: item.assetType) {
                item.lastKnownPriceUSD = livePrice
                item.lastUpdated = .now
            }
        }
        isRefreshing = false
    }
}

private struct InvestmentRow: View {
    let investment: Investment

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(SpaceTheme.marsRed.opacity(0.2))
                    .frame(width: 42, height: 42)
                Text(investment.symbol.prefix(4))
                    .font(.caption.bold())
                    .foregroundStyle(SpaceTheme.marsRed)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(investment.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                Text("\(investment.quantity.formatted()) · Prom: \(investment.averageBuyPriceUSD, format: .currency(code: "USD"))")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.55))
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 3) {
                Text(investment.currentValueUSD, format: .currency(code: "USD"))
                    .font(.subheadline.bold())
                    .foregroundStyle(.white)
                let isPositive = investment.profitLossUSD >= 0
                Text(String(format: "%@%.2f%%", isPositive ? "+" : "", investment.profitLossPercent))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(isPositive ? SpaceTheme.positiveGreen : SpaceTheme.negativeRed)
            }
        }
        .spaceCard(cornerRadius: 16)
    }
}

private struct AddInvestmentSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var symbol = ""
    @State private var name = ""
    @State private var assetType: AssetType = .crypto
    @State private var quantityText = ""
    @State private var avgPriceText = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Activo") {
                    Picker("Tipo", selection: $assetType) {
                        ForEach(AssetType.allCases) { type in
                            Text(type.rawValue).tag(type)
                        }
                    }
                    .pickerStyle(.segmented)

                    TextField("Ticker (ej: BTC, SPY, AAPL)", text: $symbol)
                        .textInputAutocapitalization(.characters)
                    TextField("Nombre (ej: Bitcoin, S&P 500)", text: $name)
                }

                Section("Tu posición") {
                    TextField("Cantidad (ej: 0.25)", text: $quantityText)
                        .keyboardType(.decimalPad)
                    TextField("Precio promedio de compra (USD)", text: $avgPriceText)
                        .keyboardType(.decimalPad)
                }
            }
            .navigationTitle("Nueva Inversión")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        let q = Double(quantityText.replacingOccurrences(of: ",", with: ".")) ?? 0
                        let p = Double(avgPriceText.replacingOccurrences(of: ",", with: ".")) ?? 0
                        let cleanSymbol = symbol.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
                        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)

                        if q > 0, p > 0, !cleanSymbol.isEmpty {
                            let inv = Investment(
                                symbol: cleanSymbol,
                                name: cleanName.isEmpty ? cleanSymbol : cleanName,
                                assetType: assetType,
                                quantity: q,
                                averageBuyPriceUSD: p
                            )
                            modelContext.insert(inv)
                            dismiss()
                        }
                    }
                    .disabled(symbol.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}
