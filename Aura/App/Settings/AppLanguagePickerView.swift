import SwiftUI

struct AppLanguagePickerView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("selectedAppLanguage") private var selectedAppLanguage: String = ""
    @State private var query: String = ""

    private var currentLanguageCode: String {
        if selectedAppLanguage.isEmpty {
            return AppLocalization.systemLanguageCode
        }
        return AppLanguageCatalog.resolveLanguageCode(selectedAppLanguage)
    }

    private var filteredLanguages: [AppLanguage] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return AppLanguageCatalog.languages }
        return AppLanguageCatalog.languages.filter { language in
            language.nativeName.localizedCaseInsensitiveContains(trimmed)
                || language.englishName.localizedCaseInsensitiveContains(trimmed)
                || language.code.localizedCaseInsensitiveContains(trimmed)
        }
    }

    var body: some View {
        NavigationView {
            List {
                Section {
                    ForEach(filteredLanguages) { language in
                        Button {
                            applyAppLanguage(language.code)
                            UserDefaults.standard.set(language.code, forKey: "selectedPasscodeLanguage")
                            dismiss()
                        } label: {
                            HStack(spacing: 12) {
                                Text(language.nativeName)
                                    .foregroundColor(.primary)
                                Spacer(minLength: 8)
                                Text(language.code)
                                    .font(.caption.monospaced())
                                    .foregroundColor(.secondary)
                                if currentLanguageCode == language.code {
                                    Image(systemName: "checkmark")
                                        .foregroundColor(.accentColor)
                                        .font(.body.weight(.semibold))
                                }
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }

                    if filteredLanguages.isEmpty {
                        Text(L("Ничего не найдено"))
                            .foregroundColor(.secondary)
                    }
                } header: {
                    Text(L("Выберите язык"))
                }
            }
            .listStyle(.insetGrouped)
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: Text(L("Поиск языка")))
            .navigationTitle(L("Язык приложения"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("Готово")) {
                        dismiss()
                    }
                }
            }
        }
        .navigationViewStyle(.stack)
    }
}

struct PasscodeLanguagePickerView: View {
    @Binding var selectedLanguage: String
    let languages: [(String, String)]
    @Environment(\.dismiss) private var dismiss
    @State private var query: String = ""

    private var filteredLanguages: [(String, String)] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return languages }
        return languages.filter { name, code in
            if name.localizedCaseInsensitiveContains(trimmed)
                || code.localizedCaseInsensitiveContains(trimmed) {
                return true
            }
            guard let language = AppLanguageCatalog.language(for: code) else { return false }
            return language.nativeName.localizedCaseInsensitiveContains(trimmed)
                || language.englishName.localizedCaseInsensitiveContains(trimmed)
        }
    }

    var body: some View {
        NavigationView {
            List {
                Section {
                    ForEach(filteredLanguages, id: \.1) { name, code in
                        Button {
                            selectedLanguage = code
                            dismiss()
                        } label: {
                            HStack(spacing: 12) {
                                Text(name)
                                    .foregroundColor(.primary)
                                Spacer(minLength: 8)
                                if selectedLanguage == code {
                                    Image(systemName: "checkmark")
                                        .foregroundColor(.accentColor)
                                        .font(.body.weight(.semibold))
                                }
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }

                    if filteredLanguages.isEmpty {
                        Text(L("Ничего не найдено"))
                            .foregroundColor(.secondary)
                    }
                } header: {
                    Text(L("Язык код-пароля"))
                }

                Section {
                    Button {
                        selectedLanguage = "custom"
                        dismiss()
                    } label: {
                        HStack(spacing: 12) {
                            Label {
                                Text(L("Свой код..."))
                            } icon: {
                                Image(systemName: "square.and.pencil")
                            }
                            .foregroundColor(.primary)
                            Spacer(minLength: 8)
                            if selectedLanguage == "custom" {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.accentColor)
                                    .font(.body.weight(.semibold))
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .listStyle(.insetGrouped)
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: Text(L("Поиск языка")))
            .navigationTitle(L("Язык код-пароля"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("Готово")) {
                        dismiss()
                    }
                }
            }
        }
        .navigationViewStyle(.stack)
    }
}
