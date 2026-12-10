import SwiftUI
import SpriteKit
import AudioToolbox // Necessário para os efeitos sonoros

// MARK: - MODELO DE DADOS
struct MarsFact: Identifiable {
    let id = UUID()
    let title: String
    let icon: String
    let description: String
    let color: Color
    var isDiscovered: Bool = false
}

@available(iOS 17.0, *)
struct MarsLearnView: View {
    @Binding var path: NavigationPath
    
    // CONTROLES DE ESTADO ORIGINAIS
    @State private var showBriefing = true
    @State private var appearanceDate = Date()
    
    // NOVO: Controle individual do flip das cartas (Substitui o selectedFact)
    @State private var flipped: [Bool] = [false, false, false]
    
    // FATOS COM TÍTULOS INSTIGANTES
    @State private var facts: [MarsFact] = [
        MarsFact(title: "WHY IS IT RED?", icon: "paintpalette.fill", description: "Mars looks red because of rusty iron in the ground!", color: .orange),
        MarsFact(title: "SUPER JUMPS?", icon: "figure.jump", description: "If you weigh 100lbs on Earth, you only weigh 38lbs on Mars. You could jump over a car!", color: .purple),
        MarsFact(title: "GIANT VOLCANO?", icon: "mountain.2.fill", description: "Mars has the biggest volcano in the solar system, Olympus Mons. It is 3x taller than Mount Everest!", color: .red)
    ]
    
    var discoveredCount: Int { facts.filter { $0.isDiscovered }.count }
    var isUnlocked: Bool { discoveredCount == 3 }

    var body: some View {
        TimelineView(.animation) { timeline in
            let time = timeline.date.timeIntervalSince(appearanceDate)
            
            ZStack {
                // --- 1. BACKGROUND DE MARTE (INTOCADO) ---
                Group {
                    Color.black.ignoresSafeArea()
                    StarField(starCount: 100)
                    
                    LinearGradient(
                        colors: [Color(red: 0.1, green: 0.02, blue: 0.02), Color(red: 0.6, green: 0.15, blue: 0.05), Color(red: 0.9, green: 0.4, blue: 0.1)],
                        startPoint: .top, endPoint: .bottom
                    ).opacity(0.7).ignoresSafeArea()
                    
                    MarsIntroDune(color: Color(red: 0.45, green: 0.15, blue: 0.05), time: time * 0.3, amplitude: 12, yOffset: 0.6)
                    MarsIntroDune(color: Color(red: 0.2, green: 0.05, blue: 0.02), time: time * 0.5, amplitude: 18, yOffset: 0.75)
                }
                
                // --- 2. INTERFACE PRINCIPAL ---
                VStack(spacing: 0) {
                    // HEADER (INTOCADO)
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
                                        .font(.caption.bold()).foregroundColor(.orange)
                                    ZStack(alignment: .leading) {
                                        Capsule().fill(.white.opacity(0.1)).frame(width: 140, height: 8)
                                        Capsule().fill(LinearGradient(colors: [.orange, .red], startPoint: .leading, endPoint: .trailing))
                                            .frame(width: CGFloat(discoveredCount) * (140/3), height: 8)
                                            .animation(.linear(duration: 0.3), value: discoveredCount)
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
                    
                    // CARDS PADRONIZADOS COM FLIP
                    HStack(spacing: 20) {
                        ForEach(facts.indices, id: \.self) { index in
                            MarsFlipCard(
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
                                
                                // Giro linear da carta
                                withAnimation(.linear(duration: 0.5)) {
                                    flipped[index].toggle()
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 24)
                    
                    Spacer()
                    
                    // RODAPÉ (INTOCADO)
                    HStack(spacing: 30) {
                        Button {
                            if isUnlocked { path.append(Route.asteroidsIntro) }
                            else { playLockedFeedback() }
                        } label: {
                            MarsFooterLabel(text: "ASTEROIDS", color: .cyan, isUnlocked: isUnlocked)
                        }
                        
                        Button {
                            if isUnlocked {
                                path.removeLast(path.count)
                                path.append(Route.marsIntro)
                            } else { playLockedFeedback() }
                        } label: {
                            MarsFooterIcon(icon: "arrow.clockwise", color: .yellow, isUnlocked: isUnlocked)
                        }
                        
                        Button {
                            if isUnlocked { path.append(Route.wormholeIntro) }
                            else { playLockedFeedback() }
                        } label: {
                            MarsFooterLabel(text: "BLACK HOLE", color: .purple, isUnlocked: isUnlocked)
                        }
                    }
                    .padding(.bottom, 50)
                }
                .blur(radius: showBriefing ? 20 : 0)
                
                // --- 3. BRIEFING DE MISSÃO (INTOCADO) ---
                if showBriefing {
                    MarsScreenBriefing {
                        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
                        withAnimation(.linear(duration: 0.2)) { showBriefing = false }
                    }
                    .transition(.opacity)
                    .zIndex(200)
                }
            }
        }
        .navigationBarBackButtonHidden(true)
        .onAppear {
            appearanceDate = Date()
        }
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

// MARK: - COMPONENTES AUXILIARES ORIGINAIS

struct MarsScreenBriefing: View {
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
                        Image(systemName: "hand.tap.fill").foregroundColor(.orange)
                        Text("Tap the files").foregroundColor(.white)
                    }
                    HStack(spacing: 15) {
                        Image(systemName: "brain.head.profile").foregroundColor(.orange)
                        Text("Learn the secrets").foregroundColor(.white)
                    }
                    HStack(spacing: 15) {
                        Image(systemName: "lock.open.fill").foregroundColor(.orange)
                        Text("Unlock the buttons").foregroundColor(.white)
                    }
                }
                .font(.title3.bold())
                
                Button(action: onStart) {
                    Text("START SCANNING")
                        .font(.system(size: 22, weight: .black, design: .rounded))
                        .foregroundColor(.black)
                        .frame(width: 280, height: 65)
                        .background(Color.orange)
                        .clipShape(Capsule())
                        .shadow(color: .orange.opacity(0.5), radius: 15)
                }
                .padding(.top, 10)
            }
            .padding(40)
            .background(.ultraThinMaterial)
            .cornerRadius(40)
            .overlay(RoundedRectangle(cornerRadius: 40).stroke(Color.orange.opacity(0.3), lineWidth: 2))
            .shadow(color: .orange.opacity(0.5), radius: 30)
        }
    }
}

// MARK: - CARTA FLIP REALISTA (Layout 100% Estático)
struct MarsFlipCard: View {
    let fact: MarsFact
    let isFlipped: Bool
    
    @State private var blinkLine = false
    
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
        .onAppear {
            withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) {
                blinkLine = true
            }
        }
    }
    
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
            RoundedRectangle(cornerRadius: 32)
                .fill(.ultraThinMaterial)
                .overlay(RoundedRectangle(cornerRadius: 32).stroke(Color.gray.opacity(blinkLine ? 0.8 : 0.2), lineWidth: 3))
        )
    }
    
    private var backFace: some View {
        VStack(spacing: 15) {
            Text(fact.title)
                .font(.system(size: 22, weight: .black, design: .rounded))
                .foregroundColor(fact.color)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.8)
            Divider().background(fact.color.opacity(0.5))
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
                .shadow(color: fact.color.opacity(0.3), radius: 15)
        )
    }
}

// MARK: - FOOTER COMPONENTS ORIGINAIS
struct MarsFooterLabel: View {
    let text: String
    let color: Color
    var isUnlocked: Bool
    
    var body: some View {
        Text(text).font(.title3.bold())
            .foregroundColor(isUnlocked ? .white : .white.opacity(0.4))
            .frame(width: 200, height: 70)
            .background(isUnlocked ? color.opacity(0.8) : color.opacity(0.2))
            .clipShape(Capsule())
            .overlay(Capsule().stroke(isUnlocked ? .clear : .white.opacity(0.1), lineWidth: 2))
            .shadow(color: isUnlocked ? color.opacity(0.4) : .clear, radius: 10)
    }
}

struct MarsFooterIcon: View {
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
