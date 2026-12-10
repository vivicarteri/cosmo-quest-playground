import SpriteKit

class RocketScene: SKScene {
    var rocket: SKSpriteNode?
    
    override func didMove(to view: SKView) {
        self.backgroundColor = .clear // Essencial para ver o fundo de Marte
        setupRocket()
    }
    
    func setupRocket() {
        // Começa com o frame parado
        let texture = SKTexture(imageNamed: "fogt1")
        rocket = SKSpriteNode(texture: texture)
        
        // Ajustamos o tamanho para bater com o que definimos no SwiftUI
        rocket?.size = CGSize(width: 120, height: 160)
        rocket?.position = CGPoint(x: size.width / 2, y: size.height / 2)
        
        if let rocket = rocket {
            addChild(rocket)
        }
    }
    
    // Função para iniciar a animação fluida de decolagem
    func startLaunch() {
        let frames = (2...6).map { SKTexture(imageNamed: "fogt\($0)") }
        let animation = SKAction.animate(with: frames, timePerFrame: 0.1)
        let repeatAction = SKAction.repeatForever(animation)
        rocket?.run(repeatAction)
    }
}
