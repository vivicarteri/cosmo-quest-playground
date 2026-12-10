import SwiftUI
import ARKit
import AudioToolbox

// MARK: - CONFIGURAÇÕES DE PILOTAGEM
struct GameConfig {
    static let headSensitivity: CGFloat = 0.48
    static let shipSmoothness: CGFloat = 0.15
}

@available(iOS 17.0, *)
struct AsteroidsGameView: View {
    @Binding var path: NavigationPath
    
    // PERSISTÊNCIA
    @AppStorage("BestScoreAsteroids") private var bestScore: Int = 0
    @AppStorage("BestTimeAsteroids") private var bestTime: Int = 0

    // ESTADOS
    enum GameState { case tutorial, countdown, playing, gameOver, victory }
    @State private var gameState: GameState = .tutorial
    @State private var score: Int = 0
    @State private var lives: Int = 3
    
    // FOTO DA MISSÃO
    @State private var missionSelfie: UIImage? = nil
    
    // VARIÁVEIS DE JOGO
    @State private var gameDifficulty: CGFloat = 1.0
    @State private var countdownValue: Int = 3
    @State private var countdownScale: CGFloat = 1.0
    @State private var gameTransitionOpacity: Double = 0
    
    // FÍSICA E ENTIDADES
    @State private var shipPos: CGPoint = .zero
    @State private var asteroidesAtivos: [AsteroideObjeto] = []
    @State private var activeCrystals: [CrystalObject] = []
    @State private var engineParticles: [EngineParticle] = []
    @State private var explosionParticles: [ExplosionParticle] = []
    
    @StateObject private var headController = HeadController()
    
    // TEMPO
    @State private var elapsed: CGFloat = 0
    @State private var asteroidSpawnAccumulator: CGFloat = 0
    @State private var crystalSpawnAccumulator: CGFloat = 0
    @State private var hitCooldown: CGFloat = 0
    @State private var isNewRecord: Bool = false
    
    private let gameDuration: CGFloat = 30
    private let tick = Timer.publish(every: 1.0/60.0, on: .main, in: .common).autoconnect()
    
    // EFEITOS
    @State private var hitShake: CGFloat = 0
    @State private var screenShake: CGFloat = 0
    @State private var hitFlashOpacity: Double = 0

    struct AsteroideObjeto: Identifiable {
        let id = UUID(); var pos: CGPoint; var vel: CGVector; var size: CGFloat; var rotationSpeed: CGFloat
    }
    struct CrystalObject: Identifiable {
        let id = UUID(); var pos: CGPoint; var vel: CGVector; var scale: CGFloat; var rotation: Double
    }
    struct ExplosionParticle: Identifiable {
        let id = UUID(); var pos: CGPoint; var vel: CGVector; var color: Color; var scale: CGFloat; var opacity: Double; var life: Double
    }
    struct EngineParticle: Identifiable {
        let id = UUID(); var pos: CGPoint; var opacity: Double; var scale: CGFloat; var speed: CGFloat
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // MARK: - 1. BACKGROUND
                ZStack {
                    SpaceBackground(
                        starCount: 120,
                        nebulaColor: .clear,
                        speed: gameState == .playing ? 2.0 : 0
                    )
                    
                    // MARK: - 2. ELEMENTOS DO JOGO
                    ZStack {
                        ForEach(engineParticles) { p in
                            Circle().fill(Color.cyan.opacity(p.opacity))
                                .frame(width: 25 * p.scale).position(p.pos).blur(radius: 3)
                        }
                        ForEach(explosionParticles) { p in
                            Circle().fill(p.color).frame(width: 8 * p.scale).position(p.pos).opacity(p.opacity)
                        }
                        ForEach(activeCrystals) { c in
                            Image(systemName: "hexagon.fill")
                                .font(.system(size: 30))
                                .foregroundStyle(Color(red: 0.4, green: 0.8, blue: 1.0))
                                .shadow(color: .cyan, radius: 10)
                                .scaleEffect(c.scale)
                                .rotationEffect(.degrees(c.rotation + (elapsed * 80)))
                                .position(c.pos)
                        }
                        ForEach(asteroidesAtivos) { a in
                            Image("sprite_asteroid").resizable().aspectRatio(contentMode: .fit)
                                .frame(width: a.size, height: a.size)
                                .rotationEffect(.degrees(Double(elapsed * a.rotationSpeed)))
                                .position(a.pos)
                        }
                    }
                    .drawingGroup()
                    .offset(x: screenShake)
                    
                    if gameState == .playing || gameState == .tutorial || gameState == .countdown {
                        Image("fogt1").resizable().scaledToFit().frame(width: 80, height: 80)
                            .rotationEffect(.degrees(90 + (gameState == .playing ? Double(headController.headPosition * 15) : 0)))
                            .offset(x: hitShake + screenShake)
                            .shadow(color: hitCooldown > 0 ? .red : .cyan, radius: 20)
                            .opacity(hitCooldown > 0 ? (Int(elapsed * 20) % 2 == 0 ? 0.2 : 0.8) : 1.0)
                            .position(shipPos)
                    }
                }
                .blur(radius: (gameState != .playing && gameState != .countdown) ? 10 : 0)
                .opacity(gameTransitionOpacity)
                
                Color.red.ignoresSafeArea().opacity(hitFlashOpacity).blendMode(.overlay)
                
                // MARK: - 3. HUD CENTRALIZADO
                if gameState == .playing || gameState == .countdown {
                    VStack {
                        HStack {
                            Button {
                                SoundManager.shared.playBackgroundMusic(filename: "homeSong")
                                path = NavigationPath()
                                path.append(Route.home)
                            } label: {
                                Image(systemName: "house.fill").font(.title2).foregroundColor(.white).padding(10).background(.ultraThinMaterial).clipShape(Circle())
                            }
                            Spacer()
                            HStack(spacing: 15) {
                                HudBadge(icon: "hexagon.fill", text: "\(score)", color: .cyan)
                                HudBadge(icon: "timer", text: "\(Int(gameDuration - elapsed))s", color: .cyan)
                            }
                            Spacer()
                            AsteroidsLifeIndicator(lives: lives)
                        }
                        .padding(40)
                        Spacer()
                    }
                } else if gameState == .tutorial {
                    VStack {
                        HStack {
                            Button {
                                SoundManager.shared.playBackgroundMusic(filename: "homeSong")
                                path = NavigationPath()
                                path.append(Route.home)
                            } label: {
                                Image(systemName: "house.fill").font(.title2).foregroundColor(.white).padding(10).background(.ultraThinMaterial).clipShape(Circle())
                            }
                            Spacer()
                        }
                        .padding(40)
                        Spacer()
                    }
                }
                
                // MARK: - OVERLAYS E TUTORIAL UNIFICADO
                if gameState == .tutorial {
                    AsteroidsUnifiedMissionCard {
                        SoundManager.shared.playBackgroundMusic(filename: "asteroidsSong", startTime: 20.0)
                        withAnimation(.easeOut(duration: 0.8)) {
                            gameTransitionOpacity = 1.0
                        }
                        startCountdown()
                    }
                    .zIndex(100)
                }
                
                if gameState == .countdown {
                    VStack {
                        Text("\(countdownValue)")
                            .font(.system(size: 120, weight: .black, design: .rounded))
                            .foregroundStyle(.white)
                            .shadow(color: .cyan, radius: 20)
                            .scaleEffect(countdownScale)
                            .opacity(countdownScale > 1.5 ? 0 : 1)
                        
                        Text("PREPARE FOR LAUNCH")
                            .font(.headline)
                            .foregroundStyle(.white.opacity(0.8))
                            .padding(.top, -20)
                    }
                }
                
                if gameState == .gameOver || gameState == .victory {
                    AsteroidsResultOverlay(
                        didWin: gameState == .victory,
                        crystalsCollected: score,
                        timeTaken: Int(elapsed),
                        photo: missionSelfie,
                        onExplore: { path.append(Route.asteroidsLearn) }
                    )
                }
            }
            .onAppear {
                headController.start()
                shipPos = CGPoint(x: geo.size.width * 0.15, y: geo.size.height * 0.5)
            }
            .onReceive(tick) { _ in updateLoop(size: geo.size) }
        }
        .navigationBarBackButtonHidden(true)
    }

    // MARK: - LÓGICA DE JOGO
    func startCountdown() {
            withAnimation { gameState = .countdown }
            countdownValue = 3
            countdownScale = 0.5
            
            // Criamos uma Tarefa moderna (Task) que é 100% segura para a tela (MainActor)
            Task {
                // Enquanto for maior que 1, ele faz a contagem (3, 2)
                while countdownValue > 1 {
                    // Espera 1 segundo exato (em nanosegundos)
                    try? await Task.sleep(nanoseconds: 1_000_000_000)
                    
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) {
                        countdownScale = 1.5
                    }
                    
                    // Uma micro-tarefa para voltar a escala ao normal depois de 0.1 segundo
                    Task {
                        try? await Task.sleep(nanoseconds: 100_000_000)
                        countdownScale = 1.0
                    }
                    
                    countdownValue -= 1
                    UINotificationFeedbackGenerator().notificationOccurred(.warning)
                }
                
                // Depois de gritar o "1", espera o último segundo
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                
                // Inicia o jogo sem nenhum erro vermelho!
                startGame()
            }
        }
    
    func startGame() {
        withAnimation { gameState = .playing }
        score = 0; elapsed = 0; lives = 3; isNewRecord = false; missionSelfie = nil
        activeCrystals.removeAll(); asteroidesAtivos.removeAll()
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    func updateLoop(size: CGSize) {
        if gameState != .playing {
            shipPos = CGPoint(x: size.width * 0.15, y: size.height * 0.5)
            return
        }

        if ARFaceTrackingConfiguration.isSupported {
            let targetY = (size.height / 2) - (headController.headPosition * size.height * GameConfig.headSensitivity)
            shipPos.y = shipPos.y + (targetY - shipPos.y) * GameConfig.shipSmoothness
            shipPos.y = min(max(shipPos.y, 80), size.height - 80)
            
            engineParticles.append(EngineParticle(pos: CGPoint(x: shipPos.x - 45, y: shipPos.y + CGFloat.random(in: -10...10)), opacity: Double.random(in: 0.6...0.9), scale: CGFloat.random(in: 0.8...1.5), speed: CGFloat.random(in: 4...8)))
        }

        elapsed += 1.0/60.0
        gameDifficulty = 1.0 + (elapsed / 25.0)
        
        if elapsed >= gameDuration { finishGame() }
        
        hitCooldown = max(0, hitCooldown - 1.0/60.0)
        hitFlashOpacity = max(0, hitFlashOpacity - 0.05)
        
        asteroidSpawnAccumulator += 1.0/60.0
        if asteroidSpawnAccumulator >= (0.85 / gameDifficulty) { asteroidSpawnAccumulator = 0; spawnAsteroid(size: size) }
        
        crystalSpawnAccumulator += 1.0/60.0
        if crystalSpawnAccumulator >= 1.5 { crystalSpawnAccumulator = 0; spawnCrystal(size: size) }
        
        updateEntities()
        updateEngineParticles()
    }
    
    func spawnAsteroid(size: CGSize) {
        let y = CGFloat.random(in: 50...size.height-50)
        let dy = CGFloat.random(in: -20...20)
        let dx = -CGFloat.random(in: 200...450)
        
        asteroidesAtivos.append(AsteroideObjeto(pos: CGPoint(x: size.width + 150, y: y), vel: CGVector(dx: dx, dy: dy), size: CGFloat.random(in: 90...240), rotationSpeed: CGFloat.random(in: 40...100)))
    }
    
    func spawnCrystal(size: CGSize) {
        let y = CGFloat.random(in: 100...size.height-100)
        activeCrystals.append(CrystalObject(pos: CGPoint(x: size.width + 100, y: y), vel: CGVector(dx: -350, dy: 0), scale: CGFloat.random(in: 0.8...1.2), rotation: Double.random(in: 0...360)))
    }
    
    func updateEntities() {
        for i in asteroidesAtivos.indices {
            asteroidesAtivos[i].pos.x += asteroidesAtivos[i].vel.dx * gameDifficulty * (1.0/60.0)
            asteroidesAtivos[i].pos.y += asteroidesAtivos[i].vel.dy * gameDifficulty * (1.0/60.0)
            
            if hitCooldown <= 0 {
                let dist = hypot(asteroidesAtivos[i].pos.x - shipPos.x, asteroidesAtivos[i].pos.y - shipPos.y)
                if dist < (asteroidesAtivos[i].size * 0.25 + 25) { takeDamage() }
            }
        }
        asteroidesAtivos.removeAll { $0.pos.x < -250 || $0.pos.y < -250 || $0.pos.y > 2000 }
        
        for i in activeCrystals.indices {
            activeCrystals[i].pos.x += activeCrystals[i].vel.dx * (1.0/60.0)
            
            let dist = hypot(activeCrystals[i].pos.x - shipPos.x, activeCrystals[i].pos.y - shipPos.y)
            if dist < 65 {
                score += 1
                AudioServicesPlaySystemSound(SystemSoundID(1052))
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                
                activeCrystals[i].pos.x = -1000
                for _ in 0..<5 { explosionParticles.append(ExplosionParticle(pos: shipPos, vel: CGVector(dx: CGFloat.random(in: -100...100), dy: CGFloat.random(in: -100...100)), color: .cyan, scale: 0.5, opacity: 1.0, life: 0.5)) }
            }
        }
        activeCrystals.removeAll { $0.pos.x < -100 }
        
        for i in explosionParticles.indices {
            explosionParticles[i].pos.x += explosionParticles[i].vel.dx * (1.0/60.0)
            explosionParticles[i].pos.y += explosionParticles[i].vel.dy * (1.0/60.0)
            explosionParticles[i].life -= 0.03
            explosionParticles[i].opacity = explosionParticles[i].life
        }
        explosionParticles.removeAll { $0.life <= 0 }
    }

    func updateEngineParticles() {
        for i in engineParticles.indices {
            engineParticles[i].pos.x -= engineParticles[i].speed
            engineParticles[i].opacity -= 0.03
            engineParticles[i].scale *= 0.95
        }
        engineParticles.removeAll { $0.opacity <= 0 }
    }

    func takeDamage() {
        lives -= 1; hitCooldown = 1.6; hitFlashOpacity = 0.8
        UINotificationFeedbackGenerator().notificationOccurred(.error)
        withAnimation(.interactiveSpring(response: 0.05, dampingFraction: 0.1)) { hitShake = 10; screenShake = 15 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { withAnimation(.spring()) { hitShake = 0; screenShake = 0 } }
        for _ in 0..<15 { explosionParticles.append(ExplosionParticle(pos: shipPos, vel: CGVector(dx: CGFloat.random(in: -250...250), dy: CGFloat.random(in: -250...250)), color: .orange, scale: 0.8, opacity: 1.0, life: 1.0)) }
        if lives <= 0 { finishGame() }
    }

    func finishGame() {
        missionSelfie = headController.capturePhoto()
        isNewRecord = score > bestScore
        if isNewRecord { bestScore = score }
        let currentTime = Int(elapsed)
        if currentTime > bestTime { bestTime = currentTime }
        gameState = lives > 0 ? .victory : .gameOver
    }
}


import SwiftUI
import ARKit
import AudioToolbox
import UIKit

// MARK: - 1. TRACKER (ROBUST)
@available(iOS 17.0, *)
@MainActor
final class CalibrationHeadController: NSObject, ObservableObject, @unchecked Sendable, ARSessionDelegate {

    @Published var headPosition: CGFloat = 0
    @Published var isFaceVisible: Bool = false
    @Published var isTrackingGood: Bool = true

    private var session: ARSession = ARSession()

    override init() {
        super.init()
        session.delegate = self
    }

    func start() {
        guard ARFaceTrackingConfiguration.isSupported else { return }

        // Tank mode: recreate session to avoid residual AR state
        session.pause()
        session = ARSession()
        session.delegate = self

        let configuration = ARFaceTrackingConfiguration()
        configuration.isLightEstimationEnabled = false

        session.run(configuration, options: [.resetTracking, .removeExistingAnchors])

        isFaceVisible = false
        headPosition = 0
        isTrackingGood = true
    }

    func stop() {
        session.pause()
        isFaceVisible = false
        headPosition = 0
        isTrackingGood = true
    }

    nonisolated func session(_ session: ARSession, cameraDidChangeTrackingState camera: ARCamera) {
        let good: Bool
        switch camera.trackingState {
        case .normal:
            good = true
        default:
            good = false
        }

        Task { @MainActor in
            self.isTrackingGood = good
            if !good {
                self.isFaceVisible = false
                self.headPosition = 0
            }
        }
    }

    nonisolated func session(_ session: ARSession, didUpdate anchors: [ARAnchor]) {
        guard let faceAnchor = anchors.compactMap({ $0 as? ARFaceAnchor }).first else {
            Task { @MainActor in
                self.isFaceVisible = false
                self.headPosition = 0
            }
            return
        }

        let isTracked = faceAnchor.isTracked
        let xRotation = faceAnchor.transform.columns.2.y
        let sensitivity: Float = 3.0

        Task { @MainActor in
            self.isFaceVisible = isTracked
            self.headPosition = isTracked ? CGFloat(xRotation * sensitivity) : 0
        }
    }
}

// MARK: - 2. TUTORIAL UI
@available(iOS 17.0, *)
struct AsteroidsUnifiedMissionCard: View {
    let onStart: () -> Void
    @StateObject private var tracker = CalibrationHeadController()

    @State private var appear = false
    @State private var isBlinking = false

    @State private var isFaceAligned = false
    @State private var hasLookedUp = false
    @State private var hasLookedDown = false
    @State private var demoHeadTilt: Double = 35.0

    // Lock only while staying on this screen
    @State private var isCalibrationLocked = false

    // Mission-style status (kid-friendly) + cooldown
    @State private var statusText: String = "Put iPad in front of your face 🙂"
    @State private var statusColor: Color = .cyan
    @State private var lastStatusChange = Date.distantPast

    // slower so kids can read
    private let statusMinInterval: TimeInterval = 1.2

    // Helps ensure we only restart AR while this view is on screen
    @State private var isViewActive = false

    // sound cooldown to prevent double "check" sounds
    @State private var lastCheckSoundTime = Date.distantPast
    private let checkSoundMinInterval: TimeInterval = 0.35

    private var isReady: Bool { hasLookedUp && hasLookedDown }

    var body: some View {
        ZStack {
            Color.black.opacity(0.85).ignoresSafeArea()

            VStack(spacing: 25) {
                VStack(spacing: 5) {
                    Text("MISSION: ASTEROIDS")
                        .font(.system(size: 40, weight: .black, design: .rounded))
                        .foregroundStyle(
                            LinearGradient(colors: [.white, .cyan, .blue],
                                           startPoint: .top, endPoint: .bottom)
                        )
                        .shadow(color: .cyan.opacity(0.6), radius: 10)

                    Text("NEURAL INTERFACE")
                        .font(.caption.bold())
                        .foregroundColor(.cyan)
                        .tracking(3)
                }
                .padding(.top, 10)

                VStack(spacing: 35) {

                    HStack(spacing: 15) {
                        HStack(spacing: 8) {
                            Image(systemName: "hexagon.fill")
                                .foregroundColor(.cyan)
                                .font(.title3)
                            Text("Collect Crystals")
                                .font(.subheadline.bold())
                                .foregroundColor(.white)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(Color.cyan.opacity(0.2))
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(Color.cyan.opacity(0.5), lineWidth: 1))

                        HStack(spacing: 8) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.orange)
                                .font(.title3)
                            Text("Dodge Asteroids")
                                .font(.subheadline.bold())
                                .foregroundColor(.white)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(Color.orange.opacity(0.2))
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(Color.orange.opacity(0.5), lineWidth: 1))
                    }

                    // ✅ MANTIDO COMO O ORIGINAL: Design limpo, sem caixa feia, apenas com a instrução direta!
                    VStack(spacing: 8) {
                        Text("STEER WITH YOUR HEAD TO DODGE!")
                            .font(.subheadline.bold())
                            .foregroundColor(.white.opacity(0.8))
                            .tracking(1)

                        Text(statusText)
                            .font(.headline.weight(.heavy))
                            .foregroundColor(statusColor)
                            .opacity(isBlinking ? 1.0 : 0.72)
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                            .minimumScaleFactor(0.88)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(height: 44) // ✅ Trava de altura mantida
                    }

                    HStack(spacing: 40) {
                        ZStack {
                            Circle()
                                .stroke(lineWidth: 2)
                                .foregroundColor(.cyan.opacity(0.2))
                                .frame(width: 140, height: 140)

                            Image(systemName: "face.smiling.inverse")
                                .font(.system(size: 80))
                                .foregroundColor(isReady ? .green : (isFaceAligned ? .cyan : .orange))
                                .shadow(color: isReady ? .green.opacity(0.5) : .cyan.opacity(0.4), radius: 10)
                                .rotation3DEffect(.degrees(demoHeadTilt), axis: (x: 1, y: 0, z: 0))
                                .offset(y: demoHeadTilt * -0.15)
                        }

                        VStack(alignment: .leading, spacing: 25) {
                            CalibrationStep(title: "Look Up", isDone: hasLookedUp)
                            CalibrationStep(title: "Look Down", isDone: hasLookedDown)
                        }
                        .opacity(isFaceAligned ? 1.0 : 0.3)
                    }

                    Button(action: {
                        guard isReady else { return }
                        AudioServicesPlaySystemSound(1322)
                        onStart()
                    }) {
                        HStack {
                            Image(systemName: isReady ? "rocket.fill" : "lock.shield.fill")
                            Text(isReady ? "LAUNCH!" : "CALIBRATING…")
                        }
                        .font(.system(size: 22, weight: .black, design: .rounded))
                        .foregroundColor(isReady ? .black : .white.opacity(0.2))
                        .frame(width: 320, height: 65)
                        .background(
                            isReady
                            ? AnyShapeStyle(LinearGradient(colors: [.cyan, .blue],
                                                           startPoint: .leading, endPoint: .trailing))
                            : AnyShapeStyle(Color.white.opacity(0.05))
                        )
                        .clipShape(Capsule())
                        .overlay(isReady ? nil : Capsule().stroke(Color.white.opacity(0.1), lineWidth: 1))
                    }
                    .disabled(!isReady)
                }
                .padding(40)
                .background(.ultraThinMaterial)
                .background(Color.black.opacity(0.4))
                .cornerRadius(40)
                .overlay(RoundedRectangle(cornerRadius: 40).stroke(Color.white.opacity(0.2), lineWidth: 1.5))
                .shadow(color: .cyan.opacity(0.1), radius: 30)
            }
            .scaleEffect(appear ? 1 : 0.9)
            .opacity(appear ? 1 : 0)
        }
        .onAppear {
            isViewActive = true
            resetCalibrationState()

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                tracker.start()
            }

            withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) { appear = true }
            withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) { demoHeadTilt = -35.0 }
            withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) { isBlinking = true }
        }
        .onDisappear {
            isViewActive = false
            tracker.stop()
            resetCalibrationState()
        }

        // Restart AR cleanly when app returns
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
            guard isViewActive else { return }
            resetCalibrationState()
            tracker.start()
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.willResignActiveNotification)) { _ in
            guard isViewActive else { return }
            tracker.stop()
        }

        // Face visibility: do not reset after locked
        .onChange(of: tracker.isFaceVisible) { _, isVisible in
            guard !isCalibrationLocked else { return }

            if !isVisible {
                withAnimation {
                    isFaceAligned = false
                    hasLookedUp = false
                    hasLookedDown = false
                }
                setStatus("Put iPad in front of your face 🙂", color: .cyan)
            }
        }

        // Head updates + lock
        .onChange(of: tracker.headPosition) { _, position in
            guard !isCalibrationLocked else { return }

            guard tracker.isFaceVisible, tracker.isTrackingGood else {
                if tracker.isFaceVisible && !tracker.isTrackingGood {
                    setStatus("Hold still… almost ready!", color: .orange)
                }
                return
            }
            
            // Step 1: align (single instruction until aligned)
            if !isFaceAligned {
                setStatus("Put iPad in front of your face 🙂", color: .cyan)

                if abs(position) < 0.8 {
                    withAnimation { isFaceAligned = true }
                    playCheckSound()
                }
                return
            }

            // Step 2: verify input
            if !hasLookedUp || !hasLookedDown {
                setStatus("Look UP 👆 then DOWN 👇", color: .cyan)
            }

            if position > 1.0 && !hasLookedUp {
                withAnimation(.spring()) { hasLookedUp = true }
                playCheckSound()
            } else if position < -1.0 && !hasLookedDown {
                withAnimation(.spring()) { hasLookedDown = true }
                playCheckSound()
            }

            if hasLookedUp && hasLookedDown {
                isCalibrationLocked = true
                setStatus("All set! Press LAUNCH 🚀", color: .green)
                AudioServicesPlaySystemSound(1111)
            }
        }
    }

    // check sound cooldown (prevents double sound)
    private func playCheckSound() {
        let now = Date()
        guard now.timeIntervalSince(lastCheckSoundTime) >= checkSoundMinInterval else { return }
        lastCheckSoundTime = now
        AudioServicesPlaySystemSound(1052)
    }

    // Reset (lock only on this screen)
    private func resetCalibrationState() {
        isFaceAligned = false
        hasLookedUp = false
        hasLookedDown = false
        isCalibrationLocked = false

        statusText = "Put iPad in front of your face 🙂"
        statusColor = .cyan
        lastStatusChange = .distantPast

        lastCheckSoundTime = .distantPast
    }

    // Status helper (slower updates)
    private func setStatus(_ text: String, color: Color) {
        let now = Date()
        guard now.timeIntervalSince(lastStatusChange) >= statusMinInterval else { return }
        statusText = text
        statusColor = color
        lastStatusChange = now
    }
}

// MARK: - CHECKLIST ROW
struct CalibrationStep: View {
    var title: String
    var isDone: Bool

    var body: some View {
        HStack(spacing: 15) {
            Image(systemName: isDone ? "checkmark.circle.fill" : "circle")
                .foregroundColor(isDone ? .green : .white.opacity(0.3))
                .font(.title2)
                .scaleEffect(isDone ? 1.2 : 1.0)

            Text(title)
                .font(.title3.bold())
                .foregroundColor(isDone ? .white : .white.opacity(0.4))
        }
    }
}
















// MARK: - COMPONENTES DE RESULTADO
struct AsteroidsResultOverlay: View {
    let didWin: Bool
    let crystalsCollected: Int
    let timeTaken: Int
    let photo: UIImage?
    let onExplore: () -> Void
    
    @State private var animateElements = false
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.85).ignoresSafeArea()
            VStack(spacing: 30) {
                ZStack {
                    Rectangle().fill(Color.white).frame(width: 140, height: 160).shadow(color: .black.opacity(0.5), radius: 10, x: 5, y: 5)
                    if let realPhoto = photo {
                        Image(uiImage: realPhoto).resizable().scaledToFill().rotationEffect(.degrees(-90)).frame(width: 120, height: 120).clipped().offset(y: -10)
                    } else {
                        Rectangle().fill(Color.gray.opacity(0.2)).frame(width: 120, height: 120).overlay(Image(systemName: didWin ? "face.smiling.fill" : "figure.fall").font(.system(size: 60)).foregroundStyle(didWin ? .yellow : .orange)).offset(y: -10)
                    }
                    Text(didWin ? "Mission Selfie!" : "Ouch!").font(.custom("Marker Felt", size: 18)).foregroundStyle(.black).offset(y: 65)
                }.rotationEffect(.degrees(didWin ? 5 : -8)).scaleEffect(animateElements ? 1 : 0.5).opacity(animateElements ? 1 : 0).animation(.spring(response: 0.5, dampingFraction: 0.6).delay(0.1), value: animateElements)
                
                VStack(spacing: 10) {
                    Text(didWin ? "MISSION ACCOMPLISHED!" : "GREAT EFFORT, CADET! 🚀").font(.system(size: 36, weight: .black, design: .rounded)).foregroundStyle(.white).multilineTextAlignment(.center)
                }.scaleEffect(animateElements ? 1 : 0.8).opacity(animateElements ? 1 : 0).animation(.spring(duration: 0.6).delay(0.2), value: animateElements)
                
                // 🔥 HUD DE RESULTADO ATUALIZADO 🔥
                HStack(spacing: 40) {
                    AsteroidsStatBox(label: "CRYSTALS", value: "\(crystalsCollected)", color: .cyan)
                    AsteroidsStatBox(label: "TIME", value: "\(timeTaken)s", color: .cyan)
                }
                .padding(35)
                .background(.ultraThinMaterial)
                .cornerRadius(25)
                .overlay(RoundedRectangle(cornerRadius: 25).stroke(didWin ? .cyan.opacity(0.3) : .orange.opacity(0.3), lineWidth: 1))
                .offset(y: animateElements ? 0 : 50)
                .opacity(animateElements ? 1 : 0)
                .animation(.spring(duration: 0.7).delay(0.3), value: animateElements)
                
                Button(action: onExplore) { HStack(spacing: 15) { Image(systemName: "sensor.tag.radiowaves.forward.fill"); Text("SCAN ASTEROID DATA") }.font(.system(size: 20, weight: .bold, design: .rounded)).foregroundStyle(.black).frame(width: 320, height: 80).background(Capsule().fill(didWin ? Color.cyan : Color.orange)).shadow(color: didWin ? .cyan.opacity(0.5) : .orange.opacity(0.5), radius: 20) }.offset(y: animateElements ? 0 : 50).opacity(animateElements ? 1 : 0).animation(.spring(duration: 0.7).delay(0.5), value: animateElements)
            }
        }.onAppear { animateElements = true }
    }
}

struct AsteroidsStatBox: View {
    let label: String
    let value: String
    let color: Color
    var body: some View {
        VStack(spacing: 5) {
            Text(label).font(.system(size: 14, weight: .bold)).foregroundStyle(.white.opacity(0.6))
            Text(value).font(.system(size: 40, weight: .heavy, design: .rounded)).foregroundStyle(color)
        }
    }
}

struct AsteroidsLifeIndicator: View {
    let lives: Int
    var body: some View {
        HStack {
            ForEach(0..<3, id: \.self) { i in
                Image(systemName: "heart.fill").foregroundStyle(i < lives ? .red : .white.opacity(0.1))
            }
        }.padding(15).background(.ultraThinMaterial).clipShape(Capsule())
    }
}
 
