import SwiftUI
import CoreMotion
import AudioToolbox

@available(iOS 17.0, *)
struct WormholeGameView: View {
    @Binding var path: NavigationPath
    
    // Gerenciadores
    @StateObject private var motionManager = WormholeMotionManager()
    
    // Estado do Jogo
    @State private var score: Int = 0
    @State private var lives: Int = 3
    @State private var shipPosition: CGPoint = CGPoint(x: -280, y: 0)
    @State private var shipOpacity: Double = 1.0
    @State private var gameStatus: GameStatus = .tutorial
    @State private var timeElapsed: Double = 0
    @State private var gameTransitionOpacity: Double = 0
    
    // Controle de Game Over por perda de vidas
    @State private var isGameOver = false
    
    // Controle de Tempo Perfeito
    @State private var timeRemaining: Double = 30.0
    @State private var integerCountdown: Int = 30
    @State private var timerGlow: CGFloat = 0.0
    
    // Estados de Extração de Emergência (Wormhole por Tempo)
    @State private var isEmergencyExtracting = false
    @State private var showEmergencyAlert = false
    @State private var extractionReason = ""
    @State private var isWarpingOut = false
    @State private var showRescuePortal = false
    @State private var blackoutOpacity: Double = 0.0
    
    // Elementos
    @State private var starPosition: CGPoint = CGPoint(x: 200, y: 0)
    @State private var isStarActive: Bool = false
    
    // Status do Jogo
    enum GameStatus { case tutorial, playing, respawning, victory }
    
    // CONFIGURAÇÕES
    let speedMultiplier: CGFloat = 12.0
    let eventHorizonRadius: CGFloat = 60.0
    let goalScore: Int = 3
    
    let timer = Timer.publish(every: 1/60, on: .main, in: .common).autoconnect()
    
    var body: some View {
        GeometryReader { geo in
            ZStack {
                // FUNDO PADRÃO DO APP
                ZStack {
                    SpaceBackground(starCount: 200, nebulaColor: .purple, speed: 2)
                        .ignoresSafeArea()
                    
                    // --- ELEMENTOS DO JOGO (Buraco Negro, Nave, Estrela) ---
                    ZStack {
                        // O BURACO NEGRO (Centro Visual e Gravitacional)
                        WormholeVisual(time: timeElapsed)
                        
                        // A ESTRELA
                        if gameStatus == .playing && isStarActive && !isGameOver {
                            Image(systemName: "star.fill")
                                .font(.system(size: 45))
                                .foregroundStyle(.yellow)
                                .shadow(color: .orange, radius: 15)
                                .rotationEffect(.degrees(timeElapsed * 100))
                                .position(x: geo.size.width/2 + starPosition.x, y: geo.size.height/2 + starPosition.y)
                        }
                        
                        // PORTAL DE RESGATE
                        if showRescuePortal {
                            ZStack {
                                Circle()
                                    .fill(Color.cyan.opacity(0.3))
                                    .frame(width: 100, height: 100)
                                    .blur(radius: 10)
                                Circle()
                                    .strokeBorder(AngularGradient(colors: [.cyan, .white, .blue, .cyan], center: .center), lineWidth: 10)
                                    .frame(width: 120, height: 120)
                                    .rotationEffect(.degrees(timeElapsed * 400))
                            }
                            .offset(x: 0, y: 350)
                            .transition(.scale)
                            .zIndex(5)
                        }
                        
                        // A NAVE
                        if gameStatus == .playing || gameStatus == .tutorial || isGameOver {
                            Image(systemName: "spaceship.fill")
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(width: 70, height: 70)
                                .foregroundStyle(.cyan)
                                .overlay {
                                    Image("fogt1").resizable().aspectRatio(contentMode: .fit)
                                }
                                .rotationEffect(isWarpingOut ? .degrees(180) : Angle(radians: Double(atan2(shipPosition.y, shipPosition.x)) + Double.pi / 2))
                                .shadow(color: .cyan, radius: 15)
                                .offset(x: shipPosition.x, y: shipPosition.y)
                                .opacity(shipOpacity)
                                .zIndex(10)
                        }
                    }
                    // 🛑 CORREÇÃO AQUI: Centralizado totalmente no eixo Y 🛑
                    .position(x: geo.size.width / 2, y: geo.size.height / 2)
                    
                    // A CAMADA DE BLACKOUT
                    Color.black.opacity(blackoutOpacity).ignoresSafeArea().zIndex(50)
                }
                .blur(radius: (gameStatus == .tutorial || isGameOver) ? 10 : 0)
                .opacity(gameTransitionOpacity)
                .overlay(
                    Color.black.opacity(isEmergencyExtracting && !isWarpingOut ? 0.6 : 0.0)
                        .ignoresSafeArea()
                )
                
                // --- HUD REDESENHADO (Mantido no topo e rodapé) ---
                VStack {
                    HStack(alignment: .top) {
                        Button {
                            path = NavigationPath()
                        } label: {
                            Image(systemName: "house.fill").font(.title2).foregroundColor(.white).padding(10).background(.ultraThinMaterial).clipShape(Circle())
                        }
                        
                        Spacer()
                        
                        if (gameStatus == .playing || gameStatus == .respawning) && !isGameOver {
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
                                    Image(systemName: "star.fill").foregroundStyle(.yellow)
                                    Text("\(score)/\(goalScore)")
                                        .font(.system(.subheadline, design: .rounded).bold())
                                        .foregroundStyle(.yellow)
                                }
                            }
                            .padding(.horizontal, 20)
                            .padding(.vertical, 10)
                            .background(.ultraThinMaterial)
                            .clipShape(Capsule())
                            .overlay(Capsule().stroke(integerCountdown <= 10 ? Color.red.opacity(0.4 + (timerGlow * 0.6)) : Color.purple, lineWidth: 2))
                            .shadow(color: integerCountdown <= 10 ? .red.opacity(timerGlow) : .clear, radius: 10)
                        }
                        
                        Spacer()
                        
                        if (gameStatus == .playing || gameStatus == .respawning) && !isGameOver {
                            HStack(spacing: 2) {
                                ForEach(0..<3, id: \.self) { i in
                                    Image(systemName: "heart.fill")
                                        .foregroundColor(i < lives ? .red : .gray.opacity(0.5))
                                        .font(.headline)
                                }
                            }.padding(10).background(.ultraThinMaterial).clipShape(Capsule())
                        }
                    }
                    .padding(.horizontal, 30)
                    .padding(.top, 40)
                    
                    Spacer()
                }
                
                // --- ALERTA DE EXTRAÇÃO DE EMERGÊNCIA ---
                VStack(spacing: 15) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 65))
                        .foregroundColor(.yellow)
                        .shadow(color: .yellow.opacity(0.8), radius: 10)
                        
                    Text("EMERGENCY")
                        .font(.system(size: 45, weight: .black, design: .rounded))
                        .foregroundColor(.yellow)
                        
                    Text(extractionReason.isEmpty ? "TIME'S UP!" : extractionReason)
                        .font(.title2.bold())
                        .foregroundColor(.white)
                        
                    Text("Opening Emergency Wormhole...")
                        .font(.headline)
                        .foregroundColor(.cyan)
                }
                .padding(.horizontal, 50)
                .padding(.vertical, 40)
                .background(.ultraThinMaterial)
                .background(Color.red.opacity(0.4))
                .cornerRadius(30)
                .overlay(RoundedRectangle(cornerRadius: 30).stroke(Color.red, lineWidth: 3))
                .shadow(color: .red.opacity(0.6), radius: 30)
                .opacity(showEmergencyAlert ? 1.0 : 0.0)
                .scaleEffect(showEmergencyAlert ? 1.0 : 0.8)
                .animation(.spring(response: 0.4, dampingFraction: 0.7), value: showEmergencyAlert)
                .zIndex(200)
                .allowsHitTesting(false)
                
                // --- OVERLAYS ESTÁTICOS ---
                
                if gameStatus == .tutorial {
                    WormholeUnifiedMissionCard(motionManager: motionManager) {
                        SoundManager.shared.playBackgroundMusic(filename: "wormholeSong", startTime: 2.0)
                        withAnimation(.easeOut(duration: 0.8)) {
                            gameTransitionOpacity = 1.0
                        }
                        startGame()
                    }
                    .zIndex(100)
                }
                
                if gameStatus == .respawning && !isGameOver {
                    WormholeRespawnOverlayStatic(lives: lives) {
                        shipPosition = CGPoint(x: -280, y: 0)
                        spawnStar(delay: 0.1)
                        gameStatus = .playing
                    }
                }
                
                // --- TELA DE GAME OVER PADRONIZADA ---
                if isGameOver {
                    WormholeResultOverlay(
                        title: "MISSION FAILED",
                        message: "Ship lost to the event horizon.\nStars Rescued: \(score)",
                        color: .red,
                        icon: "xmark.octagon.fill"
                    ) {
                        restartGame()
                    }
                    .zIndex(300)
                }
                
                // --- TELA DE VITÓRIA PADRONIZADA ---
                if gameStatus == .victory {
                    WormholeResultOverlay(
                        title: "MISSION COMPLETE!",
                        message: "You escaped through a Wormhole!",
                        color: .green,
                        icon: "sparkles"
                    ) {
                        path.append(Route.wormholeLearn)
                    }
                }

            }
        }
        .onAppear {
            motionManager.startUpdates()
        }
        .onReceive(timer) { _ in
            updateGameLoop()
        }
        .navigationBarBackButtonHidden(true)
    }
    
    // MARK: - LÓGICA DO JOGO E FÍSICA
    func startGame() {
        gameStatus = .playing
        shipPosition = CGPoint(x: -280, y: 0)
        score = 0
        lives = 3
        timeRemaining = 30.0
        integerCountdown = 30
        isEmergencyExtracting = false
        isWarpingOut = false
        showRescuePortal = false
        showEmergencyAlert = false
        shipOpacity = 1.0
        blackoutOpacity = 0.0
        isGameOver = false
        spawnStar(delay: 0.1)
    }
    
    func restartGame() {
        isGameOver = false
        isEmergencyExtracting = false
        showEmergencyAlert = false
        isWarpingOut = false
        showRescuePortal = false
        blackoutOpacity = 0.0
        shipOpacity = 1.0
        
        score = 0
        lives = 3
        timeRemaining = 30.0
        integerCountdown = 30
        shipPosition = CGPoint(x: -280, y: 0)
        
        gameStatus = .tutorial
        gameTransitionOpacity = 0
    }
    
    func updateGameLoop() {
        guard gameStatus == .playing, !isGameOver else { return }
        timeElapsed += 1/60
        
        if isEmergencyExtracting || isWarpingOut { return }
        
        timeRemaining -= 1.0 / 60.0
        let nextInt = Int(ceil(timeRemaining))
        
        if nextInt != integerCountdown && nextInt >= 0 {
            integerCountdown = nextInt
            
            if integerCountdown <= 10 && integerCountdown > 0 {
                timerGlow = 1.0
                withAnimation(.easeOut(duration: 0.8)) {
                    timerGlow = 0.0
                }
            }
        }
        
        if timeRemaining <= 0 {
            timeRemaining = 0
            integerCountdown = 0
            isStarActive = false
            triggerEmergencyExtraction(reason: "TIME'S UP!")
            return
        }
        
        let moveX = CGFloat(motionManager.roll) * speedMultiplier
        let moveY = CGFloat(motionManager.pitch) * speedMultiplier
        
        // FÍSICA: Hypot calcula a distância do centro (0,0) do grupo, que agora está no centro da tela.
        let distHole = hypot(shipPosition.x, shipPosition.y)
        let safeDist = max(Double(distHole), 40.0)
        let currentGravity: Double = 5000.0 / (safeDist * safeDist)
        
        let angleToCenter = atan2(Double(-shipPosition.y), Double(-shipPosition.x))
        let gravX = CGFloat(cos(angleToCenter) * currentGravity)
        let gravY = CGFloat(sin(angleToCenter) * currentGravity)
        
        shipPosition.x += moveX + gravX
        shipPosition.y += moveY + gravY
        
        let limit: CGFloat = 350
        shipPosition.x = min(max(shipPosition.x, -limit), limit)
        shipPosition.y = min(max(shipPosition.y, -limit), limit)
        
        if isStarActive {
            let starAngleToCenter = atan2(Double(-starPosition.y), Double(-starPosition.x))
            let spiralAngle = starAngleToCenter + 1.0
            let starSpeed: CGFloat = 4.5
            
            starPosition.x += CGFloat(cos(spiralAngle)) * starSpeed
            starPosition.y += CGFloat(sin(spiralAngle)) * starSpeed
            
            if hypot(shipPosition.x - starPosition.x, shipPosition.y - starPosition.y) < 50 {
                AudioServicesPlaySystemSound(SystemSoundID(1052))
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                
                score += 1
                if score >= goalScore {
                    gameStatus = .victory
                } else {
                    spawnStar(delay: 0.1)
                }
            }
            
            if hypot(starPosition.x, starPosition.y) < eventHorizonRadius {
                spawnStar(delay: 0.1)
            }
        }
        
        if distHole < eventHorizonRadius {
            AudioServicesPlaySystemSound(SystemSoundID(1053))
            UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
            UINotificationFeedbackGenerator().notificationOccurred(.error)
            
            isStarActive = false
            lives -= 1
            
            if lives <= 0 {
                withAnimation(.spring()) {
                    isGameOver = true
                }
            } else {
                gameStatus = .respawning
            }
        }
    }
    
    // MARK: - ANIMAÇÃO DA EXTRAÇÃO
    func triggerEmergencyExtraction(reason: String) {
        extractionReason = reason
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        AudioServicesPlaySystemSound(1053)
        
        withAnimation(.easeInOut(duration: 0.3)) { isEmergencyExtracting = true }
        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { showEmergencyAlert = true }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            withAnimation(.easeOut(duration: 0.3)) { showEmergencyAlert = false }
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                withAnimation(.easeInOut(duration: 0.5)) { blackoutOpacity = 1.0 }
                
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    shipPosition = CGPoint(x: 0, y: 180)
                    isWarpingOut = true
                    isEmergencyExtracting = false
                    
                    withAnimation(.easeInOut(duration: 0.6)) { blackoutOpacity = 0.0 }
                    
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                        withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) {
                            showRescuePortal = true
                        }
                        
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                            UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
                            AudioServicesPlaySystemSound(1021)
                            
                            withAnimation(.easeIn(duration: 0.6)) {
                                shipPosition.y = 350
                            }
                            
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                                withAnimation(.easeOut(duration: 0.2)) {
                                    shipOpacity = 0.0
                                }
                                
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                                    withAnimation(.easeIn(duration: 0.4)) {
                                        showRescuePortal = false
                                    }
                                    
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                                        gameStatus = .victory
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    
    func spawnStar(delay: Double) {
        isStarActive = false
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            let spawnAngle = Double.random(in: 0...(2 * .pi))
            let dist = Double.random(in: 850...1000)
            starPosition = CGPoint(x: CGFloat(cos(spawnAngle) * dist), y: CGFloat(sin(spawnAngle) * dist))
            withAnimation(.spring()) {
                isStarActive = true
            }
        }
    }
}

// MARK: - CORE MOTION
@MainActor
class WormholeMotionManager: ObservableObject {
    private let manager = CMMotionManager()
    @Published var pitch: Double = 0.0
    @Published var roll: Double = 0.0
    
    func startUpdates() {
        if manager.isDeviceMotionAvailable {
            manager.deviceMotionUpdateInterval = 1.0 / 60.0
            manager.startDeviceMotionUpdates(to: .main) { motionData, error in
                guard let data = motionData else { return }
                
                // MANTIDO: Eixos base corrigidos e invertidos de acordo com o pedido anterior
                var rawVolante = -data.attitude.pitch
                var rawFrenteTras = data.attitude.roll
                
                // MANTIDO: Adaptação para o iPad virado (carregador na esquerda)
                if let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
                    if scene.interfaceOrientation == .landscapeRight {
                        rawVolante = -rawVolante
                        rawFrenteTras = -rawFrenteTras
                    }
                }
                
                let alpha = 0.2
                
                Task { @MainActor in
                    self.roll = self.roll * (1.0 - alpha) + rawVolante * alpha
                    self.pitch = self.pitch * (1.0 - alpha) + rawFrenteTras * alpha
                }
            }
        }
    }
    func stopUpdates() { manager.stopDeviceMotionUpdates() }
}

// MARK: - COMPONENTES VISUAIS

struct WormholeVisual: View {
    let time: Double
    var body: some View {
        ZStack {
            Circle()
                .fill(RadialGradient(colors: [Color.purple.opacity(0.4), .clear], center: .center, startRadius: 60, endRadius: 180))
                .frame(width: 360, height: 360).blur(radius: 10)
            
            Circle()
                .stroke(AngularGradient(colors: [.cyan, .purple, .pink, .cyan], center: .center), lineWidth: 12)
                .frame(width: 140, height: 140)
                .rotationEffect(.degrees(time * 60))
                .blur(radius: 2)
            
            Circle()
                .fill(Color.black)
                .frame(width: 110, height: 110)
                .overlay(Circle().stroke(Color.white.opacity(0.4), lineWidth: 2))
                .shadow(color: .purple, radius: 20)
        }
    }
}

// ✨ CARTÃO UNIFICADO
struct WormholeUnifiedMissionCard: View {
    @ObservedObject var motionManager: WormholeMotionManager
    let onStart: () -> Void
    
    @State private var appear = false
    @State private var animateTilt = false
    @State private var starPulse = false
    
    @State private var isBlinking = false
    
    // Verifica se o iPad está "Reto"
    var isDeviceFlat: Bool {
        return abs(motionManager.pitch) < 0.15 && abs(motionManager.roll) < 0.15
    }
    
    var body: some View {
        
        
        
        
        
        ZStack {
            Color.black.opacity(0.7).ignoresSafeArea()

            VStack(spacing: 20) {

                VStack(spacing: 5) {
                    Text("MISSION: BLACK HOLE")
                        .font(.system(size: 48, weight: .black, design: .rounded))
                        .foregroundStyle(
                            LinearGradient(colors: [.white, .purple, .pink],
                                           startPoint: .top, endPoint: .bottom)
                        )
                        .shadow(color: .purple.opacity(0.8), radius: 10)

                    Text("GRAVITY WELL")
                        .font(.title3.bold())
                        .foregroundColor(.purple)
                        .tracking(8)
                }
                .scaleEffect(appear ? 1 : 0.8)
                .opacity(appear ? 1 : 0)

                VStack(spacing: 35) {

                    HStack(spacing: 10) {
                        Image(systemName: "star.fill")
                            .foregroundColor(.yellow)
                            .shadow(color: .yellow.opacity(0.5), radius: 5)
                            .rotationEffect(.degrees(starPulse ? 360 : 0))

                        Text("Save 3 stars before they reach the black hole.")
                            .font(.headline)
                            .foregroundColor(.white.opacity(0.85))
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                    }

                    VStack(spacing: 20) {
                        Text("HOW TO PLAY")
                            .font(.system(size: 20, weight: .heavy, design: .rounded))
                            .foregroundColor(.yellow)
                            .tracking(2)

                        HStack(spacing: 40) {

                            ZStack {
                                Circle()
                                    .stroke(Color.purple.opacity(0.2), lineWidth: 8)
                                    .frame(width: 140, height: 140)

                                Image(systemName: "ipad.landscape")
                                    .font(.system(size: 85))
                                    .foregroundColor(isDeviceFlat ? .green : .purple)
                                    .shadow(
                                        color: isDeviceFlat ? .green.opacity(0.8) : .purple.opacity(0.8),
                                        radius: 10
                                    )
                                    .rotation3DEffect(
                                        .degrees(animateTilt ? 25 : -25),
                                        axis: (x: 1, y: 1, z: 0)
                                    )
                            }
                            .frame(width: 160)

                            VStack(alignment: .leading, spacing: 18) {

                                // ====== CORES DO ALERTA (invertido + suave) ======
                                // Apagado = vinho/escuro e discreto
                                let standbyRed = Color(red: 0.55, green: 0.06, blue: 0.12)
                                // Aceso = vermelho vivo/alerta (mais claro)
                                let alertRed   = Color(red: 1.00, green: 0.22, blue: 0.28)

                                // Agora: piscando = mais claro e forte | não piscando = mais escuro e suave
                                let redNow = isBlinking ? alertRed : standbyRed
                                let blinkOpacity: Double = isDeviceFlat ? 1.0 : (isBlinking ? 1.0 : 0.30)
                                let glowOpacity: Double  = isDeviceFlat ? 0.0 : (isBlinking ? 0.85 : 0.0)
                                let glowRadius: Double   = isDeviceFlat ? 0.0 : (isBlinking ? 18.0 : 0.0)

                                // Slot fixo pro ícone (garante alinhamento perfeito)
                                let iconWidth: CGFloat = 34

                                // ====== PASSO 1 ======
                                HStack(alignment: .firstTextBaseline, spacing: 14) {
                                    Image(systemName: isDeviceFlat ? "checkmark.circle.fill" : "light.beacon.max.fill")
                                        .font(.title2)
                                        .foregroundColor(isDeviceFlat ? .green : redNow)
                                        .frame(width: iconWidth, alignment: .center)
                                        .opacity(blinkOpacity) // ✅ ícone pisca junto com o texto
                                        .shadow(color: redNow.opacity(glowOpacity), radius: glowRadius)

                                    Text(isDeviceFlat ? "READY" : "1. Lay iPad flat to calibrate.")
                                        .font(.title3.bold())
                                        .foregroundColor(isDeviceFlat ? .green : redNow)
                                        .opacity(isDeviceFlat ? 1.0 : blinkOpacity) // ✅ texto pisca junto com o ícone
                                        .shadow(color: redNow.opacity(glowOpacity), radius: isBlinking ? 10 : 0)
                                }

                                // ====== PASSO 2 ======
                                HStack(alignment: .top, spacing: 14) {
                                    Image(systemName: "arrow.up.and.down.and.arrow.left.and.right")
                                        .font(.title2)
                                        .foregroundColor(.purple)
                                        .frame(width: iconWidth, alignment: .center)

                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("2. Tilt iPad to move the ship.")
                                            .font(.title3.bold())
                                            .foregroundColor(.purple)

                                        Text("Collect stars — avoid the center.")
                                            .font(.subheadline.bold())
                                            .foregroundColor(.purple.opacity(0.85))
                                    }
                                }
                            }
                        }
                    }

                    Button(action: {
                        guard isDeviceFlat else { return }

                        AudioServicesPlaySystemSound(1322)
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) { appear = false }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { onStart() }
                    }) {
                        HStack {
                            Image(systemName: "rocket.fill")
                            Text("START RESCUE")
                        }
                        .font(.system(size: 24, weight: .black, design: .rounded))
                        .foregroundColor(isDeviceFlat ? .white : .gray.opacity(0.8))
                        .frame(width: 280, height: 60)
                        .background(
                            isDeviceFlat
                            ? LinearGradient(colors: [.purple, .pink], startPoint: .leading, endPoint: .trailing)
                            : LinearGradient(colors: [Color.gray.opacity(0.4)],
                                             startPoint: .leading, endPoint: .trailing)
                        )
                        .clipShape(Capsule())
                        .shadow(color: isDeviceFlat ? .purple.opacity(0.5) : .clear, radius: 15, y: 5)
                    }
                    .disabled(!isDeviceFlat)
                }
                .padding(40)
                .background(.ultraThinMaterial)
                .background(Color.black.opacity(0.5))
                .cornerRadius(40)
                .overlay(RoundedRectangle(cornerRadius: 40).stroke(Color.white.opacity(0.2), lineWidth: 1.5))
                .shadow(color: .purple.opacity(0.15), radius: 30)
                .scaleEffect(appear ? 1 : 0.8)
                .opacity(appear ? 1 : 0)
            }
        }
        
        
        
        
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) { appear = true }
            withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) { animateTilt = true }
            withAnimation(.linear(duration: 4.0).repeatForever(autoreverses: false)) { starPulse = true }
            
            withAnimation(.easeInOut(duration: 0.4).repeatForever(autoreverses: true)) {
                isBlinking = true
            }
        }
    }
}


// DEMAIS OVERLAYS INTACTOS
struct WormholeRespawnOverlayStatic: View {
    let lives: Int
    let action: () -> Void
    @State private var isPulsing = false
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.85).ignoresSafeArea()
            Color.red.opacity(isPulsing ? 0.35 : 0.1).ignoresSafeArea()
            
            VStack(spacing: 20) {
                Image(systemName: "light.beacon.max.fill")
                    .font(.system(size: 80))
                    .foregroundStyle(.red)
                    .scaleEffect(isPulsing ? 1.1 : 0.9)
                    .shadow(color: .red, radius: isPulsing ? 20 : 5)
                
                Text("SHIP DESTROYED!")
                    .font(.system(size: 36, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                
                Text("SHIELDS DOWN - RED ALERT")
                    .font(.title3.bold())
                    .foregroundStyle(isPulsing ? .red : .orange)
                
                Text("Lives remaining: \(lives)")
                    .font(.title2.bold())
                    .foregroundStyle(.white)
                    .padding(.top, 10)
                
                Button(action: action) {
                    Text("DEPLOY NEW SHIP")
                        .font(.title3.bold()).foregroundStyle(.white)
                        .padding(.horizontal, 40).padding(.vertical, 20)
                        .background(Color.red)
                        .clipShape(Capsule())
                        .shadow(color: .red.opacity(0.8), radius: isPulsing ? 15 : 5)
                }
                .padding(.top, 15)
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 0.5).repeatForever(autoreverses: true)) {
                isPulsing = true
            }
        }
    }
}

struct WormholeResultOverlay: View {
    let title: String
    let message: String
    let color: Color
    let icon: String
    let action: () -> Void
    
    @State private var isPulsing = false
    @State private var isSpinning = false
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.85).ignoresSafeArea()
            
            VStack(spacing: 20) {
                Image(systemName: icon)
                    .font(.system(size: 80))
                    .foregroundStyle(color)
                    .rotationEffect(.degrees(isSpinning && color == .green ? 360 : 0))
                    .shadow(color: color, radius: isPulsing ? 15 : 5)
                
                Text(title)
                    .font(.system(size: 40, weight: .black, design: .rounded))
                    .foregroundStyle(color)
                    .multilineTextAlignment(.center)
                
                Text(message)
                    .font(.title3.bold())
                    .foregroundStyle(.white.opacity(0.9))
                    .multilineTextAlignment(.center)
                
                Button(action: action) {
                    Text(color == .red || color == .orange ? "TRY AGAIN" : "LEARN SECRETS")
                        .font(.title3.bold())
                        .foregroundColor(color == .green ? .black : .white)
                        .padding(.horizontal, 40)
                        .padding(.vertical, 20)
                        .background(color)
                        .clipShape(Capsule())
                        .shadow(color: color.opacity(0.8), radius: isPulsing ? 15 : 5)
                }
                .padding(.top, 15)
            }
            .padding(40)
            .background(.ultraThinMaterial)
            .background(Color.black.opacity(0.5))
            .cornerRadius(30)
            .overlay(RoundedRectangle(cornerRadius: 30).stroke(color.opacity(0.5), lineWidth: 2))
            .shadow(color: color.opacity(0.3), radius: 20)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true)) {
                isPulsing = true
            }
            if color == .green {
                withAnimation(.linear(duration: 3.0).repeatForever(autoreverses: false)) {
                    isSpinning = true
                }
            }
        }
    }
}
