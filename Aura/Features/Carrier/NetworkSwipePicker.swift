import SwiftUI

/// Выбор типа сети свайпом влево/вправо с 3D-эффектом (curl/tilt/glow).
struct NetworkSwipePicker: View {
    @Binding var selection: String
    private let networks = ["5G+", "5G", "LTE", "4G", "3G", "H+", "E", "✈︎"]
    @State private var drag: CGFloat = 0
    @State private var appear = false

    private var index: Int {
        max(0, networks.firstIndex(of: selection) ?? 0)
    }

    private var normalized: CGFloat {
        min(1, max(-1, drag / 120))
    }

    var body: some View {
        VStack(spacing: 12) {
            ZStack {
                ForEach(networks.indices, id: \.self) { i in
                    let offset = CGFloat(i - index) * 92 + normalized * 92
                    if abs(offset) < 190 {
                        card(networks[i], isActive: i == index)
                            .offset(x: offset)
                            .scaleEffect(i == index ? 1 + (1 - abs(normalized)) * 0.04 : 0.82)
                            .rotation3DEffect(
                                .degrees(Double(offset / 6)),
                                axis: (x: 0.2, y: 1, z: 0)
                            )
                            .opacity(i == index ? 1 : 0.45)
                            .animation(.spring(response: 0.35, dampingFraction: 0.75), value: drag)
                    }
                }
            }
            .frame(height: 110)
            .clipped()
            .gesture(
                DragGesture()
                    .onChanged { drag = $0.translation.width }
                    .onEnded { value in
                        if value.translation.width < -40 && index < networks.count - 1 {
                            selection = networks[index + 1]
                        } else if value.translation.width > 40 && index > 0 {
                            selection = networks[index - 1]
                        }
                        withAnimation(.spring()) { drag = 0 }
                    }
            )

            Text(L("Свайпните влево или вправо"))
                .font(.caption).foregroundColor(.secondary)
                .opacity(appear ? 1 : 0)
        }
        .onAppear { withAnimation(.easeOut(duration: 0.5)) { appear = true } }
    }

    private func card(_ name: String, isActive: Bool) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20)
                .fill(
                    LinearGradient(colors: isActive
                        ? [Color(red: 0.06, green: 0.45, blue: 0.25), Color(red: 0.9, green: 0.72, blue: 0.2)]
                        : [Color.white.opacity(0.12), Color.white.opacity(0.04)],
                        startPoint: .topLeading, endPoint: .bottomTrailing)
                )
            RoundedRectangle(cornerRadius: 20)
                .stroke(Color.white.opacity(isActive ? 0.4 : 0.12), lineWidth: 1)
            VStack(spacing: 6) {
                Image(systemName: "antenna.radiowaves.left.and.right")
                    .font(.title2).foregroundColor(isActive ? .white : .secondary)
                Text(name)
                    .font(.system(size: 22, weight: .heavy, design: .rounded))
                    .foregroundColor(isActive ? .white : .secondary)
            }
            .shadow(color: isActive ? Color(red: 0.9, green: 0.75, blue: 0.2).opacity(0.5) : .clear,
                    radius: 10)
        }
        .frame(width: 84, height: 96)
    }
}
