import SwiftUI
import AudioToolbox // <-- Adicionado para o som do botão!

@available(iOS 17.0, *)
struct AsteroidsIntroView: View {
    @Binding var path: NavigationPath
    @State private var shimmer: Bool = false
    @State private var dragOffset: CGSize = .zero
    
    var body: some View {
        ZStack {
            // 1. FUNDO CÓSMICO
            Color.black.ignoresSafeArea()
            
            // Fundo espacial compartilhado
            SpaceBackground(starCount: 150, nebulaColor: .purple, speed: 1.5)
                .opacity(0.6)
                .ignoresSafeArea()
            
            // Gradiente de profundidade
            RadialGradient(colors: [Color.purple.opacity(0.2), Color.clear], center: .center, startRadius: 50, endRadius: 500)
                .ignoresSafeArea()
                .offset(x: dragOffset.width * 0.05, y: dragOffset.height * 0.05)

            // 2. CONTEÚDO DA INTERFACE PADRONIZADA
            VStack(spacing: 0) {
                Spacer(minLength: 15)

                // TÍTULO INTERATIVO E BADGES
                VStack(spacing: 8) {
                    Text("ASTEROIDS")
                        .font(.system(size: 54, weight: .black, design: .rounded))
                        .foregroundStyle(
                            LinearGradient(colors: [.white, .cyan, .blue], startPoint: .top, endPoint: .bottom)
                        )
                        .shadow(color: .cyan.opacity(0.8), radius: 15)
                        // 🔥 ANIMAÇÃO APENAS NO TÍTULO
                        .scaleEffect(shimmer ? 1.05 : 1.0)
                        .rotationEffect(.degrees(shimmer ? 2 : -2))
                        .animation(.spring(response: 0.6, dampingFraction: 0.5).repeatForever(autoreverses: true), value: shimmer)
                        .accessibilityLabel("Asteroids")
                    
                    // TAGS ESTÁTICAS (PARADAS, COMO EM MARTE)
                    HStack(spacing: 12) {
                        badge(text: "Dodge!")
                        badge(text: "Zoom!")
                        badge(text: "Score!")
                    }
                }

                Spacer(minLength: 20)

                // HERO CARD COM O SELO DE DEMONSTRAÇÃO
                heroCard
                    .frame(width: 480, height: 260) // 🔥 TAMANHO EXATO DE MARTE
                    .padding(.horizontal, 24)
                    .rotation3DEffect(.degrees(Double(dragOffset.width / 12)), axis: (x: 0, y: 1, z: 0))
                    .rotation3DEffect(.degrees(Double(-dragOffset.height / 12)), axis: (x: 1, y: 0, z: 0))

                Spacer(minLength: 25)

                // FRASE DIVERTIDA (ESTÁTICA, PARADA)
                Text("Steer your ship and dodge the\nflying rocks! 🚀")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.95))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
                    .accessibilityLabel("Steer your ship and dodge the flying rocks!")

                Spacer(minLength: 30)

                // BOTÃO PRINCIPAL
                Button {
                    AudioServicesPlaySystemSound(1104) // 🔥 SOM DE CLIQUE
                    path.append(Route.asteroidsGame)
                } label: {
                    Text("START FLIGHT")
                        .font(.system(size: 22, weight: .black, design: .rounded))
                        .foregroundColor(.black)
                        .frame(width: 280, height: 65) // PADRÃO MARTE
                        .background(
                            Capsule()
                                .fill(LinearGradient(colors: [.cyan, .blue], startPoint: .leading, endPoint: .trailing))
                        )
                        .shadow(color: .cyan.opacity(0.6), radius: 20, y: 10)
                }
                .scaleEffect(shimmer ? 1.05 : 1.0)
                .animation(.easeInOut(duration: 1).repeatForever(), value: shimmer)
                .accessibilityLabel("Start Flight")
                .accessibilityHint("Double tap to start the Asteroids mission.")

                Spacer(minLength: 40)
            }
            
            // BOTÃO DE VOLTAR (HOME)
            VStack {
                HStack {
                    Button {
                        SoundManager.shared.playBackgroundMusic(filename: "homeSong")
                        path = NavigationPath() // Retorna para a Home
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
        .gesture(
            DragGesture()
                .onChanged { v in dragOffset = v.translation }
                .onEnded { _ in
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) {
                        dragOffset = .zero
                    }
                }
        )
        .onAppear {
            shimmer = true
            SoundManager.shared.playBackgroundMusic(filename: "homeSong")
        }
        .navigationBarBackButtonHidden(true)
    }

    // BADGES PEQUENOS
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

    // HERO CARD (O CINEMINHA)
    private var heroCard: some View {
        ZStack(alignment: .top) {
            
            // 1. O CONTEÚDO (Canvas + Fundo)
            TimelineView(.animation) { timeline in
                Canvas { context, size in
                    let t = timeline.date.timeIntervalSinceReferenceDate
                    
                    // Nave
                    let shipY = size.height * 0.5 + sin(t * 3) * 15
                    let shipPos = CGPoint(x: size.width * 0.2, y: shipY)
                    
                    var shipPath = Path()
                    shipPath.move(to: CGPoint(x: shipPos.x + 20, y: shipPos.y))
                    shipPath.addLine(to: CGPoint(x: shipPos.x - 15, y: shipPos.y - 12))
                    shipPath.addLine(to: CGPoint(x: shipPos.x - 15, y: shipPos.y + 12))
                    shipPath.closeSubpath()
                    
                    context.fill(shipPath, with: .color(.white))
                    context.addFilter(.shadow(color: .cyan, radius: 7))

                    // Asteroides passando
                    for i in 0..<4 {
                        let speed = 90.0 + Double(i * 40)
                        let xPos = size.width - (CGFloat(t * speed + Double(i * 200)).truncatingRemainder(dividingBy: size.width + 100))
                        let yPos = size.height * (0.2 + CGFloat(i) * 0.2) + cos(t * 2 + Double(i)) * 12
                        
                        let rect = CGRect(x: xPos, y: yPos, width: 28, height: 28)
                        context.fill(Path(ellipseIn: rect), with: .color(.gray.opacity(0.8)))
                    }
                }
            }
            .background(Color.black.opacity(0.8))
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 30))
            .overlay(
                // 🔥 BORDA CIANO/AZUL PADRONIZADA E DA COR DO TÍTULO 🔥
                RoundedRectangle(cornerRadius: 30)
                    .stroke(LinearGradient(colors: [.cyan, .blue], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1.5)
            )
            
            // 2. O Selo "DEMONSTRATION"
            HStack(spacing: 6) {
                Image(systemName: "play.display")
                    .symbolEffect(.pulse, options: .repeating) // 🔥 ANIMAÇÃO DO IOS 17 🔥
                Text("DEMONSTRATION")
            }
            .font(.system(size: 12, weight: .bold, design: .rounded))
            .foregroundStyle(.black) // Texto preto para dar contraste no ciano
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Color.cyan) // 🔥 COR DO SELO PADRONIZADA COM A BORDA E O TÍTULO
            .clipShape(Capsule())
            .overlay(Capsule().stroke(.white.opacity(0.5), lineWidth: 1))
            .offset(y: -15)
            .zIndex(1)
        }
    }
}
