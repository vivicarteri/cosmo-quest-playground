import SwiftUI
import AudioToolbox // Necessário para os efeitos sonoros

// MARK: - MODELO DE DADOS COM ESTADO
struct BlackHoleFact: Identifiable {
    let id = UUID()
    let title: String
    let icon: String
    let description: String
    let color: Color
    var isDiscovered: Bool = false
}

@available(iOS 17.0, *)
struct WormholeLearnView: View {
    @Binding var path: NavigationPath
    
    // CONTROLES DE ESTADO
    @State private var showBriefing = true
    
    // FATOS COM TÍTULOS INSTIGANTES
    @State private var facts = [
        BlackHoleFact(title: "COSMIC VACUUM?", icon: "tornado", description: "A Black Hole has gravity so strong that nothing can escape it, not even light!", color: .purple),
        BlackHoleFact(title: "SPAGHETTI?", icon: "figure.walk", description: "If you fell into a black hole, you would be stretched out like a long noodle. Scientists call this 'Spaghettification'!", color: .orange),
        BlackHoleFact(title: "TIME TRAVEL?", icon: "clock.arrow.circlepath", description: "Time moves slower near a black hole. If you orbited one for a year, many years might have passed back on Earth!", color: .cyan)
    ]
    
    // Controle individual do flip das cartas
    @State private var flipped: [Bool] = [false, false, false]
    
    var discoveredCount: Int { facts.filter { $0.isDiscovered }.count }
    var isUnlocked: Bool { discoveredCount == 3 }

    var body: some View {
        ZStack {
            // --- 1. BACKGROUND DO BURACO NEGRO (ESTÁTICO speed: 0.0) ---
            SpaceBackground(starCount: 200, nebulaColor: .purple, speed: 0.0)
                .ignoresSafeArea()
            
            RadialGradient(colors: [Color.purple.opacity(0.2), .clear], center: .center, startRadius: 50, endRadius: 800)
                .ignoresSafeArea()

            // --- 2. INTERFACE PRINCIPAL ---
            VStack(spacing: 0) {
                // HEADER COM RECOMPENSA DINÂMICA
                HStack {
                    Button {
                        AudioServicesPlaySystemSound(1104)
                        path = NavigationPath()
                        path.append(Route.home)
                    } label: {
                        Image(systemName: "house.fill")
                            .font(.title2).foregroundColor(.white)
                            .frame(width: 55, height: 55).background(.ultraThinMaterial).clipShape(Circle())
                    }
                    
                    Spacer()
                    
                    VStack(spacing: 8) {
                        Text("MISSION DATA SCANNER")
                            .font(.system(size: 28, weight: .black, design: .rounded))
                            .foregroundStyle(.white)
                        
                        // Trava de Altura Anti-Layout Shift
                        ZStack {
                            // Smaller, consistent badge to avoid layout shift
                            Text("⭐ MISSION COMPLETE ⭐")
                                .font(.system(size: 16, weight: .bold, design: .rounded))
                                .foregroundColor(.yellow)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 4)
                                .background(Color.yellow.opacity(0.18))
                                .clipShape(Capsule())
                                .overlay(Capsule().stroke(Color.yellow, lineWidth: 1))
                                .shadow(color: .yellow.opacity(0.6), radius: 8)
                                .opacity(isUnlocked ? 1.0 : 0.0)

                            // Progress when not unlocked
                            HStack(spacing: 12) {
                                Text("DECODED: \(discoveredCount)/3")
                                    .font(.caption.bold()).foregroundColor(.purple)
                                
                                ZStack(alignment: .leading) {
                                    Capsule().fill(.white.opacity(0.1)).frame(width: 140, height: 8)
                                    Capsule().fill(LinearGradient(colors: [.purple, .indigo], startPoint: .leading, endPoint: .trailing))
                                        .frame(width: CGFloat(discoveredCount) * (140/3), height: 8)
                                        .animation(.linear(duration: 0.25), value: discoveredCount)
                                }
                            }
                            .opacity(isUnlocked ? 0.0 : 1.0)
                        }
                        .frame(height: 26)
                    }
                    
                    Spacer()
                    Color.clear.frame(width: 55, height: 55)
                }
                .padding(.horizontal, 30).padding(.top, 40)
                
                Spacer()
                
                // CARDS ESTÁTICOS COM FLIP PADRONIZADO
                HStack(spacing: 20) {
                    ForEach(facts.indices, id: \.self) { index in
                        BlackHoleFlipCard(
                            fact: facts[index],
                            isFlipped: flipped[index]
                        )
                        .onTapGesture {
                            guard !showBriefing else { return }
                            
                            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                            
                            if !facts[index].isDiscovered {
                                facts[index].isDiscovered = true
                                AudioServicesPlaySystemSound(1052)
                            } else {
                                AudioServicesPlaySystemSound(1104)
                            }
                            
                            // O giro da carta é linear
                            withAnimation(.linear(duration: 0.5)) {
                                flipped[index].toggle()
                            }
                        }
                    }
                }
                .padding(.horizontal, 24)
                
                Spacer()
                
                // RODAPÉ BLOQUEADO/DESBLOQUEADO COM SETA
                HStack(spacing: 30) {
                    Button {
                        if isUnlocked { path.append(Route.marsIntro) }
                        else { playLockedFeedback() }
                    } label: {
                        BlackHoleFooterLabel(text: "MARS", color: .red, isUnlocked: isUnlocked)
                    }
                    
                    Button {
                        if isUnlocked {
                            if path.count >= 2 { path.removeLast(2) }
                            else {
                                path = NavigationPath()
                                path.append(Route.home)
                            }
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                                path.append(Route.wormholeGame)
                            }
                        } else { playLockedFeedback() }
                    } label: {
                        BlackHoleFooterIcon(icon: "arrow.clockwise", color: .yellow, isUnlocked: isUnlocked)
                    }
                    
                    Button {
                        if isUnlocked { path.append(Route.asteroidsIntro) }
                        else { playLockedFeedback() }
                    } label: {
                        BlackHoleFooterLabel(text: "ASTEROIDS", color: .cyan, isUnlocked: isUnlocked)
                    }
                }
                .padding(.bottom, 50)
            }
            .blur(radius: showBriefing ? 20 : 0)
            
            // --- 3. BRIEFING DE MISSÃO ---
            if showBriefing {
                BlackHoleScreenBriefing {
                    UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
                    withAnimation(.linear(duration: 0.2)) { showBriefing = false }
                }
                .transition(.opacity).zIndex(200)
            }
        }
        .navigationBarBackButtonHidden(true)
        .onChange(of: isUnlocked) { _, unlocked in
            if unlocked {
                AudioServicesPlaySystemSound(1021)
                UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
            }
        }
    }
    
    private func playLockedFeedback() {
        AudioServicesPlaySystemSound(1053)
        UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
    }
}

// MARK: - COMPONENTES AUXILIARES

struct BlackHoleScreenBriefing: View {
    let onStart: () -> Void
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.6).ignoresSafeArea()
            
            VStack(spacing: 35) {
                Text("TOP SECRET FILES!")
                    .font(.system(size: 38, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                
                VStack(alignment: .leading, spacing: 20) {
                    HStack(spacing: 15) {
                        Image(systemName: "hand.tap.fill").foregroundColor(.purple)
                        Text("Tap the files").foregroundColor(.white)
                    }
                    HStack(spacing: 15) {
                        Image(systemName: "brain.head.profile").foregroundColor(.purple)
                        Text("Learn the secrets").foregroundColor(.white)
                    }
                    HStack(spacing: 15) {
                        Image(systemName: "lock.open.fill").foregroundColor(.purple)
                        Text("Unlock the buttons").foregroundColor(.white)
                    }
                }
                .font(.title3.bold())
                
                Button(action: onStart) {
                    Text("START SCANNING")
                        .font(.system(size: 22, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                        .frame(width: 280, height: 65)
                        .background(Color.purple)
                        .clipShape(Capsule())
                        .shadow(color: .purple.opacity(0.5), radius: 15)
                }
                .padding(.top, 10)
            }
            .padding(40)
            .background(.ultraThinMaterial)
            .cornerRadius(40)
            .overlay(RoundedRectangle(cornerRadius: 40).stroke(Color.purple.opacity(0.3), lineWidth: 2))
            .shadow(color: .purple.opacity(0.5), radius: 30)
        }
    }
}

// MARK: - CARTA FLIP REALISTA (Layout 100% Estático)
struct BlackHoleFlipCard: View {
    let fact: BlackHoleFact
    let isFlipped: Bool
    
    // Altura e largura cravadas na pedra
    private let cardW: CGFloat = 240
    private let cardH: CGFloat = 350
    
    var body: some View {
        ZStack {
            // FRENTE (some suavemente quando vira)
            frontFace
                .opacity(isFlipped ? 0 : 1)
            
            // COSTAS (aparece suavemente quando vira e já fica invertida pra não ficar espelhada)
            backFace
                .opacity(isFlipped ? 1 : 0)
                .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
        }
        .frame(width: cardW, height: cardH)
        // A carta inteira gira comandada pelo botão!
        .rotation3DEffect(.degrees(isFlipped ? 180 : 0), axis: (x: 0, y: 1, z: 0))
    }
    
    // MARK: - FRENTE DA CARTA (Luz Piscando na Borda)
    private var frontFace: some View {
        VStack {
            Spacer()
            
            Image(systemName: "lock.fill")
                .font(.system(size: 70, weight: .light))
                .foregroundColor(.white.opacity(0.6))
            
            Spacer()
            
            VStack(spacing: 8) {
                Text("SECRET DATA")
                    .font(.system(size: 20, weight: .black, design: .rounded))
                    .foregroundColor(.white.opacity(0.9))
                    .multilineTextAlignment(.center)
                
                Text("Tap to decode")
                    .font(.caption.bold())
                    .foregroundColor(.white.opacity(0.6))
                    .multilineTextAlignment(.center)
            }
        }
        .padding(24)
        .frame(width: cardW, height: cardH)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: 32)
                    .fill(.ultraThinMaterial)
                RoundedRectangle(cornerRadius: 32)
                    .stroke(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.65),
                                Color.gray.opacity(0.75),
                                Color.white.opacity(0.65)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 3
                    )
                RoundedRectangle(cornerRadius: 32)
                    .stroke(Color.white.opacity(0.35), lineWidth: 1)
                    .blendMode(.screen)
            }
            .shadow(color: Color.gray.opacity(0.55), radius: 12, x: 0, y: 0)
        )
    }
    
    // MARK: - COSTAS DA CARTA (Cor Real e Alinhamento Perfeito)
    private var backFace: some View {
        VStack(spacing: 15) {
            Text(fact.title)
                .font(.system(size: 22, weight: .black, design: .rounded))
                .foregroundColor(fact.color)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.8)
            
            Divider()
                .background(fact.color.opacity(0.5))
            
            Text(fact.description)
                .font(.system(size: 17, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.95))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 8)
                .lineSpacing(6)
            
            Spacer()
            
            Image(systemName: "checkmark.circle.fill")
                .font(.title3.bold())
                .foregroundColor(fact.color)
        }
        .padding(26)
        .frame(width: cardW, height: cardH)
        .background(
            RoundedRectangle(cornerRadius: 32)
                .fill(.ultraThinMaterial)
                .overlay(RoundedRectangle(cornerRadius: 32).stroke(fact.color.opacity(0.8), lineWidth: 3))
                // Mantemos uma sombrinha parada aqui para dar destaque à cor revelada
                .shadow(color: fact.color.opacity(0.3), radius: 15)
        )
    }
}

// MARK: - FOOTER COMPONENTS
struct BlackHoleFooterLabel: View {
    let text: String
    let color: Color
    var isUnlocked: Bool
    
    var body: some View {
        Text(text)
            .font(.title3.bold())
            .foregroundColor(isUnlocked ? .white : .white.opacity(0.4))
            .frame(width: 200, height: 70)
            .background(isUnlocked ? color.opacity(0.8) : color.opacity(0.2))
            .clipShape(Capsule())
            .overlay(Capsule().stroke(isUnlocked ? .clear : .white.opacity(0.1), lineWidth: 2))
            .shadow(color: isUnlocked ? color.opacity(0.4) : .clear, radius: 10)
    }
}

struct BlackHoleFooterIcon: View {
    let icon: String
    let color: Color
    var isUnlocked: Bool
    
    var body: some View {
        Image(systemName: icon)
            .font(.system(size: 28, weight: .bold))
            .foregroundColor(isUnlocked ? .black : .white.opacity(0.4))
            .frame(width: 200, height: 70)
            .background(isUnlocked ? color.opacity(0.8) : color.opacity(0.2))
            .clipShape(Capsule())
            .overlay(Capsule().stroke(isUnlocked ? .clear : .white.opacity(0.1), lineWidth: 2))
            .shadow(color: isUnlocked ? color.opacity(0.4) : .clear, radius: 10)
    }
}
