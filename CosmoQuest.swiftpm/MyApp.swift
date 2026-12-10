import SwiftUI

@main
struct MyApp: App {
    @State private var path = NavigationPath()

    var body: some Scene {
        WindowGroup {
            if #available(iOS 17.0, *) {
                NavigationStack(path: $path) {
                    HomeView(path: $path)
                        .navigationDestination(for: Route.self) { route in
                            switch route {
                            // --- MARTE ---
                            case .home:
                                HomeView(path: $path)
                            case .marsIntro:
                                MarsIntroView(path: $path)
                            case .marsGame:
                                MarsGameView(path: $path)
                            case .marsLearn:
                                MarsLearnView(path: $path)
                                
                            // --- ASTEROIDES ---
                            case .asteroidsIntro:
                                AsteroidsIntroView(path: $path)
                            case .asteroidsGame:
                                AsteroidsGameView(path: $path)
                            case .asteroidsLearn:
                                AsteroidsLearnView(path: $path)
                                
                            // --- BURACO NEGRO (ATUALIZADO AQUI) ---
                            case .wormholeIntro:
                                // Agora chama a tela real, não a cor roxa
                                WormholeIntroView(path: $path)
                                
                            case .wormholeGame:
                                // Agora chama o jogo do radar
                                WormholeGameView(path: $path)
                                
                            case .wormholeLearn:
                                // Agora chama a tela de aprendizado corrigida
                                WormholeLearnView(path: $path)
                                
                            @unknown default:
                                Color.gray.ignoresSafeArea()
                                    .overlay(Text("Unknown Route").foregroundColor(.white))
                            }
                        }
                }
                .toolbarBackground(.hidden, for: .navigationBar)
            } else {
                // Fallback para iOS anteriores ao 17
                VStack(spacing: 16) {
                    Text("Requer iOS 17")
                        .font(.title2)
                        .bold()
                    Text("Este app usa recursos disponíveis no iOS 17. Atualize o iOS para a melhor experiência.")
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(.systemBackground))
            }
        }
    }
}
