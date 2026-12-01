import Foundation

actor PriceService {
    static let shared = PriceService()

    private let cryptoMap: [String: String] = [
        "BTC": "bitcoin",
        "ETH": "ethereum",
        "SOL": "solana",
        "USDT": "tether",
        "USDC": "usd-coin",
        "ADA": "cardano",
        "BNB": "binancecoin"
    ]

    func fetchPriceUSD(symbol: String, type: AssetType) async -> Double? {
        let cleanSymbol = symbol.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        switch type {
        case .crypto:
            return await fetchCryptoPriceUSD(symbol: cleanSymbol)
        case .stock:
            return await fetchStockPriceUSD(symbol: cleanSymbol)
        }
    }

    private func fetchCryptoPriceUSD(symbol: String) async -> Double? {
        let id = cryptoMap[symbol] ?? symbol.lowercased()
        guard let url = URL(string: "https://api.coingecko.com/api/v3/simple/price?ids=\(id)&vs_currencies=usd") else {
            return nil
        }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
               let entry = json[id] as? [String: Any],
               let price = entry["usd"] as? Double {
                return price
            }
        } catch {
            return nil
        }
        return nil
    }

    private func fetchStockPriceUSD(symbol: String) async -> Double? {
        guard let encoded = symbol.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed),
              let url = URL(string: "https://query1.finance.yahoo.com/v8/finance/chart/\(encoded)?interval=1d&range=1d") else {
            return nil
        }
        do {
            var request = URLRequest(url: url)
            request.setValue("Mozilla/5.0", forHTTPHeaderField: "User-Agent")
            let (data, _) = try await URLSession.shared.data(for: request)
            if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
               let chart = json["chart"] as? [String: Any],
               let results = chart["result"] as? [[String: Any]],
               let meta = results.first?["meta"] as? [String: Any],
               let price = meta["regularMarketPrice"] as? Double {
                return price
            }
        } catch {
            return nil
        }
        return nil
    }

    func fetchDolarMEP() async -> Double? {
        guard let url = URL(string: "https://dolarapi.com/v1/dolares/bolsa") else { return nil }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
               let venta = json["venta"] as? Double {
                return venta
            }
        } catch {
            return nil
        }
        return nil
    }

    struct DollarRate: Identifiable, Sendable {
        let id: String
        let name: String
        let buy: Double
        let sell: Double
    }

    func fetchDollarRates() async -> [DollarRate] {
        guard let url = URL(string: "https://dolarapi.com/v1/dolares") else { return [] }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            guard let array = try JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
                return []
            }
            let wanted = ["oficial", "bolsa", "blue", "cripto"]
            return array.compactMap { item in
                guard let casa = item["casa"] as? String,
                      wanted.contains(casa),
                      let nombre = item["nombre"] as? String,
                      let compra = item["compra"] as? Double,
                      let venta = item["venta"] as? Double else {
                    return nil
                }
                let displayName = casa == "bolsa" ? "MEP" : nombre
                return DollarRate(id: casa, name: displayName, buy: compra, sell: venta)
            }
        } catch {
            return []
        }
    }
}
