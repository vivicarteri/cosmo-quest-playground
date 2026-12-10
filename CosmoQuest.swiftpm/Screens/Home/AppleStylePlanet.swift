import SwiftUI

struct AppleStylePlanet: View {
    let icon: String
    let label: String
    let color: Color
    let radius: CGFloat
    let currentRotation: Double
    let offset: Double
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                ZStack {
                    // Halo/Glow externo
                    Circle()
                        .fill(color.opacity(0.3))
                        .frame(width: 60, height: 60)
                        .blur(radius: 10)
                    
                    // Corpo Esférico do Planeta (Efeito 3D com Gradient)
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [.white.opacity(0.8), color, color.opacity(0.5)],
                                center: .topLeading, // Luz vindo da diagonal superior
                                startRadius: 2,
                                endRadius: 40
                            )
                        )
                        .frame(width: 50, height: 50)
                        .shadow(color: color.opacity(0.5), radius: 8, x: 0, y: 5)
                    
                    // Ícone Central
                    Image(systemName: icon)
                        .font(.system(size: 20, weight: .black))
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.3), radius: 2, x: 0, y: 2)
                }
                
                // Texto Rótulo
                Text(label)
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundStyle(color)
                    .shadow(color: color.opacity(0.5), radius: 2)
            }
        }
        .buttonStyle(PlanetButtonStyle()) // Aplica o efeito de clique
        // Position along orbit: rotate, offset outward, then counter-rotate content to keep upright
        .rotationEffect(.degrees(currentRotation + offset))
        .offset(x: radius)
        .rotationEffect(.degrees(-(currentRotation + offset)))
    }
}

// ESTILO DE BOTÃO ANIMADO (Feedback de Toque)
struct PlanetButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.9 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { isPressed in
                if isPressed {
                    // Vibração tátil sutil quando pressionado
                    let generator = UIImpactFeedbackGenerator(style: .medium)
                    generator.impactOccurred()
                }
            }
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        Circle().stroke(.gray.opacity(0.2), lineWidth: 1).frame(width: 280)
        AppleStylePlanet(icon: "circle.fill", label: "MARS", color: .red, radius: 140, currentRotation: 45, offset: 0) { }
        AppleStylePlanet(icon: "star.fill", label: "ASTEROIDS", color: .cyan, radius: 140, currentRotation: 45, offset: 120) { }
        AppleStylePlanet(icon: "hurricane", label: "BLACK HOLE", color: .purple, radius: 140, currentRotation: 45, offset: 240) { }
    }
    .frame(width: 320, height: 320)
}
