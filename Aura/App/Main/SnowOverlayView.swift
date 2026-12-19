import SwiftUI

/// Падающий снег — лёгкий новогодний оверлей поверх интерфейса.
/// Не перехватывает касания, честно уважает «Уменьшение движения».
struct SnowOverlayView: View {
    @AppStorage("snowEnabled") private var snowEnabled: Bool = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var animate = false

    @State private var flakes: [Flake] = (0..<26).map { _ in
        Flake(
            x: Double.random(in: 0...1),
            delay: Double.random(in: 0...6),
            duration: Double.random(in: 5...11),
            size: CGFloat.random(in: 3...7),
            opacity: Double.random(in: 0.25...0.7)
        )
    }

    var body: some View {
        GeometryReader { geo in
            if snowEnabled && !reduceMotion {
                ZStack {
                    ForEach(flakes.indices, id: \.self) { i in
                        let f = flakes[i]
                        Image(systemName: "snowflake")
                            .font(.system(size: f.size, weight: .light))
                            .foregroundColor(.white)
                            .opacity(animate ? f.opacity : 0)
                            .position(
                                x: geo.size.width * f.x,
                                y: animate ? geo.size.height + 20 : -20
                            )
                            .animation(
                                Animation.linear(duration: f.duration)
                                    .repeatForever(autoreverses: false)
                                    .delay(f.delay),
                                value: animate
                            )
                    }
                }
                .allowsHitTesting(false)
                .onAppear { animate = true }
                .onDisappear { animate = false }
            }
        }
    }

    private struct Flake {
        let x: Double
        let delay: Double
        let duration: Double
        let size: CGFloat
        let opacity: Double
    }
}
