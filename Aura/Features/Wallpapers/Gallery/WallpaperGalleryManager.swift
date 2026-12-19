import UIKit
import Combine
import Foundation

struct WallpaperGalleryItem: Identifiable, Decodable, Equatable {
    let remoteID: String
    let name: String
    let description: String?
    let url: String
    let preview: String
    let authors: String?
    let contest: String?
    var category: String = ""
    var sourceURL: String = ""
    var baseURL: URL?

    var id: String { "\(sourceURL):\(category):\(url)" }

    private enum CodingKeys: String, CodingKey {
        case remoteID = "id", name, description, url, file, preview, authors, creator, contest
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let id = try? container.decode(Int.self, forKey: .remoteID) {
            remoteID = String(id)
        } else {
            remoteID = try container.decodeIfPresent(String.self, forKey: .remoteID) ?? ""
        }
        name = try container.decode(String.self, forKey: .name)
        description = try container.decodeIfPresent(String.self, forKey: .description)
        url = try container.decodeIfPresent(String.self, forKey: .url)
            ?? container.decodeIfPresent(String.self, forKey: .file)
            ?? ""
        preview = try container.decodeIfPresent(String.self, forKey: .preview) ?? ""
        authors = try container.decodeIfPresent(String.self, forKey: .authors)
            ?? container.decodeIfPresent(String.self, forKey: .creator)
        contest = try container.decodeIfPresent(String.self, forKey: .contest)
    }
}

struct WallpaperRepoSource: Codable, Equatable {
    let url: String
    let category: String
}

struct WallpaperRepoData {
    let name: String
    let author: String?
    let icon: String?
    let items: [WallpaperGalleryItem]
}

struct WallpaperRepoState: Identifiable {
    let url: String
    let category: String
    var isLoading: Bool
    var error: String?
    var data: WallpaperRepoData?

    var id: String { url }
}

private let wallpaperRepoKey = "wallpaperCatalogReposV1"
private let wallpaperCaPlaygroundMigrationKey = "wallpaperCatalogCaPlaygroundV1"
private let defaultWallpaperRepos = [
    WallpaperRepoSource(
        url: "https://raw.githubusercontent.com/SerStars/Nugget-Wallpapers/main/wallpapers-custom.json",
        category: "Cowabunga"
    ),
    WallpaperRepoSource(
        url: "https://raw.githubusercontent.com/SerStars/Nugget-Wallpapers/main/wallpapers-apple.json",
        category: "Apple"
    ),
    WallpaperRepoSource(
        url: "https://raw.githubusercontent.com/CAPlayground/wallpapers/main/wallpapers.json",
        category: "CaPlayground"
    )
]

@MainActor
final class WallpaperGalleryManager: ObservableObject {
    static let shared = WallpaperGalleryManager()

    @Published private(set) var repos: [WallpaperRepoState] = []
    @Published private(set) var wallpapers: [WallpaperGalleryItem] = []
    @Published private(set) var isLoading = false
    @Published private(set) var loadError: String?
    @Published private(set) var downloading: Set<String> = []

    @Published private(set) var currentDownload: WallpaperGalleryItem?
    @Published private(set) var percent: Int?
    @Published private(set) var attempt = 0
    @Published private(set) var favorites = Set(UserDefaults.standard.stringArray(forKey: "auraFavorites") ?? [])
    @Published private(set) var waiting: [WallpaperGalleryItem] = []
    @Published private(set) var paused = false
    private var activeTask: URLSessionDownloadTask?
    private var worker: Task<Void, Never>?
    private var progressID = UUID()

    func enqueue(_ item: WallpaperGalleryItem) {
        guard !isDownloading(item), !waiting.contains(where: { $0.id == item.id }) else { return }
        waiting.append(item)
        startNext()
    }

    func removeWaiting(_ item: WallpaperGalleryItem) {
        waiting.removeAll { $0.id == item.id }
    }

    func togglePause() {
        paused.toggle()
        if paused { activeTask?.suspend() }
        else {
            activeTask?.resume()
            startNext()
        }
    }

    private func startNext() {
        guard worker == nil, currentDownload == nil, !paused, !waiting.isEmpty else { return }
        worker = Task {
            defer { worker = nil }
            while !paused && !waiting.isEmpty {
                let item = waiting.removeFirst()
                do { _ = try await download(item) }
                catch { AuraInbox.shared.post(item.name, error.localizedDescription, failed: true) }
            }
        }
    }

    private func transfer(_ request: URLRequest, token: UUID) async throws -> (URL, URLResponse) {
        defer { activeTask = nil }
        return try await withCheckedThrowingContinuation { continuation in
            let task = URLSession.shared.downloadTask(with: request) { location, response, error in
                if let error { continuation.resume(throwing: error); return }
                guard let location, let response else {
                    continuation.resume(throwing: URLError(.badServerResponse))
                    return
                }
                do {
                    let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
                    try FileManager.default.moveItem(at: location, to: file)
                    continuation.resume(returning: (file, response))
                } catch { continuation.resume(throwing: error) }
            }
            activeTask = task
            if !paused { task.resume() }
            Task { [weak self] in
                while let self, self.progressID == token, self.activeTask === task {
                    if !self.paused && task.countOfBytesExpectedToReceive > 0 {
                        let amount = Double(task.countOfBytesReceived) / Double(task.countOfBytesExpectedToReceive)
                        let value = max(0, min(99, Int(amount * 100)))
                        if self.percent != value { self.percent = value }
                    }
                    try? await Task.sleep(nanoseconds: 200_000_000)
                }
            }
        }
    }

    func toggleFavorite(_ id: String) {
        if favorites.contains(id) { favorites.remove(id) } else { favorites.insert(id) }
        UserDefaults.standard.set(Array(favorites), forKey: "auraFavorites")
    }

    private func coverURL(_ name: String) -> URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("AuraCovers", isDirectory: true).appendingPathComponent(name + ".jpg")
    }

    func savedCover(_ name: String) -> UIImage? {
        UIImage(contentsOfFile: coverURL(name).path)
    }

    func coverData(_ item: WallpaperGalleryItem) async -> Data? {
        guard let url = previewURL(for: item),
              let image = await CatalogThumbnailStore.shared.image(for: url) else { return nil }
        return image.jpegData(compressionQuality: 0.78)
    }

    private var sources: [WallpaperRepoSource] = loadWallpaperRepoSources()

    func previewURL(for wallpaper: WallpaperGalleryItem) -> URL? {
        resolvedURL(wallpaper.preview, baseURL: wallpaper.baseURL)
    }

    func downloadURL(for wallpaper: WallpaperGalleryItem) -> URL? {
        guard let url = resolvedURL(wallpaper.url, baseURL: wallpaper.baseURL),
              url.pathExtension.lowercased() == "tendies" else { return nil }
        return url
    }

    func isDownloading(_ wallpaper: WallpaperGalleryItem) -> Bool {
        downloading.contains(wallpaper.id)
    }

    func loadWallpapers(forceRefresh: Bool = false) async {
        guard !isLoading else { return }
        guard forceRefresh || wallpapers.isEmpty else { return }
        await refreshRepositories(forceRefresh: forceRefresh)
    }

    @discardableResult
    func addRepo(_ urlString: String) async -> Bool {
        guard !isLoading else { return false }
        let trimmed = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: trimmed),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              !sources.contains(where: { $0.url == trimmed }) else { return false }

        sources.append(WallpaperRepoSource(url: trimmed, category: ""))
        saveWallpaperRepoSources(sources)
        await refreshRepositories(forceRefresh: false)
        return true
    }

    func restoreCatalogs() async {
        guard !isLoading else { return }
        for source in defaultWallpaperRepos where !sources.contains(where: { $0.url == source.url }) {
            sources.append(source)
        }
        saveWallpaperRepoSources(sources)
        await refreshRepositories(forceRefresh: true)
    }

    func removeRepo(_ url: String) {
        sources.removeAll { $0.url == url }
        repos.removeAll { $0.url == url }
        saveWallpaperRepoSources(sources)
        rebuildPublishedContent()
    }

    func download(_ wallpaper: WallpaperGalleryItem) async throws -> URL {
        guard downloading.isEmpty else { throw URLError(.cancelled) }
        guard let fileURL = downloadURL(for: wallpaper) else { throw URLError(.badURL) }

        downloading.insert(wallpaper.id)
        currentDownload = wallpaper
        defer {
            progressID = UUID()
            percent = nil
            currentDownload = nil
            downloading.remove(wallpaper.id)
            startNext()
        }
        for number in 1...3 {
            attempt = number
            percent = nil
            let token = UUID()
            progressID = token
            do {
                let destination = try await fetchArchive(fileURL, wallpaper: wallpaper, token: token)
                percent = 100
                AuraInbox.shared.post(wallpaper.name, L("Загрузка завершена"))
                let cover = coverURL(destination.lastPathComponent)
                Task {
                    guard let data = await coverData(wallpaper) else { return }
                    try? FileManager.default.createDirectory(at: cover.deletingLastPathComponent(), withIntermediateDirectories: true)
                    try? data.write(to: cover, options: .atomic)
                    self.objectWillChange.send()
                }
                return destination
            } catch let error as URLError where number < 3 &&
                [.timedOut, .networkConnectionLost, .cannotConnectToHost, .notConnectedToInternet,
                 .dnsLookupFailed, .resourceUnavailable].contains(error.code) {
                try await Task.sleep(nanoseconds: UInt64(number) * 1_000_000_000)
            }
        }
        throw URLError(.cannotLoadFromNetwork)
    }

    private func fetchArchive(_ fileURL: URL, wallpaper: WallpaperGalleryItem, token: UUID) async throws -> URL {
        var request = URLRequest(url: fileURL)
        request.timeoutInterval = 60
        let (temporaryURL, response) = try await transfer(request, token: token)
        defer { try? FileManager.default.removeItem(at: temporaryURL) }
        if let http = response as? HTTPURLResponse, [408, 500, 502, 503, 504].contains(http.statusCode) {
            throw URLError(.resourceUnavailable)
        }
        try Self.validate(response)

        let handle = try FileHandle(forReadingFrom: temporaryURL)
        defer { try? handle.close() }
        guard try handle.read(upToCount: 4) == Data([0x50, 0x4b, 3, 4]) else {
            throw URLError(.cannotDecodeContentData)
        }

        let directory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("WallpaperCatalog", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

        let destination = directory
            .appendingPathComponent("\(UUID().uuidString)-\(Self.safeFilename(wallpaper.name))")
            .appendingPathExtension("tendies")
        try FileManager.default.moveItem(at: temporaryURL, to: destination)
        return destination
    }

    private func refreshRepositories(forceRefresh: Bool) async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }

        let previousData = Dictionary(uniqueKeysWithValues: repos.map { ($0.url, $0.data) })
        let requestSources = sources
        repos = requestSources.map {
            WallpaperRepoState(
                url: $0.url,
                category: $0.category,
                isLoading: true,
                error: nil,
                data: previousData[$0.url] ?? nil
            )
        }
        rebuildPublishedContent()

        typealias CatalogResponse = (String, Result<WallpaperRepoData, Error>)
        await withTaskGroup(of: CatalogResponse.self) { group in
            for source in requestSources {
                group.addTask {
                    do {
                        let data = try await self.fetchRepo(source: source, forceRefresh: forceRefresh)
                        return (source.url, .success(data))
                    } catch {
                        return (source.url, .failure(error))
                    }
                }
            }

            for await (url, result) in group {
                guard let index = repos.firstIndex(where: { $0.url == url }) else { continue }
                repos[index].isLoading = false
                switch result {
                case .success(let data):
                    repos[index].data = data
                    repos[index].error = nil
                case .failure(let error):
                    repos[index].error = error.localizedDescription
                }
                rebuildPublishedContent()
            }
        }

        rebuildPublishedContent()
    }

    private func rebuildPublishedContent() {
        wallpapers = repos.flatMap { $0.data?.items ?? [] }
        let errors = repos.compactMap { $0.error }
        loadError = errors.isEmpty ? nil : errors.joined(separator: "\n")
    }

    private func fetchRepo(source: WallpaperRepoSource, forceRefresh: Bool) async throws -> WallpaperRepoData {
        guard let url = URL(string: source.url) else { throw URLError(.badURL) }
        var request = URLRequest(url: url)
        if forceRefresh { request.cachePolicy = .reloadIgnoringLocalCacheData }

        let (data, response) = try await URLSession.shared.data(for: request)
        try Self.validate(response)
        let manifestURL = response.url ?? url
        var baseURL = manifestURL.deletingLastPathComponent().appendingPathComponent("", isDirectory: true)

        struct RepoJSON: Decodable {
            let repo_name: String?
            let repo_author: String?
            let repo_icon: String?
            let base_url: String?
            let wallpapers: [WallpaperGalleryItem]
        }

        let name: String
        let author: String?
        let icon: String?
        let items: [WallpaperGalleryItem]
        if let decoded = try? JSONDecoder().decode([WallpaperGalleryItem].self, from: data) {
            name = defaultWallpaperRepoName(for: source) ?? url.deletingPathExtension().lastPathComponent
            author = nil
            icon = nil
            items = decoded
        } else {
            let decoded = try JSONDecoder().decode(RepoJSON.self, from: data)
            name = decoded.repo_name ?? defaultWallpaperRepoName(for: source) ?? url.deletingPathExtension().lastPathComponent
            author = decoded.repo_author
            icon = decoded.repo_icon
            items = decoded.wallpapers
            if let manifestBase = decoded.base_url,
               let resolvedBase = URL(string: manifestBase, relativeTo: manifestURL)?.absoluteURL {
                baseURL = resolvedBase.appendingPathComponent("", isDirectory: true)
            }
        }

        let mapped = items.map { decoded in
            var wallpaper = decoded
            wallpaper.category = source.category
            wallpaper.sourceURL = source.url
            wallpaper.baseURL = baseURL
            return wallpaper
        }
        return WallpaperRepoData(name: name, author: author, icon: icon, items: mapped)
    }

    private func defaultWallpaperRepoName(for source: WallpaperRepoSource) -> String? {
        guard let index = defaultWallpaperRepos.firstIndex(of: source) else { return nil }
        switch index {
        case 0: return "Cowabunga"
        case 1: return "Apple"
        case 2: return "CaPlayground"
        default: return nil
        }
    }

    private func resolvedURL(_ path: String, baseURL: URL?) -> URL? {
        let trimmed = path.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let escaped = trimmed.replacingOccurrences(of: " ", with: "%20")
        let candidate = URL(string: escaped, relativeTo: baseURL)?.absoluteURL
            ?? baseURL?.appendingPathComponent(trimmed)
        guard let result = candidate, let scheme = result.scheme?.lowercased(),
              ["http", "https"].contains(scheme), result.host != nil else { return nil }
        return result
    }

    private static func validate(_ response: URLResponse) throws {
        guard let response = response as? HTTPURLResponse,
              (200..<300).contains(response.statusCode) else {
            throw URLError(.badServerResponse)
        }
    }

    private static func safeFilename(_ name: String) -> String {
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: " -_"))
        let cleaned = String(name.unicodeScalars.map { allowed.contains($0) ? Character($0) : "-" })
        let trimmed = cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "wallpaper" : trimmed
    }
}

private func loadWallpaperRepoSources() -> [WallpaperRepoSource] {
    let defaults = UserDefaults.standard
    if let data = defaults.data(forKey: wallpaperRepoKey),
       var sources = try? JSONDecoder().decode([WallpaperRepoSource].self, from: data) {
        if !defaults.bool(forKey: wallpaperCaPlaygroundMigrationKey) {
            if !sources.isEmpty,
               let caPlayground = defaultWallpaperRepos.last,
               !sources.contains(where: { $0.url == caPlayground.url }) {
                sources.append(caPlayground)
                saveWallpaperRepoSources(sources)
            }
            defaults.set(true, forKey: wallpaperCaPlaygroundMigrationKey)
        }
        var seen = Set<String>()
        return sources.filter { seen.insert($0.url).inserted }
    }
    defaults.set(true, forKey: wallpaperCaPlaygroundMigrationKey)
    return defaultWallpaperRepos
}

private func saveWallpaperRepoSources(_ sources: [WallpaperRepoSource]) {
    if let encoded = try? JSONEncoder().encode(sources) {
        UserDefaults.standard.set(encoded, forKey: wallpaperRepoKey)
    }
}
