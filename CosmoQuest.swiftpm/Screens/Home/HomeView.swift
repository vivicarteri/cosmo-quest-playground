import SwiftUI

@available(iOS 17.0, *)
struct HomeView: View {
    @Binding var path: NavigationPath
    @State private var rotation: Double = 0
    @State private var pulseSun: Bool = false
    @State private var pulseCTA: Bool = false
    
    // Controle do Aviso de Orientação e Pop-up
    @State private var isShowingWarning: Bool = true
    @State private var isIconRotating: Bool = false
    @State private var showAboutMe: Bool = false

    var body: some View {
        GeometryReader { geo in
            let isLandscape = geo.size.width > geo.size.height
            
            ZStack {
                SpaceBackground(starCount: 200, nebulaColor: .blue, speed: 5)
                    .ignoresSafeArea()

                if isShowingWarning {
                    // --- 1. TELA DE AVISO (PRE-HOME) ---
                    VStack(spacing: 40) {
                        ZStack {
                            Circle()
                                .stroke(Color.cyan.opacity(0.2), lineWidth: 2)
                                .frame(width: 150, height: 150)
                            
                            Image(systemName: "ipad.landscape")
                                .font(.system(size: 80))
                                .foregroundColor(.cyan)
                                .shadow(color: .cyan.opacity(0.6), radius: 20)
                                .rotationEffect(.degrees(isIconRotating ? 0 : -90))
                        }
                        
                        VStack(spacing: 24) {
                            Text("COSMIC ADVENTURE")
                                .font(.system(size: 42, weight: .black, design: .rounded))
                                .foregroundStyle(LinearGradient(colors: [.white, .cyan], startPoint: .top, endPoint: .bottom))
                            
                            Text("Use **Landscape Mode** (lock rotation).")
                                .font(.system(size: 22, weight: .medium, design: .rounded)) // ✅ maior
                                .multilineTextAlignment(.center)
                                .foregroundColor(.white.opacity(0.9))
                                .padding(.horizontal, 80)
                                .lineSpacing(4)
                        }
                        
                        // ✅ botão só avança se estiver em landscape
                        Button(action: {
                            guard isLandscape else { return }
                            withAnimation(.easeInOut(duration: 0.8)) {
                                isShowingWarning = false
                                startMissionAnimations()
                            }
                        }) {
                            HStack {
                                Text(isLandscape ? "I'M READY" : "ROTATE iPAD")
                                Image(systemName: isLandscape ? "arrow.right.circle.fill" : "arrow.triangle.2.circlepath.circle.fill")
                            }
                            .font(.system(size: 22, weight: .black, design: .rounded))
                            .foregroundColor(.black)
                            .frame(width: 280, height: 65)
                            .background(Color.cyan.opacity(isLandscape ? 1.0 : 0.35))
                            .clipShape(Capsule())
                            .shadow(color: .cyan.opacity(isLandscape ? 0.4 : 0.15), radius: 15, y: 8)
                            .opacity(isLandscape ? 1.0 : 0.85)
                        }
                        .disabled(!isLandscape)
                    }
                    .transition(.asymmetric(insertion: .opacity, removal: .scale(scale: 1.1).combined(with: .opacity)))
                    .onAppear {
                        withAnimation(.easeInOut(duration: 1.2).delay(0.5)) { isIconRotating = true }
                    }
                    
                } else {
                    // --- 2. HOME PRINCIPAL ---
                    ZStack {
                        // SISTEMA SOLAR
                        ZStack {
                            Circle()
                                .stroke(Color.white.opacity(0.15), style: StrokeStyle(lineWidth: 2, dash: [8]))
                                .frame(width: 280)
                            
                            ZStack {
                                Circle().fill(RadialGradient(colors: [Color.orange.opacity(0.4), .clear], center: .center, startRadius: 20, endRadius: 80)).frame(width: 160, height: 160)
                                Circle().fill(RadialGradient(colors: [.white, .yellow, .orange], center: .center, startRadius: 5, endRadius: 40))
                                    .frame(width: 80, height: 80)
                                    .shadow(color: .orange.opacity(0.8), radius: pulseSun ? 20 : 10)
                                Circle().stroke(Color.white.opacity(0.5), lineWidth: 2).frame(width: 80, height: 80)
                            }
                            .scaleEffect(pulseSun ? 1.08 : 0.95)

                            // NOTA: Certifique-se que o AppleStylePlanet também use fontes .rounded internamente
                            AppleStylePlanet(icon: "circle.fill", label: "MARS", color: Color.red, radius: 140, currentRotation: rotation, offset: 0) { path.append(Route.marsIntro) }
                            AppleStylePlanet(icon: "star.fill", label: "ASTEROIDS", color: Color.cyan, radius: 140, currentRotation: rotation, offset: 120) { path.append(Route.asteroidsIntro) }
                            AppleStylePlanet(icon: "hurricane", label: "BLACK HOLE", color: Color.purple, radius: 140, currentRotation: rotation, offset: 240) { path.append(Route.wormholeIntro) }
                        }
                        .offset(y: 20)
                        .blur(radius: showAboutMe ? 10 : 0)

                        // TEXTOS E HUD
                        VStack {
                            VStack(spacing: 8) {
                                Text("COSMO QUEST")
                                    .font(.system(size: 52, weight: .black, design: .rounded))
                                    .foregroundStyle(LinearGradient(colors: [.cyan, .blue, .purple], startPoint: .topLeading, endPoint: .bottomTrailing))
                                    .shadow(color: .cyan.opacity(0.5), radius: 15)
                                
                                Text("Welcome to training, Cadet!")
                                    .font(.system(size: 20, weight: .bold, design: .rounded))
                                    .foregroundColor(.cyan)
                                    .tracking(2)
                                    .opacity(0.9)
                            }
                            .padding(.top, 40)
                            
                            Spacer()
                            
                            ZStack {
                                // Call To Action Central
                                HStack(spacing: 10) {
                                    Image(systemName: "hand.tap.fill")
                                    Text("Tap a destination to explore")
                                }
                                .font(.system(size: 20, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                                .opacity(pulseCTA ? 1.0 : 0.4)
                                
                                // ✅ Meet the Creator: um pouco mais pra direita e um pouco maior
                                HStack {
                                    Button {
                                        UISelectionFeedbackGenerator().selectionChanged()
                                        withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                                            showAboutMe = true
                                        }
                                    } label: {
                                        HStack(spacing: 12) {
                                            Image("myself2")
                                                .resizable()
                                                .scaledToFill()
                                                .frame(width: 50, height: 50) // ✅ menor
                                                .clipShape(Circle())
                                                .overlay(Circle().stroke(Color.white.opacity(0.8), lineWidth: 1.2))

                                            Text("Meet the Creator")
                                                .font(.system(size: 22, weight: .black, design: .rounded)) // ✅ menor
                                                .foregroundColor(.white)
                                        }
                                        .padding(.leading, 8)
                                        .padding(.trailing, 22) // ✅ menor
                                        .padding(.vertical, 8)  // ✅ menor
                                        .background(.ultraThinMaterial)
                                        .clipShape(Capsule())
                                        .overlay(Capsule().stroke(Color.white.opacity(0.3), lineWidth: 1.2))
                                        .shadow(color: .black.opacity(0.3), radius: 7, y: 3)
                                    }
                                    Spacer()
                                }
                                .padding(.leading, 40) // ✅ ainda um pouco pra direita,
                            }
                            .padding(.bottom, 50)
                        }
                        .blur(radius: showAboutMe ? 10 : 0)
                    }
                    .transition(.opacity.combined(with: .scale(scale: 0.95)))
                }

                // POP-UP SOBRE MIM
                if showAboutMe {
                    Color.black.opacity(0.6).ignoresSafeArea()
                        .onTapGesture { withAnimation { showAboutMe = false } }
                    
                    AboutMePopup { withAnimation { showAboutMe = false } }
                        .transition(AnyTransition.scale.combined(with: .opacity))
                        .zIndex(100)
                }
            }
            .navigationBarBackButtonHidden(true)
        }
    }
    
    private func startMissionAnimations() {
        withAnimation(.linear(duration: 40).repeatForever(autoreverses: false)) { rotation = 360 }
        withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) { pulseSun = true }
        withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) { pulseCTA = true }
        SoundManager.shared.playBackgroundMusic(filename: "homeSong")
    }
}

// MARK: - POP-UP SOBRE MIM (PADRONIZADO)
struct AboutMePopup: View {
    let onClose: () -> Void
    
    var body: some View {
        VStack(spacing: 25) {
            Image("myself2")
                .resizable()
                .scaledToFill()
                .frame(width: 140, height: 140)
                .clipShape(Circle())
                .overlay(Circle().stroke(Color.cyan.opacity(0.6), lineWidth: 3))
                .shadow(color: .cyan.opacity(0.4), radius: 15)
                .padding(.top, 25)
            
            Text("Hi, I’m Vitória! 👩‍🚀")
                .font(.system(size: 36, weight: .black, design: .rounded))
                .foregroundColor(.white)
            
            VStack(alignment: .leading, spacing: 20) {
                Text("A Computer Engineering student passionate about space, education and interactive technology.")
                    .font(.system(size: 19, weight: .bold, design: .rounded))
                    .foregroundColor(Color(red: 0.2, green: 0.8, blue: 1.0))
                    .multilineTextAlignment(.leading)
                
                VStack(alignment: .leading, spacing: 15) {
                    Text("CosmoQuest was born from my belief that curiosity is the beginning of every scientific journey. I wanted to create an experience where kids don’t just learn about space — they feel like explorers.")
                    
                    Text("Using SwiftUI, SpriteKit, ARKit and CoreMotion, I built an interactive universe where play and learning happen together.")
                }
                .font(.system(size: 17, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.9))
                .multilineTextAlignment(.leading)
                .lineSpacing(4)
                
                Text("If this app inspires even one future scientist, astronaut or dreamer, then the mission is already successful.")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundColor(Color(red: 1.0, green: 0.85, blue: 0.3))
                    .multilineTextAlignment(.leading)
                    .lineSpacing(4)
            }
            .padding(.horizontal, 45)
            
            if let linkedinURL = URL(string: "https://www.linkedin.com/in/vit%C3%B3ria-carteri-a7b722300/") {
                Link(destination: linkedinURL) {
                    HStack(spacing: 8) {
                        Image(systemName: "link")
                        Text("Connect on LinkedIn")
                    }
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(.cyan)
                    .padding(.vertical, 10)
                    .padding(.horizontal, 22)
                    .background(Color.cyan.opacity(0.1))
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(Color.cyan.opacity(0.3), lineWidth: 1))
                }
            }
            
            Button(action: onClose) {
                Text("LET'S FLY!")
                    .font(.system(size: 24, weight: .black, design: .rounded))
                    .foregroundColor(.black)
                    .frame(width: 320, height: 75)
                    .background(
                        LinearGradient(
                            colors: [Color(red: 0.2, green: 0.8, blue: 1.0), Color.blue],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .clipShape(Capsule())
                    .shadow(color: .cyan.opacity(0.5), radius: 15, y: 8)
            }
            .padding(.top, 10)
            .padding(.bottom, 35)
        }
        .frame(width: 620)
        .background(.ultraThinMaterial)
        .background(Color.black.opacity(0.8))
        .clipShape(RoundedRectangle(cornerRadius: 45))
        .overlay(
            RoundedRectangle(cornerRadius: 45)
                .stroke(
                    LinearGradient(
                        colors: [.cyan.opacity(0.6), .purple.opacity(0.3)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 2.5
                )
        )
        .shadow(color: .cyan.opacity(0.2), radius: 40)
    }
}
