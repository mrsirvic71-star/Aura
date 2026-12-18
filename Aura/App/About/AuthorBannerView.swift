import SwiftUI

/// Новогодний баннер с переливающимся градиентом и мерцанием.
struct AuthorBannerView: View {
    private let channelURL = URL(string: "https://t.me/auradev")!

    @State private var phase: CGFloat = 0
    @State private var glow: CGFloat = 0.5
    @State private var tilt: CGFloat = 0

    // Новогодняя палитра: ёлочная зелень, красный, золото.
    private let stops: [Color] = [
        Color(red: 0.05, green: 0.45, blue: 0.25),
        Color(red: 0.78, green: 0.12, blue: 0.18),
        Color(red: 0.95, green: 0.72, blue: 0.18),
        Color(red: 0.10, green: 0.55, blue: 0.32)
    ]

    var body: some View {
        Link(destination: channelURL) {
            HStack(spacing: 9) {
                ZStack {
                    Image(systemName: "paperplane.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                    // Маленькая искра над самолётиком.
                    Image(systemName: "sparkle")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.yellow)
                        .offset(x: 9, y: -8)
                        .opacity(glow)
                }
                Text("Aura · tg @auradev")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.35), radius: 2, y: 1)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 9)
            .background(
                ZStack {
                    // Переливающийся градиент.
                    LinearGradient(
                        colors: stops,
                        startPoint: .init(x: phase, y: 0),
                        endPoint: .init(x: phase + 1, y: 1)
                    )
                    // Мягкий золотистый блик.
                    LinearGradient(
                        colors: [.clear, Color.white.opacity(0.25 * glow), .clear],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    )
                    // Снежинки.
                    HStack(spacing: 14) {
                        Image(systemName: "snowflake").font(.system(size: 9)).foregroundStyle(.white.opacity(0.5))
                        Spacer()
                        Image(systemName: "snowflake").font(.system(size: 7)).foregroundStyle(.white.opacity(0.35))
                    }
                    .padding(.horizontal, 6)
                }
            )
            .clipShape(Capsule())
            .overlay(
                Capsule().stroke(Color.white.opacity(0.35), lineWidth: 1)
            )
            .shadow(color: Color(red: 0.95, green: 0.75, blue: 0.2).opacity(0.35 + glow * 0.25),
                    radius: 10, x: 0, y: 3)
            .scaleEffect(1 + tilt * 0.02)
        }
        .buttonStyle(FluidPressButtonStyle())
        .frame(maxWidth: .infinity, alignment: .leading)
        .onAppear {
            withAnimation(.linear(duration: 4).repeatForever(autoreverses: false)) { phase = 1 }
            withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) { glow = 1 }
            withAnimation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true)) { tilt = 1 }
        }
    }
}
