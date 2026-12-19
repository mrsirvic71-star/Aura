import SwiftUI

/// Новогодний баннер: плавное вращение градиента + мягкое мерцание.
struct AuthorBannerView: View {
    private let channelURL = URL(string: "https://t.me/aurawelo")!
    @State private var rotation: Double = 0
    @State private var glow: CGFloat = 0.35

    private let stops: [Color] = [
        Color(red: 0.06, green: 0.42, blue: 0.24),
        Color(red: 0.72, green: 0.10, blue: 0.16),
        Color(red: 0.92, green: 0.70, blue: 0.18),
        Color(red: 0.08, green: 0.48, blue: 0.30),
        Color(red: 0.06, green: 0.42, blue: 0.24)
    ]

    var body: some View {
        Link(destination: channelURL) {
            HStack(spacing: 9) {
                Image(systemName: "paperplane.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white)
                Text("Aura · tg @aurawelo")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 9)
            .background(
                ZStack {
                    AngularGradient(
                        gradient: Gradient(colors: stops),
                        center: .center,
                        angle: .degrees(rotation)
                    )
                    LinearGradient(
                        colors: [.clear, Color.white.opacity(0.25 * glow), .clear],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    )
                }
            )
            .clipShape(Capsule())
            .overlay(Capsule().stroke(Color.white.opacity(0.3), lineWidth: 1))
            .shadow(color: Color(red: 0.9, green: 0.7, blue: 0.2).opacity(0.25 + glow * 0.2),
                    radius: 10, y: 3)
        }
        .buttonStyle(FluidPressButtonStyle())
        .frame(maxWidth: .infinity, alignment: .leading)
        .onAppear {
            // Плавное непрерывное вращение — без рывков.
            withAnimation(.linear(duration: 6).repeatForever(autoreverses: false)) {
                rotation = 360
            }
            withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) {
                glow = 1
            }
        }
    }
}
