import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct AuraWelcome: View {
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var revealed = false
    var body: some View {
        ZStack {
            AdaptivePalette(isDark: true).newYearBackground.ignoresSafeArea()
            Circle().fill(RadialGradient(colors: [.mint.opacity(0.35), .clear], center: .center, startRadius: 0, endRadius: 135))
                .frame(width: 270, height: 270)
            VStack(spacing: 18) {
                Image(systemName: "sparkles")
                    .font(.system(size: 54, weight: .light)).foregroundColor(WinterGlass.gold)
                    .rotationEffect(.degrees(reduced || revealed ? 0 : -20))
                Text("Aura").font(.system(size: 52, weight: .heavy, design: .rounded))
                    .foregroundStyle(LinearGradient(colors: [.white, WinterGlass.gold], startPoint: .top, endPoint: .bottom))
            }
            .scaleEffect(reduced || revealed ? 1 : 0.8)
            .opacity(reduced || revealed ? 1 : 0.25)
        }
        .onAppear { withAnimation(.easeOut(duration: 0.55)) { revealed = true } }
    }
}

struct AuraDeviceMetrics: View {
    @State private var level: Float = -1
    @State private var free = "—"
    @State private var batteryState: UIDevice.BatteryState = .unknown

    private func refresh() {
        let device = UIDevice.current
        if !device.isBatteryMonitoringEnabled { device.isBatteryMonitoringEnabled = true }
        batteryState = device.batteryState
        // -1 означает «неизвестно» (симулятор/не включён мониторинг) — не показываем 0%.
        level = device.batteryLevel >= 0 ? device.batteryLevel : -1

        // Поэтому NSHomeDirectory() — песочница, а не весь диск. Берём реальный том.
        let home = URL(fileURLWithPath: "/")
        let keys: Set<URLResourceKey> = [
            .volumeAvailableCapacityForImportantUsageKey,
            .volumeAvailableCapacityKey
        ]
        if let info = try? home.resourceValues(forKeys: keys) {
            let bytes = info.volumeAvailableCapacityForImportantUsage ?? Int64(info.volumeAvailableCapacity ?? 0)
            if bytes > 0 {
                free = ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
            }
        }
    }

    private var batteryText: String {
        guard level >= 0 else { return batteryState == .charging ? "⚡︎" : "—" }
        return "\(Int((level * 100).rounded()))%"
    }

    var body: some View {
        let size = UIScreen.main.nativeBounds.size
        HStack(spacing: 4) {
            metric("battery.100", batteryText,
                   level < 0 ? .secondary : level <= 0.2 ? .red : level <= 0.4 ? .orange : .green, "Заряд")
            metric("internaldrive", free, .mint, "Свободно")
            metric("rectangle.expand.vertical", "\(Int(size.width))×\(Int(size.height))", WinterGlass.gold, "Экран")
        }
        .onAppear { refresh() }
        .onReceive(NotificationCenter.default.publisher(for: UIDevice.batteryLevelDidChangeNotification)) { _ in refresh() }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in refresh() }
    }

    private func metric(_ symbol: String, _ value: String, _ tint: Color, _ title: String) -> some View {
        VStack(spacing: 5) {
            Image(systemName: symbol).foregroundColor(tint)
            Text(value).font(.caption.bold()).lineLimit(1).minimumScaleFactor(0.7)
            Text(L(title)).font(.caption2).foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 10)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14))
        .accessibilityElement(children: .combine)
    }
}

struct AuraSavedFile: Identifiable, Sendable {
    let url: URL
    let date: Date
    let size: Int
    nonisolated var id: String { url.lastPathComponent }
    var title: String {
        let name = url.deletingPathExtension().lastPathComponent
        return UUID(uuidString: String(name.prefix(36))) == nil ? name : String(name.dropFirst(37))
    }
    nonisolated init(url: URL, date: Date, size: Int) {
        self.url = url
        self.date = date
        self.size = size
    }
    nonisolated static func scan() -> [Self] {
        let root = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("WallpaperCatalog", isDirectory: true)
        let keys: Set<URLResourceKey> = [.contentModificationDateKey, .fileSizeKey, .isRegularFileKey]
        let urls = (try? FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: Array(keys))) ?? []
        return urls.compactMap { url -> Self? in
            guard url.pathExtension.lowercased() == "tendies",
                  let info = try? url.resourceValues(forKeys: keys), info.isRegularFile == true else { return nil }
            return Self(url: url, date: info.contentModificationDate ?? .distantPast, size: info.fileSize ?? 0)
        }.sorted { $0.date > $1.date }
    }
}

struct AuraDownloadCenter: View {
    @ObservedObject private var gallery = WallpaperGalleryManager.shared
    @AppStorage("auraLowData") private var lowData = false
    @State private var files: [AuraSavedFile] = []
    @State private var selection: AuraSavedFile?
    @State private var query = ""
    var body: some View {
        List {
            Section {
                Toggle(L("Экономия трафика"), isOn: $lowData)
                if lowData {
                    Text(L("Без предзагрузки и анимации GIF. Сохраняются только миниатюры видимых обоев."))
                        .font(.caption).foregroundColor(.secondary)
                }
                NavigationLink(destination: AuraInboxView()) {
                    Label(L("Уведомления и обновления"), systemImage: "bell.fill")
                }
                NavigationLink(destination: AuraDuplicates()) {
                    Label(L("Дубликаты"), systemImage: "doc.on.doc")
                }
            }.winterRow()
            if gallery.currentDownload != nil || !gallery.waiting.isEmpty || gallery.paused {
                Button { gallery.togglePause() } label: {
                    Label(gallery.paused ? L("Продолжить загрузки") : L("Приостановить загрузки"),
                          systemImage: gallery.paused ? "play.fill" : "pause.fill")
                }.winterRow()
            }
            if let current = gallery.currentDownload {
                Section {
                    VStack(alignment: .leading, spacing: 9) {
                        Text(current.name).bold()
                        if let value = gallery.percent {
                            ProgressView(value: Double(value), total: 100)
                            Text("\(value)%").monospacedDigit()
                        } else { ProgressView() }
                        if gallery.attempt > 1 { Text(L("Попытка") + " \(gallery.attempt)/3").font(.caption) }
                    }
                }.winterRow()
            }
            if !gallery.waiting.isEmpty {
                Section(header: Text(L("В очереди") + " · " + String(gallery.waiting.count))) {
                    ForEach(gallery.waiting) { item in
                        HStack {
                            Text(item.name)
                            Spacer()
                            Button { gallery.removeWaiting(item) } label: {
                                Image(systemName: "xmark.circle")
                            }.buttonStyle(.borderless).accessibilityLabel(L("Убрать из очереди"))
                        }.winterRow()
                    }
                }
            }
            Section(header: Text(L("История загрузок · офлайн"))) {
                if files.isEmpty { Text(L("Здесь появятся скачанные обои")).foregroundColor(.secondary) }
                ForEach(files.filter { query.isEmpty || $0.title.localizedCaseInsensitiveContains(query) }) { file in
                    Button { selection = file } label: {
                        HStack(spacing: 12) {
                            if let image = gallery.savedCover(file.id) {
                                Image(uiImage: image).resizable().scaledToFill().frame(width: 42, height: 72)
                                    .clipShape(RoundedRectangle(cornerRadius: 9))
                            } else { Image(systemName: "photo.on.rectangle").foregroundColor(.mint) }
                            VStack(alignment: .leading, spacing: 5) {
                                Text(file.title).foregroundColor(.primary).bold()
                                Text(file.date.formatted(date: .abbreviated, time: .shortened))
                                Text(ByteCountFormatter.string(fromByteCount: Int64(file.size), countStyle: .file))
                            }.font(.caption).foregroundColor(.secondary)
                            Spacer()
                            Image(systemName: "square.and.arrow.up")
                        }
                    }.winterRow()
                }
            }
        }
        .winterSurface().navigationTitle(L("Центр загрузок"))
        .searchable(text: $query)
        .task(id: gallery.downloading) {
            let recent = await Task.detached(priority: .utility) { AuraSavedFile.scan() }.value
            if !Task.isCancelled { files = recent }
        }
        .sheet(item: $selection) { TendiesShareSheet(url: $0.url) }
    }
}

private struct AuraStyle: Codable, Identifiable {
    let name: String
    let snow: Bool
    let welcome: Bool
    let folded: Bool
    let accent: String
    var id: String { name }
}

private struct AuraPreferences: Codable {
    let version: Int
    let current: AuraStyle
    let presets: [AuraStyle]
    let cacheMB: Int
    let compactLogs: Bool
    let logMode: String

    func validate() throws {
        let names = Set(presets.map(\.name))
        guard version == 1, [32,64,128,256].contains(cacheMB),
              logsdisplaymode(rawValue: logMode) != nil,
              presets.count <= 30, names.count == presets.count,
              (presets + [current]).allSatisfy({
                  !$0.name.isEmpty && $0.name.count <= 40 && ["gold","mint","rose"].contains($0.accent)
              }) else { throw CocoaError(.fileReadCorruptFile) }
    }
}

private struct AuraJSON: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    let data: Data
    init(_ data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws {
        guard let content = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
        data = content
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

struct AuraStylePanel: View {
    @AppStorage("auraWelcome") private var welcome = true
    @AppStorage("auraDeviceFolded") private var folded = false
    @AppStorage("snowEnabled") private var snow = true
    @AppStorage("auraAccent") private var accent = "gold"
    @AppStorage("auraCacheMB") private var cache = 64
    @AppStorage("loggerNoBS") private var compact = true
    @AppStorage("logsdisplaymode") private var mode = logsdisplaymode.toolbar.rawValue
    @AppStorage("auraPresets") private var stored = Data()
    @State private var name = ""
    @State private var importing = false
    @State private var exporting = false
    @State private var document: AuraJSON?
    @State private var error = false
    @State private var confirm = false
    @State private var pending: AuraPreferences?

    private var presets: [AuraStyle] { (try? JSONDecoder().decode([AuraStyle].self, from: stored)) ?? [] }
    private func style(_ title: String) -> AuraStyle {
        AuraStyle(name: title, snow: snow, welcome: welcome, folded: folded, accent: accent)
    }
    private func apply(_ value: AuraStyle) {
        snow = value.snow
        welcome = value.welcome
        folded = value.folded
        accent = value.accent
    }
    private var title: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    var body: some View {
        Form {
            Section(header: Text(L("Оформление"))) {
                Picker(L("Акцент"), selection: $accent) {
                    Text(L("Золото")).tag("gold")
                    Text(L("Мята")).tag("mint")
                    Text(L("Роза")).tag("rose")
                }.pickerStyle(.segmented)
                Toggle(L("Заставка Aura"), isOn: $welcome)
                Toggle(L("❄ Новогодний снег"), isOn: $snow)
                Toggle(L("Свернуть карточку телефона"), isOn: $folded)
            }.winterRow()
            Section(header: Text(L("Мои пресеты"))) {
                TextField(L("Название пресета"), text: $name)
                Button(L("Сохранить оформление")) {
                    let updated = presets + [style(title)]
                    if let data = try? JSONEncoder().encode(updated) { stored = data; name = "" }
                }.disabled(title.isEmpty || title.count > 40 || presets.count >= 30 || presets.contains { $0.name == title })
                ForEach(presets) { preset in
                    Button { apply(preset) } label: { Label(preset.name, systemImage: "paintpalette.fill") }
                        .swipeActions {
                            Button(role: .destructive) {
                                if let data = try? JSONEncoder().encode(presets.filter { $0.id != preset.id }) { stored = data }
                            } label: { Image(systemName: "trash") }
                        }
                }
            }.winterRow()
            Section(header: Text(L("Кэш миниатюр"))) {
                Picker(L("Лимит на диске"), selection: $cache) {
                    ForEach([32, 64, 128, 256], id: \.self) { size in Text("\(size) MB").tag(size) }
                }
                Text(L("Лимит не затрагивает скачанные обои.")).font(.caption).foregroundColor(.secondary)
            }.winterRow()
            Section(header: Text(L("Перенос настроек"))) {
                Button { exportSettings() } label: { Label(L("Экспорт JSON"), systemImage: "square.and.arrow.up") }
                Button { importing = true } label: { Label(L("Импорт JSON"), systemImage: "square.and.arrow.down") }
                Text(L("Оформление, пресеты, лимит кэша и параметры журнала.")).font(.caption)
            }.winterRow()
        }
        .winterSurface().navigationTitle(L("Оформление и кэш"))
        .onChange(of: cache) { _ in Task { await CatalogThumbnailStore.shared.trimCache() } }
        .fileExporter(isPresented: $exporting, document: document, contentType: .json, defaultFilename: "Aura") { result in
            if case .failure = result { error = true }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            do {
                let url = try result.get()
                let opened = url.startAccessingSecurityScopedResource()
                defer { if opened { url.stopAccessingSecurityScopedResource() } }
                let handle = try FileHandle(forReadingFrom: url)
                defer { try? handle.close() }
                guard let data = try handle.read(upToCount: 65537), data.count <= 65536 else { throw CocoaError(.fileReadTooLarge) }
                let value = try JSONDecoder().decode(AuraPreferences.self, from: data)
                try value.validate()
                pending = value
                confirm = true
            } catch { self.error = true }
        }
        .confirmationDialog(L("Заменить оформление, пресеты и настройки журнала и кэша?"), isPresented: $confirm, titleVisibility: .visible) {
            Button(L("Импортировать")) {
                guard let value = pending, let data = try? JSONEncoder().encode(value.presets) else { return }
                apply(value.current)
                stored = data
                cache = value.cacheMB
                compact = value.compactLogs
                mode = value.logMode
                pending = nil
            }
        }
        .alert(L("Не удалось прочитать или сохранить настройки"), isPresented: $error) { Button("OK") {} }
    }

    private func exportSettings() {
        let value = AuraPreferences(version: 1, current: style("Aura"), presets: presets, cacheMB: cache,
                                    compactLogs: compact, logMode: mode)
        do {
            try value.validate()
            document = AuraJSON(try JSONEncoder().encode(value))
            exporting = true
        } catch { self.error = true }
    }
}

struct AuraGuide: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                step("photo.stack", "heart.fill", "Избранное", "Коснитесь сердца на обоях. Сердце над галереей покажет сохранённые позиции выбранного каталога.")
                step("hand.tap", "iphone", "Превью телефона", "Удерживайте обои и выберите «Показать на карточке телефона». Это меняет только превью в Aura.")
                step("arrow.down.circle", "folder.fill", "Офлайн", "Коснитесь обоев для загрузки. В центре загрузок откройте файл и выберите «Сохранить в Файлы».")
                step("cube", "hand.draw", "3D-модель", "Откройте модель в карточке телефона. Перетаскивайте для вращения, разведите пальцы для увеличения.")
                step("pause.circle", "play.circle", "Очередь", "Нажимайте на обои, чтобы добавить их в очередь. Пауза действует на все загрузки в текущем сеансе.")
                step("paintpalette", "square.and.arrow.up", "Пресеты", "Настройте акцент, снег и заставку. Введите название и сохраните оформление. Для переноса используйте экспорт JSON.")
            }.padding()
        }.winterSurface().navigationTitle(L("Справка"))
    }
    private func step(_ left: String, _ right: String, _ heading: String, _ detail: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 16) {
                Image(systemName: left).foregroundColor(.mint)
                Image(systemName: "arrow.right").font(.caption)
                Image(systemName: right).foregroundColor(WinterGlass.gold)
            }.font(.title).accessibilityHidden(true)
            Text(L(heading)).font(.headline)
            Text(L(detail)).font(.subheadline).foregroundColor(.secondary)
        }.padding(20).frame(maxWidth: .infinity, alignment: .leading).background(WinterGlass())
    }
}
