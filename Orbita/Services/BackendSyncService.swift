import Foundation
import SwiftData

private struct BackendExpensesResponse: Decodable {
    let expenses: [BackendExpenseDTO]
}

private struct BackendExpenseDTO: Decodable {
    let id: String
    let title: String
    let amount: Double
    let currency: String
    let category: String
    let source: String?
    let note: String?
    let date: String
}

private struct BackendInvestmentsResponse: Decodable {
    let investments: [BackendInvestmentDTO]
}

private struct BackendInvestmentDTO: Decodable {
    let id: String
    let symbol: String
    let name: String
    let assetType: String
    let quantity: Double
    let averageBuyPriceUSD: Double
    let lastKnownPriceUSD: Double
}

private struct MPStatusResponse: Decodable {
    let connected: Bool
}

private struct MPAuthURLResponse: Decodable {
    let url: String
}

@MainActor
final class BackendSyncService {
    static let shared = BackendSyncService()

    var baseURLString = "https://orbita-w3y6.onrender.com"

    private func authorizedRequest(url: URL, method: String = "GET") -> URLRequest {
        var req = URLRequest(url: url)
        req.httpMethod = method
        if let token = UserDefaults.standard.string(forKey: "orbita_access_token"), !token.isEmpty {
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        return req
    }

    @discardableResult
    func syncExpenses(into context: ModelContext) async -> Int {
        guard let url = URL(string: "\(baseURLString)/api/expenses") else { return 0 }

        do {
            let req = authorizedRequest(url: url)
            let (data, response) = try await URLSession.shared.data(for: req)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                return 0
            }

            let decoded = try JSONDecoder().decode(BackendExpensesResponse.self, from: data)
            let existingDescriptor = FetchDescriptor<Expense>()
            let existing = (try? context.fetch(existingDescriptor)) ?? []
            let existingRemoteIds = Set(existing.compactMap(\.remoteId))

            let isoFormatter = ISO8601DateFormatter()
            isoFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            let fallbackFormatter = ISO8601DateFormatter()

            var inserted = 0
            for item in decoded.expenses {
                let isIncome = item.category == "Ingreso"
                let txType: TransactionType = isIncome ? .income : .expense

                if let existingItem = existing.first(where: { $0.remoteId == item.id }) {
                    existingItem.typeRaw = txType.rawValue
                    continue
                }

                let currency = CurrencyCode(rawValue: item.currency) ?? .ars
                let category = ExpenseCategory(rawValue: item.category) ?? .other
                let source = ExpenseSource(rawValue: item.source ?? "") ?? .whatsApp
                let parsedDate = isoFormatter.date(from: item.date)
                    ?? fallbackFormatter.date(from: item.date)
                    ?? .now

                let expense = Expense(
                    title: item.title,
                    amount: item.amount,
                    currency: currency,
                    category: category,
                    source: source,
                    type: txType,
                    date: parsedDate,
                    note: item.note ?? "",
                    remoteId: item.id
                )
                context.insert(expense)
                inserted += 1
            }
            try context.save()
            return decoded.expenses.count
        } catch {
            print("[BackendSyncService] Error syncExpenses:", error)
            return -1
        }
    }

    func fetchMercadoPagoStatus() async -> Bool {
        guard let url = URL(string: "\(baseURLString)/api/mercadopago/status") else { return false }
        do {
            let (data, _) = try await URLSession.shared.data(for: authorizedRequest(url: url))
            let decoded = try JSONDecoder().decode(MPStatusResponse.self, from: data)
            return decoded.connected
        } catch {
            return false
        }
    }

    func fetchMercadoPagoAuthURL() async -> URL? {
        guard let url = URL(string: "\(baseURLString)/api/mercadopago/auth-url") else { return nil }
        do {
            let (data, _) = try await URLSession.shared.data(for: authorizedRequest(url: url))
            let decoded = try JSONDecoder().decode(MPAuthURLResponse.self, from: data)
            return URL(string: decoded.url)
        } catch {
            return nil
        }
    }

    func disconnectMercadoPago() async {
        guard let url = URL(string: "\(baseURLString)/api/mercadopago/disconnect") else { return }
        let req = authorizedRequest(url: url, method: "POST")
        _ = try? await URLSession.shared.data(for: req)
    }

    func syncMercadoPago(into context: ModelContext) async -> String {
        guard let url = URL(string: "\(baseURLString)/api/mercadopago/sync") else {
            return "URL inválida"
        }
        let req = authorizedRequest(url: url, method: "POST")
        do {
            let (_, response) = try await URLSession.shared.data(for: req)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                return "Error al sincronizar con Mercado Pago"
            }
            let total = await syncExpenses(into: context)
            if total < 0 {
                return "Error leyendo/guardando los movimientos en el iPhone"
            }
            return "Sincronizado ✓ (\(total) movimientos)"
        } catch {
            return "No se pudo conectar al servidor"
        }
    }

    func linkWhatsApp(phoneNumber: String) async -> Bool {
        guard let url = URL(string: "\(baseURLString)/api/whatsapp/link") else { return false }
        var req = authorizedRequest(url: url, method: "POST")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try? JSONEncoder().encode(["phoneNumber": phoneNumber])
        do {
            let (_, response) = try await URLSession.shared.data(for: req)
            if let http = response as? HTTPURLResponse {
                return (200...299).contains(http.statusCode)
            }
        } catch {}
        return false
    }

    // Cloud Backup: Manual Expenses
    func upsertExpense(_ expense: Expense) async {
        guard let url = URL(string: "\(baseURLString)/api/expenses") else { return }
        let remoteId = expense.remoteId ?? expense.id.uuidString
        expense.remoteId = remoteId

        var req = authorizedRequest(url: url, method: "POST")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let payload: [String: Any] = [
            "id": remoteId,
            "title": expense.title,
            "amount": expense.amount,
            "currency": expense.currencyRaw,
            "category": expense.transactionType == .income ? "Ingreso" : expense.categoryRaw,
            "source": expense.sourceRaw,
            "note": expense.note,
            "date": ISO8601DateFormatter().string(from: expense.date)
        ]
        req.httpBody = try? JSONSerialization.data(withJSONObject: payload)
        _ = try? await URLSession.shared.data(for: req)
    }

    func deleteExpense(remoteId: String?) async {
        guard let remoteId, !remoteId.isEmpty,
              let url = URL(string: "\(baseURLString)/api/expenses/\(remoteId)") else { return }
        let req = authorizedRequest(url: url, method: "DELETE")
        _ = try? await URLSession.shared.data(for: req)
    }

    // Cloud Backup: Investments
    func syncInvestments(into context: ModelContext) async {
        guard let url = URL(string: "\(baseURLString)/api/investments") else { return }
        do {
            let (data, response) = try await URLSession.shared.data(for: authorizedRequest(url: url))
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else { return }
            let decoded = try JSONDecoder().decode(BackendInvestmentsResponse.self, from: data)
            let existing = (try? context.fetch(FetchDescriptor<Investment>())) ?? []
            let existingIds = Set(existing.map { $0.id.uuidString })

            for item in decoded.investments where !existingIds.contains(item.id) {
                let type = AssetType(rawValue: item.assetType) ?? .stock
                let inv = Investment(
                    symbol: item.symbol,
                    name: item.name,
                    assetType: type,
                    quantity: item.quantity,
                    averageBuyPriceUSD: item.averageBuyPriceUSD,
                    lastKnownPriceUSD: item.lastKnownPriceUSD
                )
                if let uuid = UUID(uuidString: item.id) {
                    inv.id = uuid
                }
                context.insert(inv)
            }
            try? context.save()
        } catch {}
    }

    func upsertInvestment(_ inv: Investment) async {
        guard let url = URL(string: "\(baseURLString)/api/investments") else { return }
        var req = authorizedRequest(url: url, method: "POST")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let payload: [String: Any] = [
            "id": inv.id.uuidString,
            "symbol": inv.symbol,
            "name": inv.name,
            "assetType": inv.assetTypeRaw,
            "quantity": inv.quantity,
            "averageBuyPriceUSD": inv.averageBuyPriceUSD,
            "lastKnownPriceUSD": inv.lastKnownPriceUSD,
            "lastUpdated": ISO8601DateFormatter().string(from: inv.lastUpdated)
        ]
        req.httpBody = try? JSONSerialization.data(withJSONObject: payload)
        _ = try? await URLSession.shared.data(for: req)
    }

    func deleteInvestment(id: UUID) async {
        guard let url = URL(string: "\(baseURLString)/api/investments/\(id.uuidString)") else { return }
        let req = authorizedRequest(url: url, method: "DELETE")
        _ = try? await URLSession.shared.data(for: req)
    }
}
