import AVFoundation
import UIKit

@MainActor
class SoundManager {
    static let shared = SoundManager()
    var audioPlayer: AVAudioPlayer?
    var effectPlayer: AVAudioPlayer?
    private var currentMusic: String = ""

    init() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [.mixWithOthers, .duckOthers])
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            print("🚨 Erro na sessão de áudio: \(error)")
        }
    }

    func playBackgroundMusic(filename: String, startTime: TimeInterval = 0.0) {
        if currentMusic == filename && audioPlayer?.isPlaying == true { return }
        guard let soundAsset = NSDataAsset(name: filename) else { return }

        // Carrega o áudio sem travar a tela (sem a "sugada")
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                let newPlayer = try AVAudioPlayer(data: soundAsset.data)
                newPlayer.numberOfLoops = -1
                newPlayer.prepareToPlay()
                
                // Pula os 2 segundos de silêncio!
                if startTime > 0 {
                    newPlayer.currentTime = startTime
                }
                
                // Inicia o volume da música nova no zero (mudo)
                newPlayer.volume = 0.0
                
                DispatchQueue.main.async {
                    // 1. Abaixa o volume da música da Home suavemente (Fade-Out)
                    self.audioPlayer?.setVolume(0.0, fadeDuration: 0.5)
                    
                    // 2. Após meio segundo, troca para a música de Marte e sobe o volume (Fade-In)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                        self.audioPlayer?.stop()
                        self.audioPlayer = newPlayer
                        self.audioPlayer?.play()
                        self.audioPlayer?.setVolume(0.4, fadeDuration: 1.5) // Transição super suave e satisfatória!
                        self.currentMusic = filename
                    }
                }
            } catch {
                print("🚨 Erro: \(error.localizedDescription)")
            }
        }
    }

    // Função de passos com alerta de segurança
    func playSoundEffect(filename: String) {
        guard let asset = NSDataAsset(name: filename) else {
            print("🚨 ERRO GRAVE: Som '\(filename)' não foi encontrado no Assets! Verifique o nome.")
            return
        }
        do {
            effectPlayer = try AVAudioPlayer(data: asset.data)
            effectPlayer?.volume = 0.5 // Aumentei o volume para garantir que você ouça
            effectPlayer?.play()
        } catch { }
    }

    func stopMusic() {
        audioPlayer?.setVolume(0.0, fadeDuration: 0.5)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            self.audioPlayer?.stop()
            self.currentMusic = ""
        }
    }
}
