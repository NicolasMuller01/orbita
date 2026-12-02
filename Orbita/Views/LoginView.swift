import SwiftUI

struct LoginView: View {
    @ObservedObject private var auth = AuthService.shared
    @State private var pulse = false

    var body: some View {
        ZStack {
            SpaceBackground(accent: SpaceTheme.primaryContainer)

            VStack(spacing: 0) {
                Spacer()

                // Center Composition: Planet Emblem, Identity & Value Proposition
                VStack(spacing: 16) {
                    ZStack {
                        Circle()
                            .fill(SpaceTheme.primaryContainer.opacity(pulse ? 0.28 : 0.16))
                            .frame(width: 140, height: 140)
                            .blur(radius: 26)

                        Circle()
                            .fill(SpaceTheme.surfaceLowest.opacity(0.75))
                            .frame(width: 96, height: 96)
                            .overlay(
                                Circle().stroke(SpaceTheme.primary.opacity(0.28), lineWidth: 1)
                            )
                            .shadow(color: SpaceTheme.primaryContainer.opacity(0.35), radius: 18)

                        Image(systemName: "globe.americas.fill")
                            .font(.system(size: 42))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [SpaceTheme.primary, SpaceTheme.primaryContainer],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    }
                    .onAppear {
                        withAnimation(.easeInOut(duration: 3).repeatForever(autoreverses: true)) {
                            pulse = true
                        }
                    }

                    Text("Órbita")
                        .font(.system(size: 36, weight: .semibold, design: .rounded))
                        .tracking(2)
                        .foregroundStyle(SpaceTheme.onSurface)

                    Text("Tu universo financiero en serena armonía.")
                        .font(.subheadline)
                        .foregroundStyle(SpaceTheme.onSurfaceVariant)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)

                    // 3 Frosted Feature Capsule Tags
                    HStack(spacing: 8) {
                        FeatureTag(title: "Gastos", dot: SpaceTheme.primary)
                        FeatureTag(title: "Inversiones", dot: SpaceTheme.secondary)
                        FeatureTag(title: "WhatsApp", dot: SpaceTheme.tertiary)
                    }
                    .padding(.top, 10)
                }

                Spacer()

                // Bottom-Anchored Tactile Auth Cluster (Apple + Google)
                VStack(spacing: 12) {
                    Button {
                        auth.signInWithApple()
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "apple.logo")
                                .font(.title3)
                                .foregroundStyle(SpaceTheme.onSurface)
                            Text("Continuar con Apple")
                                .font(.headline.weight(.medium))
                                .foregroundStyle(SpaceTheme.onSurface)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(SpaceTheme.surfaceHighest.opacity(0.92))
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(Color.white.opacity(0.14), lineWidth: 1)
                        )
                        .shadow(color: Color.black.opacity(0.4), radius: 12, y: 6)
                    }

                    Button {
                        auth.signInWithGoogle()
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "g.circle.fill")
                                .font(.title3)
                                .foregroundStyle(SpaceTheme.primary)
                            Text("Continuar con Google")
                                .font(.headline.weight(.medium))
                                .foregroundStyle(SpaceTheme.onSurface)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(SpaceTheme.surfaceContainer.opacity(0.75))
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(Color.white.opacity(0.08), lineWidth: 1)
                        )
                    }

                    if let error = auth.errorMessage {
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(SpaceTheme.negativeRed)
                            .multilineTextAlignment(.center)
                    }

                    Text("Al continuar aceptás nuestros Términos de Servicio y Privacidad.")
                        .font(.caption2)
                        .foregroundStyle(SpaceTheme.outline)
                        .multilineTextAlignment(.center)
                        .padding(.top, 4)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 34)
            }
        }
    }
}

private struct FeatureTag: View {
    let title: String
    let dot: Color

    var body: some View {
        HStack(spacing: 6) {
            Circle().fill(dot).frame(width: 6, height: 6)
            Text(title)
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .foregroundStyle(SpaceTheme.onSurfaceVariant)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(SpaceTheme.surfaceHigh.opacity(0.55))
        .clipShape(Capsule())
    }
}
