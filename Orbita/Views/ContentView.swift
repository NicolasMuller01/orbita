import SwiftUI

struct ContentView: View {
    @ObservedObject private var auth = AuthService.shared
    @State private var selectedTab = 0

    var body: some View {
        Group {
            if auth.isSignedIn {
                TabView(selection: $selectedTab) {
                    EarthExpensesView()
                        .tabItem {
                            Label("Gastos", systemImage: "globe.americas.fill")
                        }
                        .tag(0)

                    MarsInvestmentsView()
                        .tabItem {
                            Label("Inversiones", systemImage: "chart.line.uptrend.xyaxis")
                        }
                        .tag(1)

                    SaturnWalletsView()
                        .tabItem {
                            Label("Billeteras", systemImage: "creditcard.fill")
                        }
                        .tag(2)

                    SatelliteWhatsAppView()
                        .tabItem {
                            Label("WhatsApp", systemImage: "message.fill")
                        }
                        .tag(3)
                }
                .tint(SpaceTheme.earthBlue)
            } else {
                LoginView()
            }
        }
        .preferredColorScheme(.dark)
    }
}
