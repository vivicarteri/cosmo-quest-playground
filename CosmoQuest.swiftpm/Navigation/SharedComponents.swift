import SwiftUI

// MARK: - 1. ROTAS (CORRIGIDO)
enum Route: Hashable {
    case home
    case marsIntro
    case marsGame
    case marsLearn       // Adicionado para corrigir o erro no MyApp
    case asteroidsIntro
    case asteroidsGame
    case asteroidsLearn
    case wormholeIntro
    case wormholeGame
    case wormholeLearn
}

// MARK: - 2. COMPONENTES GLOBAIS
struct SpaceBackground: View {
    let starCount: Int
    let nebulaColor: Color
    let speed: Double
    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                let time = timeline.date.timeIntervalSinceReferenceDate * speed
                context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.black))
                for i in 0..<starCount {
                    let x = (CGFloat(sin(Double(i)) * 0.5 + 0.5) * size.width + CGFloat(time * (Double(i).truncatingRemainder(dividingBy: 15) + 5))).truncatingRemainder(dividingBy: size.width)
                    let y = CGFloat(cos(Double(i * i)) * 0.5 + 0.5) * size.height
                    let starSize = CGFloat.random(in: 1...2.2)
                    context.opacity = Double.random(in: 0.4...1.0)
                    context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: starSize, height: starSize)), with: .color(.white))
                }
            }
        }
        .ignoresSafeArea()
    }
}

struct HudBadge: View {
    let icon: String; let text: String; let color: Color
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon).foregroundStyle(color)
            Text(text).font(.system(.headline, design: .rounded).monospacedDigit()).foregroundStyle(.white)
        }
        .padding(.vertical, 8).padding(.horizontal, 12).background(.ultraThinMaterial, in: Capsule())
    }
}

struct HomeCornerButton: View {
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: "house.fill").font(.system(size: 20, weight: .bold)).foregroundColor(.white)
                .frame(width: 50, height: 50).background(Circle().fill(.ultraThinMaterial))
                .overlay(Circle().stroke(Color.white.opacity(0.3), lineWidth: 1))
        }
    }
}

struct MarsPlatePlatformView: View {
    let width: CGFloat; let height: CGFloat
    var body: some View {
        RoundedRectangle(cornerRadius: 4)
            .fill(LinearGradient(colors: [Color.orange, Color.red], startPoint: .top, endPoint: .bottom))
            .frame(width: width, height: height)
    }
}
