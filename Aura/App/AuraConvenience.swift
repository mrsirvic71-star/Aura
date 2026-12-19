import SwiftUI
import Foundation
import Combine

struct AuraNotice: Identifiable, Codable {
    let id: UUID
    let title: String
    let detail: String
    let date: Date
    let failed: Bool
}

@MainActor
final class AuraInbox: ObservableObject {
    static let shared = AuraInbox()
    @Published private(set) var notices: [AuraNotice] = (try? JSONDecoder().decode([AuraNotice].self,
        from: UserDefaults.standard.data(forKey: "auraInbox") ?? Data())) ?? []

    func post(_ title: String, _ detail: String, failed: Bool = false) {
        notices.insert(AuraNotice(id: UUID(), title: title, detail: detail, date: Date(), failed: failed), at: 0)
        notices = Array(notices.prefix(50))
        if let data = try? JSONEncoder().encode(notices) { UserDefaults.standard.set(data, forKey: "auraInbox") }
    }
}

private struct AuraRelease: Decodable {
    let tag_name: String
    let body: String?
    let name: String?
}

struct AuraInboxView: View {
    @ObservedObject private var inbox = AuraInbox.shared
    @State private var checking = false
    @State private var status = ""
    @State private var notes = ""
    private let installed = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""

    var body: some View {
        List {
            Section(header: Text(L("Версия Aura") + " " + installed)) {
                Button { Task { await check() } } label: {
                    HStack {
                        Label(L("Проверить обновления"), systemImage: "arrow.triangle.2.circlepath")
                        if checking { Spacer(); ProgressView() }
                    }
                }.disabled(checking)
                if !status.isEmpty { Text(status).bold() }
                if !notes.isEmpty { Text(verbatim: notes).font(.footnote).textSelection(.enabled) }
            }.winterRow()
            Section(header: Text(L("Последние события"))) {
                if inbox.notices.isEmpty { Text(L("Уведомлений пока нет")).foregroundColor(.secondary) }
                ForEach(inbox.notices) { item in
                    VStack(alignment: .leading, spacing: 5) {
                        Label(item.title, systemImage: item.failed ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                            .foregroundColor(item.failed ? .orange : .mint).font(.headline)
                        Text(item.detail).font(.subheadline)
                        Text(item.date.formatted(date: .abbreviated, time: .shortened)).font(.caption).foregroundColor(.secondary)
                    }.winterRow()
                }
            }
        }.winterSurface().navigationTitle(L("Уведомления"))
    }

    private func version(_ text: String) -> [Int]? {
        let value = text.lowercased().hasPrefix("v") ? String(text.dropFirst()) : text
        let parts = value.split(separator: ".", omittingEmptySubsequences: false)
        let digits = parts.compactMap { Int($0) }
        guard !digits.isEmpty, digits.count == parts.count, digits.allSatisfy({ $0 >= 0 }) else { return nil }
        return digits + Array(repeating: 0, count: max(0, 4 - digits.count))
    }

    @MainActor private func check() async {
        guard !checking else { return }
        checking = true
        status = ""
        notes = ""
        defer { checking = false }
        do {
            let url = URL(string: "https://api.github.com/repos/mrsirvic71-star/Aura/releases/latest")!
            let (data, response) = try await URLSession.shared.data(from: url)
            guard let http = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
            if http.statusCode == 404 {
                status = L("Нет доступного публичного релиза")
                return
            }
            guard http.statusCode == 200 else { throw URLError(.badServerResponse) }
            let release = try JSONDecoder().decode(AuraRelease.self, from: data)
            if let local = version(installed), let remote = version(release.tag_name) {
                status = local.lexicographicallyPrecedes(remote) ? L("Доступна версия") + " " + release.tag_name : L("Новых версий нет")
            } else { status = L("Последний релиз") + " " + release.tag_name }
            notes = [release.name, release.body].compactMap { $0 }.joined(separator: "\n\n")
        } catch { status = L("Ошибка проверки") + " · " + error.localizedDescription }
    }
}

struct AuraDuplicates: View {
    @State private var copies: [AuraSavedFile] = []
    @State private var scanning = false
    @State private var finished = false
    @State private var confirm = false
    @State private var result = ""

    var body: some View {
        List {
            Section {
                Text(L("Сравниваем файлы по содержимому. Самая новая копия каждой группы останется в библиотеке."))
                Button { scan() } label: {
                    Label(L("Найти дубликаты"), systemImage: "doc.on.doc")
                }.disabled(scanning)
                if scanning { ProgressView() }
                if !result.isEmpty { Text(result) }
                if finished && copies.isEmpty && result.isEmpty { Text(L("Дубликатов нет")) }
                if !copies.isEmpty {
                    let bytes = copies.reduce(Int64(0)) { $0 + Int64($1.size) }
                    Button(role: .destructive) { confirm = true } label: {
                        Text(L("Освободить") + " " + ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file))
                    }.disabled(scanning)
                }
            }.winterRow()
            ForEach(copies) { file in
                VStack(alignment: .leading) {
                    Text(file.title)
                    Text(file.date.formatted()).font(.caption).foregroundColor(.secondary)
                }.winterRow()
            }
        }
        .winterSurface().navigationTitle(L("Дубликаты"))
        .confirmationDialog(L("Удалить перечисленные копии?"), isPresented: $confirm, titleVisibility: .visible) {
            Button(L("Удалить копии"), role: .destructive) { scan(remove: true) }
        }
    }

    private func scan(remove: Bool = false) {
        guard !scanning else { return }
        let approved = remove ? Set(copies.map(\.id)) : Set<String>()
        scanning = true
        result = ""
        Task {
            let outcome = await Task.detached(priority: .utility) {
                let files = AuraSavedFile.scan()
                var keep: [Int: [URL]] = [:]
                var extra: [AuraSavedFile] = []
                var removed = 0
                let fm = FileManager.default
                for file in files where file.size > 0 {
                    guard let info = try? file.url.resourceValues(forKeys: [.isSymbolicLinkKey]),
                          info.isSymbolicLink == false else { continue }
                    if let original = keep[file.size]?.first(where: { fm.contentsEqual(atPath: $0.path, andPath: file.url.path) }) {
                        if approved.contains(file.id), fm.fileExists(atPath: original.path),
                           fm.contentsEqual(atPath: original.path, andPath: file.url.path) {
                            do {
                                try fm.removeItem(at: file.url)
                                removed += 1
                                let cover = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
                                    .appendingPathComponent("AuraCovers", isDirectory: true).appendingPathComponent(file.id + ".jpg")
                                try? fm.removeItem(at: cover)
                                continue
                            } catch { /* Keep the item visible for retry. */ }
                        }
                        extra.append(file)
                    } else { keep[file.size, default: []].append(file.url) }
                }
                return (extra, removed)
            }.value
            copies = outcome.0
            if remove {
                result = L("Удалено копий") + " · \(outcome.1) / \(approved.count)"
                AuraInbox.shared.post(L("Дубликаты"), result, failed: outcome.1 != approved.count)
            }
            scanning = false
            finished = true
        }
    }
}
