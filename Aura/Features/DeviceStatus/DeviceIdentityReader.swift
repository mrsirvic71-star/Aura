import Foundation

/// Reads model and enclosure-colour information through the access primitive
/// provided by the currently selected exploit. Direct reads are always tried
/// first; the exploit-specific helpers are used only when the sandbox blocks a
/// normal read.
nonisolated enum DeviceIdentityReader {
    static let mobileGestaltCachePaths: [String] = [
        "/private/var/containers/Shared/SystemGroup/systemgroup.com.apple.mobilegestaltcache/Library/Caches/com.apple.MobileGestalt.plist",
        "/var/containers/Shared/SystemGroup/systemgroup.com.apple.mobilegestaltcache/Library/Caches/com.apple.MobileGestalt.plist"
    ]

    static let lockdownCachePaths: [String] = [
        "/private/var/root/Library/Lockdown/data_ark.plist",
        "/var/root/Library/Lockdown/data_ark.plist",
        "/private/var/mobile/Library/Lockdown/data_ark.plist",
        "/var/mobile/Library/Lockdown/data_ark.plist"
    ]

    static let setupAssistantCachePaths: [String] = [
        "/private/var/mobile/Library/Preferences/com.apple.purplebuddy.plist",
        "/var/mobile/Library/Preferences/com.apple.purplebuddy.plist"
    ]

    static let setupAssistantKeys = [
        "SetupAssistantDeviceEnclosureColor",
        "SetupAssistantDeviceColor",
        "SetupAssistantProductType",
        "DeviceEnclosureColor",
        "DeviceColor",
        "ProductType"
    ]

    static var currentEngine: ExploitEngine {
        ExploitEngine(rawValue: UserDefaults.standard.string(forKey: "selectedExploitEngine") ?? "") ?? .darkSword
    }

    // MARK: - Plists

    static func pairingValues(keys: [String]) -> [String] {
        let path = PairingController.pairingFilePath()
        guard let data = try? Data(contentsOf: URL(fileURLWithPath: path)),
              let plist = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any] else {
            return []
        }
        return values(in: plist, keys: keys)
    }

    static func mobileGestaltCacheValues(keys: [String], engine: ExploitEngine) -> [String] {
        for path in mobileGestaltCachePaths {
            guard let plist = readPlist(at: path, engine: engine) else { continue }
            var result = values(in: plist, keys: keys)
            if let extra = plist["CacheExtra"] as? [String: Any] {
                result.append(contentsOf: values(in: extra, keys: keys))
                if let artwork = extra["oPeik/9e8lQWMszEjbPzng"] as? [String: Any],
                   let description = artwork["ArtworkDeviceProductDescription"] as? String,
                   !description.isEmpty {
                    result.append(description)
                }
            }
            if !result.isEmpty { return result }
        }
        return []
    }

    static func lockdownCacheValues(keys: [String], engine: ExploitEngine) -> [String] {
        for path in lockdownCachePaths {
            guard let plist = readPlist(at: path, engine: engine) else { continue }
            let result = values(in: plist, keys: keys)
            if !result.isEmpty { return result }
        }
        return []
    }

    static func setupAssistantValues(keys: [String], engine: ExploitEngine) -> [String] {
        for path in setupAssistantCachePaths {
            guard let plist = readPlist(at: path, engine: engine) else { continue }
            let result = values(in: plist, keys: keys)
            if !result.isEmpty { return result }
        }
        return []
    }

    // MARK: - Exploit-bound file access

    private static func readViaDarkSwordVFS(path: String, maxSize: Int) -> Data? {
        guard vfs_isready() else { return nil }
        let size = vfs_filesize(path)
        guard size > 0 else { return nil }
        let toRead = min(Int(size), maxSize)
        guard toRead > 0 else { return nil }
        var buffer = [UInt8](repeating: 0, count: toRead)
        let read = vfs_read(path, &buffer, toRead, 0)
        guard read > 0 else { return nil }
        return Data(buffer.prefix(Int(read)))
    }

    static func readPlist(at path: String, engine: ExploitEngine) -> [String: Any]? {
        guard let data = readData(at: path, engine: engine) else { return nil }
        return (try? PropertyListSerialization.propertyList(from: data, options: [], format: nil)) as? [String: Any]
    }

    static func readData(at path: String, engine: ExploitEngine) -> Data? {
        if let data = try? Data(contentsOf: URL(fileURLWithPath: path)), !data.isEmpty {
            return data
        }

        switch engine {
        case .darkSword:
            if let data = readViaDarkSwordVFS(path: path, maxSize: 32 * 1024 * 1024), !data.isEmpty {
                return data
            }

        case .escape:
            if let data = try? PasscodeThemeManager.withEscapeAccess(targetPath: path, body: { accessiblePath in
                try Data(contentsOf: URL(fileURLWithPath: accessiblePath))
            }), !data.isEmpty {
                return data
            }

        case .worseQuery:
            if let data = try? PosterManager.withWorseQueryAccess(path: path, createDir: false, body: {
                try Data(contentsOf: URL(fileURLWithPath: path))
            }), !data.isEmpty {
                return data
            }

        case .hotd0g where Hotd0gEngine.isReady:
            if let data = try? Hotd0gEngine.withAccess(path: path, createDir: false, requireWritable: false, body: { accessiblePath in
                try Data(contentsOf: URL(fileURLWithPath: accessiblePath))
            }), !data.isEmpty {
                return data
            }

        case .kfd where KFDEngine.isReady:
            if let data = try? KFDEngine.withAccess(path: path, createDir: false, requireWritable: false, body: { accessiblePath in
                try Data(contentsOf: URL(fileURLWithPath: accessiblePath))
            }), !data.isEmpty {
                return data
            }

        default:
            break
        }

        return nil
    }

    // MARK: - Values

    static func values(in plist: [String: Any], keys: [String]) -> [String] {
        var result: [String] = []
        for key in keys {
            if let value = normalized(plist[key]) {
                result.append(value)
            }
            if let locked = normalized(plist["com.apple.mobile.lockdown_cache-\(key)"]) {
                result.append(locked)
            }
        }
        return result
    }

    static func normalized(_ raw: Any?) -> String? {
        guard let raw else { return nil }
        if let string = raw as? String {
            let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty, trimmed.lowercased() != "unknown", trimmed.lowercased() != "(null)" else { return nil }
            return trimmed
        }
        if let number = raw as? NSNumber {
            let string = number.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
            return string.isEmpty || string.lowercased() == "unknown" ? nil : string
        }
        if let data = raw as? Data, !data.isEmpty {
            if let string = String(data: data, encoding: .utf8) {
                let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty, trimmed.allSatisfy({ $0.isLetter || $0.isNumber || $0 == " " || $0 == "-" || $0 == "#" }) {
                    return trimmed
                }
            }
            return "#" + data.prefix(6).map { String(format: "%02X", $0) }.joined()
        }
        return nil
    }
}
