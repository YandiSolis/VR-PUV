import SwiftUI
import SceneKit
import GameController

// MARK: - ContentView
struct ContentView: View {
    @StateObject private var scene = UPVScene()
    @State private var vrMode = false

    var body: some View {
        ZStack {
            if vrMode {
                VRView(scene: scene)
                    .ignoresSafeArea()
            } else {
                SceneKitView(scene: scene, pointOfView: scene.cameraNode)
                    .ignoresSafeArea()

                MinimapOverlay(scene: scene)
            }

            VStack {
                Spacer()
                HStack {
                    Spacer()
                    Button(action: { vrMode.toggle() }) {
                        Image(systemName: vrMode ? "eye.slash.fill" : "eyeglasses")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundColor(.white)
                            .padding(14)
                            .background(Color.black.opacity(0.55))
                            .clipShape(Circle())
                    }
                    .padding(20)
                }
            }
        }
        .statusBarHidden(vrMode)
        .onAppear {
            scene.startSensors()
            setupGamepad()
        }
        .onDisappear {
            scene.stopSensors()
        }
    }

    private func setupGamepad() {
        NotificationCenter.default.addObserver(
            forName: .GCControllerDidConnect,
            object: nil,
            queue: .main
        ) { _ in
            guard let controller = GCController.controllers().first else { return }
            connectController(controller)
        }
        if let controller = GCController.controllers().first {
            connectController(controller)
        }
    }

    private func connectController(_ controller: GCController) {
        guard let gamepad = controller.extendedGamepad else { return }

        gamepad.buttonY.pressedChangedHandler = { _, _, pressed in
            if pressed { scene.moveUpward(5) }
        }
        gamepad.buttonA.pressedChangedHandler = { _, _, pressed in
            if pressed { scene.nextPosition() }
        }
        gamepad.buttonX.pressedChangedHandler = { _, _, pressed in
            if pressed { scene.moveUpward(-5) }
        }

        gamepad.dpad.left.pressedChangedHandler  = { _, _, p in if p { scene.strafeRight(-10) } }
        gamepad.dpad.right.pressedChangedHandler = { _, _, p in if p { scene.strafeRight( 10) } }
        gamepad.dpad.up.pressedChangedHandler    = { _, _, p in if p { scene.moveForward(-10) } }
        gamepad.dpad.down.pressedChangedHandler  = { _, _, p in if p { scene.moveForward( 10) } }
    }
}

// MARK: - SceneKitView
struct SceneKitView: UIViewRepresentable {
    let scene: UPVScene
    var pointOfView: SCNNode

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        view.scene = scene.scnScene
        view.allowsCameraControl = false
        view.showsStatistics = false
        view.backgroundColor = .black
        view.antialiasingMode = .multisampling4X
        view.pointOfView = pointOfView

        let pan = UIPanGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.handlePan(_:))
        )
        view.addGestureRecognizer(pan)
        return view
    }

    func updateUIView(_ uiView: SCNView, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(scene: scene) }

    class Coordinator: NSObject {
        let scene: UPVScene
        init(scene: UPVScene) { self.scene = scene }

        @objc func handlePan(_ g: UIPanGestureRecognizer) {
            guard !scene.gyroAvailable else { return }
            let delta = g.translation(in: g.view)
            g.setTranslation(.zero, in: g.view)
            scene.rotateCamera(deltaX: Float(delta.x) * 0.5, deltaY: Float(delta.y) * 0.5)
        }
    }
}

// MARK: - VRView
struct VRView: View {
    let scene: UPVScene

    var body: some View {
        GeometryReader { geo in
            HStack(spacing: 0) {
                SceneKitView(scene: scene, pointOfView: scene.leftEyeNode)
                    .frame(width: (geo.size.width - 2) / 2)

                Rectangle()
                    .fill(Color.black)
                    .frame(width: 2)

                SceneKitView(scene: scene, pointOfView: scene.rightEyeNode)
                    .frame(width: (geo.size.width - 2) / 2)
            }
        }
        .background(Color.black)
    }
}

// MARK: - MinimapOverlay
struct MinimapOverlay: View {
    @ObservedObject var scene: UPVScene

    var body: some View {
        VStack {
            HStack {
                minimap
                    .frame(width: 120, height: 120)
                    .padding(12)
                Spacer()
            }
            Spacer()
        }
    }

    private var minimap: some View {
        ZStack {
            Color.gray.opacity(0.2)
                .frame(width: 120, height: 120)

            Image(scene.currentMapImageName)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: 120, height: 120)
                .clipped()

            Circle()
                .fill(Color.red)
                .frame(width: 10, height: 10)
                .offset(
                    x: CGFloat(scene.minimapX) * 55,
                    y: CGFloat(scene.minimapY) * 55
                )
        }
        .frame(width: 120, height: 120)
        .border(Color.black, width: 2)
        .cornerRadius(4)
    }
}
