import SceneKit
import CoreMotion
import Combine
import UIKit

// MARK: - UPVScene
final class UPVScene: ObservableObject {

    // MARK: - Escena SceneKit
    let scnScene = SCNScene()
    let cameraNode = SCNNode()

    // MARK: - VR estéreo (cámaras por ojo, hijas de cameraNode)
    let leftEyeNode  = SCNNode()
    let rightEyeNode = SCNNode()
    private let ipd: Float = 4.0

    // MARK: - Estado de cámara
    var position   = simd_float3(0, 0, 0)
    var viewDir    = simd_float3(0, 0, -1)
    var rightVec   = simd_float3(1, 0, 0)
    var upVec      = simd_float3(0, 1, 0)

    // MARK: - Minimapa (publicado para SwiftUI)
    @Published var currentMapImageName = "mapaa"
    @Published var minimapX: Float = 0
    @Published var minimapY: Float = 0

    // MARK: - Índice de ubicación
    private var locationIndex = 1

    private let locations: [simd_float3] = [
        simd_float3(446.94974,  19, 192.60959),   // Edificio A
        simd_float3(1359.5217,  14, -94.37073),   // Edificio B
        simd_float3(-3.0502605, 29, -427.3904),   // Edificio H
        simd_float3(1252.8394,  24, -432.67877)   // Edificio I
    ]

    private let locationDirections: [simd_float3] = [
        simd_float3(0, 0, -1),
        simd_float3(0, 0,  1),
        simd_float3(0, 0, -1),
        simd_float3(0, 0, -1)
    ]

    private let mapImageNames = ["map","mapaa", "mapab", "mapah", "mapai"]

    // MARK: - CoreMotion
    private let motionManager = CMMotionManager()
    var gyroAvailable: Bool { motionManager.isDeviceMotionAvailable }

    // MARK: - Init
    init() {
        setupCamera()
        
        position = simd_float3(0, 0, 0)
        viewDir = simd_float3(0, 0, -1)
        rightVec = simd_float3(1, 0, 0)
        upVec = simd_float3(0, 1, 0)
        
        // Spawn inicial secuencial
        moveForward(500)
        moveUpward(10)
        strafeRight(500)
        
        viewDir = simd_normalize(simd_float3(0.98, 0, -0.2))
        updateCamera()

        UPVGeometry.build(into: scnScene.rootNode, textures: TextureCache.shared)
        setupLighting()
    }

    // MARK: - Configurar Cámaras
    private func setupCamera() {
        let camera = SCNCamera()
        camera.fieldOfView = 60
        camera.zNear = 1.0
        camera.zFar  = 5000.0
        cameraNode.camera = camera
        scnScene.rootNode.addChildNode(cameraNode)

        let leftCam = SCNCamera()
        leftCam.fieldOfView = 70
        leftCam.zNear = 1.0
        leftCam.zFar  = 5000.0
        leftEyeNode.camera = leftCam
        leftEyeNode.position = SCNVector3(-ipd / 2, 0, 0)
        cameraNode.addChildNode(leftEyeNode)

        let rightCam = SCNCamera()
        rightCam.fieldOfView = 70
        rightCam.zNear = 1.0
        rightCam.zFar  = 5000.0
        rightEyeNode.camera = rightCam
        rightEyeNode.position = SCNVector3(ipd / 2, 0, 0)
        cameraNode.addChildNode(rightEyeNode)

        updateCamera()
    }

    // MARK: - Sincronizar y Renderizar Matriz de Vista
    func updateCamera() {
        let forward = simd_normalize(viewDir)
        
        var right = simd_float3(1, 0, 0)
        if abs(forward.y) < 0.99 {
            right = simd_normalize(simd_cross(forward, simd_float3(0, 1, 0)))
        } else {
            right = rightVec
        }
        let newUp = simd_cross(right, forward)
        
        self.rightVec = right
        self.upVec = newUp

        // SOLUCIÓN: Usamos simd_float4x4 por columnas para evitar constructores manuales erróneos de SCNMatrix4
        let col0 = simd_float4(right.x, right.y, right.z, 0)
        let col1 = simd_float4(newUp.x, newUp.y, newUp.z, 0)
        let col2 = simd_float4(-forward.x, -forward.y, -forward.z, 0) // El frente local en SceneKit apunta a -Z
        let col3 = simd_float4(position.x, position.y, position.z, 1)
        
        cameraNode.simdTransform = simd_float4x4(columns: (col0, col1, col2, col3))
        
        updateMinimap()
    }

    // MARK: - Movimientos
    func moveForward(_ distance: Float) {
        position = position + viewDir * (-distance)
        updateCamera()
    }

    func strafeRight(_ distance: Float) {
        position = position + rightVec * distance
        updateCamera()
    }

    func moveUpward(_ distance: Float) {
        position = position + upVec * distance
        updateCamera()
    }

    // MARK: - Rotación Manual
    func rotateCamera(deltaX: Float, deltaY: Float) {
        let pi180: Float = .pi / 180.0
        let angleY = deltaX * 0.3
        viewDir = simd_normalize(
            viewDir * cos(angleY * pi180) - rightVec * sin(angleY * pi180)
        )

        let angleX = deltaY * 0.3
        let newView = simd_normalize(
            viewDir * cos(angleX * pi180) + upVec * sin(angleX * pi180)
        )
        if abs(newView.y) < 0.99 {
            viewDir = newView
        }
        updateCamera()
    }

    // MARK: - Giroscopio
    func startSensors() {
        guard motionManager.isDeviceMotionAvailable else { return }
        motionManager.deviceMotionUpdateInterval = 1.0 / 60.0
        motionManager.startDeviceMotionUpdates(
            using: .xArbitraryZVertical,
            to: .main
        ) { [weak self] motion, _ in
            guard let self, let m = motion else { return }
            self.applyMotion(m)
        }
    }

    func stopSensors() {
        motionManager.stopDeviceMotionUpdates()
    }

    private func applyMotion(_ motion: CMDeviceMotion) {
        let rot = motion.attitude.rotationMatrix
        let initialView = simd_float3(0, 1, 0)
        let tx = Float(rot.m11 * Double(initialView.x) + rot.m12 * Double(initialView.y) + rot.m13 * Double(initialView.z))
        let ty = Float(rot.m21 * Double(initialView.x) + rot.m22 * Double(initialView.y) + rot.m23 * Double(initialView.z))
        let tz = Float(rot.m31 * Double(initialView.x) + rot.m32 * Double(initialView.y) + rot.m33 * Double(initialView.z))

        viewDir.x = ty
        viewDir.y = -tx
        viewDir.z = tz
        updateCamera()
    }

    // MARK: - Teletransporte
    func nextPosition() {
        let loc = locations[locationIndex]
        position = loc

        let dir = locationDirections[locationIndex]
        viewDir    = dir
        rightVec   = simd_float3(1, 0, 0)
        upVec      = simd_float3(0, 1, 0)

        currentMapImageName = mapImageNames[locationIndex]
        locationIndex = (locationIndex + 1) % locations.count
        updateCamera()
    }

    // MARK: - Calibración del Minimapa
    private func updateMinimap() {
        let minX: Float = -100
        let maxX: Float = 1500
        let minZ: Float = -500
        let maxZ: Float = 300
        
        let normX = (position.x - minX) / (maxX - minX)
        let normZ = (position.z - minZ) / (maxZ - minZ)
        
        minimapX = max(-1.0, min(1.0, normX * 2.0 - 1.0))
        minimapY = max(-1.0, min(1.0, normZ * 2.0 - 1.0))
    }

    private func setupLighting() {
        let ambient = SCNLight()
        ambient.type = .ambient
        ambient.color = UIColor(white: 0.6, alpha: 1)
        let ambientNode = SCNNode()
        ambientNode.light = ambient
        scnScene.rootNode.addChildNode(ambientNode)

        let sun = SCNLight()
        sun.type = .directional
        sun.color = UIColor(white: 0.8, alpha: 1)
        let sunNode = SCNNode()
        sunNode.light = sun
        sunNode.position = SCNVector3(0, 2000, 0)
        sunNode.eulerAngles = SCNVector3(-Float.pi/2, 0, 0)
        scnScene.rootNode.addChildNode(sunNode)
    }
}

// MARK: - TextureCache
final class TextureCache {
    static let shared = TextureCache()
    private var cache: [String: UIImage] = [:]

    func texture(named name: String) -> UIImage? {
        if let cached = cache[name] { return cached }
        let candidates = [name, "\(name).png", "\(name).jpg", "\(name).jpeg"]
        for c in candidates {
            if let img = UIImage(named: c) {
                cache[name] = img
                return img
            }
        }
        let fallback = UIImage.solidColor(.gray, size: CGSize(width: 64, height: 64))
        cache[name] = fallback
        return fallback
    }
}

extension UIImage {
    static func solidColor(_ color: UIColor, size: CGSize) -> UIImage {
        UIGraphicsImageRenderer(size: size).image { ctx in
            color.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
        }
    }
}
