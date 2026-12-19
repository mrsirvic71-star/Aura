import SwiftUI

struct AuthorBannerView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let channelURL = URL(string: "https://t.me/aurawelo")!

    var body: some View {
        Link(destination: channelURL) {
            Label("@aurawelo", systemImage: "paperplane.fill")
                .font(.subheadline.bold())
                .foregroundColor(.white)
                .padding(.horizontal, 18)
                .padding(.vertical, 11)
                .background(
                    TimelineView(.animation(minimumInterval: 1.0 / 60, paused: reduceMotion)) { tick in
                        let phase = tick.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 8)
                        let blend = reduceMotion ? 0.35 : 0.5 - 0.5 * cos(phase * .pi / 4)
                        LinearGradient(colors: [Color(red: 0.02, green: 0.40, blue: 0.30), .black],
                                       startPoint: .leading, endPoint: .trailing)
                            .overlay(LinearGradient(colors: [Color(red: 0.36, green: 0.04, blue: 0.13),
                                                             Color(red: 0.08, green: 0.36, blue: 0.32)],
                                                    startPoint: .leading, endPoint: .trailing).opacity(blend))
                    }
                )
                .clipShape(Capsule())
                .overlay(Capsule().stroke(WinterGlass.gold.opacity(0.7), lineWidth: 1))
        }
        .buttonStyle(FluidPressButtonStyle())
    }
}
