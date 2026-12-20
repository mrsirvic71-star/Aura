import SwiftUI

/// Редактор имени оператора и типа сети в статус-баре.
struct CarrierNameEditorView: View {
    @AppStorage("carrierName") private var carrierName: String = ""
    @AppStorage("carrierNetwork") private var carrierNetwork: String = ""
    @AppStorage("carrierEnabled") private var enabled: Bool = false
    @AppStorage("carrierOriginal") private var originalName: String = ""
    @State private var status: String?
    @State private var applying = false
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
                .disabled(applying)
                if applying {
                    ProgressView(L("Применение изменений…"))
                } else if let status = status {
                    Text(status).foregroundColor(.red)
                }
                Section {
                    Text(L("После успешной записи интерфейс устройства перезапустится."))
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
        guard !applying else { return }
        guard FileManager.default.isWritableFile(atPath: plistPath) else {
            let message = L("Нет доступа к системным настройкам. Изменения не применены, перезапуск отменён.")
            status = message
            globallogger.log(message)
            return
        }
        status = nil
        applying = true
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
                    self.applying = false
                    if restore { self.enabled = false; self.carrierName = ""; self.carrierNetwork = "" }
                    mgr.respring()
                }
            } catch {
                let message = L("Не удалось сохранить изменения. Перезапуск отменён. %@", error.localizedDescription)
                globallogger.log(message)
                DispatchQueue.main.async {
                    self.applying = false
                    self.status = message
                }
            }
        }
    }

    private func restoreOriginal() {
        applyCarrier(restore: true)
    }
}
