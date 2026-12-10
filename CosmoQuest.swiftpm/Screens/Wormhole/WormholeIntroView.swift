import SwiftUI
import AudioToolbox

@available(iOS 17.0, *)
struct WormholeIntroView: View {
    @Binding var path: NavigationPath
    
    // Variáveis de animação APENAS para o que deve se mover
    @State private var isAnimating = false
    @State private var demoRotation = 0.0
    
    var body: some View {
        ZStack {
            // --- 1. FUNDO CÓSMICO (Estático) ---
            Color.black.ignoresSafeArea()
            
            SpaceBackground(starCount: 200, nebulaColor: .purple, speed: 2)
                .opacity(0.8)
                .ignoresSafeArea()
            
            // Gradiente de profundidade roxo
            RadialGradient(colors: [Color.purple.opacity(0.25), Color.clear], center: .center, startRadius: 50, endRadius: 600)
                .ignoresSafeArea()
            
            // --- 2. CONTEÚDO DA INTERFACE ---
            VStack(spacing: 0) {
                Spacer(minLength: 15)
                
                // TÍTULO ANIMADO E BADGES ESTÁTICOS
                VStack(spacing: 8) {
                    // 🔥 TÍTULO COM ANIMAÇÃO LENTA E SUAVE 🔥
                    Text("BLACK HOLE")
                        .font(.system(size: 54, weight: .black, design: .rounded))
                        .foregroundStyle(LinearGradient(colors: [.white, .purple, .cyan], startPoint: .top, endPoint: .bottom))
                        .shadow(color: .purple.opacity(0.8), radius: 15)
                        .scaleEffect(isAnimating ? 1.02 : 1.0) // Bem menor, apenas 2% de aumento
                        .rotationEffect(.degrees(isAnimating ? 1 : -1)) // Rotação mínima de 1 grau
                        // Trocado o 'spring' por 'easeInOut' para ser lento e contínuo
                        .animation(.easeInOut(duration: 2.5).repeatForever(autoreverses: true), value: isAnimating)
                        .accessibilityLabel("Black Hole Mission")
                    
                    // 🧊 TAGS 100% PARADAS
                    HStack(spacing: 12) {
                        badge(text: "Gravity!")
                        badge(text: "Horizon!")
                        badge(text: "Rescue!")
                    }
                }
                
                Spacer(minLength: 20)
                
                // --- HERO CARD (JANELA DE DEMONSTRAÇÃO 100% PARADA) ---
                ZStack(alignment: .top) {
                    
                    // 1. O CONTEÚDO COM CORTE ARREDONDADO
                    ZStack {
                        Color.black.opacity(0.8)
                        
                        // 🔥 CONTEÚDO DENTRO DA TV GIRANDO (Agora mais lento)
                        WormholeDemoContent(rotation: demoRotation)
                    }
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 30))
                    .overlay(
                        RoundedRectangle(cornerRadius: 30)
                            .stroke(LinearGradient(colors: [.purple, .cyan], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1.5)
                    )
                    
                    // 2. SELO DA TV (PARADO)
                    HStack(spacing: 6) {
                        Image(systemName: "play.display")
                        Text("DEMONSTRATION")
                    }
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.purple)
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(.white.opacity(0.3), lineWidth: 1))
                    .offset(y: -15)
                    .zIndex(1)
                }
                .frame(width: 480, height: 260)
                
                Spacer(minLength: 25)
                
                // 🧊 FRASE DIVERTIDA (100% PARADA)
                Text("Rescue the stars and escape\nthe gravitational pull! 🌟")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.95))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
                    .accessibilityLabel("Rescue the stars and escape the gravitational pull!")
                
                Spacer(minLength: 30)
                
                // 🔥 BOTÃO PRINCIPAL (ANIMADO)
                Button {
                    AudioServicesPlaySystemSound(1104)
                    path.append(Route.wormholeGame)
                } label: {
                    Text("START MISSION")
                        .font(.system(size: 22, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                        .frame(width: 280, height: 65)
                        .background(
                            Capsule().fill(LinearGradient(colors: [.purple, .cyan], startPoint: .topLeading, endPoint: .bottomTrailing))
                        )
                        .shadow(color: .cyan.opacity(0.6), radius: 20, y: 10)
                }
                .scaleEffect(isAnimating ? 1.04 : 1.0)
                .animation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true), value: isAnimating)
                .accessibilityLabel("Start Mission")
                .accessibilityHint("Double tap to enter the Black Hole rescue mission.")
                
                Spacer(minLength: 40)
            }
            
            // 🧊 BOTÃO DE VOLTAR (HOME) - PARADO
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
        .onAppear {
            SoundManager.shared.playBackgroundMusic(filename: "homeSong")
            
            // Dispara a animação lenta e suave
            isAnimating = true
            
            // 🔥 Anima a navezinha orbitando DE FORMA MAIS LENTA (25 segundos) 🔥
            withAnimation(.linear(duration: 25).repeatForever(autoreverses: false)) {
                demoRotation = 360
            }
        }
        .navigationBarBackButtonHidden(true)
    }
    
    // FUNÇÃO DE BADGES (Estática)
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

// MARK: - COMPONENTE DE DEMONSTRAÇÃO
struct WormholeDemoContent: View {
    let rotation: Double
    var body: some View {
        ZStack {
            // Buraco Negro
            Circle()
                .fill(RadialGradient(colors: [.purple.opacity(0.6), .black], center: .center, startRadius: 5, endRadius: 60))
                .frame(width: 100, height: 100)
                .shadow(color: .purple.opacity(0.8), radius: 20)
            
            // Disco de Acreção Girando
            Circle()
                .stroke(AngularGradient(colors: [.cyan, .purple, .blue, .cyan], center: .center), lineWidth: 4)
                .frame(width: 110, height: 110)
                .rotationEffect(.degrees(rotation))
            
            // Nave orbitando
            Image(systemName: "paperplane.fill")
                .font(.system(size: 22))
                .foregroundStyle(.cyan)
                .shadow(color: .cyan, radius: 5)
                .offset(x: 120)
                .rotationEffect(.degrees(-rotation))
        }
    }
}
