import SwiftUI

/// Редактор имени оператора и типа сети в статус-баре.
/// Пишет в com.apple.springboard.plist через hotd0g/WorseQuery (без джейлбрейка).
/// Применяется БЫСТРЫМ респрингом (RespringView), а не долгой перезагрузкой.
struct CarrierNameEditorView: View {
    @AppStorage("carrierName") private var carrierName: String = ""
    @AppStorage("carrierNetwork") private var carrierNetwork: String = ""
    @AppStorage("carrierEnabled") private var enabled: Bool = false
    @AppStorage("carrierOriginal") private var originalName: String = ""
    @EnvironmentObject private var mgr: AuraManager

    private var plistPath: String { "/private/var/mobile/Library/Preferences/com.apple.springboard.plist" }

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text(L("Статус-бар"))) {
                    Toggle(L("Изменить имя оператора"), isOn: $enabled)
                    if enabled {
                        TextField(L("Имя оператора"), text: $carrierName)
                            .autocapitalization(.none)
                        NetworkSwipePicker(selection: $carrierNetwork)
                    }
                }
                Section(header: Text(L("Применение"))) {
                    Button {
                        applyCarrier(restore: false)
                    } label: {
                        Label(L("Применить и быстро перезапустить (Respring)"),
                              systemImage: "antenna.radiowaves.left.and.right")
                    }
                    Button(L("Вернуть как было")) {
                        restoreOriginal()
                    }
                    .foregroundColor(.orange)
                }
                Section {
                    Text(L("Изменения применяются быстрым респрингом. Для iOS 27.0–27.2 используется worse_query, для 27.3+ — hotd0g. После перезагрузки устройства имя может вернуться к стандартному — нажмите «Применить» снова."))
                        .font(.caption).foregroundColor(.secondary)
                }
            }
            .navigationTitle(L("Оператор и сеть"))
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func applyCarrier(restore: Bool) {
        let name = restore ? originalName : carrierName
        let network = restore ? "" : carrierNetwork
        //Пред Проверяем, что файл реально доступен на запись, прежде чем дёргать exploit.
        guard FileManager.default.isWritableFile(atPath: plistPath) ||
              FileManager.default.fileExists(atPath: plistPath) else {
            globallogger.log(L("Оператор: системный файл недоступен — изменения пропущены, приложение не будет перезапущено."))
            return
        }
        let canWrite = FileManager.default.isWritableFile(atPath: plistPath)
        guard canWrite else {
            globallogger.log(L("Оператор: нет прав на запись. Подпишите приложение с App Group (worse_query) или используйте hotd0g вручную."))
            return
        }
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                // Только worse_query — безопасный путь на iOS 27.0.
                // НЕ дёргаем hotd0g автоматически: его XPC-semaphore может уронить приложение.
                try PosterManager.carrierWrite(path: self.plistPath) { path in
                    guard let dict = NSMutableDictionary(contentsOfFile: path) else {
                        throw NSError(domain: "Carrier", code: 1,
                                      userInfo: [NSLocalizedDescriptionKey: "Не удалось прочитать plist"])
                    }
                    if self.originalName.isEmpty, let current = dict["SBCarrierName"] as? String, !current.isEmpty {
                        DispatchQueue.main.async { self.originalName = current }
                    }
                    if name.isEmpty {
                        dict.removeObject(forKey: "SBCarrierName")
                        dict.removeObject(forKey: "SBSetCachedOperatorName")
                    } else {
                        dict.setObject(name, forKey: "SBCarrierName" as NSCopying)
                        dict.setObject(network.isEmpty ? name : "\(name) \(network)",
                                       forKey: "SBSetCachedOperatorName" as NSCopying)
                    }
                    guard dict.write(toFile: path, atomically: false) else {
                        throw NSError(domain: "Carrier", code: 2,
                                      userInfo: [NSLocalizedDescriptionKey: "Не удалось записать plist"])
                    }
                }
                // Respring только после успешной записи.
                DispatchQueue.main.async {
                    if restore { self.enabled = false; self.carrierName = ""; self.carrierNetwork = "" }
                    mgr.respring()
                }
            } catch {
                globallogger.log(L("Оператор: запись не удалась (%@). Приложение не перезапущено — безопасно.", error.localizedDescription))
            }
        }
    }

    private func restoreOriginal() {
        applyCarrier(restore: true)
    }
}
