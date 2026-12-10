import SwiftUI
import ARKit

@MainActor // 1. Garante que a classe vive na thread principal
class HeadController: NSObject, ObservableObject {
    @Published var headPosition: CGFloat = 0 // -1 (baixo) a 1 (cima)
    private var session = ARSession()
    
    override init() {
        super.init()
        session.delegate = self
    }
    
    func start() {
        guard ARFaceTrackingConfiguration.isSupported else { return }
        let configuration = ARFaceTrackingConfiguration()
        configuration.isLightEstimationEnabled = false
        session.run(configuration, options: [.resetTracking, .removeExistingAnchors])
    }
    
    func stop() {
        session.pause()
    }
    
    // NOVO: Função super otimizada para capturar a selfie no final da missão
    func capturePhoto() -> UIImage? {
        // Pega o frame exato que a câmera está vendo agora
        guard let pixelBuffer = session.currentFrame?.capturedImage else { return nil }
        
        // Converte o buffer bruto em uma imagem CoreImage
        let ciImage = CIImage(cvPixelBuffer: pixelBuffer)
        let context = CIContext(options: nil)
        
        // Converte para CGImage
        guard let cgImage = context.createCGImage(ciImage, from: ciImage.extent) else { return nil }
        
        // Transforma em UIImage. Usamos .rightMirrored para dar aquele efeito
        // natural de selfie (espelhado) e corrigir a rotação nativa do sensor do iPad.
        return UIImage(cgImage: cgImage, scale: 1.0, orientation: .rightMirrored)
    }
}

// 2. Extensão isolada para receber dados do ARKit sem travar
extension HeadController: ARSessionDelegate {
    nonisolated func session(_ session: ARSession, didUpdate anchors: [ARAnchor]) {
        guard let faceAnchor = anchors.first as? ARFaceAnchor else { return }
        
        // Pega a rotação X (olhar cima/baixo)
        let xRotation = faceAnchor.transform.columns.2.y
        let sensitivity: Float = 3.0 // Ajuste se ficar muito rápido/lento
        
        // 3. Manda de volta pra MainActor de forma segura
        Task { @MainActor in
            self.headPosition = CGFloat(xRotation * sensitivity)
        }
    }
}
