import Foundation
import SwiftUI
import ObjectiveC.runtime

nonisolated struct AppLanguage: Identifiable, Hashable {
    let code: String
    let nativeName: String
    let englishName: String

    var id: String { code }
}

nonisolated enum AppLanguageCatalog {
    static let languages: [AppLanguage] = [
        AppLanguage(code: "ar", nativeName: "العربية", englishName: "Arabic"),
        AppLanguage(code: "as", nativeName: "অসমীয়া", englishName: "Assamese"),
        AppLanguage(code: "az", nativeName: "Azərbaycanca", englishName: "Azerbaijani"),
        AppLanguage(code: "be", nativeName: "Беларуская", englishName: "Belarusian"),
        AppLanguage(code: "bg", nativeName: "Български", englishName: "Bulgarian"),
        AppLanguage(code: "bn", nativeName: "বাংলা", englishName: "Bengali"),
        AppLanguage(code: "bs", nativeName: "Bosanski", englishName: "Bosnian"),
        AppLanguage(code: "ca", nativeName: "Català", englishName: "Catalan"),
        AppLanguage(code: "cs", nativeName: "Čeština", englishName: "Czech"),
        AppLanguage(code: "da", nativeName: "Dansk", englishName: "Danish"),
        AppLanguage(code: "de", nativeName: "Deutsch", englishName: "German"),
        AppLanguage(code: "el", nativeName: "Ελληνικά", englishName: "Greek"),
        AppLanguage(code: "en", nativeName: "English", englishName: "English"),
        AppLanguage(code: "en-AU", nativeName: "English (Australia)", englishName: "English (Australia)"),
        AppLanguage(code: "en-GB", nativeName: "English (UK)", englishName: "English (UK)"),
        AppLanguage(code: "en-IN", nativeName: "English (India)", englishName: "English (India)"),
        AppLanguage(code: "en-US", nativeName: "English (US)", englishName: "English (US)"),
        AppLanguage(code: "es", nativeName: "Español", englishName: "Spanish"),
        AppLanguage(code: "es-419", nativeName: "Español (Latinoamérica)", englishName: "Spanish (Latin America)"),
        AppLanguage(code: "es-MX", nativeName: "Español (México)", englishName: "Spanish (Mexico)"),
        AppLanguage(code: "es-US", nativeName: "Español (EE. UU.)", englishName: "Spanish (United States)"),
        AppLanguage(code: "et", nativeName: "Eesti", englishName: "Estonian"),
        AppLanguage(code: "fa", nativeName: "فارسی", englishName: "Persian"),
        AppLanguage(code: "fi", nativeName: "Suomi", englishName: "Finnish"),
        AppLanguage(code: "fil", nativeName: "Filipino", englishName: "Filipino"),
        AppLanguage(code: "fr", nativeName: "Français", englishName: "French"),
        AppLanguage(code: "fr-CA", nativeName: "Français (Canada)", englishName: "French (Canada)"),
        AppLanguage(code: "gu", nativeName: "ગુજરાતી", englishName: "Gujarati"),
        AppLanguage(code: "he", nativeName: "עברית", englishName: "Hebrew"),
        AppLanguage(code: "hi", nativeName: "हिन्दी", englishName: "Hindi"),
        AppLanguage(code: "hr", nativeName: "Hrvatski", englishName: "Croatian"),
        AppLanguage(code: "hu", nativeName: "Magyar", englishName: "Hungarian"),
        AppLanguage(code: "hy", nativeName: "Հայերեն", englishName: "Armenian"),
        AppLanguage(code: "id", nativeName: "Bahasa Indonesia", englishName: "Indonesian"),
        AppLanguage(code: "is", nativeName: "Íslenska", englishName: "Icelandic"),
        AppLanguage(code: "it", nativeName: "Italiano", englishName: "Italian"),
        AppLanguage(code: "ja", nativeName: "日本語", englishName: "Japanese"),
        AppLanguage(code: "ka", nativeName: "ქართული", englishName: "Georgian"),
        AppLanguage(code: "kk", nativeName: "Қазақша", englishName: "Kazakh"),
        AppLanguage(code: "km", nativeName: "ខ្មែរ", englishName: "Khmer"),
        AppLanguage(code: "kn", nativeName: "ಕನ್ನಡ", englishName: "Kannada"),
        AppLanguage(code: "ko", nativeName: "한국어", englishName: "Korean"),
        AppLanguage(code: "ky", nativeName: "Кыргызча", englishName: "Kyrgyz"),
        AppLanguage(code: "lo", nativeName: "ລາວ", englishName: "Lao"),
        AppLanguage(code: "lt", nativeName: "Lietuvių", englishName: "Lithuanian"),
        AppLanguage(code: "lv", nativeName: "Latviešu", englishName: "Latvian"),
        AppLanguage(code: "mk", nativeName: "Македонски", englishName: "Macedonian"),
        AppLanguage(code: "ml", nativeName: "മലയാളം", englishName: "Malayalam"),
        AppLanguage(code: "mn", nativeName: "Монгол", englishName: "Mongolian"),
        AppLanguage(code: "mr", nativeName: "मराठी", englishName: "Marathi"),
        AppLanguage(code: "ms", nativeName: "Bahasa Melayu", englishName: "Malay"),
        AppLanguage(code: "my", nativeName: "မြန်မာ", englishName: "Burmese"),
        AppLanguage(code: "nb", nativeName: "Norsk bokmål", englishName: "Norwegian Bokmål"),
        AppLanguage(code: "ne", nativeName: "नेपाली", englishName: "Nepali"),
        AppLanguage(code: "nl", nativeName: "Nederlands", englishName: "Dutch"),
        AppLanguage(code: "or", nativeName: "ଓଡ଼ିଆ", englishName: "Odia"),
        AppLanguage(code: "pa", nativeName: "ਪੰਜਾਬੀ", englishName: "Punjabi"),
        AppLanguage(code: "pl", nativeName: "Polski", englishName: "Polish"),
        AppLanguage(code: "pt-BR", nativeName: "Português (Brasil)", englishName: "Portuguese (Brazil)"),
        AppLanguage(code: "pt-PT", nativeName: "Português (Portugal)", englishName: "Portuguese (Portugal)"),
        AppLanguage(code: "ro", nativeName: "Română", englishName: "Romanian"),
        AppLanguage(code: "ru", nativeName: "Русский", englishName: "Russian"),
        AppLanguage(code: "si", nativeName: "සිංහල", englishName: "Sinhala"),
        AppLanguage(code: "sk", nativeName: "Slovenčina", englishName: "Slovak"),
        AppLanguage(code: "sl", nativeName: "Slovenščina", englishName: "Slovenian"),
        AppLanguage(code: "sq", nativeName: "Shqip", englishName: "Albanian"),
        AppLanguage(code: "sr", nativeName: "Српски", englishName: "Serbian"),
        AppLanguage(code: "sr-Latn", nativeName: "Srpski (latinica)", englishName: "Serbian (Latin)"),
        AppLanguage(code: "sv", nativeName: "Svenska", englishName: "Swedish"),
        AppLanguage(code: "sw", nativeName: "Kiswahili", englishName: "Swahili"),
        AppLanguage(code: "ta", nativeName: "தமிழ்", englishName: "Tamil"),
        AppLanguage(code: "te", nativeName: "తెలుగు", englishName: "Telugu"),
        AppLanguage(code: "tg", nativeName: "Тоҷикӣ", englishName: "Tajik"),
        AppLanguage(code: "th", nativeName: "ไทย", englishName: "Thai"),
        AppLanguage(code: "tr", nativeName: "Türkçe", englishName: "Turkish"),
        AppLanguage(code: "uk", nativeName: "Українська", englishName: "Ukrainian"),
        AppLanguage(code: "ur", nativeName: "اردو", englishName: "Urdu"),
        AppLanguage(code: "uz", nativeName: "Oʻzbekcha", englishName: "Uzbek"),
        AppLanguage(code: "vi", nativeName: "Tiếng Việt", englishName: "Vietnamese"),
        AppLanguage(code: "yue", nativeName: "粵語", englishName: "Cantonese"),
        AppLanguage(code: "zh-Hans", nativeName: "中文 (简体)", englishName: "Chinese (Simplified)"),
        AppLanguage(code: "zh-Hant", nativeName: "中文 (繁體)", englishName: "Chinese (Traditional)"),
        AppLanguage(code: "zh-HK", nativeName: "中文 (香港)", englishName: "Chinese (Hong Kong)"),
        AppLanguage(code: "zu", nativeName: "isiZulu", englishName: "Zulu")
    ].sorted { $0.englishName.localizedCaseInsensitiveCompare($1.englishName) == .orderedAscending }

    static let codes: [String] = languages.map(\.code)

    static var pickerEntries: [(String, String)] {
        languages.map { ($0.nativeName, $0.code) }
    }

    static func language(for code: String) -> AppLanguage? {
        let normalized = code
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "_", with: "-")
        return languages.first { $0.code.caseInsensitiveCompare(normalized) == .orderedSame }
    }

    static func canonicalCode(for input: String) -> String? {
        language(for: input)?.code
    }

    static func resolveLanguageCode(_ identifier: String) -> String {
        let normalized = identifier
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "_", with: "-")
        guard !normalized.isEmpty else { return "en" }
        if let exact = codes.first(where: { $0.caseInsensitiveCompare(normalized) == .orderedSame }) {
            return exact
        }

        let lower = normalized.lowercased()
        let parts = lower.split(separator: "-").map(String.init)
        guard let base = parts.first else { return "en" }

        if base == "zh" {
            if lower.contains("hant") || lower.contains("-tw") || lower.contains("-hk") || lower.contains("-mo") {
                return (lower.contains("-hk") || lower.contains("-mo")) ? "zh-HK" : "zh-Hant"
            }
            return "zh-Hans"
        }
        if base == "sr" {
            return lower.contains("latn") ? "sr-Latn" : "sr"
        }

        switch base {
        case "no": return "nb"
        case "iw": return "he"
        case "in": return "id"
        case "tl": return "fil"
        case "mo": return "ro"
        default: break
        }

        if parts.count >= 2 {
            let regionCandidate = "\(base)-\(parts[1])"
            if let match = codes.first(where: { $0.lowercased() == regionCandidate }) {
                return match
            }
        }
        if let baseMatch = codes.first(where: { $0.lowercased() == base }) {
            return baseMatch
        }
        if base == "pt" { return "pt-BR" }
        if base == "es" { return "es" }
        return "en"
    }
}

nonisolated enum AppLocalization {
    private static let missingValue = "__SWISSKNIFE_MISSING__"
    private static let cacheLock = NSLock()
    nonisolated(unsafe) private static var bundleCache: [String: Bundle] = [:]
    nonisolated(unsafe) private static var swizzled = false

    static var systemLanguageCode: String {
        let preferred = Locale.preferredLanguages.first ?? "en"
        return AppLanguageCatalog.resolveLanguageCode(preferred)
    }

    /// Keeps the default passcode keypad language on the base system language
    /// (for example, `en-US` -> `en`), matching iOS TelephonyUI cache names.
    static var systemPasscodeLanguageCode: String {
        let preferred = Locale.preferredLanguages.first ?? "en"
        let lower = preferred
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "_", with: "-")
            .lowercased()
        let parts = lower.split(separator: "-").map(String.init)
        guard let base = parts.first else { return "en" }

        if base == "zh" {
            if lower.contains("hant") || lower.contains("-tw") || lower.contains("-hk") || lower.contains("-mo") {
                return "zh-Hant"
            }
            return "zh-Hans"
        }
        if base == "pt" { return "pt-BR" }
        if base == "sr" { return lower.contains("latn") ? "sr-Latn" : "sr" }

        let normalizedBase: String
        switch base {
        case "no": normalizedBase = "nb"
        case "iw": normalizedBase = "he"
        case "in": normalizedBase = "id"
        case "tl": normalizedBase = "fil"
        case "mo": normalizedBase = "ro"
        default: normalizedBase = base
        }
        if let match = AppLanguageCatalog.codes.first(where: { $0.lowercased() == normalizedBase }) {
            return match
        }
        return "en"
    }

    static var selectedLanguageCode: String {
        if let stored = UserDefaults.standard.string(forKey: "selectedAppLanguage"), !stored.isEmpty {
            return AppLanguageCatalog.resolveLanguageCode(stored)
        }
        return systemLanguageCode
    }

    static func bootstrap() {
        installBundleSwizzleIfNeeded()
        if let stored = UserDefaults.standard.string(forKey: "selectedAppLanguage"), !stored.isEmpty {
            let resolved = AppLanguageCatalog.resolveLanguageCode(stored)
            if resolved != stored {
                UserDefaults.standard.set(resolved, forKey: "selectedAppLanguage")
            }
            UserDefaults.standard.set([resolved], forKey: "AppleLanguages")
            UserDefaults.standard.synchronize()
        }
    }

    static func apply(_ code: String) {
        let resolved = AppLanguageCatalog.resolveLanguageCode(code)
        UserDefaults.standard.set(resolved, forKey: "selectedAppLanguage")
        UserDefaults.standard.set([resolved], forKey: "AppleLanguages")
        UserDefaults.standard.synchronize()
        NotificationCenter.default.post(name: .appLanguageDidChange, object: resolved)
    }

    static func localized(_ key: String, language: String? = nil) -> String {
        let code = language.map { AppLanguageCatalog.resolveLanguageCode($0) } ?? selectedLanguageCode
        return localizedValue(for: key, language: code) ?? key
    }

    private static func localizedValue(for key: String, language code: String) -> String? {
        if let bundle = bundle(for: code) {
            let value = bundle.localizedString(forKey: key, value: missingValue, table: "Localizable")
            if value != missingValue { return value }
        }
        if code != "en", let enBundle = bundle(for: "en") {
            let value = enBundle.localizedString(forKey: key, value: missingValue, table: "Localizable")
            if value != missingValue { return value }
        }
        return nil
    }

    fileprivate static func overriddenLocalizedString(forKey key: String, table tableName: String?) -> String? {
        guard tableName == nil || tableName == "Localizable" else { return nil }
        return localizedValue(for: key, language: selectedLanguageCode)
    }

    private static func bundle(for code: String) -> Bundle? {
        cacheLock.lock()
        defer { cacheLock.unlock() }
        if let cached = bundleCache[code] { return cached }
        guard let path = Bundle.main.path(forResource: code, ofType: "lproj"),
              let bundle = Bundle(path: path) else { return nil }
        bundleCache[code] = bundle
        return bundle
    }

    private static func installBundleSwizzleIfNeeded() {
        guard !swizzled else { return }
        swizzled = true
        guard let original = class_getInstanceMethod(Bundle.self, #selector(Bundle.localizedString(forKey:value:table:))),
              let replacement = class_getInstanceMethod(Bundle.self, #selector(Bundle.sk_localizedString(forKey:value:table:))) else { return }
        method_exchangeImplementations(original, replacement)
    }
}

nonisolated extension Bundle {
    @objc func sk_localizedString(forKey key: String, value: String?, table tableName: String?) -> String {
        if self === Bundle.main,
           let override = AppLocalization.overriddenLocalizedString(forKey: key, table: tableName) {
            return override
        }
        return self.sk_localizedString(forKey: key, value: value, table: tableName)
    }
}

extension Notification.Name {
    static let appLanguageDidChange = Notification.Name("Aura.appLanguageDidChange")
}

@inline(__always)
nonisolated func L(_ key: String) -> String {
    AppLocalization.localized(key)
}

@inline(__always)
nonisolated func L(_ key: String, _ args: CVarArg...) -> String {
    let format = AppLocalization.localized(key)
    return String(format: format, arguments: args)
}

func applyAppLanguage(_ languageCode: String) {
    AppLocalization.apply(languageCode)
}
