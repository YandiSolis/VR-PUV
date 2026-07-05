import SceneKit
import UIKit

final class UPVGeometry {

    static func build(into root: SCNNode, textures: TextureCache) {
        let g = UPVGeometry(root: root, tex: textures)
        g.buildAll()
    }

    private let root: SCNNode
    private let tex: TextureCache

    private init(root: SCNNode, tex: TextureCache) {
        self.root = root
        self.tex  = tex
    }

    private func buildAll() {
        cielo()
        cieloEnfrente()
        cieloAtras()
        cieloDerecha()
        cieloIzquierda()
        baseCesped()
        edificioA()
        edificioB()
        edificioH()
        edificioquefaltaba()
    }

    private func paredX(at pos: SCNVector3, largo: Float, alto: Float, textura: String, in parent: SCNNode) {
        let plane = SCNPlane(width: CGFloat(largo), height: CGFloat(alto))
        configurarMaterial(plane.firstMaterial, conTextura: textura)
        
        let node = SCNNode(geometry: plane)
        node.position = SCNVector3(pos.x + largo/2, pos.y + alto/2, pos.z)
        parent.addChildNode(node)
    }

    private func paredZ(at pos: SCNVector3, largo: Float, alto: Float, textura: String, in parent: SCNNode) {
        let plane = SCNPlane(width: CGFloat(largo), height: CGFloat(alto))
        configurarMaterial(plane.firstMaterial, conTextura: textura)
        
        let node = SCNNode(geometry: plane)
        node.position = SCNVector3(pos.x, pos.y + alto/2, pos.z - largo/2)
        node.eulerAngles = SCNVector3(0, Float.pi / 2, 0)
        parent.addChildNode(node)
    }

    private func pisoTecho(at pos: SCNVector3, largo: Float, ancho: Float, textura: String, in parent: SCNNode) {
        let plane = SCNPlane(width: CGFloat(largo), height: CGFloat(ancho))
        configurarMaterial(plane.firstMaterial, conTextura: textura)
        
        let node = SCNNode(geometry: plane)
        node.position = SCNVector3(pos.x + largo/2, pos.y, pos.z - ancho/2)
        node.eulerAngles = SCNVector3(-Float.pi / 2, 0, 0)
        parent.addChildNode(node)
    }

    private func prisma(at pos: SCNVector3, largo: Float, ancho: Float, alto: Float, textura: String, in parent: SCNNode) {
        let box = SCNBox(width: CGFloat(largo), height: CGFloat(alto), length: CGFloat(ancho), chamferRadius: 0)
        configurarMaterial(box.firstMaterial, conTextura: textura)
        
        let node = SCNNode(geometry: box)
        node.position = SCNVector3(pos.x + largo/2, pos.y + alto/2, pos.z - ancho/2)
        parent.addChildNode(node)
    }

    private func configurarMaterial(_ material: SCNMaterial?, conTextura nombre: String) {
        guard let mat = material else { return }
        if let imagen = tex.texture(named: nombre) {
            mat.diffuse.contents = imagen
        } else {
            mat.diffuse.contents = UIColor.gray
        }
        mat.isDoubleSided = true
    }

    private func v0(_ x: Float, _ y: Float, _ z: Float) -> SCNVector3 {
        return SCNVector3(x, y, z)
    }

    private func cielo() {
        pisoTecho(at: v0(-2000, 1000, 2000), largo: 4000, ancho: 4000, textura: "cielo", in: root)
    }

    private func cieloEnfrente() {
        paredX(at: v0(-2000, -500, -2000), largo: 4000, alto: 1500, textura: "cielo", in: root)
    }

    private func cieloAtras() {
        paredX(at: v0(-2000, -500, 2000), largo: 4000, alto: 1500, textura: "cielo", in: root)
    }

    private func cieloDerecha() {
        paredZ(at: v0(2000, -500, 2000), largo: 4000, alto: 1500, textura: "cielo", in: root)
    }

    private func cieloIzquierda() {
        paredZ(at: v0(-2000, -500, 2000), largo: 4000, alto: 1500, textura: "cielo", in: root)
    }

    private func baseCesped() {
        pisoTecho(at: v0(-2000, 0, 2000), largo: 4000, ancho: 4000, textura: "cesped", in: root)
    }

    private func edificioA() {
        let fNode = SCNNode()
        root.addChildNode(fNode)
        let baseX: Float = -100
        let len: Float = 200

        pisoTecho(at: v0(baseX, 0.1, 100), largo: len, ancho: 200, textura: "gindo", in: fNode)
        pisoTecho(at: v0(baseX, 50.1, 100), largo: len, ancho: 200, textura: "grispymes", in: fNode)
        paredX(at: v0(baseX, 0, -100), largo: len, alto: 50, textura: "pyme", in: fNode)
        paredX(at: v0(baseX, 0, 100), largo: len, alto: 50, textura: "pyme", in: fNode)
        paredZ(at: v0(baseX, 0, 100), largo: 200, alto: 50, textura: "pyme", in: fNode)
        paredZ(at: v0(baseX + len, 0, 100), largo: 200, alto: 50, textura: "pyme", in: fNode)

        for i in 0..<4 {
            let offset = baseX + Float(i) * 50
            prisma(at: v0(offset, 0, -100), largo: 10, ancho: 10, alto: 50, textura: "azulindigo", in: fNode)
            pisoTecho(at: v0(baseX, 0.1, -150), largo: len, ancho: 100, textura: "gindo", in: fNode)
        }

        paredX(at: v0(-400, 0, -600), largo: 300, alto: 50, textura: "grispymes", in: fNode)
        pisoTecho(at: v0(-500, 0.1, -400), largo: 100, ancho: 200, textura: "gindo", in: fNode)
        pisoTecho(at: v0(-500, 50.1, -400), largo: 100, ancho: 200, textura: "grispymes", in: fNode)
        paredX(at: v0(-800, 0, -600), largo: 300, alto: 50, textura: "grispymes", in: fNode)

        for zOff: Float in [-400, -450, -550, -600] {
            prisma(at: v0(-500, 0, zOff), largo: 10, ancho: 10, alto: 50, textura: "morado", in: fNode)
            prisma(at: v0(-400, 0, zOff), largo: 10, ancho: 10, alto: 50, textura: "morado", in: fNode)
        }
    }

    private func edificioB() {
        let fNode = SCNNode()
        root.addChildNode(fNode)
        let baseX: Float = 300
        pisoTecho(at: v0(baseX, 0.1, 100), largo: 200, ancho: 200, textura: "gindo", in: fNode)
        paredX(at: v0(baseX, 0, -100), largo: 200, alto: 50, textura: "pyme", in: fNode)
        paredZ(at: v0(baseX, 0, 100), largo: 200, alto: 50, textura: "pyme", in: fNode)
    }

    private func edificioH() {
        let fNode = SCNNode()
        root.addChildNode(fNode)
        let baseX: Float = -600
        pisoTecho(at: v0(baseX, 0.1, 400), largo: 250, ancho: 150, textura: "gindo", in: fNode)
        paredX(at: v0(baseX, 0, 250), largo: 250, alto: 60, textura: "grispymes", in: fNode)
    }

    private func edificioquefaltaba() {
        let fNode = SCNNode()
        root.addChildNode(fNode)
        let baseX: Float = -150
        let baseZ: Float = 700
        pisoTecho(at: v0(baseX, 0.1, baseZ), largo: 300, ancho: 180, textura: "gindo", in: fNode)
        paredX(at: v0(baseX, 0, baseZ - 180), largo: 300, alto: 55, textura: "pyme", in: fNode)
    }
}
