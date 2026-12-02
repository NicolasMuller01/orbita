import SwiftUI
import SwiftData
import Charts

private enum ExpenseFilter: Equatable {
    case all
    case expenses
    case incomes
    case fixed
}

struct EarthExpensesView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Expense.date, order: .reverse) private var expenses: [Expense]

    @AppStorage("monthlyBudgetARS") private var monthlyBudgetARS: Double = 500_000
    @AppStorage("orbitaUserName") private var userName: String = "Nico"
    @AppStorage("orbitaPlanetAccent") private var planetAccent: String = "tierra"

    @State private var showingAddExpense = false
    @State private var initialAddType: TransactionType = .expense
    @State private var showingBudgetSheet = false
    @State private var showingCustomizeSheet = false
    @State private var showCategoryChart = false
    @State private var editingExpense: Expense? = nil
    @State private var selectedFilter: ExpenseFilter = .all
    @State private var selectedMonth: Date = .now
    @State private var dollarRates: [PriceService.DollarRate] = []

    private var activeAccent: Color {
        switch planetAccent {
        case "marte": return SpaceTheme.marsRed
        case "saturno": return SpaceTheme.tertiary
        case "neptuno": return SpaceTheme.mint
        default: return SpaceTheme.primaryContainer
        }
    }

    private var currentMonthItems: [Expense] {
        let cal = Calendar.current
        return expenses.filter {
            cal.isDate($0.date, equalTo: selectedMonth, toGranularity: .month) || $0.isFixed
        }
    }

    private var filteredExpenses: [Expense] {
        switch selectedFilter {
        case .all: return currentMonthItems
        case .expenses: return currentMonthItems.filter { $0.transactionType == .expense }
        case .incomes: return currentMonthItems.filter { $0.transactionType == .income }
        case .fixed: return currentMonthItems.filter { $0.isFixed }
        }
    }

    private var monthSpentARS: Double {
        currentMonthItems
            .filter { $0.currency == .ars && $0.transactionType == .expense }
            .reduce(0) { $0 + $1.amount }
    }

    private var monthIncomeARS: Double {
        currentMonthItems
            .filter { $0.currency == .ars && $0.transactionType == .income }
            .reduce(0) { $0 + $1.amount }
    }

    private var fixedTotalARS: Double {
        expenses
            .filter { $0.isFixed && $0.currency == .ars && $0.transactionType == .expense }
            .reduce(0) { $0 + $1.amount }
    }

    private var remainingARS: Double {
        monthlyBudgetARS - monthSpentARS
    }

    private var budgetProgress: Double {
        guard monthlyBudgetARS > 0 else { return 0 }
        return min(max(monthSpentARS / monthlyBudgetARS, 0), 1)
    }

    private var categoryTotals: [(category: ExpenseCategory, total: Double)] {
        let onlyExpenses = filteredExpenses.filter { $0.transactionType == .expense }
        let grouped = Dictionary(grouping: onlyExpenses, by: \.category)
        return grouped.map { (category: $0.key, total: $0.value.reduce(0) { $0 + $1.amount }) }
            .sorted { $0.total > $1.total }
    }

    private var currentMonthName: String {
        selectedMonth.formatted(.dateTime.month(.wide).year()).capitalized
    }

    private func changeMonth(by value: Int) {
        if let updated = Calendar.current.date(byAdding: .month, value: value, to: selectedMonth) {
            withAnimation(.easeInOut(duration: 0.2)) {
                selectedMonth = updated
            }
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                SpaceBackground(accent: activeAccent)

                ScrollView {
                    VStack(spacing: 16) {
                        // Top Greeting Bar with Animated Planet Badge
                        HStack {
                            Button {
                                showingCustomizeSheet = true
                            } label: {
                                HStack(spacing: 10) {
                                    OrbitalPlanetBadge(
                                        color: activeAccent,
                                        systemImage: "globe.americas.fill",
                                        hasRing: planetAccent == "saturno"
                                    )
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Hola, \(userName)")
                                            .font(.headline)
                                            .foregroundStyle(SpaceTheme.onSurface)
                                        HStack(spacing: 5) {
                                            Circle().fill(activeAccent).frame(width: 6, height: 6)
                                            Text("Personalizar órbita")
                                                .font(.system(size: 11, weight: .medium, design: .monospaced))
                                                .foregroundStyle(SpaceTheme.onSurfaceVariant)
                                        }
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                            Spacer()
                            Button {
                                initialAddType = .expense
                                showingAddExpense = true
                            } label: {
                                Image(systemName: "plus")
                                    .font(.headline.bold())
                                    .frame(width: 40, height: 40)
                                    .background(SpaceTheme.surfaceHigh)
                                    .foregroundStyle(SpaceTheme.primary)
                                    .clipShape(Circle())
                                    .shadow(color: activeAccent.opacity(0.25), radius: 10)
                            }
                        }

                        // Minimal Hero Summary Card
                        VStack(alignment: .leading, spacing: 14) {
                            HStack {
                                HStack(spacing: 8) {
                                    Button { changeMonth(by: -1) } label: {
                                        Image(systemName: "chevron.left")
                                            .font(.caption.bold())
                                            .frame(width: 28, height: 28)
                                            .background(SpaceTheme.surfaceHigh)
                                            .foregroundStyle(SpaceTheme.onSurfaceVariant)
                                            .clipShape(Circle())
                                    }
                                    Text(currentMonthName)
                                        .font(.system(size: 13, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(SpaceTheme.onSurface)
                                    Button { changeMonth(by: 1) } label: {
                                        Image(systemName: "chevron.right")
                                            .font(.caption.bold())
                                            .frame(width: 28, height: 28)
                                            .background(SpaceTheme.surfaceHigh)
                                            .foregroundStyle(SpaceTheme.onSurfaceVariant)
                                            .clipShape(Circle())
                                    }
                                }
                                Spacer()
                                Button {
                                    showingBudgetSheet = true
                                } label: {
                                    Text("Tope")
                                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .background(SpaceTheme.surfaceHigh)
                                        .foregroundStyle(SpaceTheme.primary)
                                        .clipShape(Capsule())
                                }
                            }

                            VStack(alignment: .leading, spacing: 4) {
                                Text("DISPONIBLE")
                                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                                    .foregroundStyle(SpaceTheme.onSurfaceVariant)
                                Text(remainingARS, format: .currency(code: "ARS"))
                                    .font(.system(size: 36, weight: .bold, design: .rounded))
                                    .foregroundStyle(SpaceTheme.onSurface)
                                    .minimumScaleFactor(0.65)
                                    .lineLimit(1)
                            }

                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule()
                                        .fill(SpaceTheme.surfaceHighest)
                                        .frame(height: 6)
                                    Capsule()
                                        .fill(
                                            LinearGradient(
                                                colors: [SpaceTheme.primaryContainer, SpaceTheme.tertiary, SpaceTheme.secondary],
                                                startPoint: .leading,
                                                endPoint: .trailing
                                            )
                                        )
                                        .frame(width: geo.size.width * budgetProgress, height: 6)
                                }
                            }
                            .frame(height: 6)

                            // Compact Ingresos / Gastos / Fijos row
                            HStack {
                                Text("+\(monthIncomeARS, format: .currency(code: "ARS"))")
                                    .foregroundStyle(SpaceTheme.primary)
                                Spacer()
                                Text("-\(monthSpentARS, format: .currency(code: "ARS"))")
                                    .foregroundStyle(SpaceTheme.secondary)
                                Spacer()
                                Text("Fijos \(fixedTotalARS, format: .currency(code: "ARS"))")
                                    .foregroundStyle(SpaceTheme.onSurfaceVariant)
                            }
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        }
                        .spaceCard(accentGlow: activeAccent)

                        // Ultra-compact 1-line Dollar Ticker
                        if !dollarRates.isEmpty {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(dollarRates) { rate in
                                        HStack(spacing: 5) {
                                            Text(rate.name)
                                                .foregroundStyle(SpaceTheme.onSurfaceVariant)
                                            Text("$\(Int(rate.sell))")
                                                .foregroundStyle(SpaceTheme.onSurface)
                                                .fontWeight(.semibold)
                                        }
                                        .font(.system(size: 11, design: .monospaced))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(SpaceTheme.surfaceLow)
                                        .clipShape(Capsule())
                                    }
                                }
                            }
                        }

                        // Optional Collapsible Donut Chart
                        if showCategoryChart && !categoryTotals.isEmpty {
                            VStack(alignment: .leading, spacing: 14) {
                                HStack(spacing: 16) {
                                    ZStack {
                                        Chart(categoryTotals, id: \.category) { item in
                                            SectorMark(
                                                angle: .value("Monto", item.total),
                                                innerRadius: .ratio(0.66),
                                                angularInset: 2
                                            )
                                            .foregroundStyle(SpaceTheme.categoryColor(for: item.category))
                                            .cornerRadius(4)
                                        }
                                        .frame(width: 105, height: 105)

                                        Text("\(Int(budgetProgress * 100))%")
                                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                                            .foregroundStyle(SpaceTheme.onSurface)
                                    }

                                    VStack(spacing: 7) {
                                        ForEach(categoryTotals.prefix(4), id: \.category) { item in
                                            HStack {
                                                Circle()
                                                    .fill(SpaceTheme.categoryColor(for: item.category))
                                                    .frame(width: 7, height: 7)
                                                Text(item.category.rawValue)
                                                    .font(.caption)
                                                    .foregroundStyle(SpaceTheme.onSurface)
                                                    .lineLimit(1)
                                                Spacer()
                                                Text(item.total, format: .currency(code: "ARS"))
                                                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                                    .foregroundStyle(SpaceTheme.onSurfaceVariant)
                                            }
                                        }
                                    }
                                }
                            }
                            .spaceCard()
                        }

                        // Horizontal Capsule Filter Pills + Chart toggle
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                FilterPill(title: "Todos", isSelected: selectedFilter == .all) { selectedFilter = .all }
                                FilterPill(title: "Gastos", isSelected: selectedFilter == .expenses) { selectedFilter = .expenses }
                                FilterPill(title: "Ingresos", isSelected: selectedFilter == .incomes) { selectedFilter = .incomes }
                                FilterPill(title: "Fijos", isSelected: selectedFilter == .fixed) { selectedFilter = .fixed }
                                if !categoryTotals.isEmpty {
                                    FilterPill(title: showCategoryChart ? "Ocultar gráfico" : "Gráfico", isSelected: showCategoryChart) {
                                        withAnimation(.easeInOut(duration: 0.2)) {
                                            showCategoryChart.toggle()
                                        }
                                    }
                                }
                            }
                        }

                        // Transaction List
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Movimientos Recientes")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(SpaceTheme.onSurface)

                            if filteredExpenses.isEmpty {
                                VStack(spacing: 10) {
                                    Image(systemName: "tray")
                                        .font(.title2)
                                        .foregroundStyle(SpaceTheme.outline)
                                    Text("No hay movimientos en este mes")
                                        .font(.caption)
                                        .foregroundStyle(SpaceTheme.onSurfaceVariant)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 30)
                                .spaceCard(cornerRadius: 18)
                            } else {
                                ForEach(filteredExpenses) { expense in
                                    Button {
                                        editingExpense = expense
                                    } label: {
                                        ExpenseRow(expense: expense)
                                    }
                                    .buttonStyle(.plain)
                                    .contextMenu {
                                        Button { editingExpense = expense } label: {
                                            Label("Editar", systemImage: "pencil")
                                        }
                                        Button(role: .destructive) { modelContext.delete(expense) } label: {
                                            Label("Eliminar", systemImage: "trash")
                                        }
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 10)
                    .padding(.bottom, 96)
                }
                .refreshable {
                    await BackendSyncService.shared.syncExpenses(into: modelContext)
                    dollarRates = await PriceService.shared.fetchDollarRates()
                }
            }
            .task {
                await BackendSyncService.shared.syncExpenses(into: modelContext)
                dollarRates = await PriceService.shared.fetchDollarRates()
            }
            .sheet(isPresented: $showingAddExpense) {
                ExpenseEditorSheet(expenseToEdit: nil, defaultType: initialAddType)
            }
            .sheet(item: $editingExpense) { item in
                ExpenseEditorSheet(expenseToEdit: item, defaultType: item.transactionType)
            }
            .sheet(isPresented: $showingBudgetSheet) {
                EditBudgetSheet(budget: $monthlyBudgetARS)
            }
            .sheet(isPresented: $showingCustomizeSheet) {
                CustomizeOrbitaSheet(
                    userName: $userName,
                    monthlyBudget: $monthlyBudgetARS,
                    planetAccent: $planetAccent
                )
            }
        }
    }
}

private struct FilterPill: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if isSelected {
                    Circle().fill(SpaceTheme.primary).frame(width: 6, height: 6)
                }
                Text(title)
                    .font(.system(size: 13, weight: .medium, design: .monospaced))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(isSelected ? SpaceTheme.surfaceHigh : SpaceTheme.surfaceLow)
            .foregroundStyle(isSelected ? SpaceTheme.primary : SpaceTheme.onSurfaceVariant)
            .clipShape(Capsule())
            .shadow(color: isSelected ? SpaceTheme.primaryContainer.opacity(0.22) : .clear, radius: 8)
        }
    }
}

private struct ExpenseRow: View {
    let expense: Expense

    private var isIncome: Bool {
        expense.transactionType == .income
    }

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(SpaceTheme.surfaceHigh)
                    .frame(width: 40, height: 40)
                Image(systemName: isIncome ? "sparkles" : expense.category.icon)
                    .font(.subheadline)
                    .foregroundStyle(isIncome ? SpaceTheme.primary : SpaceTheme.categoryColor(for: expense.category))
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(expense.title)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(SpaceTheme.onSurface)
                        .lineLimit(1)
                    if expense.isFixed {
                        Text("Fijo")
                            .font(.system(size: 10, weight: .medium, design: .monospaced))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(SpaceTheme.primary.opacity(0.15))
                            .foregroundStyle(SpaceTheme.primary)
                            .clipShape(Capsule())
                    }
                }
                Text("\(isIncome ? "Ingreso" : expense.category.rawValue) · \(expense.source.rawValue)")
                    .font(.caption)
                    .foregroundStyle(SpaceTheme.onSurfaceVariant)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 3) {
                Text("\(isIncome ? "+" : "-")\(expense.amount, format: .currency(code: expense.currency.rawValue))")
                    .font(.system(size: 14, weight: .semibold, design: .monospaced))
                    .foregroundStyle(isIncome ? SpaceTheme.primary : SpaceTheme.secondary)
                Text(expense.date, style: .date)
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(SpaceTheme.outline)
            }
        }
        .padding(14)
        .background(SpaceTheme.surfaceLow.opacity(0.9))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.white.opacity(0.05), lineWidth: 1)
        )
    }
}

private struct EditBudgetSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var budget: Double
    @State private var budgetText: String = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Presupuesto mensual (ARS)") {
                    TextField("Ej: 500000", text: $budgetText)
                        .keyboardType(.decimalPad)
                }
            }
            .navigationTitle("Editar Presupuesto")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                budgetText = String(format: "%.0f", budget)
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        if let value = Double(budgetText.replacingOccurrences(of: ",", with: ".")), value > 0 {
                            budget = value
                            dismiss()
                        }
                    }
                }
            }
        }
    }
}

private struct ExpenseEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let expenseToEdit: Expense?
    var defaultType: TransactionType = .expense

    @State private var title = ""
    @State private var amountText = ""
    @State private var currency: CurrencyCode = .ars
    @State private var type: TransactionType = .expense
    @State private var category: ExpenseCategory = .food
    @State private var date: Date = .now
    @State private var isFixed = false
    @State private var note = ""

    var body: some View {
        NavigationStack {
            ZStack {
                SpaceTheme.background.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        // Visual Gasto vs Ingreso Selector
                        HStack(spacing: 12) {
                            TypeToggleCard(
                                title: "Gasto",
                                icon: "arrow.up.right",
                                color: SpaceTheme.secondary,
                                isSelected: type == .expense
                            ) {
                                withAnimation(.easeInOut(duration: 0.18)) { type = .expense }
                            }

                            TypeToggleCard(
                                title: "Ingreso",
                                icon: "arrow.down.left",
                                color: SpaceTheme.primary,
                                isSelected: type == .income
                            ) {
                                withAnimation(.easeInOut(duration: 0.18)) { type = .income }
                            }
                        }

                        // Hero Amount Input + Currency Pills
                        VStack(spacing: 12) {
                            HStack(spacing: 8) {
                                ForEach(CurrencyCode.allCases) { code in
                                    Button {
                                        currency = code
                                    } label: {
                                        Text(code.rawValue)
                                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                                            .padding(.horizontal, 16)
                                            .padding(.vertical, 6)
                                            .background(currency == code ? SpaceTheme.primary : SpaceTheme.surfaceContainer)
                                            .foregroundStyle(currency == code ? SpaceTheme.onPrimary : SpaceTheme.onSurfaceVariant)
                                            .clipShape(Capsule())
                                    }
                                }
                            }

                            TextField("0", text: $amountText)
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.center)
                                .font(.system(size: 42, weight: .bold, design: .rounded))
                                .foregroundStyle(type == .income ? SpaceTheme.primary : SpaceTheme.onSurface)
                                .padding(.vertical, 8)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(16)
                        .background(SpaceTheme.surfaceLow)
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

                        // Title Input
                        TextField(type == .income ? "Ej: Sueldo, Freelance, Venta" : "Ej: Café, Alquiler, Supermercado", text: $title)
                            .font(.subheadline)
                            .padding(14)
                            .background(SpaceTheme.surfaceLow)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .foregroundStyle(SpaceTheme.onSurface)

                        // Visual Category Icon Grid (only for Gasto)
                        if type == .expense {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("CATEGORÍA")
                                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(SpaceTheme.onSurfaceVariant)

                                LazyVGrid(columns: [GridItem(.adaptive(minimum: 84), spacing: 10)], spacing: 10) {
                                    ForEach(ExpenseCategory.allCases) { cat in
                                        let isSelected = category == cat
                                        let catColor = SpaceTheme.categoryColor(for: cat)
                                        Button {
                                            category = cat
                                        } label: {
                                            VStack(spacing: 6) {
                                                Image(systemName: cat.icon)
                                                    .font(.title3)
                                                    .foregroundStyle(isSelected ? SpaceTheme.background : catColor)
                                                Text(cat.rawValue)
                                                    .font(.caption2.bold())
                                                    .foregroundStyle(isSelected ? SpaceTheme.background : SpaceTheme.onSurface)
                                                    .lineLimit(1)
                                            }
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 12)
                                            .background(isSelected ? catColor : SpaceTheme.surfaceContainer)
                                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                                    .stroke(isSelected ? catColor : Color.white.opacity(0.06), lineWidth: 1)
                                            )
                                        }
                                    }
                                }
                            }
                        }

                        // Date, Fixed Toggle & Note
                        VStack(spacing: 12) {
                            DatePicker("Fecha", selection: $date, displayedComponents: .date)
                                .font(.subheadline)
                                .foregroundStyle(SpaceTheme.onSurface)
                                .tint(SpaceTheme.primary)

                            if type == .expense {
                                Divider().overlay(Color.white.opacity(0.08))
                                Toggle("Gasto fijo mensual", isOn: $isFixed)
                                    .font(.subheadline)
                                    .foregroundStyle(SpaceTheme.onSurface)
                                    .tint(SpaceTheme.primary)
                            }

                            Divider().overlay(Color.white.opacity(0.08))
                            TextField("Nota opcional...", text: $note)
                                .font(.subheadline)
                                .foregroundStyle(SpaceTheme.onSurface)
                        }
                        .padding(14)
                        .background(SpaceTheme.surfaceLow)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                        // Save & Delete Actions
                        VStack(spacing: 10) {
                            Button {
                                saveExpense()
                            } label: {
                                Text(expenseToEdit == nil ? "Guardar movimiento" : "Guardar cambios")
                                    .font(.headline)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 50)
                                    .background(type == .income ? SpaceTheme.primary : SpaceTheme.secondary)
                                    .foregroundStyle(SpaceTheme.background)
                                    .clipShape(Capsule())
                            }
                            .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty || Double(amountText.replacingOccurrences(of: ",", with: ".")) == nil)

                            if let existing = expenseToEdit {
                                Button(role: .destructive) {
                                    let rid = existing.remoteId ?? existing.id.uuidString
                                    modelContext.delete(existing)
                                    Task { await BackendSyncService.shared.deleteExpense(remoteId: rid) }
                                    dismiss()
                                } label: {
                                    Label("Eliminar movimiento", systemImage: "trash")
                                        .font(.subheadline.weight(.semibold))
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 46)
                                        .background(SpaceTheme.negativeRed.opacity(0.14))
                                        .foregroundStyle(SpaceTheme.negativeRed)
                                        .clipShape(Capsule())
                                }
                            }
                        }
                        .padding(.top, 4)
                    }
                    .padding(20)
                }
            }
            .navigationTitle(expenseToEdit == nil ? "Nuevo Movimiento" : "Editar Movimiento")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                if let e = expenseToEdit {
                    title = e.title
                    amountText = String(format: "%.2f", e.amount)
                    currency = e.currency
                    type = e.transactionType
                    category = e.category
                    date = e.date
                    isFixed = e.isFixed
                    note = e.note
                } else {
                    type = defaultType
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

    private func saveExpense() {
        let normalized = amountText.replacingOccurrences(of: ",", with: ".")
        guard let amount = Double(normalized),
              !title.trimmingCharacters(in: .whitespaces).isEmpty else { return }

        if let existing = expenseToEdit {
            existing.title = title
            existing.amount = amount
            existing.currencyRaw = currency.rawValue
            existing.typeRaw = type.rawValue
            existing.categoryRaw = category.rawValue
            existing.date = date
            existing.isFixed = type == .expense ? isFixed : false
            existing.note = note
            Task { await BackendSyncService.shared.upsertExpense(existing) }
        } else {
            let expense = Expense(
                title: title,
                amount: amount,
                currency: currency,
                category: category,
                type: type,
                date: date,
                note: note,
                isFixed: type == .expense ? isFixed : false
            )
            modelContext.insert(expense)
            Task { await BackendSyncService.shared.upsertExpense(expense) }
        }
        dismiss()
    }
}

private struct TypeToggleCard: View {
    let title: String
    let icon: String
    let color: Color
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.subheadline.bold())
                    .frame(width: 30, height: 30)
                    .background(isSelected ? SpaceTheme.background.opacity(0.20) : color.opacity(0.18))
                    .foregroundStyle(isSelected ? SpaceTheme.background : color)
                    .clipShape(Circle())
                Text(title)
                    .font(.subheadline.bold())
                    .foregroundStyle(isSelected ? SpaceTheme.background : SpaceTheme.onSurface)
                Spacer()
            }
            .padding(10)
            .background(isSelected ? color : SpaceTheme.surfaceContainer)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(isSelected ? color : Color.white.opacity(0.06), lineWidth: 1)
            )
        }
    }
}

private struct CustomizeOrbitaSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var userName: String
    @Binding var monthlyBudget: Double
    @Binding var planetAccent: String

    @State private var budgetText = ""

    private let planets: [(id: String, name: String, color: Color)] = [
        ("tierra", "Tierra · Azul", SpaceTheme.primaryContainer),
        ("marte", "Marte · Rojo", SpaceTheme.marsRed),
        ("saturno", "Saturno · Dorado", SpaceTheme.tertiary),
        ("neptuno", "Neptuno · Menta", SpaceTheme.mint)
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section("Tu perfil") {
                    TextField("Tu nombre", text: $userName)
                    TextField("Presupuesto mensual (ARS)", text: $budgetText)
                        .keyboardType(.decimalPad)
                }

                Section("Planeta de tu órbita") {
                    ForEach(planets, id: \.id) { planet in
                        Button {
                            planetAccent = planet.id
                        } label: {
                            HStack {
                                Circle().fill(planet.color).frame(width: 14, height: 14)
                                Text(planet.name)
                                    .foregroundStyle(.primary)
                                Spacer()
                                if planetAccent == planet.id {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(planet.color)
                                }
                            }
                        }
                    }
                }

                Section {
                    Button(role: .destructive) {
                        dismiss()
                        AuthService.shared.signOut()
                    } label: {
                        Label("Cerrar sesión", systemImage: "rectangle.portrait.and.arrow.right")
                    }
                }
            }
            .navigationTitle("Personalizar Órbita")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                budgetText = String(format: "%.0f", monthlyBudget)
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Listo") {
                        if let val = Double(budgetText.replacingOccurrences(of: ",", with: ".")), val > 0 {
                            monthlyBudget = val
                        }
                        dismiss()
                    }
                }
            }
        }
    }
}
