




import SwiftUI
import UIKit
import UniformTypeIdentifiers



let g_isunsupported: Bool = isunsupported()
var weonadebugbuild_pjbweouttahereexclamationmark: Bool = false



@main
struct AuraApp: App {
    @State private var welcome = true
    @AppStorage("auraWelcome") private var showWelcome = true
    @Environment(\.accessibilityReduceMotion) private var reduced
    @StateObject private var mgr = AuraManager.shared
    @Environment(\.scenePhase) private var scenePhase
    
    @AppStorage("selectedMethod") private var selectedMethod: method = .hybrid
    @AppStorage("keepAlive") private var keepalive: Bool = false
    @AppStorage("logsdisplaymode") private var logsdisplaymode: logsdisplaymode = .toolbar
    @AppStorage("selectedAppLanguage") private var selectedAppLanguage: String = ""
    
    init() {
        AppLocalization.bootstrap()

        #if DEBUG
        weonadebugbuild_pjbweouttahereexclamationmark = true
        #endif

        swizzleDocumentPicker()

        if keepalive {
            toggleka()
        }

        globallogger.capture()


        AirliftLoggerBridge.shared.setup()
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .id(selectedAppLanguage)
                .environment(\.locale, Locale(identifier: AppLocalization.selectedLanguageCode))
                .environmentObject(mgr)
                .overlay {
                    IOSVersionOnboarding()
                    if mgr.showrespring {
                        RespringView()
                            .brightness(-1.0)
                            .ignoresSafeArea()
                    }
                }
                .overlay {
                    if welcome && showWelcome { AuraWelcome().transition(.opacity).allowsHitTesting(false) }
                }
                .task {
                    guard welcome else { return }
                    if showWelcome && !reduced { try? await Task.sleep(nanoseconds: 850_000_000) }
                    withAnimation(.easeOut(duration: 0.2)) { welcome = false }
                }
                .sheet(isPresented: logsSheetBinding) {
                    LogsView(logger: globallogger)
                }
                .onAppear {
                    initializeKernelSubsystems()
                }
                .onOpenURL { url in
                    handleIncomingFile(url)
                }

                .onChange(of: scenePhase) { newPhase in
                    handleScenePhaseChange(newPhase)
                }
        }
    }
}



private extension AuraApp {
    var logsSheetBinding: Binding<Bool> {
        Binding(
            get: { logsdisplaymode == .toolbar && mgr.showLogs },
            set: { mgr.showLogs = $0 }
        )
    }

    func initializeKernelSubsystems() {
        guard !isunsupported() else { return }
        init_offsets()
        offsets_init()
        mgr.hasOffsets = emergencyfixfunctiontobereplacedlateronquestionmark()
    }

    func handleScenePhaseChange(_ phase: ScenePhase) {
        switch phase {
        case .inactive, .background:
            handleBackgroundTransition()
            globallogger.stopcapture()
        case .active:
            globallogger.capture()
        @unknown default:
            break
        }
    }

    func handleBackgroundTransition() {
        guard mgr.rcready else { return }
        let keepSpringBoardRemoteCallAlive = UserDefaults.standard.bool(forKey: "keepSpringBoardRemoteCallAliveIOS16")
        if isIOS16() && keepSpringBoardRemoteCallAlive {
            return
        }

        var bgTask: UIBackgroundTaskIdentifier = .invalid

        bgTask = UIApplication.shared.beginBackgroundTask(withName: "RemoteCallCleanup") {
            endBackgroundTask(&bgTask)
        }

        mgr.rcdestroy {
            self.endBackgroundTask(&bgTask)
        }
    }

    func endBackgroundTask(_ task: inout UIBackgroundTaskIdentifier) {
        guard task != .invalid else { return }
        UIApplication.shared.endBackgroundTask(task)
        task = .invalid
    }

    func swizzleDocumentPicker() {
        guard let fixMethod = class_getInstanceMethod(
            UIDocumentPickerViewController.self,
            #selector(UIDocumentPickerViewController.fix_init(forOpeningContentTypes:asCopy:))
        ),
        let origMethod = class_getInstanceMethod(
            UIDocumentPickerViewController.self,
            #selector(UIDocumentPickerViewController.init(forOpeningContentTypes:asCopy:))
        ) else { return }

        method_exchangeImplementations(origMethod, fixMethod)
    }

    func handleIncomingFile(_ url: URL) {
        let ext = url.pathExtension.lowercased()
        if ext == "passthm" || ext == "tendies" {
            let accessing = url.startAccessingSecurityScopedResource()
            defer { if accessing { url.stopAccessingSecurityScopedResource() } }

            let documentsDir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
            let destinationURL = documentsDir.appendingPathComponent(url.lastPathComponent)
            try? FileManager.default.removeItem(at: destinationURL)

            do {
                try FileManager.default.copyItem(at: url, to: destinationURL)
                NotificationCenter.default.post(
                    name: NSNotification.Name("AuraOpenImportedFile"),
                    object: destinationURL,
                    userInfo: ["type": ext]
                )
            } catch {
                // Fallback: read data directly and write to destination
                if let data = try? Data(contentsOf: url), !data.isEmpty {
                    try? data.write(to: destinationURL, options: [.atomic, .completeFileProtectionUnlessOpen])
                    NotificationCenter.default.post(
                        name: NSNotification.Name("AuraOpenImportedFile"),
                        object: destinationURL,
                        userInfo: ["type": ext]
                    )
                }
            }
        }
    }
}



extension UIDocumentPickerViewController {
    @objc func fix_init(forOpeningContentTypes contentTypes: [UTType], asCopy: Bool) -> UIDocumentPickerViewController {
        return fix_init(forOpeningContentTypes: contentTypes, asCopy: true)
    }
}



extension String: @retroactive Error {}
