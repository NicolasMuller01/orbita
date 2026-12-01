import SwiftUI

struct LoginView: View {
    @ObservedObject private var auth = AuthService.shared
    @State private var orbitAngle: Double = 0

    var body: some View {
        ZStack {
            SpaceBackground(accent: SpaceTheme.earthBlue)

            VStack(spacing: 32) {
                Spacer()

                // Epic Planet Logo
                ZStack {
                    Circle()
                        .stroke(SpaceTheme.earthBlue.opacity(0.30), style: StrokeStyle(lineWidth: 1.5, dash: [6, 6]))
                        .frame(width: 140, height: 140)

                    Circle()
                        .fill(SpaceTheme.saturnGold)
                        .frame(width: 10, height: 10)
                        .shadow(color: SpaceTheme.saturnGold, radius: 6)
                        .offset(y: -70)
                        .rotationEffect(.degrees(orbitAngle))

                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [SpaceTheme.earthBlue, SpaceTheme.nebulaPurple.opacity(0.75), SpaceTheme.backgroundTop],
                                center: .topLeading,
                                startRadius: 8,
                                endRadius: 56
                            )
                        )
                        .frame(width: 100, height: 100)
                        .shadow(color: SpaceTheme.earthBlue.opacity(0.6), radius: 24)

                    Image(systemName: "globe.americas.fill")
                        .font(.system(size: 42))
                        .foregroundStyle(.white)
                }
                .onAppear {
                    withAnimation(.linear(duration: 18).repeatForever(autoreverses: false)) {
                        orbitAngle = 360
                    }
                }

                VStack(spacing: 8) {
                    Text("Órbita")
                        .font(.system(size: 38, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text("Tus gastos, ingresos e inversiones en un solo lugar")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.7))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                }

                Spacer()

                VStack(spacing: 14) {
                    Button {
                        auth.signInWithGoogle()
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "g.circle.fill")
                                .font(.title3)
                            Text("Continuar con Google")
                                .font(.headline)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(Color.white)
                        .foregroundStyle(.black)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .shadow(color: Color.white.opacity(0.2), radius: 12)
                    }

                    if let error = auth.errorMessage {
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(SpaceTheme.negativeRed)
                            .multilineTextAlignment(.center)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 40)
            }
        }
    }
}
