import SwiftUI

/// Однократный опрос при первом запуске: версия iOS determines, какие движки работают.
struct IOSVersionOnboarding: View {
    @AppStorage("auraIOSOnboardingDone") private var done: Bool = false
    @AppStorage("auraReportedIOS") private var reportedIOS: String = ""
    @State private var selection: String = "auto"

    private var detected: String {
        let v = UIDevice.current.systemVersion
        return "iOS \(v)"
    }

    private var recommendation: String {
        let parts = UIDevice.current.systemVersion.split(separator: ".").compactMap { Int($0) }
        let major = parts.first ?? 0
        let minor = parts.count > 1 ? parts[1] : 0
        if major >= 28 { return L("Для iOS 28 доступен только hotd0g. Остальные движки устарели.") }
        if major == 27 && minor >= 3 { return L("iOS 27.3: worse_query закрыт Apple, используйте hotd0g.") }
        if major == 27 { return L("iOS 27.0–27.2: оптимальный движок — worse_query. hotd0g требует настройки папки.") }
        if major == 26 { return L("iOS 26: работает worse_query, hotd0g — запасной.") }
        if major >= 15 { return L("iOS 15–18: работает hotd0g. KFD/MacDirtyCow только для старых версий.") }
        return L("Версия не поддерживается.")
    }

    var body: some View {
        if done { EmptyView() } else {
            ZStack {
                AdaptivePalette(isDark: true).newYearBackground.ignoresSafeArea()
                VStack(spacing: 20) {
                    Image(systemName: "iphone").font(.system(size: 56)).foregroundColor(WinterGlass.gold)
                    Text(L("Какой у вас iOS?")).font(.title2.bold()).foregroundColor(.white)
                    Text(detected).font(.subheadline).foregroundColor(WinterGlass.gold)
                    Text(recommendation)
                        .font(.body).foregroundColor(.white.opacity(0.85))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)

                    VStack(alignment: .leading, spacing: 8) {
                        Text(L("Выберите движок по умолчанию:")).font(.caption).foregroundColor(.secondary)
                        Picker("", selection: $selection) {
                            Text(L("Авто (рекомендуется)")).tag("auto")
                            Text("worse_query").tag("worse_query")
                            Text("hotd0g").tag("hotd0g")
                            Text("Airlift").tag("airlift")
                        }
                        .pickerStyle(.menu)
                    }
                    .padding().background(WinterGlass())

                    Button {
                        reportedIOS = UIDevice.current.systemVersion
                        if selection != "auto" {
                            UserDefaults.standard.set(selection, forKey: "selectedExploitEngine")
                        }
                        withAnimation { done = true }
                    } label: {
                        Text(L("Продолжить")).font(.headline).frame(maxWidth: .infinity)
                            .padding().background(WinterGlass.gold, in: Capsule()).foregroundColor(.black)
                    }
                }
                .padding(30)
            }
        }
    }
}
