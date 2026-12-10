import SwiftUI
import SpriteKit
import CoreMotion
import AudioToolbox

// MARK: - 1. ESTRUTURAS DE DADOS
struct Platform: Identifiable {
    let id = UUID()
    var x: CGFloat; var y: CGFloat; var width: CGFloat; var type: Int
    var hasGem: Bool
}

struct Particle: Identifiable {
    let id = UUID()
    var x: CGFloat; var y: CGFloat; var scale: CGFloat; var opacity: Double; var speed: CGFloat; var color: Color
    var speedX: CGFloat = 0
}

struct ConfettiParticle: Identifiable {
    let id = UUID()
    var x: CGFloat; var y: CGFloat; var color: Color; var rotation: Double; var speedY: CGFloat; var speedX: CGFloat
}

@available(iOS 17.0, *)
struct MarsGameView: View {
    @Binding var path: NavigationPath
    
    // Sensores
    @State private var motionManager = CMMotionManager()
    @State private var astronautPos = CGPoint(x: 0, y: 0)
    @State private var velocityY: CGFloat = 0
    @State private var currentTilt: CGFloat = 0
    @State private var targetTilt: CGFloat = 0
    
    // Estados do Jogo
    @State private var isPlaying = false
    @State private var showUnifiedBriefing = true
    @State private var isLaunching = false
    @State private var isMissionComplete = false
    @State private var isGameOver = false
    
    // Estados de Extração de Emergência
    @State private var isEmergencyExtracting = false
    @State private var showEmergencyAlert = false
    @State private var extractionReason = ""
    @State private var isWaitingForLaunch = false
    @State private var isWalkingToShip = false
    @State private var blackoutOpacity: Double = 0.0
    
    @State private var lives = 3
    @State private var walkDustTicker = 0
    @State private var gemsCollected = 0
    @State private var finalEndPosition: CGFloat = 1
    @State private var gameTransitionOpacity: Double = 0
    
    // Controle de Tempo
    @State private var timeRemaining: Double = 35.0
    @State private var integerCountdown: Int = 35
    @State private var timerGlow: CGFloat = 0.0
    
    @State private var platforms: [Platform] = []
    @State private var particles: [Particle] = []
    @State private var confetti: [ConfettiParticle] = []
    @State private var cameraOffset: CGFloat = 0
    @State private var shakeOffset: CGFloat = 0
    
    // Controle do Foguete
    @State private var rocketY: CGFloat = 0
    @State private var rocketFrameIndex: Int = 1
    @State private var rocketVelocity: CGFloat = 0
    @State private var launchTicks: Int = 0
    
    // Cores
    private let dustColor = Color(red: 0.85, green: 0.75, blue: 0.65)
    private let iceColor = Color(red: 0.6, green: 0.9, blue: 1.0)
    
    // Configurações
    private let gravity: CGFloat = 0.38
    private let jumpForce: CGFloat = -14.5
    private let timer = Timer.publish(every: 1/60, on: .main, in: .common).autoconnect()

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // --- CAMADA DO MUNDO ---
                ZStack {
                    Group {
                        Color.black.ignoresSafeArea()
                        StarField(starCount: 150).offset(x: -cameraOffset * 0.02)
                        LinearGradient(colors: [Color(red: 0.05, green: 0.01, blue: 0.01), Color(red: 0.6, green: 0.15, blue: 0.05)], startPoint: .top, endPoint: .bottom).ignoresSafeArea().opacity(0.6)
                        InfiniteMarsLayer(color: Color(red: 0.45, green: 0.15, blue: 0.05), height: 350, cycles: 2, cameraOffset: cameraOffset * 0.1, geo: geo).position(x: geo.size.width/2, y: geo.size.height * 0.50)
                        InfiniteMarsLayer(color: Color(red: 0.3, green: 0.1, blue: 0.02), height: 250, cycles: 3, cameraOffset: cameraOffset * 0.3, geo: geo).position(x: geo.size.width/2, y: geo.size.height * 0.65)
                        InfiniteMarsLayer(color: Color(red: 0.2, green: 0.05, blue: 0.01), height: 180, cycles: 4, cameraOffset: cameraOffset * 0.5, geo: geo).position(x: geo.size.width/2, y: geo.size.height * 0.82)
                    }
                    
                    ForEach(particles) { p in
                        Circle()
                            .fill(p.color.opacity(p.opacity))
                            .frame(width: p.scale, height: p.scale)
                            .position(x: p.color == dustColor || p.color == iceColor ? p.x - cameraOffset : p.x, y: p.y)
                    }
                    
                    ZStack {
                        ForEach(platforms) { p in
                            MartianPlatformView(width: p.width, type: p.type)
                                .position(x: p.x - cameraOffset, y: p.y)
                            if p.hasGem {
                                IceSampleView().position(x: p.x - cameraOffset, y: p.y - 50)
                            }
                        }
                        
                        if let launchPad = platforms.last {
                            let rocketScene: RocketScene = {
                                let scene = RocketScene()
                                scene.size = CGSize(width: 150, height: 200)
                                scene.scaleMode = .aspectFit
                                return scene
                            }()

                            SpriteView(scene: rocketScene, options: [.allowsTransparency])
                                .frame(width: 150, height: 200)
                                .position(x: launchPad.x - cameraOffset, y: isLaunching ? rocketY : launchPad.y - 105)
                                .zIndex(isLaunching ? 20 : 5)
                                .onAppear { rocketY = launchPad.y - 105 }
                                .onChange(of: isLaunching) { newValue in if newValue { rocketScene.startLaunch() } }
                        }
                        
                        // Astronauta
                        if !isLaunching && !isMissionComplete {
                            let fIdx = (Int(Date().timeIntervalSinceReferenceDate * 10) % 8) + 1
                            let isJumping = velocityY != 0
                            let isMoving = abs(currentTilt) > 0.05 || isWalkingToShip
                            
                            let frameName = (isJumping && !isWalkingToShip) ? "astronauta__4" : (isMoving ? "ast\(fIdx)" : "ast1")
                            
                            Image(frameName)
                                .resizable().scaledToFit()
                                .frame(width: isJumping ? 110 : 80, height: isJumping ? 110 : 80)
                                .scaleEffect(x: (currentTilt >= -0.05 || isWalkingToShip) ? 1 : -1)
                                .position(x: astronautPos.x - cameraOffset, y: astronautPos.y)
                                .zIndex(10)
                        }
                    }.offset(x: shakeOffset, y: shakeOffset)
                    
                    Color.black.opacity(blackoutOpacity).ignoresSafeArea().zIndex(50)
                }
                .opacity(gameTransitionOpacity)
                .overlay(
                    Color.black.opacity(isEmergencyExtracting && !isWaitingForLaunch ? 0.6 : 0.0)
                        .ignoresSafeArea()
                )
                .blur(radius: isGameOver ? 10 : 0)
                
                if isMissionComplete {
                    ForEach(confetti) { p in Rectangle().fill(p.color).frame(width: 10, height: 10).rotationEffect(.degrees(p.rotation)).position(x: p.x, y: p.y) }
                }
                
                // --- HUD ---
                VStack {
                    HStack(alignment: .top) {
                        Button {
                            SoundManager.shared.stopMusic()
                            path = NavigationPath()
                        } label: { Image(systemName: "house.fill").font(.title2).foregroundColor(.white).padding(10).background(.ultraThinMaterial).clipShape(Circle()) }
                        
                        Spacer()
                        
                        if isPlaying && !isGameOver {
                            HStack(spacing: 16) {
                                HStack(spacing: 4) {
                                    Image(systemName: "timer")
                                    Text("\(integerCountdown)s")
                                        .font(.system(size: 18, weight: .black, design: .rounded))
                                        .monospacedDigit()
                                        .frame(width: 42, alignment: .leading)
                                }
                                .foregroundStyle(integerCountdown <= 10 ? .red : .white)
                                
                                Rectangle().fill(Color.white.opacity(0.3)).frame(width: 1, height: 16)

                                HStack(spacing: 4) {
                                    Image(systemName: "flag.checkered.2.crossed").foregroundStyle(.white)
                                    Text("\(min(100, Int((astronautPos.x / finalEndPosition) * 100)))%")
                                        .font(.system(.subheadline, design: .rounded).bold())
                                        .foregroundStyle(.white)
                                }
                                
                                Rectangle().fill(Color.white.opacity(0.3)).frame(width: 1, height: 16)
                                
                                HStack(spacing: 4) {
                                    Image(systemName: "hexagon.fill").foregroundStyle(iceColor)
                                    Text("\(gemsCollected)")
                                        .font(.system(.subheadline, design: .rounded).bold())
                                        .foregroundStyle(iceColor)
                                }
                            }
                            .padding(.horizontal, 20)
                            .padding(.vertical, 10)
                            .background(.ultraThinMaterial)
                            .clipShape(Capsule())
                            .overlay(Capsule().stroke(integerCountdown <= 10 ? Color.red.opacity(0.4 + (timerGlow * 0.6)) : Color.orange, lineWidth: 2))
                            .shadow(color: integerCountdown <= 10 ? .red.opacity(timerGlow) : .clear, radius: 10)
                        }
                        
                        Spacer()
                        
                        if !isGameOver {
                            HStack(spacing: 2) {
                                ForEach(0..<3, id: \.self) { index in Image(systemName: "heart.fill").foregroundColor(index < lives ? .red : .gray.opacity(0.5)).font(.headline) }
                            }.padding(10).background(.ultraThinMaterial).clipShape(Capsule())
                        }
                    }.padding(.top, 50).padding(.horizontal)
                    Spacer()
                }

                // --- ALERTA DE EXTRAÇÃO ---
                VStack(spacing: 15) {
                    Image(systemName: "exclamationmark.triangle.fill").font(.system(size: 65)).foregroundColor(.yellow).shadow(color: .yellow.opacity(0.8), radius: 10)
                    Text("EMERGENCY").font(.system(size: 45, weight: .black, design: .rounded)).foregroundColor(.yellow)
                    Text(extractionReason.isEmpty ? "TIME'S UP!" : extractionReason).font(.title2.bold()).foregroundColor(.white)
                    Text("Extracting to base...").font(.headline).foregroundColor(.white.opacity(0.8))
                }
                .padding(.horizontal, 50).padding(.vertical, 40).background(.ultraThinMaterial).background(Color.red.opacity(0.4)).cornerRadius(30).overlay(RoundedRectangle(cornerRadius: 30).stroke(Color.red, lineWidth: 3)).shadow(color: .red.opacity(0.6), radius: 30).opacity(showEmergencyAlert ? 1.0 : 0.0).scaleEffect(showEmergencyAlert ? 1.0 : 0.8).animation(.spring(response: 0.4, dampingFraction: 0.7), value: showEmergencyAlert).zIndex(200).allowsHitTesting(false)

                // --- CARTÃO DE MISSÃO ---
                if showUnifiedBriefing {
                    UnifiedMissionCardView {
                        SoundManager.shared.playBackgroundMusic(filename: "marsSong", startTime: 2.0)
                        withAnimation(.easeOut(duration: 0.8)) { showUnifiedBriefing = false; gameTransitionOpacity = 1.0; isPlaying = true }
                    }.zIndex(100)
                }
                
                // --- GAME OVER ---
                if isGameOver {
                    MarsGameResultOverlay(title: "MISSION FAILED", subtitle: "Suit critically damaged.\nSamples Secured: \(gemsCollected)", color: .red) { restartGame(size: geo.size) }.zIndex(300)
                }
                
                // --- VITÓRIA ---
                if isMissionComplete {
                    MarsVictoryOverlay(gems: gemsCollected) { path.append(Route.marsLearn) }.onAppear { startConfetti(size: geo.size) }
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
                if isPlaying && !isGameOver && !isMissionComplete && !isLaunching && !isEmergencyExtracting && !isWaitingForLaunch && velocityY == 0 {
                    createJumpDust(at: CGPoint(x: astronautPos.x, y: astronautPos.y + 35))
                    velocityY = jumpForce
                }
            }
            .onAppear {
                setupLevel(size: geo.size)
                createAtmosphere(size: geo.size)
                startMotion()
            }
            .onReceive(timer) { _ in
                if isPlaying && !isGameOver {
                    if isWalkingToShip {
                        walkDustTicker += 1
                        if walkDustTicker >= 12 {
                            walkDustTicker = 0
                            createWalkDust(at: astronautPos)
                            SoundManager.shared.playSoundEffect(filename: "step")
                        }
                    }
                    if !isEmergencyExtracting && !isWaitingForLaunch && !isWalkingToShip {
                        updatePhysics(size: geo.size)
                        if !isLaunching && !isMissionComplete {
                            timeRemaining -= 1.0 / 60.0
                            let nextInt = Int(ceil(timeRemaining))
                            if nextInt != integerCountdown && nextInt >= 0 {
                                integerCountdown = nextInt
                                if integerCountdown <= 10 && integerCountdown > 0 {
                                    timerGlow = 1.0
                                    withAnimation(.easeOut(duration: 0.8)) { timerGlow = 0.0 }
                                }
                            }
                            if timeRemaining <= 0 {
                                timeRemaining = 0; integerCountdown = 0
                                triggerEmergencyExtraction(reason: "TIME'S UP!", size: geo.size)
                            }
                        }
                    }
                    updateParticles(size: geo.size)
                    if isLaunching { updateLaunchSequence(); shakeCamera() }
                }
                if isMissionComplete { updateConfetti(size: geo.size) }
            }
        }
        .ignoresSafeArea().navigationBarBackButtonHidden(true)
    }

    // MARK: - FUNÇÕES CORE (Ajustadas)
    
    func startMotion() {
        if motionManager.isAccelerometerAvailable {
            motionManager.accelerometerUpdateInterval = 1.0 / 60.0
            motionManager.startAccelerometerUpdates(to: .main) { data, _ in
                guard let accel = data?.acceleration else { return }
                
                // --- JOGABILIDADE INVERTIDA (ESQUERDA/DIREITA) ---
                // Invertemos o sinal do Y para trocar a direção do movimento
                var rawTilt = -CGFloat(accel.y)
                
                if let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
                    // Mantemos a correção para o iPad com carregador na esquerda
                    if scene.interfaceOrientation == .landscapeRight {
                        rawTilt = -rawTilt
                    }
                }
                
                // Aplicamos a sensibilidade final
                self.targetTilt = rawTilt * -2.5
            }
        }
    }


    // --- REPETINDO O RESTANTE DO CÓDIGO INTACTO ---
    func triggerEmergencyExtraction(reason: String, size: CGSize) { extractionReason = reason; UIImpactFeedbackGenerator(style: .heavy).impactOccurred(); withAnimation(.easeInOut(duration: 0.3)) { isEmergencyExtracting = true }; withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { showEmergencyAlert = true }; DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { withAnimation(.easeOut(duration: 0.3)) { showEmergencyAlert = false }; DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { withAnimation(.easeInOut(duration: 0.5)) { blackoutOpacity = 1.0 }; DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { if let last = platforms.last { astronautPos = CGPoint(x: last.x - 220, y: last.y - 70); cameraOffset = last.x - size.width * 0.35; velocityY = 0; isWaitingForLaunch = true; isEmergencyExtracting = false }; withAnimation(.easeInOut(duration: 0.6)) { blackoutOpacity = 0.0 }; DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { if let last = platforms.last { isWalkingToShip = true; withAnimation(.linear(duration: 1.8)) { astronautPos.x = last.x }; DispatchQueue.main.asyncAfter(deadline: .now() + 1.75) { if !isMissionComplete { isWalkingToShip = false; isWaitingForLaunch = false; startLaunchSequence() } } } } } } } }
    func createWalkDust(at pos: CGPoint) { particles.append(Particle(x: pos.x + CGFloat.random(in: -5...5), y: pos.y + 35, scale: CGFloat.random(in: 3...6), opacity: 0.5, speed: CGFloat.random(in: -1.5...(-0.5)), color: dustColor, speedX: CGFloat.random(in: -1...1))) }
    func createJumpDust(at pos: CGPoint) { for _ in 0..<8 { particles.append(Particle(x: pos.x + CGFloat.random(in: -10...10), y: pos.y + 10, scale: CGFloat.random(in: 5...12), opacity: 0.6, speed: CGFloat.random(in: -2.5...(-1.0)), color: dustColor, speedX: CGFloat.random(in: -3...3))) } }
    func createGemSparkle(at pos: CGPoint) { for _ in 0..<10 { particles.append(Particle(x: pos.x, y: pos.y, scale: CGFloat.random(in: 4...8), opacity: 1.0, speed: CGFloat.random(in: -4...4), color: iceColor, speedX: CGFloat.random(in: -4...4))) } }
    func updateParticles(size: CGSize) { for i in particles.indices { if particles[i].color == .white || particles[i].color == .yellow { particles[i].y += particles[i].speed * 0.8; particles[i].scale += 0.5; particles[i].opacity -= 0.03 } else if particles[i].color == dustColor { particles[i].y += particles[i].speed; particles[i].x += particles[i].speedX; particles[i].scale += 0.3; particles[i].opacity -= 0.025 } else if particles[i].color == iceColor { particles[i].y += particles[i].speed; particles[i].x += particles[i].speedX; particles[i].scale -= 0.2; particles[i].opacity -= 0.05 } else if particles[i].color == .gray { particles[i].y += particles[i].speed * 0.5; particles[i].x += CGFloat.random(in: -0.5...0.5); particles[i].scale += 1.0; particles[i].opacity -= 0.015 } else { particles[i].x -= particles[i].speed; if particles[i].x < 0 { particles[i].x = size.width; particles[i].y = CGFloat.random(in: 0...size.height) } } }; particles.removeAll(where: { $0.opacity <= 0 }) }
    func updatePhysics(size: CGSize) { currentTilt = currentTilt + (targetTilt - currentTilt) * 0.1; let speedX = abs(currentTilt); if !isLaunching && !isMissionComplete { astronautPos.x += currentTilt * 6.0; if let lastPlat = platforms.last { let maxSafeX = lastPlat.x + (lastPlat.width / 2) - 30; if astronautPos.x > maxSafeX { astronautPos.x = maxSafeX } }; velocityY += gravity; astronautPos.y += velocityY; cameraOffset = max(cameraOffset, astronautPos.x - size.width * 0.25) }; if !isLaunching && !isMissionComplete { var onGround = false; for i in platforms.indices { let p = platforms[i]; if p.hasGem { if abs(astronautPos.x - p.x) < 60 && abs(astronautPos.y - (p.y - 50)) < 80 { platforms[i].hasGem = false; gemsCollected += 1; createGemSparkle(at: CGPoint(x: p.x, y: p.y - 50)); AudioServicesPlaySystemSound(SystemSoundID(1052)); UIImpactFeedbackGenerator(style: .medium).impactOccurred() } }; if velocityY > 0 && abs(astronautPos.x - p.x) < (p.width/2 + 30) && astronautPos.y + 40 >= p.y - 35 && astronautPos.y + 40 <= p.y + 40 { if velocityY > 5 { createJumpDust(at: CGPoint(x: astronautPos.x, y: p.y - 35)) }; astronautPos.y = p.y - 70; velocityY = 0; onGround = true } }; if onGround && speedX > 0.05 { walkDustTicker += 1; let stepInterval = Int(max(6, 24 - (speedX * 18))); if walkDustTicker >= stepInterval { walkDustTicker = 0; createWalkDust(at: astronautPos); SoundManager.shared.playSoundEffect(filename: "step") } } else { walkDustTicker = 0 }; if let lastPlat = platforms.last { if abs(astronautPos.x - lastPlat.x) < 80 && onGround { startLaunchSequence() } }; if astronautPos.y > size.height + 200 { handleDeath(size: size) } } }
    func handleDeath(size: CGSize) { lives -= 1; if lives > 0 { restartPosition(size: size) } else { AudioServicesPlaySystemSound(SystemSoundID(1053)); UIImpactFeedbackGenerator(style: .heavy).impactOccurred(); withAnimation(.spring()) { isGameOver = true } } }
    func restartPosition(size: CGSize) { let safePlatform = platforms.filter { $0.x < astronautPos.x && $0.type == 0 }.last ?? platforms[0]; astronautPos = CGPoint(x: safePlatform.x, y: safePlatform.y - 100); velocityY = 0; cameraOffset = safePlatform.x - size.width * 0.25 }
    func restartGame(size: CGSize) { isGameOver = false; isEmergencyExtracting = false; showEmergencyAlert = false; isWalkingToShip = false; isWaitingForLaunch = false; blackoutOpacity = 0.0; isLaunching = false; isMissionComplete = false; rocketVelocity = 0; launchTicks = 0; lives = 3; particles.removeAll(); setupLevel(size: size); createAtmosphere(size: size) }
    func updateLaunchSequence() { launchTicks += 1; if rocketVelocity < 12.0 { rocketVelocity += 0.15 }; rocketY -= rocketVelocity; if launchTicks % 10 == 0 { if rocketFrameIndex < 6 { rocketFrameIndex += 1 } else { rocketFrameIndex = 2 }; if let last = platforms.last { for _ in 0..<6 { particles.append(Particle(x: last.x + CGFloat.random(in: -10...10) - cameraOffset, y: rocketY + 60, scale: CGFloat.random(in: 10...25), opacity: 1.0, speed: 4, color: .yellow)) } } }; if launchTicks % 4 == 0 { if let last = platforms.last { particles.append(Particle(x: last.x + CGFloat.random(in: -15...15) - cameraOffset, y: rocketY + 60, scale: CGFloat.random(in: 30...50), opacity: 0.5, speed: 2, color: .gray)) } }; if rocketY < -600 && !isMissionComplete { isMissionComplete = true } }
    func startLaunchSequence() { isLaunching = true; SoundManager.shared.playSoundEffect(filename: "launch"); if let last = platforms.last { rocketY = last.y - 110 }; rocketFrameIndex = 2; for _ in 0..<60 { if let last = platforms.last { particles.append(Particle(x: last.x + CGFloat.random(in: -50...50) - cameraOffset, y: last.y - 5, scale: CGFloat.random(in: 15...40), opacity: 0.8, speed: CGFloat.random(in: 4...8), color: .white)); particles.append(Particle(x: last.x + CGFloat.random(in: -30...30) - cameraOffset, y: last.y + 10, scale: CGFloat.random(in: 30...60), opacity: 0.7, speed: CGFloat.random(in: 1...3), color: .gray)) } } }
    func shakeCamera() { if let last = platforms.last, rocketY < last.y - 400 { shakeOffset = 0; return }; let intensity = min(5.0, rocketVelocity); shakeOffset = CGFloat.random(in: -intensity...intensity) }
    func createAtmosphere(size: CGSize) { for _ in 0..<30 { particles.append(Particle(x: CGFloat.random(in: 0...size.width), y: CGFloat.random(in: 0...size.height), scale: CGFloat.random(in: 2...5), opacity: Double.random(in: 0.2...0.5), speed: CGFloat.random(in: 1...3), color: .orange)) } }
    func startConfetti(size: CGSize) { let colors: [Color] = [.red, .green, .blue, .yellow, .orange, .purple]; for _ in 0..<100 { confetti.append(ConfettiParticle(x: CGFloat.random(in: 0...size.width), y: CGFloat.random(in: -size.height...0), color: colors.randomElement()!, rotation: Double.random(in: 0...360), speedY: CGFloat.random(in: 4...10), speedX: CGFloat.random(in: -3...3))) } }
    func updateConfetti(size: CGSize) { for i in confetti.indices { confetti[i].y += confetti[i].speedY; confetti[i].x += confetti[i].speedX; confetti[i].rotation += 5; if confetti[i].y > size.height + 50 { confetti[i].y = -50; confetti[i].x = CGFloat.random(in: 0...size.width) } } }
    func setupLevel(size: CGSize) { let startX: CGFloat = 350; let groundY = size.height * 0.60; astronautPos = CGPoint(x: startX, y: groundY - 80); cameraOffset = startX - size.width * 0.25; velocityY = 0; gemsCollected = 0; timeRemaining = 35.0; integerCountdown = 35; platforms = [Platform(x: startX, y: groundY, width: 600, type: 0, hasGem: false)]; var currentX: CGFloat = 800; let levelPattern: [(gap: CGFloat, width: CGFloat, yOffset: CGFloat, type: Int, gem: Bool)] = [(250, 500, 0, 0, false), (300, 500, -50, 0, false), (350, 400, 0, 0, false), (0, 180, 150, 1, true), (300, 400, 0, 0, false), (200, 400, -80, 0, false), (200, 400, -160, 0, false), (100, 150, -300, 1, true), (400, 600, 0, 0, false), (450, 200, -100, 1, true), (300, 200, -100, 1, true), (450, 800, 0, 0, false), (300, 500, 0, 0, false), (300, 500, 0, 0, false)]; for p in levelPattern { if p.type == 1 { platforms.append(Platform(x: currentX + (p.gap / 1.5), y: groundY + p.yOffset, width: p.width, type: 1, hasGem: true)); if p.gap > 300 { currentX += (p.width / 2) } } else { currentX += p.gap + (p.width / 2); platforms.append(Platform(x: currentX, y: groundY + p.yOffset, width: p.width, type: 0, hasGem: false)); currentX += (p.width / 2) } }; currentX += 750; platforms.append(Platform(x: currentX, y: groundY, width: 1000, type: 2, hasGem: false)); finalEndPosition = currentX }
}

// MARK: - VISUAIS ADICIONAIS (INTACTOS)
struct MartianPlatformView: View { let width: CGFloat; let type: Int; var body: some View { Group { if type == 1 { ZStack { RoundedRectangle(cornerRadius: 15).fill(LinearGradient(colors: [Color.white.opacity(0.6), Color.cyan.opacity(0.3)], startPoint: .topLeading, endPoint: .bottomTrailing)).overlay(RoundedRectangle(cornerRadius: 15).stroke(Color.white.opacity(0.9), lineWidth: 2)).shadow(color: .cyan.opacity(0.8), radius: 10); Capsule().fill(Color.white.opacity(0.5)).frame(width: width * 0.7, height: 3).offset(y: -12) }.frame(width: width, height: 40) } else { ZStack { RoundedRectangle(cornerRadius: 10).fill(type == 2 ? LinearGradient(colors: [.gray, .black], startPoint: .top, endPoint: .bottom) : LinearGradient(colors: [Color(red: 0.8, green: 0.4, blue: 0.2), Color(red: 0.5, green: 0.2, blue: 0.05)], startPoint: .top, endPoint: .bottom)); if type != 2 { Capsule().fill(.black.opacity(0.15)).frame(width: width * 0.7, height: 4).offset(y: -10) } }.frame(width: width, height: 60).shadow(color: .black.opacity(0.5), radius: 8, y: 5) } } } }
struct IceSampleView: View { @State private var animate = false; var body: some View { ZStack { Circle().fill(Color(red: 0.6, green: 0.9, blue: 1.0).opacity(0.4)).frame(width: 50, height: 50).scaleEffect(animate ? 1.3 : 0.8).opacity(animate ? 0.0 : 0.6); Image(systemName: "hexagon.fill").resizable().scaledToFit().frame(width: 35, height: 35).foregroundStyle(LinearGradient(colors: [.white, Color(red: 0.4, green: 0.8, blue: 1.0)], startPoint: .topLeading, endPoint: .bottomTrailing)).shadow(color: .white.opacity(0.8), radius: 5).overlay(Image(systemName: "sparkles").font(.caption).foregroundColor(.white).opacity(0.8)).offset(y: animate ? -8 : 8) }.onAppear { withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) { animate = true } } } }
struct InfiniteMarsLayer: View { let color: Color; let height: CGFloat; let cycles: CGFloat; let cameraOffset: CGFloat; let geo: GeometryProxy; var body: some View { let w = geo.size.width; let offset = cameraOffset.truncatingRemainder(dividingBy: w); ZStack { ForEach(-1...1, id: \.self) { i in MarsCycleShape(cycles: cycles, baseHeight: height).fill(color).frame(width: w, height: geo.size.height).offset(x: (CGFloat(i) * w) - offset) } }.frame(width: geo.size.width, height: geo.size.height) } }
struct MarsCycleShape: Shape { let cycles: CGFloat; let baseHeight: CGFloat; func path(in rect: CGRect) -> Path { var path = Path(); let w = rect.width; let h = rect.height; path.move(to: CGPoint(x: 0, y: h)); path.addLine(to: CGPoint(x: 0, y: h - baseHeight)); for x in stride(from: 0, to: w + 5, by: 5) { let rel = x / w; let angle = rel * .pi * 2 * cycles; let y = (h - baseHeight) + sin(angle) * 30; path.addLine(to: CGPoint(x: x, y: y)) }; path.addLine(to: CGPoint(x: w, y: h)); path.closeSubpath(); return path } }
struct StarField: View { let starCount: Int; var body: some View { GeometryReader { geo in ZStack { ForEach(0..<starCount, id: \.self) { _ in Circle().fill(Color.white.opacity(0.8)).frame(width: CGFloat.random(in: 1...2), height: CGFloat.random(in: 1...2)).position(x: CGFloat.random(in: 0...geo.size.width), y: CGFloat.random(in: 0...geo.size.height * 0.5)) } } } } }

// MARK: - CARTÃO DE MISSÃO (INTACTO)
struct UnifiedMissionCardView: View { let onStart: () -> Void; @State private var appear = false; @State private var animateTilt = false; @State private var animateTap = false; var body: some View { ZStack { Color.black.opacity(0.6).ignoresSafeArea(); VStack(spacing: 35) { VStack(spacing: 5) { Text("MISSION: MARS").font(.system(size: 52, weight: .black, design: .rounded)).foregroundStyle(LinearGradient(colors: [.white, .orange, .red], startPoint: .top, endPoint: .bottom)).shadow(color: .orange.opacity(0.8), radius: 15); Text("ICE QUEST").font(.title3.bold()).foregroundColor(.orange).tracking(8) }.scaleEffect(appear ? 1 : 0.8).opacity(appear ? 1 : 0); VStack(spacing: 40) { HStack(spacing: 20) { IceSampleView().frame(width: 50, height: 50); VStack(alignment: .leading, spacing: 6) { Text("Collect Martian Ice!").font(.system(size: 20, weight: .heavy, design: .rounded)).foregroundColor(.white) } }; VStack(spacing: 20) { Text("HOW TO PLAY").font(.system(size: 20, weight: .heavy, design: .rounded)).foregroundColor(.yellow).tracking(2); HStack(spacing: 60) { VStack(spacing: 12) { Image(systemName: "ipad.landscape").font(.system(size: 55)).foregroundColor(.orange).rotationEffect(.degrees(animateTilt ? 12 : -12)).shadow(color: .orange.opacity(0.8), radius: 8); Text("TILT\nTo Move").font(.headline).multilineTextAlignment(.center).foregroundColor(.white) }; VStack(spacing: 12) { Image(systemName: "hand.tap.fill").font(.system(size: 55)).foregroundColor(.cyan).scaleEffect(animateTap ? 0.85 : 1.1).shadow(color: .cyan.opacity(0.8), radius: 8); Text("TAP\nTo Jump").font(.headline).multilineTextAlignment(.center).foregroundColor(.white) } } }; Button(action: { AudioServicesPlaySystemSound(1322); withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) { appear = false }; DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { onStart() } }) { HStack { Image(systemName: "rocket.fill"); Text("START MISSION") }.font(.system(size: 24, weight: .black, design: .rounded)).foregroundColor(.white).frame(width: 280, height: 65).background(LinearGradient(colors: [.orange, .red], startPoint: .leading, endPoint: .trailing)).clipShape(Capsule()).shadow(color: .orange.opacity(0.5), radius: 15, y: 5) } }.padding(40).background(.ultraThinMaterial).background(Color.black.opacity(0.4)).cornerRadius(40).overlay(RoundedRectangle(cornerRadius: 40).stroke(Color.white.opacity(0.2), lineWidth: 1.5)).shadow(color: .orange.opacity(0.15), radius: 30).scaleEffect(appear ? 1 : 0.8).opacity(appear ? 1 : 0) } }.onAppear { withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) { appear = true }; withAnimation(.easeInOut(duration: 1.2).repeatForever()) { animateTilt = true }; withAnimation(.easeInOut(duration: 0.8).repeatForever()) { animateTap = true } } } }

// MARK: - OVERLAYS (INTACTOS)
struct MarsGameResultOverlay: View { let title: String; let subtitle: String; let color: Color; let action: () -> Void; var body: some View { ZStack { Color.black.opacity(0.85).ignoresSafeArea(); VStack(spacing: 20) { Image(systemName: "xmark.octagon.fill").font(.system(size: 80)).foregroundStyle(color).shadow(color: color, radius: 15); Text(title).font(.system(size: 40, weight: .black, design: .rounded)).foregroundColor(color).multilineTextAlignment(.center); Text(subtitle).font(.title3.bold()).foregroundColor(.white.opacity(0.9)).multilineTextAlignment(.center); Button(action: action) { Text("TRY AGAIN").font(.title3.bold()).foregroundColor(.white).padding(.horizontal, 40).padding(.vertical, 20).background(color).clipShape(Capsule()).shadow(color: color.opacity(0.8), radius: 15) }.padding(.top, 15) }.padding(40).background(.ultraThinMaterial).background(Color.black.opacity(0.5)).cornerRadius(30).overlay(RoundedRectangle(cornerRadius: 30).stroke(color.opacity(0.5), lineWidth: 2)).shadow(color: color.opacity(0.3), radius: 20) } } }
struct MarsVictoryOverlay: View { let gems: Int; let action: () -> Void; var body: some View { ZStack { Color.black.opacity(0.85).ignoresSafeArea(); VStack(spacing: 15) { Image(systemName: "star.fill").font(.system(size: 80)).foregroundStyle(.orange).shadow(color: .orange, radius: 10).padding(.bottom, 5); Text("MISSION COMPLETE!").font(.title.bold()).foregroundColor(.orange).multilineTextAlignment(.center); Text("Martian orbit achieved.").font(.headline).foregroundColor(.white.opacity(0.9)).multilineTextAlignment(.center); HStack { Image(systemName: "hexagon.fill").foregroundColor(Color(red: 0.6, green: 0.9, blue: 1.0)); Text("Ice Samples: \(gems)").font(.title3.bold()).foregroundColor(Color(red: 0.6, green: 0.9, blue: 1.0)) }.padding(10).background(Color.black.opacity(0.5)).cornerRadius(10); Button("CONTINUE JOURNEY") { action() }.buttonStyle(.borderedProminent).tint(.orange).controlSize(.large).font(.headline.bold()).padding(.top, 10) } } } }
