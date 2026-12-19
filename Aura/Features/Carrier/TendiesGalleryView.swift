import SwiftUI
import UniformTypeIdentifiers

/// Галерея готовых анимированных обоев .tendies ( Pouze ссылки — IPA остаётся лёгким).
struct TendiesGalleryView: View {
    @Environment(\.openURL) private var openURL
    @State private var showImporter = false
    @State private var importedURL: URL?
    @State private var message: String?

    private let base = "https://raw.githubusercontent.com/mikevillarroel/tendiemaker/main/gallery/"
    private let items: [(name: String, file: String, tint: Color)] = [
        ("Neon Slashes", "neon-slashes.tendies", .purple),
        ("Gears", "gears.tendies", .cyan),
        ("Specter Cassette", "specter-cassette.tendies", .pink),
        ("Vice Fill", "vice-fill.tendies", .orange)
    ]

    var body: some View {
        NavigationView {
            List {
                Section(header: Text(L("Анимированные обои (.tendies)"))) {
                    ForEach(items, id: \.file) { item in
                        HStack(spacing: 12) {
                            Image(systemName: "waveform.path.ecg.rectangle")
                                .font(.title2).foregroundColor(item.tint)
                            VStack(alignment: .leading) {
                                Text(item.name).font(.headline)
                                Text(L("Скачать и установить через Aura")).font(.caption).foregroundColor(.secondary)
                            }
                            Spacer()
                            Button(L("Скачать")) {
                                if let url = URL(string: base + item.file) { openURL(url) }
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                }
                Section(header: Text(L("Свои обои"))) {
                    Button {
                        showImporter = true
                    } label: {
                        Label(L("Импортировать .tendies из Файлов"), systemImage: "square.and.arrow.down")
                    }
                    if let message { Text(message).font(.caption).foregroundColor(.secondary) }
                }
                Section {
                    Text(L("Готовые обои предоставлены TendieMaker (MIT). После скачивания откройте файл через «Поделиться» → Aura, чтобы установить."))
                        .font(.caption).foregroundColor(.secondary)
                }
            }
            .navigationTitle(L("Галерея обоев"))
            .navigationBarTitleDisplayMode(.inline)
            .fileImporter(isPresented: $showImporter,
                          allowedContentTypes: [UTType(filenameExtension: "tendies") ?? .zip]) { result in
                switch result {
                case .success(let url):
                    importedURL = url
                    message = L("Файл выбран: %@. Установите его в редакторе обоев.", url.lastPathComponent)
                case .failure(let error):
                    message = error.localizedDescription
                }
            }
        }
    }
}
