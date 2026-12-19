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

    private let networks = ["5G+", "5G", "LTE", "4G", "3G", "H+", "E", "✈︎"]

    private var plistPath: String { "/private/var/mobile/Library/Preferences/com.apple.springboard.plist" }

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text(L("Статус-бар"))) {
                    Toggle(L("Изменить имя оператора"), isOn: $enabled)
                    if enabled {
                        TextField(L("Имя оператора"), text: $carrierName)
                            .autocapitalization(.none)
                        Picker(L("Тип сети"), selection: $carrierNetwork) {
                            Text(L("Не менять")).tag("")
                            ForEach(networks, id: \.self) { Text($0).tag($0) }
                        }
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
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                try Hotd0gEngine.withAccess(path: plistPath, createDir: false, requireWritable: true) { path in
                    var dict = (NSDictionary(contentsOfFile: path) as? [String: Any]) ?? [:]
                    if originalName.isEmpty, let current = dict["SBCarrierName"] as? String, !current.isEmpty {
                        DispatchQueue.main.async { originalName = current }
                    }
                    if name.isEmpty {
                        dict.removeValue(forKey: "SBCarrierName")
                        dict.removeValue(forKey: "SBSetCachedOperatorName")
                    } else {
                        dict["SBCarrierName"] = name
                        dict["SBSetCachedOperatorName"] = network.isEmpty ? name : "\(name) \(network)"
                    }
                    (dict as NSDictionary).write(toFile: path, atomically: true)
                }
                DispatchQueue.main.async {
                    if restore { enabled = false; carrierName = ""; carrierNetwork = "" }
                    mgr.respring()   // быстрый респринг, не долгая перезагрузка
                }
            } catch {
                DispatchQueue.main.async {
                    globallogger.log(L("Не удалось изменить оператора: %@", error.localizedDescription))
                }
            }
        }
    }

    private func restoreOriginal() {
        applyCarrier(restore: true)
    }
}
