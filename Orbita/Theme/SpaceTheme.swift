import SwiftUI

enum SpaceTheme {
    static let backgroundTop = Color(red: 0.03, green: 0.04, blue: 0.11)
    static let backgroundMid = Color(red: 0.05, green: 0.04, blue: 0.16)
    static let backgroundBottom = Color(red: 0.01, green: 0.01, blue: 0.04)

    static let earthBlue = Color(red: 0.24, green: 0.66, blue: 1.0)
    static let marsRed = Color(red: 0.98, green: 0.42, blue: 0.26)
    static let saturnGold = Color(red: 0.98, green: 0.78, blue: 0.34)
    static let satelliteTeal = Color(red: 0.22, green: 0.90, blue: 0.76)
    static let nebulaPurple = Color(red: 0.48, green: 0.24, blue: 0.95)

    static let positiveGreen = Color(red: 0.24, green: 0.88, blue: 0.56)
    static let negativeRed = Color(red: 0.98, green: 0.36, blue: 0.40)
}

struct SpaceBackground: View {
    var accent: Color = SpaceTheme.earthBlue

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [SpaceTheme.backgroundTop, SpaceTheme.backgroundMid, SpaceTheme.backgroundBottom],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            // Ambient nebula glows
            Circle()
                .fill(accent.opacity(0.18))
                .frame(width: 340, height: 340)
                .blur(radius: 90)
                .offset(x: -110, y: -260)
                .ignoresSafeArea()

            Circle()
                .fill(SpaceTheme.nebulaPurple.opacity(0.16))
                .frame(width: 300, height: 300)
                .blur(radius: 95)
                .offset(x: 140, y: 240)
                .ignoresSafeArea()

            // Starfield
            GeometryReader { geo in
                ForEach(0..<42, id: \.self) { index in
                    let x = CGFloat((index * 73 + 17) % 100) / 100.0 * geo.size.width
                    let y = CGFloat((index * 41 + 29) % 100) / 100.0 * geo.size.height
                    let size = CGFloat((index % 3) + 1)
                    Circle()
                        .fill(Color.white.opacity(index % 5 == 0 ? 0.55 : 0.20))
                        .frame(width: size, height: size)
                        .position(x: x, y: y)
                }
            }
            .ignoresSafeArea()
        }
    }
}

struct GlassCardModifier: ViewModifier {
    var cornerRadius: CGFloat = 22
    var accentGlow: Color? = nil

    func body(content: Content) -> some View {
        content
            .padding(16)
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(.ultraThinMaterial.opacity(0.45))
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    (accentGlow ?? .white).opacity(accentGlow == nil ? 0.08 : 0.14),
                                    Color.white.opacity(0.02)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }
            }
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [
                                (accentGlow ?? .white).opacity(0.32),
                                Color.white.opacity(0.06)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
            .shadow(color: Color.black.opacity(0.35), radius: 14, x: 0, y: 8)
    }
}

extension View {
    func spaceCard(cornerRadius: CGFloat = 22, accentGlow: Color? = nil) -> some View {
        modifier(GlassCardModifier(cornerRadius: cornerRadius, accentGlow: accentGlow))
    }
}

struct PlanetHeader: View {
    let title: String
    let subtitle: String
    let color: Color
    let systemImage: String

    @State private var orbitAngle: Double = 0

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                // Orbit ring
                Circle()
                    .stroke(color.opacity(0.30), style: StrokeStyle(lineWidth: 1.2, dash: [4, 4]))
                    .frame(width: 58, height: 58)

                // Orbiting moon dot
                Circle()
                    .fill(color)
                    .frame(width: 6, height: 6)
                    .shadow(color: color, radius: 4)
                    .offset(y: -29)
                    .rotationEffect(.degrees(orbitAngle))

                // Planet sphere
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [color, color.opacity(0.45), color.opacity(0.15)],
                            center: .topLeading,
                            startRadius: 3,
                            endRadius: 26
                        )
                    )
                    .frame(width: 46, height: 46)
                    .shadow(color: color.opacity(0.65), radius: 14, x: 0, y: 0)

                Image(systemName: systemImage)
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .onAppear {
                withAnimation(.linear(duration: 14).repeatForever(autoreverses: false)) {
                    orbitAngle = 360
                }
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.title2.bold())
                    .foregroundStyle(.white)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.68))
            }

            Spacer()
        }
    }
}
