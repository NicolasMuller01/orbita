import SwiftUI

struct ContentView: View {
    @ObservedObject private var auth = AuthService.shared
    @State private var selectedTab = 0

    var body: some View {
        Group {
            if auth.isSignedIn {
                ZStack(alignment: .bottom) {
                    Group {
                        switch selectedTab {
                        case 0: EarthExpensesView()
                        case 1: MarsInvestmentsView()
                        case 2: SaturnWalletsView()
                        default: SatelliteWhatsAppView()
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                    // Floating Stitch Pill Navigation Bar
                    HStack(spacing: 4) {
                        FloatingTabItem(icon: "creditcard.fill", title: "Gastos", isSelected: selectedTab == 0) {
                            selectedTab = 0
                        }
                        FloatingTabItem(icon: "chart.xyaxis.line", title: "Invertir", isSelected: selectedTab == 1) {
                            selectedTab = 1
                        }
                        FloatingTabItem(icon: "wallet.bifold.fill", title: "Billeteras", isSelected: selectedTab == 2) {
                            selectedTab = 2
                        }
                        FloatingTabItem(icon: "bolt.fill", title: "Sync", isSelected: selectedTab == 3) {
                            selectedTab = 3
                        }
                    }
                    .padding(5)
                    .background(SpaceTheme.surfaceLowest.opacity(0.88))
                    .background(.ultraThinMaterial)
                    .clipShape(Capsule())
                    .overlay(
                        Capsule()
                            .stroke(Color.white.opacity(0.08), lineWidth: 1)
                    )
                    .shadow(color: Color.black.opacity(0.55), radius: 20, y: 10)
                    .padding(.horizontal, 18)
                    .padding(.bottom, 8)
                }
            } else {
                LoginView()
            }
        }
        .preferredColorScheme(.dark)
    }
}

private struct FloatingTabItem: View {
    let icon: String
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                action()
            }
        } label: {
            VStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.system(size: 17, weight: .medium))
                Text(title)
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
            }
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .foregroundStyle(isSelected ? SpaceTheme.onSurface : SpaceTheme.onSurfaceVariant)
            .background(isSelected ? SpaceTheme.surfaceHigh.opacity(0.95) : Color.clear)
            .clipShape(Capsule())
            .shadow(color: isSelected ? SpaceTheme.primary.opacity(0.18) : .clear, radius: 10)
        }
        .buttonStyle(.plain)
    }
}
