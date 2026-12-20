import SwiftUI
import SceneKit
import UIKit
import GLTFSceneKit

struct AuraPhoneStudio: View {
    let customWallpaper: Bool
    let title: String
    let asset: String
    let wallpaper: UIImage?
    @Environment(\.dismiss) private var dismiss
    @State private var yaw: Double = -0.34
    @State private var pitch: Double = 0.1
    @State private var zoom: CGFloat = 1
    @GestureState private var drag = CGSize.zero
    @GestureState private var pinch: CGFloat = 1

    private func tilt(_ dy: CGFloat) -> Double { max(-1.3, min(1.3, pitch + Double(dy) * 0.009)) }
    private func scale(_ factor: CGFloat) -> CGFloat { min(2.4, max(0.55, zoom * factor)) }
    private func reset() { yaw = -0.34; pitch = 0.1; zoom = 1 }

    var body: some View {
        VStack(spacing: 14) {
            HStack {
                Text(title).font(.title2.bold())
                Spacer()
                Button { dismiss() } label: { Image(systemName: "xmark.circle.fill").font(.title) }
                    .accessibilityLabel(L("Закрыть"))
            }
            PhoneScene(asset: asset, title: title, wallpaper: wallpaper, customWallpaper: customWallpaper, compact: false,
                       yaw: yaw + Double(drag.width) * 0.012, pitch: tilt(drag.height), zoom: scale(pinch))
                .background(RadialGradient(colors: [.mint.opacity(0.23), .clear], center: .center, startRadius: 0, endRadius: 230))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
                .gesture(DragGesture().updating($drag) { value, state, _ in state = value.translation }
                    .onEnded { value in
                        yaw += Double(value.translation.width) * 0.012
                        pitch = tilt(value.translation.height)
                    })
                .simultaneousGesture(MagnificationGesture().updating($pinch) { value, state, _ in state = value }
                    .onEnded { zoom = scale($0) })
                .onTapGesture(count: 2) { reset() }
                .accessibilityLabel(L("Объёмная модель телефона"))
            Text(L("Вращайте пальцем, меняйте масштаб щипком. Двойное касание вернёт исходный вид."))
                .font(.footnote).foregroundColor(.secondary).multilineTextAlignment(.center)
            HStack(spacing: 20) {
                Button { yaw = 0; pitch = 0 } label: { Image(systemName: "iphone") }.accessibilityLabel(L("Экран"))
                Button { yaw = .pi; pitch = 0 } label: { Image(systemName: "camera.fill") }.accessibilityLabel(L("Задняя панель"))
                Button { zoom = scale(0.8) } label: { Image(systemName: "minus.magnifyingglass") }.accessibilityLabel(L("Уменьшить"))
                Button { zoom = scale(1.25) } label: { Image(systemName: "plus.magnifyingglass") }.accessibilityLabel(L("Увеличить"))
                Button { reset() } label: { Image(systemName: "arrow.counterclockwise") }.accessibilityLabel(L("Сбросить"))
            }.font(.title3).padding().background(WinterGlass())
        }
        .padding().background(AdaptivePalette(isDark: true).newYearBackground.ignoresSafeArea())
        .tint(WinterGlass.gold).environment(\.colorScheme, .dark)
    }
}

struct AuraPhoneMiniature: View {
    let title: String
    let asset: String
    let wallpaperData: Data
    let defaultWallpaper: String?

    private struct Selection: Hashable {
        let title: String
        let asset: String
        let image: Data
        let fallback: String?
    }

    var body: some View {
        PhoneScene(asset: asset, title: title, wallpaper: UIImage(data: wallpaperData) ?? defaultWallpaper.flatMap { UIImage(named: $0) },
                   customWallpaper: !wallpaperData.isEmpty, compact: true, yaw: -0.39, pitch: 0.075, zoom: 1)
            .id(Selection(title: title, asset: asset, image: wallpaperData, fallback: defaultWallpaper))
            .accessibilityLabel(L("3D-модель телефона"))
            .accessibilityHint(L("Проведите влево или вправо для вращения"))
    }
}

private struct PhoneProfile {
    enum CameraLayout { case single, horizontal, vertical, diagonal, triple }
    let key: String
    init(_ asset: String) { key = asset.lowercased() }
    private func matches(_ prefixes: String...) -> Bool {
        prefixes.contains { key.hasPrefix("iphone" + $0) }
    }
    var classic: Bool { matches("6s", "7", "8", "se", "black", "red", "white", "starlight") }
    var thin: Bool { matches("air") }
    var island: Bool {
        !matches("16e", "17e") && matches("14pro", "15", "16", "17", "18", "air", "duo")
    }
    var bridge: Bool { matches("17pro", "18pro", "air") }
    var layout: CameraLayout {
        if key.contains("pro") { return .triple }
        if matches("7plus", "8plus") { return .horizontal }
        if classic || matches("xr", "16e", "17e", "air") { return .single }
        if matches("x", "11", "12", "16", "17", "duo") { return .vertical }
        return .diagonal
    }
}

private final class PhoneViewport: SCNView {
    private var startAngle: Float = 0
    private var previewPan: UIPanGestureRecognizer?

    func enablePreviewRotation() {
        let pan = UIPanGestureRecognizer(target: self, action: #selector(spin(_:)))
        pan.maximumNumberOfTouches = 1
        previewPan = pan
        addGestureRecognizer(pan)
    }

    override func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        if let pan = previewPan, gestureRecognizer === pan {
            let velocity = pan.velocity(in: self)
            return abs(velocity.x) > abs(velocity.y) * 1.15
        }
        return super.gestureRecognizerShouldBegin(gestureRecognizer)
    }

    @objc private func spin(_ pan: UIPanGestureRecognizer) {
        guard let phone = scene?.rootNode.childNode(withName: "handset", recursively: false) else { return }
        if pan.state == .began { startAngle = phone.eulerAngles.y }
        let delta = Float(pan.translation(in: self).x / max(bounds.width, 1)) * .pi
        let angle = (startAngle + delta).truncatingRemainder(dividingBy: 2 * .pi)
        phone.eulerAngles = SCNVector3(0.075, angle, 0)
        setNeedsDisplay()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.width > 0 else { return }
        let aspect = Float(bounds.height / bounds.width)
        pointOfView?.position.z = max(9.5, 4.65 * aspect)
    }
}

private struct PhoneScene: UIViewRepresentable {
    let asset: String
    let title: String
    let wallpaper: UIImage?
    let customWallpaper: Bool
    let compact: Bool
    let yaw: Double
    let pitch: Double
    let zoom: CGFloat

    private var finish: UIColor {
        let key = asset.lowercased()
        let colors: [(String, UIColor)] = [
            ("rosegold", .init(red: 0.91, green: 0.65, blue: 0.61, alpha: 1)),
            ("disert", .init(red: 0.81, green: 0.69, blue: 0.57, alpha: 1)),
            ("natural", .init(red: 0.68, green: 0.66, blue: 0.62, alpha: 1)),
            ("starlight", .init(red: 0.93, green: 0.91, blue: 0.84, alpha: 1)),
            ("midnight", .init(red: 0.09, green: 0.12, blue: 0.17, alpha: 1)),
            ("spacegray", .init(white: 0.26, alpha: 1)), ("graphite", .init(white: 0.22, alpha: 1)),
            ("yellow", .systemYellow), ("coral", .systemOrange), ("teal", .systemTeal),
            ("lavender", .init(red: 0.72, green: 0.66, blue: 0.87, alpha: 1)),
            ("ultramarine", .systemIndigo),
            ("gold", .init(red: 0.86, green: 0.72, blue: 0.5, alpha: 1)),
            ("blue", .init(red: 0.18, green: 0.32, blue: 0.51, alpha: 1)),
            ("green", .init(red: 0.27, green: 0.47, blue: 0.41, alpha: 1)),
            ("pink", .systemPink), ("red", .systemRed), ("orange", .systemOrange),
            ("purple", .systemPurple), ("black", .init(white: 0.16, alpha: 1)),
            ("white", .init(white: 0.92, alpha: 1)), ("silver", .init(white: 0.76, alpha: 1))
        ]
        return colors.first { key.contains($0.0) }?.1 ?? UIColor(white: 0.52, alpha: 1)
    }

    private func rearImage() -> UIImage? {
        let aliases: [String: String] = [
            "iphone12MiniBlue": "iphone12Blue",
            "iphone12MiniGreen": "iphone12green",
            "iphone12MiniPurple": "iphone12Purple",
            "iphone12MiniRED": "iphone12RED",
            "iphone12MiniWhite": "iphone12White",
            "iphone13MiniBlue": "iphone13Blue",
            "iphone13MiniGreen": "iphone13Green",
            "iphone13MiniMidnight": "iphone13Midnight",
            "iphone13MiniPink": "iphone13pink",
            "iphone13MiniRED": "iphone13RED",
            "iphone13MiniStarLight": "iphone13StarLight",
            "iphone14PlusBlue": "iphone14Blue",
            "iphone14PlusMidnight": "iphone14Midnight",
            "iphone14PlusPurple": "iphone14Purple",
            "iphone14PlusRED": "iphone14RED",
            "iphone14PlusYellow": "iphone14Yellow",
            "iphone14ProMaxDeepPurple": "iphone14ProPurple",
            "iphone14ProMaxGold": "iphone14ProGold",
            "iphone15PlusBlue": "iphone15Blue",
            "iphone15PlusGreen": "iphone15Green",
            "iphone15PlusPink": "iphone15Pink",
            "iphone15PlusYellow": "iphone15Yellow",
            "iphone16PlusBlack": "iphone16Black",
            "iphone16PlusPink": "iphone16Pink",
            "iphone16PlusTeal": "iphone16Teal",
            "iphone16PlusUltramarine": "iphone16Ultramarine",
            "iphone16PlusWhite": "iphone16White",
            "iphone16proWhite": "iphone16ProWhite",
            "iphone17ProOrange": "iphone17CosmicOrange",
            "iphoneXsMaxSilver": "iphoneXsilver",
            "iphoneXsMaxSpaceGray": "iphoneXspaceGray",
        ]
        guard asset != "iphone17CosmicOrange" else { return nil }
        let name = aliases[asset] ?? asset
        guard !name.isEmpty, let source = UIImage(named: name)?.cgImage else { return nil }
        // Precomputed opaque bounds avoid scanning every pixel on the main thread.
        let bounds: CGRect
        switch name {
        case "iphone13ProGreen": bounds = CGRect(x: 148, y: 8, width: 385, height: 776)
        case "iphone13ProGold", "iphone13ProGraphite", "iphone13ProSilver": bounds = CGRect(x: 149, y: 8, width: 382, height: 774)
        case "iphone13ProBlue": bounds = CGRect(x: 149, y: 8, width: 383, height: 776)
        case "iphoneXsilver": bounds = CGRect(x: 151, y: 0, width: 398, height: 789)
        case "iphoneXrBlack": bounds = CGRect(x: 151, y: 1, width: 387, height: 786)
        case "iphone17CosmicOrange", "iphone17ProBlue", "iphone17ProSilver": bounds = CGRect(x: 153, y: 4, width: 379, height: 784)
        case "iphone11yellow": bounds = CGRect(x: 153, y: 4, width: 396, height: 780)
        case "iphoneXspaceGray": bounds = CGRect(x: 154, y: 0, width: 390, height: 782)
        case "iphone15ProWhite": bounds = CGRect(x: 154, y: 2, width: 385, height: 787)
        case "iphone14Blue": bounds = CGRect(x: 154, y: 2, width: 387, height: 782)
        case "iphone11Purple": bounds = CGRect(x: 154, y: 4, width: 392, height: 776)
        case "iphone16proNatural": bounds = CGRect(x: 154, y: 6, width: 376, height: 778)
        case "iphone11Green": bounds = CGRect(x: 154, y: 14, width: 387, height: 764)
        case "iphone11Red": bounds = CGRect(x: 155, y: 4, width: 394, height: 778)
        case "iphoneXrBlue": bounds = CGRect(x: 155, y: 7, width: 386, height: 764)
        case "iphone11ProGold": bounds = CGRect(x: 155, y: 13, width: 380, height: 763)
        case "iphone15ProNatural": bounds = CGRect(x: 156, y: 0, width: 383, height: 788)
        case "iphone13Blue": bounds = CGRect(x: 156, y: 0, width: 385, height: 781)
        case "iphone16Pink": bounds = CGRect(x: 156, y: 0, width: 385, height: 785)
        case "iphone16Black": bounds = CGRect(x: 156, y: 0, width: 388, height: 789)
        case "iphone15Yellow": bounds = CGRect(x: 156, y: 7, width: 384, height: 781)
        case "iphone16Ultramarine": bounds = CGRect(x: 156, y: 10, width: 377, height: 767)
        case "iphone16Teal": bounds = CGRect(x: 156, y: 14, width: 379, height: 771)
        case "iphone11ProSilver": bounds = CGRect(x: 156, y: 17, width: 380, height: 755)
        case "iphoneAirGold", "iphoneAirWhite": bounds = CGRect(x: 157, y: 0, width: 382, height: 789)
        case "iphoneAIRblue": bounds = CGRect(x: 157, y: 2, width: 382, height: 787)
        case "iphoneStarLight": bounds = CGRect(x: 157, y: 6, width: 382, height: 772)
        case "iphone17Black": bounds = CGRect(x: 158, y: 1, width: 382, height: 788)
        case "iphone13Midnight": bounds = CGRect(x: 158, y: 2, width: 389, height: 787)
        case "iphone12Purple": bounds = CGRect(x: 158, y: 4, width: 386, height: 778)
        case "iphone12ProGraphite", "iphone12RED", "iphone12White": bounds = CGRect(x: 158, y: 5, width: 384, height: 777)
        case "iphone16White": bounds = CGRect(x: 158, y: 7, width: 381, height: 777)
        case "iphone16proBlack": bounds = CGRect(x: 158, y: 8, width: 377, height: 778)
        case "iphoneXrYellow": bounds = CGRect(x: 158, y: 9, width: 387, height: 764)
        case "iphone14Yellow": bounds = CGRect(x: 158, y: 12, width: 382, height: 771)
        case "iphoneXrCoral": bounds = CGRect(x: 158, y: 12, width: 386, height: 763)
        case "iphone11Black": bounds = CGRect(x: 158, y: 14, width: 385, height: 761)
        case "iphone11ProSpaceGray": bounds = CGRect(x: 158, y: 17, width: 379, height: 755)
        case "iphone11ProGreen": bounds = CGRect(x: 158, y: 19, width: 377, height: 751)
        case "iphone15ProBlue": bounds = CGRect(x: 159, y: 1, width: 382, height: 788)
        case "iphone12proSilver": bounds = CGRect(x: 159, y: 3, width: 382, height: 776)
        case "iphone15ProBlack": bounds = CGRect(x: 159, y: 3, width: 382, height: 785)
        case "iphone14ProSilver": bounds = CGRect(x: 159, y: 5, width: 381, height: 775)
        case "iphone13pink": bounds = CGRect(x: 159, y: 6, width: 382, height: 775)
        case "iphone17Green": bounds = CGRect(x: 159, y: 7, width: 376, height: 778)
        case "iphone15Pink": bounds = CGRect(x: 159, y: 8, width: 380, height: 775)
        case "iphoneXrWhite": bounds = CGRect(x: 159, y: 8, width: 386, height: 763)
        case "iphone13RED", "iphone14RED": bounds = CGRect(x: 159, y: 10, width: 379, height: 768)
        case "iphone15Blue": bounds = CGRect(x: 159, y: 10, width: 380, height: 769)
        case "iphone15Graphite": bounds = CGRect(x: 159, y: 11, width: 381, height: 775)
        case "iphone12ProBlue": bounds = CGRect(x: 160, y: 1, width: 376, height: 761)
        case "iphone16ProDisert": bounds = CGRect(x: 160, y: 12, width: 374, height: 773)
        case "iphoneXrRED": bounds = CGRect(x: 160, y: 14, width: 383, height: 760)
        case "iphone11White": bounds = CGRect(x: 160, y: 15, width: 382, height: 756)
        case "iphone13Green": bounds = CGRect(x: 161, y: 4, width: 386, height: 780)
        case "iphone16ProWhite": bounds = CGRect(x: 161, y: 10, width: 377, height: 771)
        case "iphone12ProGold": bounds = CGRect(x: 161, y: 12, width: 374, height: 764)
        case "iphone14ProBlack": bounds = CGRect(x: 161, y: 15, width: 375, height: 764)
        case "iphone14ProPurple": bounds = CGRect(x: 162, y: 10, width: 372, height: 761)
        case "iphoneBlack": bounds = CGRect(x: 162, y: 10, width: 378, height: 769)
        case "iphone14Purple": bounds = CGRect(x: 162, y: 12, width: 375, height: 759)
        case "iphone14ProGold": bounds = CGRect(x: 162, y: 13, width: 375, height: 763)
        case "iphone17blue": bounds = CGRect(x: 163, y: 5, width: 375, height: 774)
        case "iphone12Blue": bounds = CGRect(x: 163, y: 5, width: 384, height: 780)
        case "iphone17Lavender": bounds = CGRect(x: 163, y: 9, width: 374, height: 772)
        case "iphoneAirBlack": bounds = CGRect(x: 164, y: 6, width: 375, height: 775)
        case "iphone17White": bounds = CGRect(x: 164, y: 7, width: 374, height: 771)
        case "iphone13StarLight": bounds = CGRect(x: 165, y: 11, width: 378, height: 764)
        case "iphone12green": bounds = CGRect(x: 166, y: 6, width: 383, height: 777)
        case "iphone15Green": bounds = CGRect(x: 168, y: 11, width: 374, height: 763)
        case "iphone14Midnight": bounds = CGRect(x: 168, y: 12, width: 375, height: 761)
        default: return nil
        }
        guard let cropped = source.cropping(to: bounds) else { return nil }
        return UIImage(cgImage: cropped)
    }

    private func screenImage() -> UIImage {
        let rect = CGRect(x: 0, y: 0, width: 390, height: PhoneProfile(asset).classic ? 694 : 844)
        return UIGraphicsImageRenderer(size: rect.size, format: {
            let f = UIGraphicsImageRendererFormat(); f.scale = compact ? 0.6 : 1; return f
        }()).image { context in
            UIColor(red: 0.02, green: 0.23, blue: 0.21, alpha: 1).setFill()
            context.fill(rect)
            if let image = wallpaper, image.size.width > 0, image.size.height > 0 {
                let k = max(rect.width / image.size.width, rect.height / image.size.height)
                let w = image.size.width * k, h = image.size.height * k
                image.draw(in: CGRect(x: (rect.width-w)/2, y: (rect.height-h)/2, width: w, height: h))
            } else {
                ("Aura" as NSString).draw(at: CGPoint(x: 123, y: rect.midY - 34), withAttributes: [
                    .foregroundColor: UIColor.white, .font: UIFont.boldSystemFont(ofSize: 56)])
            }
        }
    }

    private static let models: [String: String] = [
        "iPhone 6s Silver": "AuraPhone000",
        "iPhone 6s Space Gray": "AuraPhone001",
        "iPhone 6s Gold": "AuraPhone002",
        "iPhone 6s Rose Gold": "AuraPhone003",
        "iPhone 6s Plus Silver": "AuraPhone004",
        "iPhone 6s Plus Space Gray": "AuraPhone005",
        "iPhone 6s Plus Gold": "AuraPhone006",
        "iPhone 6s Plus Rose Gold": "AuraPhone007",
        "iPhone SE Silver": "AuraPhone008",
        "iPhone SE Space Gray": "AuraPhone009",
        "iPhone SE Gold": "AuraPhone010",
        "iPhone SE Rose Gold": "AuraPhone011",
        "iPhone SE (2nd Gen) White": "AuraPhone013",
        "iPhone SE (2nd Gen) PRODUCT(RED)": "AuraPhone014",
        "iPhone SE (3rd Gen) PRODUCT(RED)": "AuraPhone017",
        "iPhone 7 Black": "AuraPhone018",
        "iPhone 7 Jet Black": "AuraPhone019",
        "iPhone 7 Silver": "AuraPhone020",
        "iPhone 7 Gold": "AuraPhone021",
        "iPhone 7 Rose Gold": "AuraPhone022",
        "iPhone 7 PRODUCT(RED)": "AuraPhone023",
        "iPhone 7 Plus Black": "AuraPhone024",
        "iPhone 7 Plus Jet Black": "AuraPhone025",
        "iPhone 7 Plus Silver": "AuraPhone026",
        "iPhone 7 Plus Gold": "AuraPhone027",
        "iPhone 7 Plus Rose Gold": "AuraPhone028",
        "iPhone 7 Plus PRODUCT(RED)": "AuraPhone029",
        "iPhone 8 Space Gray": "AuraPhone030",
        "iPhone 8 Silver": "AuraPhone031",
        "iPhone 8 Gold": "AuraPhone032",
        "iPhone 8 PRODUCT(RED)": "AuraPhone033",
        "iPhone 8 Plus Space Gray": "AuraPhone034",
        "iPhone 8 Plus Silver": "AuraPhone035",
        "iPhone 8 Plus Gold": "AuraPhone036",
        "iPhone 8 Plus PRODUCT(RED)": "AuraPhone037",
        "iPhone XS Gold": "AuraPhone042",
        "iPhone XS Max Gold": "AuraPhone045",
        "iPhone 12 mini Black": "AuraPhone066",
        "iPhone 12 Black": "AuraPhone077",
        "iPhone 14 Starlight": "AuraPhone113",
        "iPhone 14 Plus Starlight": "AuraPhone119",
        "iPhone 15 Plus Black": "AuraPhone134",
        "iPhone 16e Black": "AuraPhone156",
        "iPhone 16e White": "AuraPhone157",
        "iPhone 17 Cosmic Orange": "AuraPhone168",
        "iPhone 17e Black": "AuraPhone172",
        "iPhone 17e White": "AuraPhone173",
        "iPhone 18 Pro Black": "AuraPhone184",
        "iPhone 18 Pro Silver": "AuraPhone185",
        "iPhone 18 Pro Blue": "AuraPhone186",
        "iPhone 18 Pro Max Black": "AuraPhone187",
        "iPhone 18 Pro Max Silver": "AuraPhone188",
        "iPhone 18 Pro Max Blue": "AuraPhone189",
        "iPhone Duo Black": "AuraPhone190",
        "iPhone Duo Silver": "AuraPhone191",
        "iPhone 15 Pro Max Black Titanium": "iphone15pro",
        "iPhone 17 Pro Silver": "iphone17pro",
        "iPhone 17 Pro Max Cosmic Orange": "iphone17promax",
    ]

    private func realModelURL() -> URL? {
        let model = title.replacingOccurrences(of: "\u{00A0}", with: " ")
        guard let name = Self.models[model] else { return nil }
        if customWallpaper && !name.hasPrefix("AuraPhone") { return nil }
        return Bundle.main.url(forResource: name, withExtension: "glb", subdirectory: "PhoneModels")
            ?? Bundle.main.url(forResource: name, withExtension: "glb")
    }

    func makeUIView(context: Context) -> SCNView {
        let view = PhoneViewport(frame: .zero, options: nil)
        view.isUserInteractionEnabled = compact
        if compact { view.enablePreviewRotation() }
        view.backgroundColor = .clear
        view.isOpaque = false
        view.antialiasingMode = compact ? .multisampling2X : .multisampling4X
        view.rendersContinuously = false
        var scene = SCNScene()
        var useReal = false
        // Реальные GLB-модели (CC BY 4.0); фолбэк — процедурная модель ниже.
        if let url = realModelURL(),
           let source = try? GLTFSceneSource(url: url, options: nil),
           let realScene = try? source.scene(),
           realScene.rootNode.childNodes.count > 0 {
            scene = realScene
            useReal = true
        }
        view.scene = scene
        if useReal {
            // Оборачиваем реальную модель в узел "handset" — жесты вращения ищут его.
            let phone = SCNNode()
            phone.name = "handset"
            phone.eulerAngles = SCNVector3(Float(pitch), Float(yaw), 0)
            for child in scene.rootNode.childNodes { child.removeFromParentNode(); phone.addChildNode(child) }
            scene.rootNode.addChildNode(phone)
            // Автоматически вписываем модель в кадр (у разных моделей разный масштаб).
            let box = phone.boundingBox
            let maxDim = max(box.max.x - box.min.x, box.max.y - box.min.y, box.max.z - box.min.z)
            if maxDim > 0 {
                let target: Float = 4.36
                let k = target / maxDim
                // Масштаб модели кладём на дочерний узел, чтобы updateUIView
                // мог свободно менять zoom на родительском "handset".
                let content = SCNNode()
                for child in phone.childNodes { child.removeFromParentNode(); content.addChildNode(child) }
                let center = SCNVector3((box.min.x + box.max.x) / 2, (box.min.y + box.max.y) / 2, (box.min.z + box.max.z) / 2)
                content.pivot = SCNMatrix4MakeTranslation(center.x, center.y, center.z)
                if asset.lowercased() == "iphone15problack" { content.eulerAngles.y = .pi }
                if realModelURL()?.lastPathComponent.hasPrefix("AuraPhone") == true {
                    let display = screenImage()
                    content.enumerateChildNodes { node, _ in
                        for material in node.geometry?.materials ?? [] where material.name == "Display" {
                            material.diffuse.contents = display
                            material.lightingModel = .constant
                        }
                    }
                }
                content.scale = SCNVector3(k, k, k)
                phone.addChildNode(content)
            }
            // Камера и свет для реальной модели.
            let camera = SCNNode()
            camera.camera = SCNCamera()
            camera.camera?.fieldOfView = 34
            camera.camera?.zNear = 0.1
            camera.position = SCNVector3(0, 0, 9.5)
            scene.rootNode.addChildNode(camera)
            view.pointOfView = camera
            let ambient = SCNNode(); ambient.light = SCNLight(); ambient.light?.type = .ambient
            ambient.light?.intensity = 650; scene.rootNode.addChildNode(ambient)
            let key = SCNNode(); key.light = SCNLight(); key.light?.type = .directional
            key.light?.intensity = 900; key.position = SCNVector3(2, 3, 4); scene.rootNode.addChildNode(key)
            return view
        }
        let phone = SCNNode()
        phone.name = "handset"
        phone.eulerAngles = SCNVector3(Float(pitch), Float(yaw), 0)
        scene.rootNode.addChildNode(phone)
        let camera = SCNNode()
        camera.camera = SCNCamera()
        camera.camera?.projectionDirection = .vertical
        camera.camera?.fieldOfView = 34
        camera.camera?.zNear = 0.1
        camera.position = SCNVector3(0, 0, 9.5)
        scene.rootNode.addChildNode(camera)
        view.pointOfView = camera

        func light(_ kind: SCNLight.LightType, _ power: CGFloat, _ position: SCNVector3) {
            let source = SCNNode()
            source.light = SCNLight()
            source.light?.type = kind
            source.light?.intensity = power
            source.position = position
            scene.rootNode.addChildNode(source)
        }
        light(.ambient, 340, SCNVector3Zero)
        light(.omni, 850, SCNVector3(-4, 5, 6))
        light(.omni, 650, SCNVector3(4, 2, -5))

        func add(_ shape: SCNGeometry, _ tint: UIColor, _ x: Float, _ y: Float, _ z: Float) {
            let material = SCNMaterial()
            material.diffuse.contents = tint
            material.specular.contents = UIColor(white: 0.55, alpha: 1)
            material.lightingModel = .blinn
            shape.materials = [material]
            let node = SCNNode(geometry: shape)
            let bounds = node.boundingBox
            node.position = SCNVector3(x, y, z - (bounds.min.z + bounds.max.z) / 2)
            phone.addChildNode(node)
        }
        func slab(_ width: CGFloat, _ height: CGFloat, _ depth: CGFloat, _ radius: CGFloat,
                  _ color: UIColor, _ x: Float, _ y: Float, _ z: Float) {
            let path = UIBezierPath(roundedRect: CGRect(x: -width/2, y: -height/2, width: width, height: height),
                                    cornerRadius: radius)
            path.flatness = 0.003
            let shape = SCNShape(path: path, extrusionDepth: depth)
            shape.chamferRadius = min(depth / 4, 0.018)
            add(shape, color, x, y, z)
        }
        let profile = PhoneProfile(asset)
        let shell = finish
        let depth: CGFloat = profile.thin ? 0.155 : (profile.key.hasPrefix("iphone15pro") ? 0.243 : 0.23)
        let front = Float(depth / 2)
        let radius: CGFloat = profile.classic ? 0.25 : 0.34
        slab(2.08, 4.36, depth, radius, shell, 0, 0, 0)
        slab(2.035, 4.31, 0.024, radius - 0.02, .black, 0, 0, front + 0.008)
        let screen = SCNPlane(width: 1.94, height: profile.classic ? 3.45 : 4.2)
        screen.cornerRadius = profile.classic ? 0.018 : 0.27
        add(screen, .white, 0, 0, front + 0.025)
        screen.firstMaterial?.lightingModel = .constant
        screen.firstMaterial?.diffuse.contents = screenImage()
        if profile.classic {
            slab(0.32, 0.32, 0.012, 0.16, shell, 0, -1.93, front + 0.026)
            slab(0.28, 0.28, 0.012, 0.14, .black, 0, -1.93, front + 0.034)
            slab(0.36, 0.039, 0.012, 0.019, .darkGray, 0, 1.93, front + 0.026)
        } else if profile.island {
            slab(0.57, 0.15, 0.012, 0.075, .black, 0, 1.96, front + 0.035)
        } else {
            slab(0.92, 0.2, 0.012, 0.085, .black, 0, 2.01, front + 0.035)
        }
        for y: Float in [0.92, 0.42] { slab(0.06, 0.37, 0.105, 0.026, shell, -1.05, y, 0) }
        slab(0.06, 0.63, 0.105, 0.026, shell, 1.05, 0.55, 0)
        // The camera platform carries the same UV region as the back glass.
        if let rear = rearImage(), let texture = rear.cgImage {
            func surface(_ region: CGRect, _ lift: Float, _ corner: CGFloat) {
                let frame = CGRect(x: region.minX * CGFloat(texture.width), y: region.minY * CGFloat(texture.height),
                                   width: region.width * CGFloat(texture.width), height: region.height * CGFloat(texture.height))
                guard let part = texture.cropping(to: frame.integral) else { return }
                let width = region.width * 2.08
                let height = region.height * 4.36
                let x = Float((0.5 - region.midX) * 2.08)
                let y = Float((0.5 - region.midY) * 4.36)
                if lift > 0 {
                    slab(width, height, CGFloat(lift), corner, shell, x, y, -front - lift / 2)
                }
                let panel = SCNPlane(width: width, height: height)
                panel.cornerRadius = corner
                let material = SCNMaterial()
                material.lightingModel = .constant
                material.diffuse.contents = UIImage(cgImage: part)
                panel.materials = [material]
                let panelNode = SCNNode(geometry: panel)
                panelNode.eulerAngles.y = .pi
                panelNode.position = SCNVector3(x, y, -front - lift - 0.003)
                phone.addChildNode(panelNode)
            }
            surface(CGRect(x: 0, y: 0, width: 1, height: 1), 0, radius)
            if profile.thin {
                surface(CGRect(x: 0.06, y: 0.032, width: 0.88, height: 0.157), 0.055, 0.21)
            } else if profile.bridge {
                surface(CGRect(x: 0.055, y: 0.03, width: 0.89, height: 0.23), 0.065, 0.23)
            } else if profile.layout == .triple {
                surface(CGRect(x: 0.065, y: 0.033, width: 0.47, height: 0.23), 0.067, 0.24)
            } else if profile.layout == .diagonal {
                surface(CGRect(x: 0.053, y: 0.026, width: 0.416, height: 0.202), 0.055, 0.22)
            } else if profile.layout == .vertical && !profile.key.hasPrefix("iphonex") {
                surface(CGRect(x: 0.063, y: 0.029, width: 0.274, height: 0.246), 0.052, 0.265)
            }
            return view
        }
        let base = -front - 0.04
        var flash: (Float, Float) = (0.1, 1.87)
        let lenses: [(Float, Float)]
        switch profile.layout {
        case .single:
            lenses = [(0.59, 1.73)]
            flash = (0.14, 1.73)
            if profile.thin { slab(1.86, 0.73, 0.095, 0.23, shell, 0, 1.72, base) }
            else { slab(0.6, 0.6, 0.095, 0.3, shell, 0.59, 1.73, base) }
        case .horizontal:
            slab(1.13, 0.59, 0.095, 0.29, shell, 0.33, 1.73, base)
            lenses = [(0.6, 1.73), (0.06, 1.73)]
            flash = (-0.4, 1.73)
        case .vertical:
            slab(0.63, 1.18, 0.095, 0.31, shell, 0.59, 1.47, base)
            lenses = [(0.59, 1.74), (0.59, 1.2)]
            flash = (0.1, 1.47)
        case .diagonal:
            slab(1.15, 1.18, 0.095, 0.27, shell, 0.35, 1.47, base)
            lenses = [(0.61, 1.73), (0.1, 1.2)]
        case .triple:
            slab(profile.bridge ? 1.86 : 1.15, 1.18, 0.095, 0.27, shell, profile.bridge ? 0 : 0.35, 1.47, base)
            lenses = [(0.61, 1.73), (0.61, 1.2), (0.1, 1.47)]
            if profile.bridge { flash = (-0.67, 1.83) }
        }
        let flashDepth = profile.bridge || profile.layout == .diagonal || profile.layout == .triple ? base - 0.053 : -front - 0.006
        slab(0.14, 0.14, 0.02, 0.07, .white, flash.0, flash.1, flashDepth)
        for (x,y) in lenses {
            slab(0.49, 0.49, 0.1, 0.245, .darkGray, x, y, base - 0.075)
            slab(0.43, 0.43, 0.06, 0.215, .black, x, y, base - 0.115)
            slab(0.26, 0.26, 0.04, 0.13, UIColor(red: 0.035, green: 0.08, blue: 0.16, alpha: 1), x, y, base - 0.135)
            slab(0.05, 0.05, 0.01, 0.025, .lightGray, x+0.045, y+0.05, base - 0.161)
        }
        return view
    }

    static func dismantleUIView(_ view: SCNView, coordinator: ()) {
        view.isPlaying = false
        view.pointOfView = nil
        view.scene = nil
    }

    func updateUIView(_ view: SCNView, context: Context) {
        guard !compact else { return }
        guard let phone = view.scene?.rootNode.childNode(withName: "handset", recursively: false) else { return }
        phone.eulerAngles = SCNVector3(Float(pitch), Float(yaw), Float(0))
        let factor = Float(zoom)
        phone.scale = SCNVector3(factor, factor, factor)
        view.setNeedsDisplay()
    }
}
