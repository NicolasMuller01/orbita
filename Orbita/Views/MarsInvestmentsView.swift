import SwiftUI
import SwiftData
import Charts

struct MarsInvestmentsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Investment.symbol) private var investments: [Investment]

    @State private var showingAddInvestment = false
    @State private var editingInvestment: Investment? = nil
    @State private var isRefreshing = false
    @State private var selectedHorizon = "1A"

    private let horizons = ["1D", "1S", "1M", "1A", "TOTAL"]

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

    private var cryptoTotal: Double {
        investments.filter { $0.assetType == .crypto }.reduce(0) { $0 + $1.currentValueUSD }
    }

    private var stockTotal: Double {
        investments.filter { $0.assetType == .stock }.reduce(0) { $0 + $1.currentValueUSD }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                SpaceBackground(accent: SpaceTheme.marsRed)

                ScrollView {
                    VStack(spacing: 16) {
                        // Header + Planet Badge + PRO badge + Refresh
                        HStack {
                            HStack(spacing: 10) {
                                OrbitalPlanetBadge(color: SpaceTheme.marsRed, systemImage: "chart.line.uptrend.xyaxis")
                                VStack(alignment: .leading, spacing: 3) {
                                    HStack(spacing: 8) {
                                        Text("Inversiones")
                                            .font(.title2.bold())
                                            .foregroundStyle(SpaceTheme.onSurface)
                                        Text("PRO")
                                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 3)
                                            .background(SpaceTheme.surfaceHigh)
                                            .foregroundStyle(SpaceTheme.onSurfaceVariant)
                                            .clipShape(Capsule())
                                    }
                                    HStack(spacing: 6) {
                                        Circle().fill(SpaceTheme.positiveGreen).frame(width: 7, height: 7)
                                        Text("Marte · Precios en vivo")
                                            .font(.system(size: 11, design: .monospaced))
                                            .foregroundStyle(SpaceTheme.onSurfaceVariant)
                                    }
                                }
                            }
                            Spacer()
                            Button {
                                Task { await refreshPrices() }
                            } label: {
                                if isRefreshing {
                                    ProgressView().tint(SpaceTheme.primary)
                                } else {
                                    Image(systemName: "arrow.clockwise")
                                        .font(.subheadline)
                                        .frame(width: 38, height: 38)
                                        .background(SpaceTheme.surfaceHigh)
                                        .foregroundStyle(SpaceTheme.onSurface)
                                        .clipShape(Circle())
                                }
                            }
                        }

                        // Time Horizon Segmented Pill Selector
                        HStack(spacing: 4) {
                            ForEach(horizons, id: \.self) { h in
                                Button {
                                    withAnimation(.easeInOut(duration: 0.2)) { selectedHorizon = h }
                                } label: {
                                    Text(h)
                                        .font(.system(size: 11, weight: selectedHorizon == h ? .semibold : .medium, design: .monospaced))
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 7)
                                        .background(selectedHorizon == h ? SpaceTheme.surfaceHigh : Color.clear)
                                        .foregroundStyle(selectedHorizon == h ? SpaceTheme.onSurface : SpaceTheme.onSurfaceVariant)
                                        .clipShape(Capsule())
                                }
                            }
                        }
                        .padding(4)
                        .background(SpaceTheme.surfaceLowest.opacity(0.8))
                        .clipShape(Capsule())

                        // Hero Portfolio Card
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text("Valor Total del Portafolio")
                                    .font(.system(size: 13, weight: .medium, design: .monospaced))
                                    .foregroundStyle(SpaceTheme.onSurfaceVariant)
                                Spacer()
                                Image(systemName: "chart.line.uptrend.xyaxis")
                                    .font(.caption)
                                    .frame(width: 28, height: 28)
                                    .background(SpaceTheme.surfaceHighest.opacity(0.6))
                                    .foregroundStyle(SpaceTheme.primary)
                                    .clipShape(Circle())
                            }

                            HStack(alignment: .firstTextBaseline, spacing: 6) {
                                Text(totalValueUSD, format: .currency(code: "USD"))
                                    .font(.system(size: 34, weight: .bold, design: .rounded))
                                    .foregroundStyle(SpaceTheme.onSurface)
                                Text("USD")
                                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                                    .foregroundStyle(SpaceTheme.onSurfaceVariant)
                            }

                            let isPositive = totalProfitLossUSD >= 0
                            HStack(spacing: 8) {
                                HStack(spacing: 4) {
                                    Image(systemName: isPositive ? "arrow.up.right" : "arrow.down.right")
                                    Text(totalProfitLossUSD, format: .currency(code: "USD"))
                                    Text(String(format: "(%.2f%%)", totalProfitLossPercent))
                                }
                                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background((isPositive ? SpaceTheme.positiveGreen : SpaceTheme.negativeRed).opacity(0.14))
                                .foregroundStyle(isPositive ? SpaceTheme.positiveGreen : SpaceTheme.negativeRed)
                                .clipShape(Capsule())

                                Text("Rendimiento")
                                    .font(.caption)
                                    .foregroundStyle(SpaceTheme.onSurfaceVariant)
                            }

                            // Glowing Cosmic Sparkline Curve (matching Stitch Investments mockup)
                            PortfolioSparkline(isPositive: isPositive)
                                .frame(height: 76)
                                .padding(.top, 6)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .stitchSurface(color: SpaceTheme.surfaceContainer, highlight: SpaceTheme.marsRed)

                        // Asset Allocation Bar Card
                        if totalValueUSD > 0 {
                            VStack(alignment: .leading, spacing: 12) {
                                HStack {
                                    Text("Distribución de Activos")
                                        .font(.subheadline.weight(.medium))
                                        .foregroundStyle(SpaceTheme.onSurface)
                                    Spacer()
                                    Text("\(investments.count) Activos")
                                        .font(.system(size: 11, design: .monospaced))
                                        .foregroundStyle(SpaceTheme.onSurfaceVariant)
                                }

                                let cryptoPct = cryptoTotal / totalValueUSD
                                let stockPct = stockTotal / totalValueUSD

                                GeometryReader { geo in
                                    HStack(spacing: 4) {
                                        if cryptoPct > 0 {
                                            Capsule().fill(SpaceTheme.tertiary).frame(width: max(geo.size.width * cryptoPct - 2, 6))
                                        }
                                        if stockPct > 0 {
                                            Capsule().fill(SpaceTheme.primaryContainer).frame(width: max(geo.size.width * stockPct - 2, 6))
                                        }
                                    }
                                }
                                .frame(height: 10)
                                .padding(2)
                                .background(SpaceTheme.surfaceLowest)
                                .clipShape(Capsule())

                                HStack(spacing: 10) {
                                    AllocationBox(title: "Cripto \(Int(cryptoPct * 100))%", value: cryptoTotal, dot: SpaceTheme.tertiary)
                                    AllocationBox(title: "Acciones/ETF \(Int(stockPct * 100))%", value: stockTotal, dot: SpaceTheme.primaryContainer)
                                }
                            }
                            .stitchSurface(color: SpaceTheme.surfaceContainer)
                        }

                        // Asset List
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Tus Activos")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(SpaceTheme.onSurface)

                            if investments.isEmpty {
                                VStack(spacing: 10) {
                                    Image(systemName: "bitcoinsign.circle")
                                        .font(.title2)
                                        .foregroundStyle(SpaceTheme.outline)
                                    Text("Agregá BTC, SPY o acciones para seguir su valor")
                                        .font(.caption)
                                        .foregroundStyle(SpaceTheme.onSurfaceVariant)
                                        .multilineTextAlignment(.center)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 28)
                                .spaceCard(cornerRadius: 18)
                            } else {
                                ForEach(investments) { item in
                                    Button {
                                        editingInvestment = item
                                    } label: {
                                        InvestmentRow(investment: item)
                                    }
                                    .buttonStyle(.plain)
                                    .contextMenu {
                                        Button {
                                            editingInvestment = item
                                        } label: {
                                            Label("Editar", systemImage: "pencil")
                                        }
                                        Button(role: .destructive) {
                                            modelContext.delete(item)
                                        } label: {
                                            Label("Eliminar", systemImage: "trash")
                                        }
                                    }
                                }
                            }
                        }

                        // Primary Add Asset Capsule
                        Button {
                            showingAddInvestment = true
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "plus.circle.fill")
                                    .foregroundStyle(SpaceTheme.primary)
                                Text("Explorar o Añadir Activo")
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(SpaceTheme.onSurface)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(SpaceTheme.surfaceHigh)
                            .clipShape(Capsule())
                            .shadow(color: Color.black.opacity(0.35), radius: 10, y: 5)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 10)
                    .padding(.bottom, 96)
                }
                .refreshable {
                    await refreshPrices()
                }
            }
            .sheet(isPresented: $showingAddInvestment) {
                AddInvestmentSheet(investmentToEdit: nil)
            }
            .sheet(item: $editingInvestment) { item in
                AddInvestmentSheet(investmentToEdit: item)
            }
            .task {
                await BackendSyncService.shared.syncInvestments(into: modelContext)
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

private struct PortfolioSparkline: View {
    let isPositive: Bool
    private let points: [Double] = [0.22, 0.30, 0.25, 0.48, 0.42, 0.72, 0.88]

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let step = w / CGFloat(max(points.count - 1, 1))
            let coords = points.enumerated().map { idx, val in
                CGPoint(x: CGFloat(idx) * step, y: h * (1 - CGFloat(val)))
            }

            ZStack {
                // Area fill
                Path { path in
                    guard let first = coords.first, let last = coords.last else { return }
                    path.move(to: CGPoint(x: first.x, y: h))
                    path.addLine(to: first)
                    for i in 1..<coords.count {
                        let prev = coords[i - 1]
                        let curr = coords[i]
                        let midX = (prev.x + curr.x) / 2
                        path.addCurve(to: curr, control1: CGPoint(x: midX, y: prev.y), control2: CGPoint(x: midX, y: curr.y))
                    }
                    path.addLine(to: CGPoint(x: last.x, y: h))
                    path.closeSubpath()
                }
                .fill(
                    LinearGradient(
                        colors: [SpaceTheme.marsRed.opacity(0.32), SpaceTheme.marsRed.opacity(0.0)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

                // Glowing curve stroke
                Path { path in
                    guard let first = coords.first else { return }
                    path.move(to: first)
                    for i in 1..<coords.count {
                        let prev = coords[i - 1]
                        let curr = coords[i]
                        let midX = (prev.x + curr.x) / 2
                        path.addCurve(to: curr, control1: CGPoint(x: midX, y: prev.y), control2: CGPoint(x: midX, y: curr.y))
                    }
                }
                .stroke(
                    LinearGradient(
                        colors: [SpaceTheme.tertiary, SpaceTheme.marsRed, isPositive ? SpaceTheme.positiveGreen : SpaceTheme.negativeRed],
                        startPoint: .leading,
                        endPoint: .trailing
                    ),
                    style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round)
                )
                .shadow(color: SpaceTheme.marsRed.opacity(0.45), radius: 6, y: 2)

                if let last = coords.last {
                    Circle()
                        .fill(isPositive ? SpaceTheme.positiveGreen : SpaceTheme.negativeRed)
                        .frame(width: 8, height: 8)
                        .shadow(color: isPositive ? SpaceTheme.positiveGreen : SpaceTheme.negativeRed, radius: 6)
                        .position(last)
                }
            }
        }
    }
}

private struct AllocationBox: View {
    let title: String
    let value: Double
    let dot: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Circle().fill(dot).frame(width: 7, height: 7)
                Text(title)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(SpaceTheme.onSurfaceVariant)
                    .lineLimit(1)
            }
            Text(value, format: .currency(code: "USD"))
                .font(.system(size: 14, weight: .semibold, design: .monospaced))
                .foregroundStyle(SpaceTheme.onSurface)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(SpaceTheme.surfaceLow)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

private struct InvestmentRow: View {
    let investment: Investment

    var body: some View {
        let accent = investment.assetType == .crypto ? SpaceTheme.tertiary : SpaceTheme.primaryContainer
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(accent.opacity(0.15))
                    .frame(width: 42, height: 42)
                Text(investment.symbol.prefix(4))
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(accent)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(investment.name)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(SpaceTheme.onSurface)
                    .lineLimit(1)
                Text("\(investment.quantity.formatted()) · \(investment.platform) · Prom: \(investment.averageBuyPriceUSD, format: .currency(code: "USD"))")
                    .font(.caption)
                    .foregroundStyle(SpaceTheme.onSurfaceVariant)
                    .lineLimit(1)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 3) {
                Text(investment.currentValueUSD, format: .currency(code: "USD"))
                    .font(.system(size: 14, weight: .semibold, design: .monospaced))
                    .foregroundStyle(SpaceTheme.onSurface)
                let isPositive = investment.profitLossUSD >= 0
                Text(String(format: "%@%.2f%%", isPositive ? "+" : "", investment.profitLossPercent))
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundStyle(isPositive ? SpaceTheme.positiveGreen : SpaceTheme.negativeRed)
            }
        }
        .padding(14)
        .background(SpaceTheme.surfaceContainer.opacity(0.85))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.white.opacity(0.05), lineWidth: 1)
        )
    }
}

private struct AddInvestmentSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let investmentToEdit: Investment?

    @State private var symbol = ""
    @State private var name = ""
    @State private var assetType: AssetType = .crypto
    @State private var platform = "Binance"
    @State private var quantityText = ""
    @State private var avgPriceText = ""

    private let quickAssets: [(symbol: String, name: String, type: AssetType, icon: String, color: Color)] = [
        ("BTC", "Bitcoin", .crypto, "bitcoinsign.circle.fill", SpaceTheme.tertiary),
        ("ETH", "Ethereum", .crypto, "diamond.fill", SpaceTheme.primary),
        ("SOL", "Solana", .crypto, "sun.max.fill", SpaceTheme.mint),
        ("SPY", "S&P 500", .stock, "chart.line.uptrend.xyaxis", SpaceTheme.primaryContainer),
        ("AAPL", "Apple", .stock, "laptopcomputer", SpaceTheme.onSurface),
        ("MELI", "MercadoLibre", .stock, "shippingbox.fill", SpaceTheme.tertiary),
        ("TSLA", "Tesla", .stock, "bolt.car.fill", SpaceTheme.marsRed)
    ]

    private let platforms: [(name: String, icon: String, color: Color)] = [
        ("Binance", "bitcoinsign.square.fill", SpaceTheme.tertiary),
        ("Lemon", "leaf.fill", SpaceTheme.positiveGreen),
        ("Belo", "b.circle.fill", SpaceTheme.nebulaPurple),
        ("IOL", "chart.bar.fill", SpaceTheme.primaryContainer),
        ("Balanz", "building.columns.fill", SpaceTheme.primary),
        ("IBKR", "globe.americas.fill", SpaceTheme.secondary),
        ("Otro", "wallet.bifold.fill", SpaceTheme.onSurfaceVariant)
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                SpaceTheme.background.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        // Quick Pick Popular Assets
                        VStack(alignment: .leading, spacing: 10) {
                            Text("ACTIVOS POPULARES")
                                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                .foregroundStyle(SpaceTheme.onSurfaceVariant)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 10) {
                                    ForEach(quickAssets, id: \.symbol) { asset in
                                        let isSelected = symbol.uppercased() == asset.symbol
                                        Button {
                                            symbol = asset.symbol
                                            name = asset.name
                                            assetType = asset.type
                                        } label: {
                                            VStack(spacing: 6) {
                                                Image(systemName: asset.icon)
                                                    .font(.title3)
                                                    .foregroundStyle(isSelected ? SpaceTheme.background : asset.color)
                                                Text(asset.symbol)
                                                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                                                    .foregroundStyle(isSelected ? SpaceTheme.background : SpaceTheme.onSurface)
                                            }
                                            .frame(width: 68, height: 68)
                                            .background(isSelected ? asset.color : SpaceTheme.surfaceContainer)
                                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                                    .stroke(isSelected ? asset.color : Color.white.opacity(0.08), lineWidth: 1)
                                            )
                                        }
                                    }
                                }
                            }
                        }

                        // Asset Type & Ticker
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 8) {
                                ForEach(AssetType.allCases) { type in
                                    Button {
                                        assetType = type
                                    } label: {
                                        Text(type.rawValue)
                                            .font(.caption.bold())
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 10)
                                            .background(assetType == type ? SpaceTheme.primary : SpaceTheme.surfaceContainer)
                                            .foregroundStyle(assetType == type ? SpaceTheme.onPrimary : SpaceTheme.onSurfaceVariant)
                                            .clipShape(Capsule())
                                    }
                                }
                            }

                            HStack(spacing: 10) {
                                TextField("Ticker (BTC)", text: $symbol)
                                    .textInputAutocapitalization(.characters)
                                    .font(.system(size: 15, weight: .semibold, design: .monospaced))
                                    .padding(14)
                                    .background(SpaceTheme.surfaceLow)
                                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                    .foregroundStyle(SpaceTheme.onSurface)

                                TextField("Nombre", text: $name)
                                    .font(.subheadline)
                                    .padding(14)
                                    .background(SpaceTheme.surfaceLow)
                                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                    .foregroundStyle(SpaceTheme.onSurface)
                            }
                        }

                        // Exchange / Platform Visual Grid
                        VStack(alignment: .leading, spacing: 10) {
                            Text("¿EN QUÉ EXCHANGE O PLATAFORMA LO TENÉS?")
                                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                .foregroundStyle(SpaceTheme.onSurfaceVariant)

                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 95), spacing: 10)], spacing: 10) {
                                ForEach(platforms, id: \.name) { item in
                                    let isSelected = platform == item.name
                                    Button {
                                        platform = item.name
                                    } label: {
                                        HStack(spacing: 6) {
                                            Image(systemName: item.icon)
                                                .font(.caption)
                                                .foregroundStyle(isSelected ? SpaceTheme.background : item.color)
                                            Text(item.name)
                                                .font(.caption.bold())
                                                .foregroundStyle(isSelected ? SpaceTheme.background : SpaceTheme.onSurface)
                                                .lineLimit(1)
                                        }
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 11)
                                        .padding(.horizontal, 8)
                                        .background(isSelected ? item.color : SpaceTheme.surfaceContainer)
                                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                .stroke(isSelected ? item.color : Color.white.opacity(0.06), lineWidth: 1)
                                        )
                                    }
                                }
                            }
                        }

                        // Quantity & Average Buy Price
                        VStack(alignment: .leading, spacing: 10) {
                            Text("TU POSICIÓN")
                                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                .foregroundStyle(SpaceTheme.onSurfaceVariant)

                            HStack(spacing: 10) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Cantidad")
                                        .font(.caption2)
                                        .foregroundStyle(SpaceTheme.onSurfaceVariant)
                                    TextField("0.25", text: $quantityText)
                                        .keyboardType(.decimalPad)
                                        .font(.system(size: 16, weight: .bold, design: .monospaced))
                                        .padding(14)
                                        .background(SpaceTheme.surfaceLow)
                                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                        .foregroundStyle(SpaceTheme.onSurface)
                                }

                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Precio prom. (USD)")
                                        .font(.caption2)
                                        .foregroundStyle(SpaceTheme.onSurfaceVariant)
                                    TextField("58000", text: $avgPriceText)
                                        .keyboardType(.decimalPad)
                                        .font(.system(size: 16, weight: .bold, design: .monospaced))
                                        .padding(14)
                                        .background(SpaceTheme.surfaceLow)
                                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                        .foregroundStyle(SpaceTheme.onSurface)
                                }
                            }
                        }

                        // Save & Delete Actions
                        VStack(spacing: 10) {
                            Button {
                                saveInvestment()
                            } label: {
                                Text(investmentToEdit == nil ? "Guardar inversión" : "Guardar cambios")
                                    .font(.headline)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 50)
                                    .background(SpaceTheme.primary)
                                    .foregroundStyle(SpaceTheme.onPrimary)
                                    .clipShape(Capsule())
                            }
                            .disabled(symbol.trimmingCharacters(in: .whitespaces).isEmpty)

                            if let existing = investmentToEdit {
                                Button(role: .destructive) {
                                    let invId = existing.id
                                    modelContext.delete(existing)
                                    Task { await BackendSyncService.shared.deleteInvestment(id: invId) }
                                    dismiss()
                                } label: {
                                    Label("Eliminar activo", systemImage: "trash")
                                        .font(.subheadline.weight(.semibold))
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 46)
                                        .background(SpaceTheme.negativeRed.opacity(0.14))
                                        .foregroundStyle(SpaceTheme.negativeRed)
                                        .clipShape(Capsule())
                                }
                            }
                        }
                        .padding(.top, 6)
                    }
                    .padding(20)
                }
            }
            .navigationTitle(investmentToEdit == nil ? "Nuevo Activo" : "Editar Activo")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                if let inv = investmentToEdit {
                    symbol = inv.symbol
                    name = inv.name
                    assetType = inv.assetType
                    platform = inv.platform
                    quantityText = String(inv.quantity)
                    avgPriceText = String(inv.averageBuyPriceUSD)
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") { dismiss() }
                        .foregroundStyle(SpaceTheme.onSurfaceVariant)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func saveInvestment() {
        let q = Double(quantityText.replacingOccurrences(of: ",", with: ".")) ?? 0
        let p = Double(avgPriceText.replacingOccurrences(of: ",", with: ".")) ?? 0
        let cleanSymbol = symbol.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)

        guard q > 0, p > 0, !cleanSymbol.isEmpty else { return }

        if let existing = investmentToEdit {
            existing.symbol = cleanSymbol
            existing.name = cleanName.isEmpty ? cleanSymbol : cleanName
            existing.assetTypeRaw = assetType.rawValue
            existing.platform = platform
            existing.quantity = q
            existing.averageBuyPriceUSD = p
            Task { await BackendSyncService.shared.upsertInvestment(existing) }
        } else {
            let inv = Investment(
                symbol: cleanSymbol,
                name: cleanName.isEmpty ? cleanSymbol : cleanName,
                assetType: assetType,
                platform: platform,
                quantity: q,
                averageBuyPriceUSD: p
            )
            modelContext.insert(inv)
            Task { await BackendSyncService.shared.upsertInvestment(inv) }
        }
        dismiss()
    }
}
