import SwiftUI
import SpriteKit
import AudioToolbox

@available(iOS 17.0, *)
struct MarsIntroView: View {
    @Binding var path: NavigationPath
    
    @State private var dragOffset: CGSize = .zero
    @State private var isAnimating = false
    @State private var appearanceDate = Date()

    // CENA CONFIGURADA PARA O NOVO TAMANHO PADRONIZADO
    var demoScene: SKScene {
        let scene = MarsDemoScene()
        scene.size = CGSize(width: 480, height: 260) // PADRONIZADO COM ASTEROIDES
        scene.scaleMode = .resizeFill
        scene.backgroundColor = .clear
        return scene
    }

    var body: some View {
        TimelineView(.animation) { timeline in
            let time = timeline.date.timeIntervalSince(appearanceDate)
            
            ZStack {
                // --- 1. FUNDO ---
                Color.black.ignoresSafeArea()
                
                // Estrelas
                // Estrelas
                StarField(starCount: 100)
                    .offset(x: dragOffset.width * 0.02, y: dragOffset.height * 0.02)
                
                LinearGradient(
                    colors: [Color(red: 0.1, green: 0.02, blue: 0.02), Color(red: 0.6, green: 0.15, blue: 0.05), Color(red: 0.9, green: 0.4, blue: 0.1)],
                    startPoint: .top, endPoint: .bottom
                ).opacity(0.7).ignoresSafeArea()
                
                MarsIntroDune(color: Color(red: 0.45, green: 0.15, blue: 0.05), time: time * 0.3, amplitude: 12, yOffset: 0.7)
                    .offset(x: dragOffset.width * 0.05)
                
                MarsIntroDune(color: Color(red: 0.2, green: 0.05, blue: 0.02), time: time * 0.5, amplitude: 18, yOffset: 0.82)
                    .offset(x: dragOffset.width * 0.1)
                
                // --- 2. CONTEÚDO DA INTERFACE PADRONIZADA ---
                VStack(spacing: 0) {
                    Spacer(minLength: 15)

                    // TÍTULO INTERATIVO E BADGES
                    VStack(spacing: 8) {
                        Text("MARS!")
                            .font(.system(size: 54, weight: .black, design: .rounded))
                            .foregroundStyle(LinearGradient(colors: [.white, .orange, .red], startPoint: .top, endPoint: .bottom))
                            .shadow(color: .orange.opacity(0.8), radius: 15)
                            .scaleEffect(isAnimating ? 1.05 : 1.0)
                            .rotationEffect(.degrees(isAnimating ? 2 : -2))
                            .accessibilityLabel("Mars!")
                        
                        // NOVAS TAGS (PADRÃO ASTEROIDES)
                        HStack(spacing: 12) {
                            badge(text: "Jump!")
                            badge(text: "Explore!")
                            badge(text: "Collect!")
                        }
                    }
                    .animation(.spring(response: 0.6, dampingFraction: 0.5).repeatForever(autoreverses: true), value: isAnimating)

                    Spacer(minLength: 20)

                    // --- HERO CARD (JANELA DE DEMONSTRAÇÃO PADRONIZADA) ---
                    ZStack(alignment: .top) {
                        
                        // 1. O CONTEÚDO COM CORTE ARREDONDADO
                        SpriteView(scene: demoScene, options: [.allowsTransparency])
                            .background(Color.black.opacity(0.8))
                            .background(.ultraThinMaterial)
                            .clipShape(RoundedRectangle(cornerRadius: 30)) // Padrão Asteroides
                            .overlay(
                                RoundedRectangle(cornerRadius: 30)
                                    .stroke(LinearGradient(colors: [.orange, .red], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1.5)
                            )
                        
                        // 2. SELO PULSANTE
                        HStack(spacing: 6) {
                            Image(systemName: "play.display")
                                .symbolEffect(.pulse, options: .repeating) // Animação mantida!
                            Text("DEMONSTRATION")
                        }
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.orange)
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(.white.opacity(0.3), lineWidth: 1))
                        .offset(y: -15)
                        .zIndex(1)
                    }
                    .frame(width: 480, height: 260) // TAMANHO EXATO DA TELA DE ASTEROIDES
                    .rotation3DEffect(.degrees(Double(dragOffset.width / 15)), axis: (x: 0, y: 1, z: 0))
                    .rotation3DEffect(.degrees(Double(-dragOffset.height / 15)), axis: (x: 1, y: 0, z: 0))
                    
                    Spacer(minLength: 25)

                    // 🔥 FRASE DIVERTIDA (AGORA ESTÁTICA, SEM ANIMAÇÃO) 🔥
                    Text("Gravity is only 0.38g 👩‍🚀\nJumps feel like magic!")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.95))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                        .accessibilityLabel("Gravity is only 0.38g. Jumps feel like magic!")

                    Spacer(minLength: 30)

                    // BOTÃO PRINCIPAL (Tamanho padronizado)
                    Button {
                        AudioServicesPlaySystemSound(1104)
                        path.append(Route.marsGame)
                    } label: {
                        Text("START MISSION")
                            .font(.system(size: 22, weight: .black, design: .rounded)) // Padrão Asteroides
                            .foregroundColor(.white)
                            .frame(width: 280, height: 65) // TAMANHO EXATO DA TELA DE ASTEROIDES
                            .background(
                                Capsule().fill(LinearGradient(colors: [.orange, .red], startPoint: .top, endPoint: .bottom))
                            )
                            .shadow(color: .red.opacity(0.6), radius: 20, y: 10)
                    }
                    .scaleEffect(isAnimating ? 1.05 : 1.0)
                    .animation(.easeInOut(duration: 1).repeatForever(), value: isAnimating)
                    .accessibilityLabel("Start Mission")
                    .accessibilityHint("Double tap to enter the Mars Ice Quest.")

                    Spacer(minLength: 40)
                }
                
                // BOTÃO HOME (Alinhado com a nova estrutura)
                VStack {
                    HStack {
                        Button {
                            SoundManager.shared.playBackgroundMusic(filename: "homeSong")
                            path = NavigationPath()
                        } label: {
                            Image(systemName: "house.fill")
                                .font(.title2)
                                .foregroundColor(.white)
                                .padding(10)
                                .background(.ultraThinMaterial)
                                .clipShape(Circle())
                        }
                        .padding(.leading, 24)
                        .padding(.top, 24)
                        .accessibilityLabel("Home")
                        .accessibilityHint("Double tap to return to the main menu.")
                        
                        Spacer()
                    }
                    Spacer()
                }
            }
        }
        .navigationBarBackButtonHidden(true)
        .gesture(DragGesture().onChanged { v in dragOffset = v.translation }.onEnded { _ in withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) { dragOffset = .zero } })
        .onAppear {
            SoundManager.shared.playBackgroundMusic(filename: "homeSong")
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                withAnimation(.easeOut(duration: 0.8)) {
                    isAnimating = true
                }
                appearanceDate = Date()
            }
        }
    }
    
    // FUNÇÃO DE BADGES
    private func badge(text: String) -> some View {
        Text(text)
            .font(.system(size: 14, weight: .black, design: .rounded))
            .foregroundStyle(.white)
            .padding(.vertical, 6)
            .padding(.horizontal, 16)
            .background(.white.opacity(0.15))
            .clipShape(Capsule())
            .overlay(Capsule().stroke(.white.opacity(0.3), lineWidth: 1.5))
    }
}

// MARK: - CENA SPRITEKIT
class MarsDemoScene: SKScene {
    
    var astronaut: SKSpriteNode!
    
    override func didMove(to view: SKView) {
        backgroundColor = .clear
        let w = size.width; let h = size.height
        
        let p1 = CGPoint(x: w * 0.2, y: h * 0.25 + 35)
        let p2 = CGPoint(x: w * 0.5, y: h * 0.45 + 35)
        let p3 = CGPoint(x: w * 0.8, y: h * 0.65 + 35)
        
        createPlatform(at: CGPoint(x: p1.x, y: p1.y - 35))
        createPlatform(at: CGPoint(x: p2.x, y: p2.y - 35))
        createPlatform(at: CGPoint(x: p3.x, y: p3.y - 35))
        
        setupAstronaut(at: p1)
        startLoop(p1: p1, p2: p2, p3: p3)
    }
    
    func setupAstronaut(at pos: CGPoint) {
        let texture = SKTexture(imageNamed: "ast1")
        astronaut = SKSpriteNode(texture: texture)
        
        let ratio = texture.size().width / texture.size().height
        astronaut.size = CGSize(width: 60 * ratio, height: 60)
        
        astronaut.position = pos
        astronaut.zPosition = 10
        addChild(astronaut)
    }
    
    func startLoop(p1: CGPoint, p2: CGPoint, p3: CGPoint) {
        let walkTextures = (1...8).map { SKTexture(imageNamed: "ast\($0)") }
        let walkAction = SKAction.repeatForever(SKAction.animate(with: walkTextures, timePerFrame: 0.1))
        
        let jumpTexture = SKTexture(imageNamed: "astronauta__4")
        
        let startWalk = SKAction.run {
            self.astronaut.removeAction(forKey: "jump_texture")
            self.astronaut.run(walkAction, withKey: "walking")
            let ratio = walkTextures[0].size().width / walkTextures[0].size().height
            self.astronaut.size = CGSize(width: 60 * ratio, height: 60)
        }
        
        let startJump = SKAction.sequence([
            SKAction.run { self.astronaut.removeAction(forKey: "walking") },
            SKAction.setTexture(jumpTexture),
            SKAction.run {
                let ratio = jumpTexture.size().width / jumpTexture.size().height
                self.astronaut.size = CGSize(width: 60 * ratio, height: 60)
            }
        ])
        
        let path1 = UIBezierPath()
        path1.move(to: p1)
        path1.addQuadCurve(to: p2, controlPoint: CGPoint(x: (p1.x + p2.x)/2, y: p2.y + 110))
        let jumpMove1 = SKAction.follow(path1.cgPath, asOffset: false, orientToPath: false, duration: 0.9)
        jumpMove1.timingMode = .easeInEaseOut

        let path2 = UIBezierPath()
        path2.move(to: p2)
        path2.addQuadCurve(to: p3, controlPoint: CGPoint(x: (p2.x + p3.x)/2, y: p3.y + 110))
        let jumpMove2 = SKAction.follow(path2.cgPath, asOffset: false, orientToPath: false, duration: 0.9)
        jumpMove2.timingMode = .easeInEaseOut
        
        let reset = SKAction.sequence([
            SKAction.fadeOut(withDuration: 0.2),
            SKAction.run { self.astronaut.position = p1 },
            SKAction.fadeIn(withDuration: 0.2)
        ])
        
        let sequence = SKAction.sequence([
            startWalk, SKAction.wait(forDuration: 0.5),
            startJump, jumpMove1, startWalk, SKAction.wait(forDuration: 0.5),
            startJump, jumpMove2, startWalk, SKAction.wait(forDuration: 0.3),
            reset
        ])
        
        astronaut.run(SKAction.repeatForever(sequence))
    }
    
    func createPlatform(at pos: CGPoint) {
        let plat = SKShapeNode(rectOf: CGSize(width: 80, height: 12), cornerRadius: 4)
        plat.fillColor = SKColor(red: 0.3, green: 0.3, blue: 0.35, alpha: 1)
        plat.strokeColor = .orange; plat.lineWidth = 2; plat.position = pos
        addChild(plat)
        let glow = SKShapeNode(rectOf: CGSize(width: 70, height: 4), cornerRadius: 2)
        glow.fillColor = .orange; glow.strokeColor = .clear; glow.position = CGPoint(x: 0, y: 4); glow.alpha = 0.6
        plat.addChild(glow)
    }
}

// MARK: - DUNAS
struct MarsIntroDune: View {
    let color: Color; let time: Double; let amplitude: CGFloat; let yOffset: CGFloat
    var body: some View {
        GeometryReader { geo in
            Path { path in
                let w = geo.size.width; let h = geo.size.height; let baseY = h * yOffset
                path.move(to: CGPoint(x: 0, y: h + 500)); path.addLine(to: CGPoint(x: 0, y: baseY))
                for x in stride(from: 0, to: w + 40, by: 5) {
                    let relativeX = x / w
                    let wave = sin(relativeX * 5 + time) * amplitude + cos(relativeX * 8 - time * 0.7) * (amplitude * 0.6)
                    path.addLine(to: CGPoint(x: x, y: baseY + wave))
                }
                path.addLine(to: CGPoint(x: w + 40, y: h + 500)); path.closeSubpath()
            }.fill(color)
        }
    }
}
