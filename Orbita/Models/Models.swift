import Foundation
import SwiftData

enum CurrencyCode: String, Codable, CaseIterable, Identifiable {
    case ars = "ARS"
    case usd = "USD"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .ars: return "$"
        case .usd: return "US$"
        }
    }
}

enum ExpenseCategory: String, Codable, CaseIterable, Identifiable {
    case food = "Comida"
    case transport = "Transporte"
    case housing = "Hogar"
    case entertainment = "Ocio"
    case health = "Salud"
    case shopping = "Compras"
    case other = "Otros"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .food: return "fork.knife"
        case .transport: return "car.fill"
        case .housing: return "house.fill"
        case .entertainment: return "sparkles"
        case .health: return "heart.fill"
        case .shopping: return "bag.fill"
        case .other: return "circle.grid.2x2.fill"
        }
    }
}

enum ExpenseSource: String, Codable {
    case manual = "Manual"
    case mercadoPago = "Mercado Pago"
    case whatsApp = "WhatsApp"
}

enum TransactionType: String, Codable, CaseIterable, Identifiable {
    case expense = "Gasto"
    case income = "Ingreso"

    var id: String { rawValue }
}

@Model
final class Expense {
    var id: UUID
    var remoteId: String?
    var title: String
    var amount: Double
    var currencyRaw: String
    var categoryRaw: String
    var sourceRaw: String
    var typeRaw: String
    var date: Date
    var note: String
    var isFixed: Bool

    init(
        title: String,
        amount: Double,
        currency: CurrencyCode = .ars,
        category: ExpenseCategory = .other,
        source: ExpenseSource = .manual,
        type: TransactionType = .expense,
        date: Date = .now,
        note: String = "",
        isFixed: Bool = false,
        remoteId: String? = nil
    ) {
        self.id = UUID()
        self.remoteId = remoteId
        self.title = title
        self.amount = amount
        self.currencyRaw = currency.rawValue
        self.categoryRaw = category.rawValue
        self.sourceRaw = source.rawValue
        self.typeRaw = type.rawValue
        self.date = date
        self.note = note
        self.isFixed = isFixed
    }

    var currency: CurrencyCode {
        CurrencyCode(rawValue: currencyRaw) ?? .ars
    }

    var category: ExpenseCategory {
        ExpenseCategory(rawValue: categoryRaw) ?? .other
    }

    var source: ExpenseSource {
        ExpenseSource(rawValue: sourceRaw) ?? .manual
    }

    var transactionType: TransactionType {
        TransactionType(rawValue: typeRaw) ?? .expense
    }
}

enum AssetType: String, Codable, CaseIterable, Identifiable {
    case crypto = "Cripto"
    case stock = "Acción / ETF"

    var id: String { rawValue }
}

@Model
final class Investment {
    var id: UUID
    var symbol: String
    var name: String
    var assetTypeRaw: String
    var platform: String
    var quantity: Double
    var averageBuyPriceUSD: Double
    var lastKnownPriceUSD: Double
    var lastUpdated: Date

    init(
        symbol: String,
        name: String,
        assetType: AssetType,
        platform: String = "Binance",
        quantity: Double,
        averageBuyPriceUSD: Double,
        lastKnownPriceUSD: Double? = nil
    ) {
        self.id = UUID()
        self.symbol = symbol.uppercased()
        self.name = name
        self.assetTypeRaw = assetType.rawValue
        self.platform = platform
        self.quantity = quantity
        self.averageBuyPriceUSD = averageBuyPriceUSD
        self.lastKnownPriceUSD = lastKnownPriceUSD ?? averageBuyPriceUSD
        self.lastUpdated = .now
    }

    var assetType: AssetType {
        AssetType(rawValue: assetTypeRaw) ?? .stock
    }

    var totalInvestedUSD: Double {
        quantity * averageBuyPriceUSD
    }

    var currentValueUSD: Double {
        quantity * lastKnownPriceUSD
    }

    var profitLossUSD: Double {
        currentValueUSD - totalInvestedUSD
    }

    var profitLossPercent: Double {
        guard totalInvestedUSD > 0 else { return 0 }
        return (profitLossUSD / totalInvestedUSD) * 100
    }
}
