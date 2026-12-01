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

    @State private var showingAddExpense = false
    @State private var showingBudgetSheet = false
    @State private var editingExpense: Expense? = nil
    @State private var selectedFilter: ExpenseFilter = .all
    @State private var selectedMonth: Date = .now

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
                SpaceBackground(accent: SpaceTheme.earthBlue)

                ScrollView {
                    VStack(spacing: 18) {
                        PlanetHeader(
                            title: "Movimientos",
                            subtitle: "Gastos, ingresos y presupuesto",
                            color: SpaceTheme.earthBlue,
                            systemImage: "globe.americas.fill"
                        )

                        // Monthly Summary Card
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                HStack(spacing: 10) {
                                    Button {
                                        changeMonth(by: -1)
                                    } label: {
                                        Image(systemName: "chevron.left.circle.fill")
                                            .font(.title3)
                                            .foregroundStyle(.white.opacity(0.75))
                                    }

                                    Text(currentMonthName)
                                        .font(.headline)
                                        .foregroundStyle(.white)
                                        .frame(minWidth: 120)

                                    Button {
                                        changeMonth(by: 1)
                                    } label: {
                                        Image(systemName: "chevron.right.circle.fill")
                                            .font(.title3)
                                            .foregroundStyle(.white.opacity(0.75))
                                    }
                                }
                                Spacer()
                                Button {
                                    showingBudgetSheet = true
                                } label: {
                                    Label("Presupuesto", systemImage: "pencil")
                                        .font(.caption.weight(.semibold))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .background(Color.white.opacity(0.10))
                                        .foregroundStyle(.white)
                                        .clipShape(Capsule())
                                }
                            }

                            VStack(alignment: .leading, spacing: 4) {
                                Text("Te queda disponible")
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.65))
                                Text(remainingARS, format: .currency(code: "ARS"))
                                    .font(.system(size: 30, weight: .bold, design: .rounded))
                                    .foregroundStyle(remainingARS >= 0 ? SpaceTheme.positiveGreen : SpaceTheme.negativeRed)
                                    .minimumScaleFactor(0.7)
                                    .lineLimit(1)
                            }

                            // Progress bar
                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule()
                                        .fill(Color.white.opacity(0.10))
                                        .frame(height: 8)
                                    Capsule()
                                        .fill(progressColor)
                                        .frame(width: geo.size.width * budgetProgress, height: 8)
                                }
                            }
                            .frame(height: 8)

                            HStack {
                                Label("Fijos: \(fixedTotalARS, format: .currency(code: "ARS"))", systemImage: "repeat")
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.75))
                                Spacer()
                                Text("Tope: \(monthlyBudgetARS, format: .currency(code: "ARS"))")
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.55))
                            }
                        }
                        .spaceCard(accentGlow: SpaceTheme.earthBlue)

                        // Ingresos vs Gastos del mes
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 6) {
                                Label("Ingresos", systemImage: "arrow.down.left.circle.fill")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(SpaceTheme.positiveGreen)
                                Text(monthIncomeARS, format: .currency(code: "ARS"))
                                    .font(.title3.bold())
                                    .foregroundStyle(SpaceTheme.positiveGreen)
                                    .minimumScaleFactor(0.7)
                                    .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .spaceCard(accentGlow: SpaceTheme.positiveGreen)

                            VStack(alignment: .leading, spacing: 6) {
                                Label("Gastos", systemImage: "arrow.up.right.circle.fill")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(SpaceTheme.negativeRed)
                                Text(monthSpentARS, format: .currency(code: "ARS"))
                                    .font(.title3.bold())
                                    .foregroundStyle(.white)
                                    .minimumScaleFactor(0.7)
                                    .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .spaceCard(accentGlow: SpaceTheme.negativeRed)
                        }

                        // Category Chart
                        if !categoryTotals.isEmpty {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Gastos por categoría")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.white)

                                Chart(categoryTotals, id: \.category) { item in
                                    SectorMark(
                                        angle: .value("Monto", item.total),
                                        innerRadius: .ratio(0.62),
                                        angularInset: 2
                                    )
                                    .foregroundStyle(by: .value("Categoría", item.category.rawValue))
                                    .cornerRadius(4)
                                }
                                .frame(height: 170)
                                .chartLegend(position: .trailing, alignment: .center)
                            }
                            .spaceCard()
                        }

                        // Filter Pills
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                FilterPill(title: "Todos", isSelected: selectedFilter == .all) {
                                    selectedFilter = .all
                                }
                                FilterPill(title: "Gastos", isSelected: selectedFilter == .expenses) {
                                    selectedFilter = .expenses
                                }
                                FilterPill(title: "Ingresos", isSelected: selectedFilter == .incomes) {
                                    selectedFilter = .incomes
                                }
                                FilterPill(title: "Fijos", isSelected: selectedFilter == .fixed) {
                                    selectedFilter = .fixed
                                }
                            }
                        }

                        // List
                        if filteredExpenses.isEmpty {
                            VStack(spacing: 10) {
                                Image(systemName: "tray")
                                    .font(.largeTitle)
                                    .foregroundStyle(.white.opacity(0.4))
                                Text("No hay movimientos en esta vista")
                                    .font(.subheadline)
                                    .foregroundStyle(.white.opacity(0.65))
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 40)
                            .spaceCard()
                        } else {
                            VStack(spacing: 10) {
                                ForEach(filteredExpenses) { expense in
                                    Button {
                                        editingExpense = expense
                                    } label: {
                                        ExpenseRow(expense: expense)
                                    }
                                    .buttonStyle(.plain)
                                    .contextMenu {
                                        Button {
                                            editingExpense = expense
                                        } label: {
                                            Label("Editar", systemImage: "pencil")
                                        }
                                        Button(role: .destructive) {
                                            modelContext.delete(expense)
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
                    await BackendSyncService.shared.syncExpenses(into: modelContext)
                }
            }
            .task {
                await BackendSyncService.shared.syncExpenses(into: modelContext)
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        AuthService.shared.signOut()
                    } label: {
                        Image(systemName: "rectangle.portrait.and.arrow.right")
                            .foregroundStyle(.white.opacity(0.75))
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingAddExpense = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                            .foregroundStyle(SpaceTheme.earthBlue)
                    }
                }
            }
            .sheet(isPresented: $showingAddExpense) {
                ExpenseEditorSheet(expenseToEdit: nil)
            }
            .sheet(item: $editingExpense) { item in
                ExpenseEditorSheet(expenseToEdit: item)
            }
            .sheet(isPresented: $showingBudgetSheet) {
                EditBudgetSheet(budget: $monthlyBudgetARS)
            }
        }
    }

    private var progressColor: Color {
        if budgetProgress >= 1.0 { return SpaceTheme.negativeRed }
        if budgetProgress >= 0.8 { return SpaceTheme.saturnGold }
        return SpaceTheme.earthBlue
    }
}

private struct FilterPill: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(isSelected ? SpaceTheme.earthBlue : Color.white.opacity(0.08))
                .foregroundStyle(.white)
                .clipShape(Capsule())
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
                    .fill((isIncome ? SpaceTheme.positiveGreen : SpaceTheme.negativeRed).opacity(0.18))
                    .frame(width: 40, height: 40)
                Image(systemName: isIncome ? "arrow.down.left" : expense.category.icon)
                    .foregroundStyle(isIncome ? SpaceTheme.positiveGreen : SpaceTheme.earthBlue)
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(expense.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                    if expense.isFixed {
                        Text("Fijo")
                            .font(.caption2.bold())
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(SpaceTheme.nebulaPurple.opacity(0.35))
                            .foregroundStyle(.white)
                            .clipShape(Capsule())
                    }
                }
                HStack(spacing: 6) {
                    Text(isIncome ? "Ingreso" : expense.category.rawValue)
                    Text("·")
                    Text(expense.source.rawValue)
                }
                .font(.caption)
                .foregroundStyle(.white.opacity(0.55))
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 3) {
                Text("\(isIncome ? "+" : "-")\(expense.amount, format: .currency(code: expense.currency.rawValue))")
                    .font(.subheadline.bold())
                    .foregroundStyle(isIncome ? SpaceTheme.positiveGreen : SpaceTheme.negativeRed)
                Text(expense.date, style: .date)
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.5))
            }
        }
        .spaceCard(cornerRadius: 16)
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

    @State private var title = ""
    @State private var amountText = ""
    @State private var currency: CurrencyCode = .ars
    @State private var type: TransactionType = .expense
    @State private var category: ExpenseCategory = .food
    @State private var isFixed = false
    @State private var note = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Tipo de movimiento") {
                    Picker("Tipo", selection: $type) {
                        ForEach(TransactionType.allCases) { item in
                            Text(item.rawValue).tag(item)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("Detalle") {
                    TextField("Ej: Sueldo, Café, Alquiler", text: $title)
                    TextField("Monto", text: $amountText)
                        .keyboardType(.decimalPad)
                    Picker("Moneda", selection: $currency) {
                        ForEach(CurrencyCode.allCases) { code in
                            Text(code.rawValue).tag(code)
                        }
                    }
                    .pickerStyle(.segmented)
                    if type == .expense {
                        Picker("Categoría", selection: $category) {
                            ForEach(ExpenseCategory.allCases) { cat in
                                Label(cat.rawValue, systemImage: cat.icon).tag(cat)
                            }
                        }
                        Toggle("Gasto fijo mensual", isOn: $isFixed)
                    }
                }

                Section("Nota (opcional)") {
                    TextField("Algún detalle extra", text: $note)
                }

                if let existing = expenseToEdit {
                    Section {
                        Button(role: .destructive) {
                            modelContext.delete(existing)
                            dismiss()
                        } label: {
                            Label("Eliminar movimiento", systemImage: "trash")
                        }
                    }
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
                    isFixed = e.isFixed
                    note = e.note
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        let normalized = amountText.replacingOccurrences(of: ",", with: ".")
                        guard let amount = Double(normalized),
                              !title.trimmingCharacters(in: .whitespaces).isEmpty else { return }

                        if let existing = expenseToEdit {
                            existing.title = title
                            existing.amount = amount
                            existing.currencyRaw = currency.rawValue
                            existing.typeRaw = type.rawValue
                            existing.categoryRaw = category.rawValue
                            existing.isFixed = type == .expense ? isFixed : false
                            existing.note = note
                        } else {
                            let expense = Expense(
                                title: title,
                                amount: amount,
                                currency: currency,
                                category: category,
                                type: type,
                                note: note,
                                isFixed: type == .expense ? isFixed : false
                            )
                            modelContext.insert(expense)
                        }
                        dismiss()
                    }
                    .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty || Double(amountText.replacingOccurrences(of: ",", with: ".")) == nil)
                }
            }
        }
    }
}
