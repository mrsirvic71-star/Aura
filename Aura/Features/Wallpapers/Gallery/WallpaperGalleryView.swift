import SwiftUI

struct WallpaperExploreView: View {
    @ObservedObject private var gallery = WallpaperGalleryManager.shared
    @Environment(\.dismiss) private var dismiss
    @AppStorage("auraLowData") private var lowData = false
    @State private var favoritesOnly = false
    @State private var selectedSource: String?
    @State private var searchTerm = ""
    @State private var alertMessage: String?
    @State private var showAlert = false
    private struct Downloaded: Identifiable {
        let url: URL
        var id: URL { url }
    }
    @State private var downloaded: Downloaded?
    @State private var refreshID = UUID()
    @State private var showRepoMgr = false

    var onImport: ((URL) -> Void)? = nil

    init(onImport: ((URL) -> Void)? = nil) {
        self.onImport = onImport
    }

    private var displayed: [WallpaperGalleryItem] {
        let items = gallery.wallpapers.filter { (selectedSource == nil || $0.sourceURL == selectedSource) && (!favoritesOnly || gallery.favorites.contains($0.id)) }
        let query = searchTerm.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return items }
        return items.filter {
            $0.name.lowercased().contains(query)
                || ($0.description?.lowercased().contains(query) ?? false)
                || ($0.authors?.lowercased().contains(query) ?? false)
                || sourceName($0.sourceURL).lowercased().contains(query)
        }
    }

    private func sourceName(_ url: String) -> String {
        if let repo = gallery.repos.first(where: { $0.url == url }) {
            if let name = repo.data?.name, !name.isEmpty { return name }
            if !repo.category.isEmpty { return repo.category }
        }
        return URL(string: url)?.deletingPathExtension().lastPathComponent ?? url
    }

    private func tab(_ title: String, icon: String, source: String?, count: Int) -> some View {
        let active = source == selectedSource
        return Button {
            selectedSource = source
        } label: {
            HStack(spacing: 7) {
                Image(systemName: icon)
                Text(title)
                Text(String(count)).monospacedDigit().opacity(0.8)
            }
            .font(.subheadline.weight(.semibold))
            .foregroundColor(active ? Color.black : Color.white)
            .padding(.horizontal, 15).padding(.vertical, 11)
            .background(active ? WinterGlass.gold : Color.white.opacity(0.09), in: Capsule())
            .overlay(Capsule().stroke(Color.white.opacity(0.2)))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(active ? .isSelected : [])
    }

    private var sources: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Button { favoritesOnly.toggle() } label: {
                    Label(String(gallery.favorites.count), systemImage: favoritesOnly ? "heart.fill" : "heart")
                        .foregroundColor(.pink).padding(10).background(Color.pink.opacity(0.14), in: Capsule())
                }.accessibilityLabel(L("Избранное"))
                tab(L("Все"), icon: "square.grid.2x2.fill", source: nil, count: gallery.wallpapers.count)
                ForEach(gallery.repos) { repo in
                    tab(sourceName(repo.url), icon: repo.error == nil ? "photo.stack" : "exclamationmark.triangle",
                        source: repo.url, count: repo.data?.items.count ?? 0)
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 8)
        }
    }

    var body: some View {
        ZStack {
            AdaptivePalette(isDark: true).newYearBackground.ignoresSafeArea()

            if gallery.wallpapers.isEmpty {
                if gallery.isLoading {
                    ProgressView().controlSize(.large)
                } else {
                    CatalogEmptyView(
                        systemImage: "photo.on.rectangle.angled",
                        message: gallery.loadError ?? L("Ничего не найдено"),
                        buttonTitle: "Восстановить каталоги"
                    ) {
                        Task { await gallery.restoreCatalogs() }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            } else {
                VStack(spacing: 0) {
                    sources
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                        Text(L("Нажмите для загрузки в очередь, удерживайте для других действий"))
                            .font(.footnote).foregroundColor(WinterGlass.gold)
                        if let error = gallery.loadError {
                            Text(error).font(.caption).foregroundColor(.orange)
                        }
                        if gallery.isLoading {
                            ProgressView()
                                .frame(maxWidth: .infinity)
                        }

                        if displayed.isEmpty {
                            CatalogEmptyView(systemImage: "magnifyingglass", message: L("Ничего не найдено"))
                                .padding(.top, 32)
                        } else {
                            wallpaperGrid(displayed).id(refreshID)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical)
                    }
                    .id(selectedSource)
                }
            }
        }
        .environment(\.colorScheme, .dark)
        .onChange(of: gallery.repos.map(\.url)) { urls in
            if let selectedSource, !urls.contains(selectedSource) { self.selectedSource = nil }
        }
        .sheet(item: $downloaded) { item in TendiesShareSheet(url: item.url) }
        .navigationTitle(L("Каталог обоев"))
        .navigationBarTitleDisplayMode(.inline)
        .searchableCompat(text: $searchTerm, prompt: L("Поиск обоев или автора"))
        .toolbar {
            ToolbarItemGroup(placement: .navigationBarTrailing) {
                Button {
                    refreshID = UUID()
                    Task { await gallery.loadWallpapers(forceRefresh: true) }
                } label: { Image(systemName: "arrow.clockwise") }
                .disabled(gallery.isLoading)
                .accessibilityLabel(L("Обновить"))
                NavigationLink(destination: AuraDownloadCenter()) {
                    Image(systemName: "arrow.down.circle")
                }.accessibilityLabel(L("Центр загрузок"))
                Button { showRepoMgr = true } label: {
                    Image(systemName: "shippingbox")
                }
            }
        }
        .sheet(isPresented: $showRepoMgr) { WallpaperRepoView() }
        .taskCompat { await gallery.loadWallpapers() }
        .alert(L("Каталог Aura"), isPresented: $showAlert) {
            Button(L("Понятно"), role: .cancel) {}
        } message: {
            Text(alertMessage ?? "")
        }
    }

    private func wallpaperGrid(_ items: [WallpaperGalleryItem]) -> some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 145), spacing: 12)], spacing: 16) {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, wallpaper in
                WallpaperGalleryCard(
                    wallpaper: wallpaper,
                    source: sourceName(wallpaper.sourceURL),
                    previewURL: gallery.previewURL(for: wallpaper),
                    isDownloading: gallery.isDownloading(wallpaper),
                    percent: gallery.percent,
                    isPaused: lowData || !gallery.downloading.isEmpty
                ) {
                    gallery.enqueue(wallpaper)
                }
                .overlay(alignment: .topLeading) {
                    Button { gallery.toggleFavorite(wallpaper.id) } label: {
                        Image(systemName: gallery.favorites.contains(wallpaper.id) ? "heart.fill" : "heart")
                            .foregroundColor(.pink).padding(10).background(.ultraThinMaterial, in: Circle()).padding(4)
                    }.accessibilityLabel(L("Избранное"))
                }
                .task(id: wallpaper.id) {
                    guard !lowData, index.isMultiple(of: 2), gallery.downloading.isEmpty else { return }
                    try? await Task.sleep(nanoseconds: 500_000_000)
                    guard !lowData, !Task.isCancelled, gallery.downloading.isEmpty else { return }
                    for next in items.dropFirst(index + 2).prefix(2) {
                        guard !lowData, !Task.isCancelled, gallery.downloading.isEmpty else { return }
                        if let url = gallery.previewURL(for: next) {
                            _ = await CatalogThumbnailStore.shared.image(for: url)
                        }
                    }
                }
                .overlay(alignment: .topTrailing) {
                    if gallery.waiting.contains(where: { $0.id == wallpaper.id }) {
                        Image(systemName: "clock.fill").foregroundColor(WinterGlass.gold).padding(10)
                            .background(.ultraThinMaterial, in: Circle()).padding(4)
                            .accessibilityLabel(L("В очереди"))
                    }
                }
                .contextMenu {
                    Button {
                        Task {
                            if let data = await gallery.coverData(wallpaper) {
                                UserDefaults.standard.set(data, forKey: "auraPreviewData")
                            } else {
                                alertMessage = L("Превью недоступно")
                                showAlert = true
                            }
                        }
                    } label: { Label(L("Показать на карточке телефона"), systemImage: "iphone") }
                    Button { importWallpaper(wallpaper, saveOnly: true) } label: {
                        Label(L("Сохранить в Файлы"), systemImage: "square.and.arrow.up")
                    }.disabled(gallery.paused || !gallery.downloading.isEmpty || !gallery.waiting.isEmpty)
                    Button { importWallpaper(wallpaper) } label: {
                        Label(L("Импорт .tendies"), systemImage: "square.and.arrow.down")
                    }.disabled(gallery.paused || !gallery.downloading.isEmpty || !gallery.waiting.isEmpty)
                }
            }
        }
    }

    private func importWallpaper(_ wallpaper: WallpaperGalleryItem, saveOnly: Bool = false) {
        Task {
            do {
                let url = try await gallery.download(wallpaper)
                guard !saveOnly, let onImport else {
                    downloaded = Downloaded(url: url)
                    return
                }
                onImport(url)
                dismiss()
            } catch {
                alertMessage = error.localizedDescription
                showAlert = true
            }
        }
    }
}

private struct WallpaperGalleryCard: View {
    let wallpaper: WallpaperGalleryItem
    let source: String
    let previewURL: URL?
    let isDownloading: Bool
    let percent: Int?
    let isPaused: Bool
    let onDownload: () -> Void

    var body: some View {
        Button(action: onDownload) {
            VStack(spacing: 6) {
                preview.overlay(alignment: .bottomTrailing) {
                    Image(systemName: "square.and.arrow.down")
                        .font(.subheadline.bold()).foregroundColor(WinterGlass.gold)
                        .padding(9).background(.ultraThinMaterial, in: Circle()).padding(6)
                }
                Label(source, systemImage: "square.stack.3d.up.fill")
                    .font(.caption2.weight(.semibold)).foregroundColor(WinterGlass.gold).lineLimit(1)
                Text(wallpaper.name)
                    .font(.caption.bold())
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .frame(minHeight: 32, alignment: .top)
                if let author = wallpaper.authors, !author.isEmpty {
                    Text(author).font(.caption2).foregroundColor(.secondary).lineLimit(1)
                }
            }
        }
        .buttonStyle(.plain)
        .disabled(isDownloading)
        .accessibilityLabel(Text([wallpaper.name, source, wallpaper.authors ?? ""].joined(separator: ", ")))
        .accessibilityHint(L("Добавить в очередь"))
    }

    private var preview: some View {
        ZStack {
            WinterGlass(radius: 18)

            CatalogThumbnailImage(url: previewURL, isPaused: isPaused)

            if let award = wallpaper.contest, !award.isEmpty {
                VStack {
                    Text(award).font(.caption2.bold()).lineLimit(1).padding(6).padding(.leading, 32)
                        .background(.ultraThinMaterial, in: Capsule()).padding(6)
                    Spacer()
                }
            }
            if isDownloading {
                Color.black.opacity(0.35)
                if let percent {
                    VStack {
                        Text("\(percent)%").bold().monospacedDigit()
                        ProgressView(value: Double(percent), total: 100).tint(.mint)
                    }.padding().background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14))
                } else { ProgressView().tintCompat(.white) }
            }
        }
        .aspectRatio(390.0 / 844.0, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }


}

struct WallpaperRepoView: View {
    @ObservedObject private var gallery = WallpaperGalleryManager.shared
    @State private var showAddRepo = false
    @State private var newRepoURL = ""

    var body: some View {
        compatibleNavigationStack {
            List {
                ForEach(gallery.repos) { repo in
                    Section {
                        CatalogRepositoryCard(
                            name: repo.data?.name ?? repo.url,
                            subtitle: repo.data?.author,
                            url: repo.url,
                            iconURL: repo.data?.icon.flatMap { URL(string: $0) },
                            count: repo.data?.items.count,
                            isLoading: repo.isLoading,
                            error: repo.error
                        ) {
                            withAnimation(PasscodeFluidSpring.snappy) {
                                gallery.removeRepo(repo.url)
                            }
                        }
                    }
                }

                Section {
                    CatalogPrimaryButton(title: "Добавить репозиторий", systemImage: "plus") {
                        newRepoURL = ""
                        showAddRepo = true
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle(L("Репозитории обоев"))
            .navigationBarTitleDisplayMode(.inline)
            .alert(L("Добавить репозиторий"), isPresented: $showAddRepo) {
                TextField("https://...", text: $newRepoURL)
                    .textInputAutocapitalization(.never)
                    .keyboardType(.URL)
                    .autocorrectionDisabled()
                Button(L("Добавить")) {
                    let url = newRepoURL.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !url.isEmpty { Task { await gallery.addRepo(url) } }
                }
                Button(L("Отмена"), role: .cancel) {}
            } message: {
                Text(L("Введите прямую ссылку на JSON с обоями."))
            }
        }
    }
}
