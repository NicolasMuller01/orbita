import SwiftUI

enum SpaceTheme {
    // Exact Stitch Material Dark Cosmic Tokens
    static let background = Color(red: 0.063, green: 0.075, blue: 0.114)              // #10131d
    static let surfaceLowest = Color(red: 0.043, green: 0.055, blue: 0.094)           // #0b0e18
    static let surfaceLow = Color(red: 0.098, green: 0.106, blue: 0.149)              // #191b26
    static let surfaceContainer = Color(red: 0.114, green: 0.122, blue: 0.165)        // #1d1f2a
    static let surfaceHigh = Color(red: 0.153, green: 0.161, blue: 0.208)             // #272935
    static let surfaceHighest = Color(red: 0.196, green: 0.204, blue: 0.251)          // #323440

    static let onSurface = Color(red: 0.882, green: 0.882, blue: 0.945)               // #e1e1f1
    static let onSurfaceVariant = Color(red: 0.749, green: 0.780, blue: 0.827)        // #bfc7d3
    static let outline = Color(red: 0.537, green: 0.569, blue: 0.616)                 // #89919d

    static let primary = Color(red: 0.604, green: 0.796, blue: 1.0)                   // #9acbff
    static let primaryContainer = Color(red: 0.239, green: 0.663, blue: 1.0)          // #3da9ff
    static let onPrimary = Color(red: 0.0, green: 0.200, blue: 0.333)                 // #003355
    static let secondary = Color(red: 1.0, green: 0.710, blue: 0.627)                 // #ffb5a0
    static let secondaryContainer = Color(red: 0.608, green: 0.157, blue: 0.004)      // #9b2801
    static let tertiary = Color(red: 0.941, green: 0.753, blue: 0.302)                // #f0c04d
    static let mint = Color(red: 0.204, green: 0.878, blue: 0.722)                    // #34E0B8
    static let positiveGreen = Color(red: 0.235, green: 0.878, blue: 0.561)           // #3CE08F
    static let negativeRed = Color(red: 0.980, green: 0.361, blue: 0.400)             // #FA5C66

    // Compatibility aliases
    static let earthBlue = primaryContainer
    static let marsRed = Color(red: 0.976, green: 0.420, blue: 0.259)                 // #F96B42
    static let saturnGold = tertiary
    static let satelliteTeal = mint
    static let solarYellow = tertiary
    static let nebulaPurple = Color(red: 0.42, green: 0.36, blue: 0.92)

    static func categoryColor(for category: ExpenseCategory) -> Color {
        switch category {
        case .housing: return primaryContainer
        case .food: return primary
        case .entertainment: return secondary
        case .transport: return tertiary
        case .health: return mint
        case .shopping: return Color(red: 0.77, green: 0.65, blue: 0.99)
        case .other: return onSurfaceVariant
        }
    }
}

struct SpaceBackground: View {
    var accent: Color = SpaceTheme.primaryContainer

    var body: some View {
        SpaceTheme.background
            .ignoresSafeArea()
            .overlay {
                GeometryReader { geo in
                    ZStack {
                        // Ambient Stitch Nebula Backdrops
                        Circle()
                            .fill(accent.opacity(0.14))
                            .frame(width: 300, height: 300)
                            .blur(radius: 95)
                            .offset(x: -110, y: -250)

                        Circle()
                            .fill(SpaceTheme.secondaryContainer.opacity(0.16))
                            .frame(width: 260, height: 260)
                            .blur(radius: 90)
                            .offset(x: 130, y: 120)

                        // Subtle orbital rings in background
                        Circle()
                            .stroke(accent.opacity(0.08), style: StrokeStyle(lineWidth: 1, dash: [6, 8]))
                            .frame(width: 420, height: 420)
                            .offset(x: 130, y: -220)

                        Circle()
                            .stroke(Color.white.opacity(0.04), lineWidth: 1)
                            .frame(width: 560, height: 560)
                            .offset(x: -160, y: 260)

                        // Subtle micro starlight pinpoints
                        ForEach(0..<18, id: \.self) { index in
                            let x = CGFloat((index * 73 + 21) % 100) / 100.0 * geo.size.width
                            let y = CGFloat((index * 43 + 15) % 100) / 100.0 * geo.size.height
                            Circle()
                                .fill(SpaceTheme.onSurface.opacity(index % 3 == 0 ? 0.28 : 0.12))
                                .frame(width: index % 4 == 0 ? 2.5 : 1.5, height: index % 4 == 0 ? 2.5 : 1.5)
                                .position(x: x, y: y)
                        }
                    }
                    .frame(width: geo.size.width, height: geo.size.height)
                    .clipped()
                }
                .ignoresSafeArea()
                .allowsHitTesting(false)
            }
    }
}

struct StitchCardModifier: ViewModifier {
    var cornerRadius: CGFloat = 22
    var background: Color = SpaceTheme.surfaceLow
    var topHighlight: Color? = nil

    func body(content: Content) -> some View {
        content
            .padding(18)
            .background(background.opacity(0.92))
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [
                                (topHighlight ?? .white).opacity(topHighlight == nil ? 0.10 : 0.26),
                                Color.white.opacity(0.03)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
            .shadow(color: Color.black.opacity(0.32), radius: 14, x: 0, y: 8)
    }
}

extension View {
    func spaceCard(cornerRadius: CGFloat = 22, accentGlow: Color? = nil) -> some View {
        modifier(StitchCardModifier(cornerRadius: cornerRadius, background: SpaceTheme.surfaceLow, topHighlight: accentGlow))
    }

    func stitchSurface(cornerRadius: CGFloat = 22, color: Color = SpaceTheme.surfaceContainer, highlight: Color? = nil) -> some View {
        modifier(StitchCardModifier(cornerRadius: cornerRadius, background: color, topHighlight: highlight))
    }
}

struct OrbitalPlanetBadge: View {
    let color: Color
    let systemImage: String
    var hasRing: Bool = false

    @State private var angle: Double = 0

    var body: some View {
        ZStack {
            Circle()
                .stroke(color.opacity(0.32), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                .frame(width: 46, height: 46)

            Circle()
                .fill(color)
                .frame(width: 5, height: 5)
                .shadow(color: color, radius: 4)
                .offset(y: -23)
                .rotationEffect(.degrees(angle))

            Circle()
                .fill(
                    RadialGradient(
                        colors: [color, color.opacity(0.35), SpaceTheme.surfaceLowest],
                        center: .topLeading,
                        startRadius: 2,
                        endRadius: 20
                    )
                )
                .frame(width: 34, height: 34)
                .shadow(color: color.opacity(0.45), radius: 8)

            if hasRing {
                Ellipse()
                    .stroke(color.opacity(0.75), lineWidth: 1.5)
                    .frame(width: 48, height: 14)
                    .rotationEffect(.degrees(-20))
            }

            Image(systemName: systemImage)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.white)
        }
        .onAppear {
            withAnimation(.linear(duration: 12).repeatForever(autoreverses: false)) {
                angle = 360
            }
        }
    }
}
