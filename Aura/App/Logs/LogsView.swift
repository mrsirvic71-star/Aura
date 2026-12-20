import SwiftUI
import UIKit


private struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

struct LogsView: View {
    @ObservedObject var logger: Logger

    @State private var selectedCategory: LogCategory? = nil
    @State private var selectedLevel: LogLevel? = nil
    private struct Export: Identifiable {
        let id = UUID()
        let url: URL
    }
    @State private var export: Export?
    @State private var unavailable = false
    @State private var showClearConfirm = false
    @State private var copiedEntryID: Int? = nil

    private func share(previous: Bool) {
        guard let url = logger.exportURL(previous: previous) else {
            unavailable = true
            return
        }
        export = Export(url: url)
    }

    private var filteredEntries: [LogEntry] {
        logger.entries.filter { entry in
            (selectedCategory == nil || entry.category == selectedCategory)
            && (selectedLevel == nil || entry.level == selectedLevel)
        }
    }

    var body: some View {



        Group {
            if filteredEntries.isEmpty {
                emptyStateView
            } else {
                List {
                    Section {
                        ForEach(filteredEntries) { entry in
                            logRow(entry).winterRow()
                        }
                    }
                }
                .listStyle(.insetGrouped)
            }
        }
        .winterSurface()
        .navigationTitle(L("Системный журнал"))
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItemGroup(placement: .navigationBarLeading) {
                filterMenu
            }
            ToolbarItemGroup(placement: .navigationBarTrailing) {
                Menu {
                    Button {
                        share(previous: false)
                    } label: {
                        Label(L("Поделиться файлом лога"), systemImage: "square.and.arrow.up")
                    }
                    Button {
                        share(previous: true)
                    } label: {
                        Label(L("Поделиться журналом предыдущего запуска"), systemImage: "clock.arrow.circlepath")
                    }
                    Button {
                        copyToClipboard(filteredEntries.map(\.message).joined(separator: "\n"))
                    } label: {
                        Label(L("Скопировать видимые записи"), systemImage: "doc.on.doc")
                    }
                    Button(role: .destructive) {
                        showClearConfirm = true
                    } label: {
                        Label(L("Очистить текущий и предыдущий журналы?"), systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .confirmationDialogCompat(
            L("Очистить текущий и предыдущий журналы?"),
            isPresented: $showClearConfirm,
            destructiveTitle: L("Удалить всё"),
            cancelTitle: L("Отмена")
        ) {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            logger.clear()
        }
        .alert(isPresented: $unavailable) {
            Alert(title: Text(L("Журнал пуст или недоступен")), dismissButton: .default(Text("OK")))
        }
        .sheet(item: $export) { item in
            ShareSheet(items: [item.url])
        }
    }



    private var filterMenu: some View {
        Menu {
            Section(L("Уровень")) {
                Button {
                    selectedLevel = nil
                } label: {
                    if selectedLevel == nil { Label(L("Все"), systemImage: "checkmark") } else { Text(L("Все")) }
                }
                ForEach(LogLevel.allCases, id: \.self) { level in
                    Button {
                        selectedLevel = level
                    } label: {
                        if selectedLevel == level {
                            Label(level.label, systemImage: "checkmark")
                        } else {
                            Text(level.label)
                        }
                    }
                }
            }
            Section(L("Категория")) {
                Button {
                    selectedCategory = nil
                } label: {
                    if selectedCategory == nil { Label(L("Все"), systemImage: "checkmark") } else { Text(L("Все")) }
                }
                ForEach(LogCategory.allCases) { category in
                    Button {
                        selectedCategory = category
                    } label: {
                        if selectedCategory == category {
                            Label(category.label, systemImage: "checkmark")
                        } else {
                            Text(category.label)
                        }
                    }
                }
            }
        } label: {
            Image(systemName: (selectedCategory != nil || selectedLevel != nil) ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
        }
    }

    @ViewBuilder
    private var emptyStateView: some View {
        VStack(spacing: 12) {
            Image(systemName: "doc.text.magnifyingglass")
                .font(.system(size: 44, weight: .regular))
                .foregroundStyle(.secondary)

            Text(L("Ничего не найдено"))
                .font(.headline)

            Text(L("В данном разделе пока нет записей под выбранный фильтр."))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 36)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(WinterGlass())
    }



    private func logRow(_ entry: LogEntry) -> some View {
        let color = entry.level.tint
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Label(entry.level.label, systemImage: entry.level.iconName)
                    .font(.caption.bold())
                    .foregroundColor(color)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(color.opacity(0.15), in: Capsule())
                Spacer(minLength: 0)
                Text(entry.timestamp.formatted(date: .omitted, time: .standard))
                    .font(.caption.monospacedDigit())
                    .foregroundColor(.secondary)
            }
            Text(entry.message)
                .font(.system(.subheadline, design: .monospaced))
                .foregroundColor(.primary)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                Label(entry.category.label, systemImage: entry.category.iconName)
                    .foregroundColor(.secondary)
                if entry.repeatCount > 1 {
                    Text("×\(entry.repeatCount)").bold().foregroundColor(color)
                }
                Spacer(minLength: 0)
                if copiedEntryID == entry.id {
                    Image(systemName: "checkmark.circle.fill").foregroundColor(.green)
                }
            }
            .font(.caption)
        }
        .padding(.leading, 14)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .leading) {
            Capsule().fill(color).frame(width: 4).padding(.vertical, 10)
        }
        .background(LinearGradient(colors: [color.opacity(0.09), .clear],
                                   startPoint: .leading, endPoint: .trailing))
        .contentShape(Rectangle())
        .onTapGesture {
            copyToClipboard(entry.message, entryID: entry.id)
        }
        .swipeActionsCompat {
            Button {
                copyToClipboard(entry.message, entryID: entry.id)
            } label: {
                Label(L("Скопировать строку"), systemImage: "doc.on.doc")
            }
            .tintCompat(.blue)
        }
        .contextMenu {
            Button {
                copyToClipboard(entry.message, entryID: entry.id)
            } label: {
                Label(L("Скопировать строку"), systemImage: "doc.on.doc")
            }
        }
    }

    private func copyToClipboard(_ text: String, entryID: Int? = nil) {
        UIPasteboard.general.string = text
        UIImpactFeedbackGenerator(style: .light).impactOccurred()

        withAnimation(.easeOut(duration: 0.15)) {
            copiedEntryID = entryID
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            withAnimation(.easeOut(duration: 0.15)) {
                if copiedEntryID == entryID {
                    copiedEntryID = nil
                }
            }
        }
    }
}
