


import Foundation
import Darwin
import Combine
import SwiftUI

let globallogger = Logger()



enum LogLevel: Int, CaseIterable {
    case debug, info, success, warning, error

    var iconName: String {
        switch self {
        case .debug: return "ellipsis.circle"
        case .info: return "info.circle.fill"
        case .success: return "checkmark.circle.fill"
        case .warning: return "exclamationmark.triangle.fill"
        case .error: return "xmark.octagon.fill"
        }
    }

    var tint: Color {
        switch self {
        case .debug: return .secondary
        case .info: return .blue
        case .success: return .green
        case .warning: return .orange
        case .error: return .red
        }
    }

    var label: String {
        switch self {
        case .debug: return L("Отладка")
        case .info: return L("Инфо")
        case .success: return L("Успех")
        case .warning: return L("Предупреждение")
        case .error: return L("Ошибка")
        }
    }
}

enum LogCategory: String, CaseIterable, Identifiable {
    case app
    case network
    case themes
    case system

    var id: String { rawValue }

    var label: String {
        switch self {
        case .app: return L("Приложение")
        case .network: return L("Сеть")
        case .themes: return L("Темы")
        case .system: return L("Система")
        }
    }

    var iconName: String {
        switch self {
        case .app: return "app.badge"
        case .network: return "wifi"
        case .themes: return "paintbrush.fill"
        case .system: return "gearshape.fill"
        }
    }





    fileprivate static func detect(from message: String) -> LogCategory {
        let l = message.lowercased()
        if l.contains("airlift") || l.contains("sparserestore") || l.contains("sparse restore") || l.contains("mobilebackup") || l.contains("wi-fi") || l.contains("vpn") || l.contains("pairing") || l.contains("сопряж") {
            return .network
        }
        if l.contains("mdc") || l.contains("escape") || l.contains("jailbreak/root") || l.contains("fontpatcher")
            || l.contains("footnotejailbreak") || l.contains("шрифт") || l.contains("тема") || l.contains("обо") || l.contains("poster") {
            return .themes
        }
        if l.contains("(ds)") || l.contains("(ka)") || l.contains("(icon)") || l.contains("(zip)")
            || l.contains("fetchkcache") || l.contains("getbmhash") || l.contains("livecontainer")
            || l.contains("kernel") || l.contains("exploit") || l.contains("panic") {
            return .system
        }
        return .app
    }

    fileprivate static func detectLevel(from message: String) -> LogLevel {
        let l = message.lowercased()
        if l.contains("error") || l.contains("fail") || l.contains("denied") || l.contains("exception") || l.contains("ошибк") {
            return .error
        }
        if l.contains("warn") || l.contains("attention") {
            return .warning
        }
        if l.contains("success") || l.contains("ready") || l.contains(" ok") || l.hasSuffix("ok") || l.contains("complete") || l.contains("успеш") {
            return .success
        }
        return .info
    }
}

struct LogEntry: Identifiable {
    let id: Int
    let timestamp: Date
    var message: String
    var level: LogLevel
    var category: LogCategory
    var repeatCount: Int = 1
}

class Logger: ObservableObject {
    @Published var logs: [String] = []
    @Published var entries: [LogEntry] = []
    private var nextEntryID = 0






    private let maxRetainedEntries = 4000
    private let trimSlack = 500

    private var lastmessage: String?
    private var repeatCount = 0
    private var lastwasdivider = false
    private var pendingdivider = false
    private var stdoutpipe: Pipe?
    private let inputLock = NSLock()
    private var pendingBytes = Data()
    private var ogstdout: Int32 = -1
    private var ogstderr: Int32 = -1
    private let fileLock = NSLock()
    private var logfileurl: URL?
    private var previousURL: URL? {
        logfileurl?.deletingLastPathComponent().appendingPathComponent("aura-previous.log")
    }

    func exportURL(previous: Bool) -> URL? {
        fileLock.lock()
        defer { fileLock.unlock() }
        guard let url = previous ? previousURL : logfileurl,
              FileManager.default.isReadableFile(atPath: url.path),
              let size = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize,
              size > 0 else { return nil }
        return url
    }

    private var logfilehandle: FileHandle?





    private var writesSinceSync = 0
    private let syncEveryNWrites = 40
    private let nobullshitkey = "loggernobullshit"
    private let ignoredlogsubstrings = [
        "Faulty glyph",
        "outline detected - replacing with a space/null glyph",
        "Gesture:",
        "tcp_output [",
        "Error Domain=",
        "com.apple.UIKit.dragInitiation",
        "OSLOG",
        "_UISystemGestureGateGestureRecognizer",
        "NSError",
        "UITouch",
        "com.apple",
        "gestureRecognizers",
        "graph: {(",
        "UILongPressGestureRecognizer",
        "UIScrollViewPanGestureRecognizer",
        "UIScrollViewDelayedTouchesBeganGestureRecognizer",
        "_UISwipeActionPanGestureRecognizer",
        "_UISecondaryClickDriverGestureRecognizer",
        "SwiftUI.UIHostingViewDebugLayer",
        "ValueType:",
        "EventType:",
        "AttributeDataLength:",
        "AttributeData:",
        "SenderID:",
        "Timestamp:",
        "TransducerType:",
        "TransducerIndex:",
        "GenerationCount:",
        "WillUpdateMask:",
        "DidUpdateMask:",
        "Pressure:",
        "AuxiliaryPressure:",
        "TiltX:",
        "TiltY:",
        "MajorRadius:",
        "MinorRadius:",
        "Accuracy:",
        "Quality:",
        "Density:",
        "Irregularity:",
        "Range:",
        "Touch:",
        "Events:",
        "ChildEvents:",
        "DisplayIntegrated:",
        "BuiltIn:",
        "EventMask:",
        "ButtonMask:",
        "Flags:",
        "Identity:",
        "Twist:",
        "X:",
        "Y:",
        "Z:",
        "Total Latency:",
        "Timestamp type:",
        "lara[",
        "};",
        "NSLayoutConstraint",
        "   \"",
    ]

    init() {
        setuplogfile()
    }





    func log(_ message: String) {
        log(message, level: nil, category: nil)
    }



    func log(_ message: String, level: LogLevel?, category: LogCategory?) {
        let resolvedLevel = level ?? LogCategory.detectLevel(from: message)
        let resolvedCategory = category ?? LogCategory.detect(from: message)

        DispatchQueue.main.async {
            let dividersEnabled = !UserDefaults.standard.bool(forKey: self.nobullshitkey)
            if dividersEnabled && self.pendingdivider {
                self.divider()
                self.pendingdivider = false
            } else if !dividersEnabled {
                self.pendingdivider = false
                self.lastwasdivider = false
            }

            if message == self.lastmessage {
                self.repeatCount += 1
                if let lastIndex = self.logs.indices.last {
                    self.logs[lastIndex] = "\(message) (\(self.repeatCount + 1)x)"
                }
                if let lastIndex = self.entries.indices.last {
                    self.entries[lastIndex].repeatCount += 1
                }
            } else {
                self.repeatCount = 0
                if dividersEnabled {
                    if self.lastwasdivider || self.logs.isEmpty {
                        self.logs.append(message)
                    } else {
                        if let lastIdx = self.logs.indices.last {
                            self.logs[lastIdx] += "\n" + message
                        }
                    }
                } else {
                    self.logs.append(message)
                }
                self.entries.append(LogEntry(id: self.nextEntryID, timestamp: Date(), message: message, level: resolvedLevel, category: resolvedCategory))
                self.nextEntryID += 1
                self.lastmessage = message
            }

            self.lastwasdivider = false
            self.trimIfNeeded()
        }

        appendtofile([message])
        emit(message)
    }

    func divider() {
        if UserDefaults.standard.bool(forKey: nobullshitkey) { return }
        DispatchQueue.main.async {
            self.lastwasdivider = true
            self.lastmessage = nil
            self.repeatCount = 0
        }
    }
    
    func enclosedlog(_ message: String) {
        if UserDefaults.standard.bool(forKey: nobullshitkey) {
            log(message)
            return
        }
        DispatchQueue.main.async {
            if !self.lastwasdivider && !self.logs.isEmpty {
                self.divider()
            }

            if self.lastwasdivider || self.logs.isEmpty {
                self.logs.append(message)
            } else {
                if let lastIdx = self.logs.indices.last {
                    self.logs[lastIdx] += "\n" + message
                }
            }

            self.lastwasdivider = false
            self.pendingdivider = true
        }
    }
    
    func flushdivider() {
        if UserDefaults.standard.bool(forKey: nobullshitkey) { return }
        DispatchQueue.main.async {
            if self.pendingdivider {
                self.divider()
                self.pendingdivider = false
            }
        }
    }

    func clear() {
        DispatchQueue.main.async {
            self.logs.removeAll()
            self.entries.removeAll()
            self.lastwasdivider = false
            self.pendingdivider = false
            self.lastmessage = nil
            self.repeatCount = 0
        }
        inputLock.lock()
        pendingBytes.removeAll()
        inputLock.unlock()
        fileLock.lock()
        defer { fileLock.unlock() }
        if let url = logfileurl {
            try? logfilehandle?.close()
            logfilehandle = nil
            try? Data().write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            if let previous = previousURL, FileManager.default.fileExists(atPath: previous.path) {
                try? Data().write(to: previous, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            }
            openLocked()
        }
    }

    func capture() {
        if stdoutpipe != nil { return }
        reopenlogfileondemand()

        let pipe = Pipe()
        stdoutpipe = pipe

        ogstdout = dup(STDOUT_FILENO)
        ogstderr = dup(STDERR_FILENO)

        setvbuf(stdout, nil, _IOLBF, 0)
        setvbuf(stderr, nil, _IOLBF, 0)

        dup2(pipe.fileHandleForWriting.fileDescriptor, STDOUT_FILENO)
        dup2(pipe.fileHandleForWriting.fileDescriptor, STDERR_FILENO)

        pipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            if data.isEmpty { return }
            self?.appendraw(data)
        }
    }

    func stopcapture() {
        guard let pipe = stdoutpipe else { return }
        pipe.fileHandleForReading.readabilityHandler = nil

        if ogstdout != -1 {
            dup2(ogstdout, STDOUT_FILENO)
            close(ogstdout)
            ogstdout = -1
        }
        if ogstderr != -1 {
            dup2(ogstderr, STDERR_FILENO)
            close(ogstderr)
            ogstderr = -1
        }

        try? pipe.fileHandleForWriting.close()
        // An in-flight readability handler may still own the read end.
        stdoutpipe = nil
        appendraw(Data(), flush: true)
        fileLock.lock()
        defer { fileLock.unlock() }
        try? logfilehandle?.synchronize()
    }

    private func appendraw(_ chunk: Data, flush: Bool = false) {
        inputLock.lock()
        defer { inputLock.unlock() }
        pendingBytes.append(chunk)
        // Decode complete lines so a split UTF-8 character cannot discard a whole chunk.
        let end: Data.Index
        if flush || pendingBytes.count >= 65536 {
            end = pendingBytes.endIndex
        } else if let newline = pendingBytes.lastIndex(of: 10) {
            end = pendingBytes.index(after: newline)
        } else {
            return
        }
        let text = String(decoding: pendingBytes[..<end], as: UTF8.self)
        pendingBytes.removeSubrange(..<end)
        let actualLines = text.split(separator: "\n").map(String.init)
        if !actualLines.isEmpty {
            let filtered = actualLines.filter { !shouldignore($0) }
            DispatchQueue.main.async {
                self.logs.append(contentsOf: filtered)
                for line in filtered {
                    self.entries.append(LogEntry(id: self.nextEntryID, timestamp: Date(), message: line, level: LogCategory.detectLevel(from: line), category: LogCategory.detect(from: line)))
                    self.nextEntryID += 1
                }
                self.trimIfNeeded()
            }
            appendtofile(filtered)
            for line in filtered {
                emit(line)
            }
        }
    }

    private func emit(_ message: String) {
        if shouldignore(message) { return }
        guard ogstdout != -1 else { return }
        let line = message + "\n"
        line.withCString { ptr in
            _ = Darwin.write(ogstdout, ptr, strlen(ptr))
        }
    }

    private func shouldignore(_ message: String) -> Bool {
        let trimmed = message.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return true
        }
        if isgarbageline(trimmed) {
            return true
        }
        for fragment in ignoredlogsubstrings {
            if message.contains(fragment) {
                return true
            }
        }
        return false
    }

    private func isgarbageline(_ line: String) -> Bool {
        let allowed = CharacterSet(charactersIn: "0123456789-+|*.:(){}[]/\\_ \t")
        if line.unicodeScalars.allSatisfy({ allowed.contains($0) }) {
            return true
        }
        if line == ")}" || line == ")}," || line == ")}))" {
            return true
        }
        return false
    }

    private func setuplogfile() {
        let manager = FileManager.default
        guard let docs = manager.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
        let url = docs.appendingPathComponent("aura.log")
        logfileurl = url
        // Atomic rotation on the same volume. If it fails, keep appending to the existing log.
        if let previous = previousURL,
           let size = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize, size > 0 {
            if Darwin.rename(url.path, previous.path) == 0 {
                try? manager.setAttributes([.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication],
                                           ofItemAtPath: previous.path)
            }
        }
        openLocked()

        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        let separator = L("Aura запущен: %@", formatter.string(from: Date()))
        self.logs = [separator]
        self.entries = [LogEntry(id: nextEntryID, timestamp: Date(), message: separator, level: .info, category: .app)]
        nextEntryID += 1
        self.lastwasdivider = true

        if let data = (separator + "\n").data(using: .utf8) {
            try? logfilehandle?.write(contentsOf: data)
            try? logfilehandle?.synchronize()
        }
    }

    private func reopenlogfileondemand() {
        fileLock.lock()
        defer { fileLock.unlock() }
        openLocked()
    }

    private func openLocked() {
        if logfilehandle != nil { return }
        writesSinceSync = 0
        guard let url = logfileurl else { return }
        if !FileManager.default.fileExists(atPath: url.path) {
            FileManager.default.createFile(atPath: url.path, contents: nil, attributes: [
                FileAttributeKey.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication
            ])
        }
        logfilehandle = try? FileHandle(forWritingTo: url)
        _ = try? logfilehandle?.seekToEnd()
    }











    private func appendtofile(_ lines: [String]) {
        let filtered = lines.filter { !shouldignore($0) }
        guard !filtered.isEmpty else { return }
        let text = filtered.joined(separator: "\n") + "\n"
        guard let data = text.data(using: .utf8) else { return }
        fileLock.lock()
        defer { fileLock.unlock() }
        guard let handle = logfilehandle else { return }
        try? handle.write(contentsOf: data)

        writesSinceSync += 1
        if writesSinceSync >= syncEveryNWrites {
            writesSinceSync = 0
            try? handle.synchronize()
        }
    }






    private func trimIfNeeded() {
        if let last = logs.indices.last, logs[last].utf8.count > 65536 {
            logs[last] = String(logs[last].suffix(16384))
        }
        let overflow = entries.count - (maxRetainedEntries + trimSlack)
        guard overflow > 0 else { return }
        let dropCount = overflow + trimSlack
        entries.removeFirst(min(dropCount, entries.count))
        if logs.count > maxRetainedEntries + trimSlack {
            logs.removeFirst(min(dropCount, logs.count))
        }
    }
}

extension Logger {
    nonisolated static func russianDescription(of error: Error) -> String {
        let nsError = error as NSError
        if nsError.domain == NSURLErrorDomain {
            switch URLError.Code(rawValue: nsError.code) {
            case .badURL: return L("Некорректный адрес ресурса.")
            case .timedOut: return L("Превышено время ожидания ответа.")
            case .cannotFindHost: return L("Сервер не найден. Проверьте адрес и DNS.")
            case .cannotConnectToHost: return L("Не удалось подключиться к серверу.")
            case .networkConnectionLost: return L("Сетевое соединение прервано.")
            case .notConnectedToInternet: return L("Нет подключения к интернету.")
            case .badServerResponse: return L("Сервер вернул некорректный ответ.")
            case .secureConnectionFailed: return L("Не удалось установить защищённое соединение.")
            case .serverCertificateUntrusted: return L("Сертификат сервера не прошёл проверку.")
            default: break
            }
        }
        if nsError.domain == NSCocoaErrorDomain {
            switch nsError.code {
            case NSFileNoSuchFileError, NSFileReadNoSuchFileError:
                return L("Файл или каталог не найден.")
            case NSFileReadNoPermissionError:
                return L("Нет разрешения на чтение файла.")
            case NSFileWriteNoPermissionError:
                return L("Нет разрешения на запись файла.")
            case NSFileWriteOutOfSpaceError:
                return L("Недостаточно свободного места для записи.")
            case NSFileReadCorruptFileError:
                return L("Файл повреждён или имеет неподдерживаемый формат.")
            case NSPropertyListReadCorruptError:
                return L("Property List повреждён или имеет неподдерживаемый формат.")
            default: break
            }
        }
        return L("%@ (домен: %@, код: %@)", nsError.localizedDescription, nsError.domain, String(nsError.code))
    }
}
