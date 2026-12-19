import SwiftUI
import SceneKit
import UIKit

struct AuraPhoneStudio: View {
    let title: String
    let asset: String
    let wallpaper: UIImage?
    let island: Bool
    let notch: Bool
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
            PhoneScene(asset: asset, wallpaper: wallpaper, island: island, notch: notch,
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

private final class PhoneViewport: SCNView {
    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.width > 0 else { return }
        let aspect = Float(bounds.height / bounds.width)
        pointOfView?.position.z = max(9.5, 4.65 * aspect)
    }
}

private struct PhoneScene: UIViewRepresentable {
    let asset: String
    let wallpaper: UIImage?
    let island: Bool
    let notch: Bool
    let yaw: Double
    let pitch: Double
    let zoom: CGFloat

    private var finish: UIColor {
        let key = asset.lowercased()
        let colors: [(String, UIColor)] = [
            ("gold", .init(red: 0.86, green: 0.72, blue: 0.5, alpha: 1)),
            ("blue", .init(red: 0.18, green: 0.32, blue: 0.51, alpha: 1)),
            ("green", .init(red: 0.27, green: 0.47, blue: 0.41, alpha: 1)),
            ("pink", .systemPink), ("red", .systemRed), ("orange", .systemOrange),
            ("purple", .systemPurple), ("black", .init(white: 0.16, alpha: 1)),
            ("white", .init(white: 0.92, alpha: 1)), ("silver", .init(white: 0.76, alpha: 1))
        ]
        return colors.first { key.contains($0.0) }?.1 ?? UIColor(white: 0.52, alpha: 1)
    }

    private func screenImage() -> UIImage {
        let rect = CGRect(x: 0, y: 0, width: 390, height: 844)
        return UIGraphicsImageRenderer(size: rect.size, format: {
            let f = UIGraphicsImageRendererFormat(); f.scale = 1; return f
        }()).image { context in
            UIColor(red: 0.02, green: 0.23, blue: 0.21, alpha: 1).setFill()
            context.fill(rect)
            if let image = wallpaper, image.size.width > 0, image.size.height > 0 {
                let k = max(rect.width / image.size.width, rect.height / image.size.height)
                let w = image.size.width * k, h = image.size.height * k
                image.draw(in: CGRect(x: (rect.width-w)/2, y: (rect.height-h)/2, width: w, height: h))
            } else {
                ("Aura" as NSString).draw(at: CGPoint(x: 123, y: 380), withAttributes: [
                    .foregroundColor: UIColor.white, .font: UIFont.boldSystemFont(ofSize: 56)])
            }
        }
    }

    func makeUIView(context: Context) -> SCNView {
        let view = PhoneViewport(frame: .zero, options: nil)
        view.isUserInteractionEnabled = false
        view.backgroundColor = .clear
        view.isOpaque = false
        view.antialiasingMode = .multisampling4X
        view.rendersContinuously = false
        let scene = SCNScene()
        view.scene = scene
        let phone = SCNNode()
        phone.name = "handset"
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
            let shape = SCNShape(path: path, extrusionDepth: depth)
            shape.chamferRadius = min(depth / 4, 0.018)
            add(shape, color, x, y, z)
        }
        slab(2.08, 4.36, 0.23, 0.34, finish, 0, 0, 0)
        slab(2.035, 4.31, 0.024, 0.32, .black, 0, 0, 0.121)
        let screen = SCNPlane(width: 1.94, height: 4.2)
        screen.cornerRadius = 0.27
        add(screen, .white, 0, 0, 0.14)
        screen.firstMaterial?.lightingModel = .constant
        screen.firstMaterial?.diffuse.contents = screenImage()
        if island { slab(0.57, 0.15, 0.012, 0.075, .black, 0, 1.96, 0.15) }
        else if notch { slab(0.92, 0.2, 0.012, 0.085, .black, 0, 2.01, 0.15) }
        for y: Float in [0.92, 0.42] { slab(0.06, 0.37, 0.105, 0.026, finish, -1.05, y, 0) }
        slab(0.06, 0.63, 0.105, 0.026, finish, 1.05, 0.55, 0)
        slab(1.15, 1.18, 0.095, 0.27, finish, 0.35, 1.47, -0.15)
        let pro = asset.lowercased().contains("pro")
        let lenses: [(Float, Float)] = pro ? [(0.61,1.73),(0.61,1.2),(0.1,1.47)] : [(0.61,1.73),(0.1,1.2)]
        for (x,y) in lenses {
            slab(0.49, 0.49, 0.1, 0.245, .darkGray, x, y, -0.23)
            slab(0.43, 0.43, 0.06, 0.215, .black, x, y, -0.27)
            slab(0.26, 0.26, 0.04, 0.13, UIColor(red: 0.035, green: 0.08, blue: 0.16, alpha: 1), x, y, -0.29)
            slab(0.05, 0.05, 0.01, 0.025, .lightGray, x+0.045, y+0.05, -0.316)
        }
        slab(0.14, 0.14, 0.02, 0.07, .white, 0.1, 1.87, -0.20)
        return view
    }

    func updateUIView(_ view: SCNView, context: Context) {
        guard let phone = view.scene?.rootNode.childNode(withName: "handset", recursively: false) else { return }
        phone.eulerAngles = SCNVector3(Float(pitch), Float(yaw), 0)
        let factor = Float(zoom)
        phone.scale = SCNVector3(factor, factor, factor)
        view.setNeedsDisplay()
    }
}
