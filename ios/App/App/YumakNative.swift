import AVFoundation
import Combine
import QuartzCore
import SpriteKit
import SwiftUI
import UIKit

// MARK: - Palette

private enum YumakPalette {
    static let ink = Color(red: 0.08, green: 0.19, blue: 0.22)
    static let paper = Color(red: 0.97, green: 0.94, blue: 0.87)
    static let paperDeep = Color(red: 0.91, green: 0.86, blue: 0.75)
    static let teal = Color(red: 0.10, green: 0.30, blue: 0.32)
    static let mint = Color(red: 0.29, green: 0.73, blue: 0.66)
    static let paleMint = Color(red: 0.79, green: 0.96, blue: 0.90)
    static let lavender = Color(red: 0.65, green: 0.58, blue: 0.82)
    static let gold = Color(red: 0.95, green: 0.77, blue: 0.36)
    static let rose = Color(red: 0.87, green: 0.55, blue: 0.55)
    static let scarfPurple = Color(red: 0.58, green: 0.36, blue: 0.78)
    static let scarfDeep = Color(red: 0.30, green: 0.16, blue: 0.48)
    static let wood = Color(red: 0.55, green: 0.35, blue: 0.22)
    static let woodDark = Color(red: 0.28, green: 0.18, blue: 0.12)
    static let danger = Color(red: 0.88, green: 0.14, blue: 0.12)
    static let dangerDeep = Color(red: 0.40, green: 0.04, blue: 0.07)
    static let dangerHot = Color(red: 1.00, green: 0.50, blue: 0.14)
    static let dangerLight = Color(red: 1.00, green: 0.78, blue: 0.68)
}

private enum YumakInk {
    static let ink = UIColor(red: 0.08, green: 0.19, blue: 0.22, alpha: 1)
    static let paper = UIColor(red: 0.97, green: 0.94, blue: 0.87, alpha: 1)
    static let paperDeep = UIColor(red: 0.91, green: 0.86, blue: 0.75, alpha: 1)
    static let teal = UIColor(red: 0.10, green: 0.30, blue: 0.32, alpha: 1)
    static let mint = UIColor(red: 0.29, green: 0.73, blue: 0.66, alpha: 1)
    static let paleMint = UIColor(red: 0.79, green: 0.96, blue: 0.90, alpha: 1)
    static let lavender = UIColor(red: 0.65, green: 0.58, blue: 0.82, alpha: 1)
    static let gold = UIColor(red: 0.95, green: 0.77, blue: 0.36, alpha: 1)
    static let rose = UIColor(red: 0.87, green: 0.55, blue: 0.55, alpha: 1)
    static let scarfPurple = UIColor(red: 0.58, green: 0.36, blue: 0.78, alpha: 1)
    static let scarfDeep = UIColor(red: 0.30, green: 0.16, blue: 0.48, alpha: 1)
    static let wood = UIColor(red: 0.55, green: 0.35, blue: 0.22, alpha: 1)
    static let woodDark = UIColor(red: 0.28, green: 0.18, blue: 0.12, alpha: 1)
    static let white = UIColor(red: 0.99, green: 1.00, blue: 0.97, alpha: 1)
    // Shared danger palette for enemies and hazards. Saturated crimson and hot
    // orange stay unmistakably different from every pastel Yumak skin and from
    // the gold/mint yarn pickups.
    static let danger = UIColor(red: 0.88, green: 0.14, blue: 0.12, alpha: 1)
    static let dangerDeep = UIColor(red: 0.40, green: 0.04, blue: 0.07, alpha: 1)
    static let dangerHot = UIColor(red: 1.00, green: 0.50, blue: 0.14, alpha: 1)
    static let dangerLight = UIColor(red: 1.00, green: 0.78, blue: 0.68, alpha: 1)
}

private enum YumakVersion {
    static var marketing: String {
        let raw = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        // CI build numbers are technical. Even if a pipeline appends one to the
        // bundle version (for example 2.2.1-50), the interface must show only
        // the marketing version.
        if let range = raw.range(of: #"\d+\.\d+\.\d+"#, options: .regularExpression) {
            return String(raw[range])
        }
        return raw
    }

    static var build: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
    }

    static var display: String {
        marketing
    }
}

// MARK: - Audio

private final class YumakAudio {
    static let shared = YumakAudio()

    private let engine = AVAudioEngine()
    private let musicPlayer = AVAudioPlayerNode()
    private let sfxPlayer = AVAudioPlayerNode()
    private let defaults = UserDefaults.standard
    private let sampleRate: Double = 44100
    private var started = false
    private var musicBuffer: AVAudioPCMBuffer?
    private var sfxBuffers: [String: AVAudioPCMBuffer] = [:]
    private var interruptionObserver: NSObjectProtocol?

    private var format: AVAudioFormat? {
        AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 2)
    }

    var musicEnabled: Bool {
        defaults.object(forKey: "yumak.music") as? Bool ?? true
    }

    var soundEnabled: Bool {
        defaults.object(forKey: "yumak.sound") as? Bool ?? true
    }

    private init() {
        interruptionObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: AVAudioSession.sharedInstance(),
            queue: .main
        ) { [weak self] notification in
            self?.handleInterruption(notification)
        }
    }

    func start() {
        if started {
            if !engine.isRunning {
                try? AVAudioSession.sharedInstance().setActive(true)
                try? engine.start()
            }
            if musicEnabled { startMusic() }
            return
        }
        guard let format else { return }

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)

            if !engine.attachedNodes.contains(musicPlayer) {
                engine.attach(musicPlayer)
            }
            if !engine.attachedNodes.contains(sfxPlayer) {
                engine.attach(sfxPlayer)
            }
            engine.connect(musicPlayer, to: engine.mainMixerNode, format: format)
            engine.connect(sfxPlayer, to: engine.mainMixerNode, format: format)
            musicPlayer.volume = 0.34
            sfxPlayer.volume = 0.82
            engine.mainMixerNode.outputVolume = 0.9

            try engine.start()
            started = true
            if musicEnabled { startMusic() }
        } catch {
            started = false
        }
    }

    func applyMusicPreference() {
        if musicEnabled {
            start()
            startMusic()
        } else {
            musicPlayer.stop()
        }
    }

    private func startMusic() {
        guard started, musicEnabled else { return }
        if !engine.isRunning {
            try? AVAudioSession.sharedInstance().setActive(true)
            try? engine.start()
        }
        guard engine.isRunning else { return }
        if musicPlayer.isPlaying { return }
        if musicBuffer == nil {
            musicBuffer = makeMusicBuffer()
        }
        guard let buffer = musicBuffer else { return }
        musicPlayer.stop()
        musicPlayer.scheduleBuffer(buffer, at: nil, options: .loops, completionHandler: nil)
        musicPlayer.play()
    }

    func play(_ name: String) {
        guard soundEnabled, started, engine.isRunning else { return }
        let buffer: AVAudioPCMBuffer
        if let cached = sfxBuffers[name] {
            buffer = cached
        } else if let made = makeSFX(name) {
            sfxBuffers[name] = made
            buffer = made
        } else {
            return
        }
        sfxPlayer.stop()
        sfxPlayer.scheduleBuffer(buffer, at: nil, options: .interrupts, completionHandler: nil)
        sfxPlayer.play()
    }

    private func handleInterruption(_ notification: Notification) {
        guard let info = notification.userInfo,
              let raw = info[AVAudioSessionInterruptionTypeKey] as? UInt,
              let type = AVAudioSession.InterruptionType(rawValue: raw) else { return }

        switch type {
        case .began:
            musicPlayer.pause()
            sfxPlayer.pause()
        case .ended:
            let options = (info[AVAudioSessionInterruptionOptionKey] as? UInt)
                .map { AVAudioSession.InterruptionOptions(rawValue: $0) } ?? []
            guard options.contains(.shouldResume) else { return }
            resumeAudio()
        @unknown default:
            break
        }
    }

    private func resumeAudio() {
        guard started else { return }
        do {
            try AVAudioSession.sharedInstance().setActive(true)
            if !engine.isRunning {
                try engine.start()
            }
            if musicEnabled { startMusic() }
        } catch {
            started = false
        }
    }

    private func makeMusicBuffer() -> AVAudioPCMBuffer? {
        guard let format, let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(sampleRate * 12)),
              let data = buffer.floatChannelData else {
            return nil
        }

        let frames = Int(sampleRate * 12)
        buffer.frameLength = AVAudioFrameCount(frames)
        for channel in 0..<Int(format.channelCount) {
            for index in 0..<frames {
                data[channel][index] = 0
            }
        }

        let chords: [[Double]] = [
            [261.63, 329.63, 392.00, 493.88], // Cmaj7
            [220.00, 261.63, 329.63, 392.00], // Am7
            [174.61, 220.00, 261.63, 329.63], // Fmaj7
            [196.00, 246.94, 293.66, 349.23]  // G7
        ]
        let roots: [Double] = [130.81, 110.00, 87.31, 98.00]
        let barLength = 3.0
        let noteLength = 0.375

        for bar in 0..<4 {
            let barStart = Double(bar) * barLength
            let chord = chords[bar]

            for (index, frequency) in chord.enumerated() {
                addTone(
                    data: data,
                    totalFrames: frames,
                    start: barStart + 0.02,
                    duration: barLength - 0.12,
                    frequency: frequency,
                    amplitude: index == 0 ? 0.030 : 0.021,
                    attack: 0.55,
                    release: 0.55,
                    harmonic: 0.08
                )
            }

            addTone(
                data: data,
                totalFrames: frames,
                start: barStart,
                duration: barLength - 0.08,
                frequency: roots[bar],
                amplitude: 0.035,
                attack: 0.20,
                release: 0.45,
                harmonic: 0.05
            )

            let pattern = [0, 1, 2, 3, 2, 1, 2, 0]
            for step in 0..<8 {
                let frequency = chord[pattern[step]]
                addTone(
                    data: data,
                    totalFrames: frames,
                    start: barStart + Double(step) * noteLength,
                    duration: 0.52,
                    frequency: frequency * 2,
                    amplitude: 0.052,
                    attack: 0.012,
                    release: 0.38,
                    harmonic: 0.12
                )
            }

            addTone(
                data: data,
                totalFrames: frames,
                start: barStart + 1.12,
                duration: 0.55,
                frequency: chord[2] * 4,
                amplitude: 0.018,
                attack: 0.02,
                release: 0.42,
                harmonic: 0.02
            )
        }

        return buffer
    }

    private func makeSFX(_ name: String) -> AVAudioPCMBuffer? {
        guard let format, let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(sampleRate * 1.2)),
              let data = buffer.floatChannelData else {
            return nil
        }

        let frames = Int(sampleRate * 1.2)
        buffer.frameLength = AVAudioFrameCount(frames)
        for channel in 0..<Int(format.channelCount) {
            for index in 0..<frames {
                data[channel][index] = 0
            }
        }

        switch name {
        case "jump":
            addTone(data: data, totalFrames: frames, start: 0, duration: 0.18, frequency: 260, amplitude: 0.23, attack: 0.006, release: 0.13, endFrequency: 620, harmonic: 0.08)
        case "collect":
            addTone(data: data, totalFrames: frames, start: 0, duration: 0.14, frequency: 880, amplitude: 0.18, attack: 0.005, release: 0.11, harmonic: 0.10)
            addTone(data: data, totalFrames: frames, start: 0.07, duration: 0.18, frequency: 1320, amplitude: 0.14, attack: 0.005, release: 0.14, harmonic: 0.04)
        case "hurt":
            addTone(data: data, totalFrames: frames, start: 0, duration: 0.30, frequency: 210, amplitude: 0.24, attack: 0.006, release: 0.25, endFrequency: 80, harmonic: 0.35)
        case "spring":
            addTone(data: data, totalFrames: frames, start: 0, duration: 0.24, frequency: 320, amplitude: 0.20, attack: 0.005, release: 0.16, endFrequency: 980, harmonic: 0.12)
        case "stomp":
            addTone(data: data, totalFrames: frames, start: 0, duration: 0.13, frequency: 180, amplitude: 0.24, attack: 0.004, release: 0.10, endFrequency: 85, harmonic: 0.40)
        case "land":
            addTone(data: data, totalFrames: frames, start: 0, duration: 0.10, frequency: 140, amplitude: 0.12, attack: 0.004, release: 0.09, endFrequency: 75, harmonic: 0.12)
        case "knit":
            addTone(data: data, totalFrames: frames, start: 0, duration: 0.24, frequency: 392, amplitude: 0.16, attack: 0.008, release: 0.20, harmonic: 0.10)
            addTone(data: data, totalFrames: frames, start: 0.08, duration: 0.24, frequency: 523, amplitude: 0.14, attack: 0.008, release: 0.20, harmonic: 0.08)
            addTone(data: data, totalFrames: frames, start: 0.16, duration: 0.28, frequency: 659, amplitude: 0.12, attack: 0.008, release: 0.24, harmonic: 0.05)
        case "win":
            addTone(data: data, totalFrames: frames, start: 0.00, duration: 0.35, frequency: 523, amplitude: 0.18, attack: 0.008, release: 0.26, harmonic: 0.08)
            addTone(data: data, totalFrames: frames, start: 0.10, duration: 0.35, frequency: 659, amplitude: 0.17, attack: 0.008, release: 0.26, harmonic: 0.06)
            addTone(data: data, totalFrames: frames, start: 0.20, duration: 0.38, frequency: 784, amplitude: 0.16, attack: 0.008, release: 0.28, harmonic: 0.05)
            addTone(data: data, totalFrames: frames, start: 0.31, duration: 0.55, frequency: 1046, amplitude: 0.15, attack: 0.008, release: 0.45, harmonic: 0.03)
        case "click":
            addTone(data: data, totalFrames: frames, start: 0, duration: 0.06, frequency: 700, amplitude: 0.13, attack: 0.003, release: 0.05, harmonic: 0.05)
        default:
            return nil
        }

        return buffer
    }

    private func addTone(
        data: UnsafePointer<UnsafeMutablePointer<Float>>,
        totalFrames: Int,
        start: Double,
        duration: Double,
        frequency: Double,
        amplitude: Double,
        attack: Double,
        release: Double,
        endFrequency: Double? = nil,
        harmonic: Double = 0
    ) {
        let startFrame = max(0, Int(start * sampleRate))
        let endFrame = min(totalFrames, startFrame + Int(duration * sampleRate))
        guard endFrame > startFrame else { return }

        var phase = 0.0
        for frame in startFrame..<endFrame {
            let time = Double(frame - startFrame) / sampleRate
            let progress = min(1, time / duration)
            let currentFrequency = endFrequency.map { frequency + ($0 - frequency) * progress } ?? frequency
            phase += 2 * Double.pi * currentFrequency / sampleRate

            let attackAmount = attack > 0 ? min(1, time / attack) : 1
            let releaseAmount = release > 0 ? min(1, (duration - time) / release) : 1
            let envelope = max(0, min(attackAmount, releaseAmount))
            let value = (sin(phase) + harmonic * sin(phase * 2)) * amplitude * envelope

            data[0][frame] += Float(value)
            data[1][frame] += Float(value)
        }
    }
}

// MARK: - Ball skins

private enum YumakBallStyle {
    case yarn
    case smooth
    case night
    case cloud
    case button
}

private enum YumakSkin: String, CaseIterable, Identifiable {
    case mint
    case pink
    case red
    case lavender
    case night
    case cloud
    case button

    var id: String { rawValue }

    var name: String {
        switch self {
        case .mint: return "Yumak"
        case .pink: return "Pembe"
        case .red: return "Kırmızı"
        case .lavender: return "Lavanta"
        case .night: return "Gece"
        case .cloud: return "Ponpon"
        case .button: return "Ahşap"
        }
    }

    var subtitle: String {
        switch self {
        case .mint: return "Klasik yün"
        case .pink: return "Gül yünü"
        case .red: return "Kırmızı yün"
        case .lavender: return "Lavanta yün"
        case .night: return "Gece göğü"
        case .cloud: return "Yumuşak ponpon"
        case .button: return "Ahşap yumak"
        }
    }

    var style: YumakBallStyle {
        switch self {
        case .mint, .pink, .lavender, .red: return .yarn
        case .night: return .night
        case .cloud: return .cloud
        case .button: return .button
        }
    }

    var primary: UIColor {
        switch self {
        case .mint: return YumakInk.mint
        case .pink: return UIColor(red: 0.94, green: 0.49, blue: 0.57, alpha: 1)
        case .red: return UIColor(red: 0.87, green: 0.25, blue: 0.22, alpha: 1)
        case .lavender: return UIColor(red: 0.68, green: 0.57, blue: 0.86, alpha: 1)
        case .night: return UIColor(red: 0.10, green: 0.22, blue: 0.29, alpha: 1)
        case .cloud: return UIColor(red: 0.91, green: 0.85, blue: 0.75, alpha: 1)
        case .button: return UIColor(red: 0.72, green: 0.50, blue: 0.30, alpha: 1)
        }
    }

    var light: UIColor {
        switch self {
        case .mint: return YumakInk.paleMint
        case .pink: return UIColor(red: 1.00, green: 0.79, blue: 0.83, alpha: 1)
        case .red: return UIColor(red: 1.00, green: 0.55, blue: 0.48, alpha: 1)
        case .lavender: return UIColor(red: 0.86, green: 0.79, blue: 0.96, alpha: 1)
        case .night: return UIColor(red: 0.20, green: 0.39, blue: 0.48, alpha: 1)
        case .cloud: return UIColor(red: 1.00, green: 0.98, blue: 0.94, alpha: 1)
        case .button: return UIColor(red: 0.88, green: 0.68, blue: 0.47, alpha: 1)
        }
    }

    var deep: UIColor {
        switch self {
        case .mint: return YumakInk.teal
        case .pink: return UIColor(red: 0.57, green: 0.20, blue: 0.28, alpha: 1)
        case .red: return UIColor(red: 0.52, green: 0.10, blue: 0.10, alpha: 1)
        case .lavender: return UIColor(red: 0.41, green: 0.30, blue: 0.62, alpha: 1)
        case .night: return UIColor(red: 0.05, green: 0.13, blue: 0.18, alpha: 1)
        case .cloud: return UIColor(red: 0.76, green: 0.68, blue: 0.56, alpha: 1)
        case .button: return UIColor(red: 0.42, green: 0.26, blue: 0.15, alpha: 1)
        }
    }

    var thread: UIColor {
        switch self {
        case .mint: return YumakInk.paleMint
        case .pink: return UIColor(red: 1.00, green: 0.92, blue: 0.91, alpha: 1)
        case .red: return UIColor(red: 1.00, green: 0.90, blue: 0.80, alpha: 1)
        case .lavender: return UIColor(red: 0.95, green: 0.90, blue: 1.00, alpha: 1)
        case .night: return YumakInk.gold
        case .cloud: return UIColor(red: 0.99, green: 0.76, blue: 0.71, alpha: 1)
        case .button: return UIColor(red: 0.95, green: 0.85, blue: 0.64, alpha: 1)
        }
    }

    var accent: UIColor {
        switch self {
        case .mint: return YumakInk.rose
        case .pink: return YumakInk.gold
        case .red: return UIColor(red: 1.00, green: 0.80, blue: 0.72, alpha: 1)
        case .lavender: return YumakInk.gold
        case .night: return YumakInk.paleMint
        case .cloud: return YumakInk.rose
        case .button: return UIColor(red: 0.86, green: 0.43, blue: 0.31, alpha: 1)
        }
    }

    var ink: UIColor {
        switch self {
        case .mint, .pink, .red, .lavender, .cloud: return YumakInk.ink
        case .night: return UIColor(red: 0.83, green: 0.94, blue: 0.91, alpha: 1)
        case .button: return UIColor(red: 0.24, green: 0.14, blue: 0.09, alpha: 1)
        }
    }

    var blush: UIColor {
        switch self {
        case .mint, .pink, .lavender, .cloud: return YumakInk.rose
        case .red: return UIColor(red: 1.00, green: 0.78, blue: 0.70, alpha: 1)
        case .night: return YumakInk.gold
        case .button: return UIColor(red: 0.86, green: 0.47, blue: 0.35, alpha: 1)
        }
    }
}

// MARK: - Chapters

private enum YumakChapter: Int, CaseIterable {
    case sewingRoom = 0
    case buttonKingdom = 1
    case threadFactory = 2
    case giantMachine = 3
    case bigBasket = 4

    var title: String {
        switch self {
        case .sewingRoom: return "YÜN ATÖLYESİ"
        case .buttonKingdom: return "DÜĞMELER DİYARI"
        case .threadFactory: return "İPLİK FABRİKASI"
        case .giantMachine: return "DEV MAKİNE"
        case .bigBasket: return "BÜYÜK SEPET"
        }
    }

    var displayName: String {
        switch self {
        case .sewingRoom: return "Yün Atölyesi"
        case .buttonKingdom: return "Düğmeler Diyarı"
        case .threadFactory: return "İplik Fabrikası"
        case .giantMachine: return "Dev Makine"
        case .bigBasket: return "Büyük Sepet"
        }
    }

    var tagline: String {
        switch self {
        case .sewingRoom: return "Raftan kaçış"
        case .buttonKingdom: return "Düğme köprüleri"
        case .threadFactory: return "Makara fırtınası"
        case .giantMachine: return "Dişli koridoru"
        case .bigBasket: return "Son atkı"
        }
    }

    var symbol: String {
        switch self {
        case .sewingRoom: return "scissors"
        case .buttonKingdom: return "circle.grid.2x2.fill"
        case .threadFactory: return "circle.hexagongrid.fill"
        case .giantMachine: return "gearshape.2.fill"
        case .bigBasket: return "bag.fill"
        }
    }

    var repairTitle: String {
        switch self {
        case .sewingRoom: return "Yün atölyesi açıldı."
        case .buttonKingdom: return "Düğmeler yerine oturdu."
        case .threadFactory: return "Fabrika durdu."
        case .giantMachine: return "Makine sustu."
        case .bigBasket: return "Atkı tamamlandı."
        }
    }

    var memory: String {
        switch self {
        case .sewingRoom: return "İlk iplik parçası atkıya döndü; Mırmır izini buldu."
        case .buttonKingdom: return "Renkli düğmeler atkıya kendi desenini verdi."
        case .threadFactory: return "Makaralar çözüldü; iplik yeniden akmaya başladı."
        case .giantMachine: return "Dişliler durdu; atkının son parçası belirdi."
        case .bigBasket: return "Mırmır ve Yumak sonunda aynı ilmeğin iki ucu oldu."
        }
    }

    var accent: UIColor {
        switch self {
        case .sewingRoom: return YumakInk.mint
        case .buttonKingdom: return UIColor(red: 0.84, green: 0.34, blue: 0.47, alpha: 1)
        case .threadFactory: return UIColor(red: 0.20, green: 0.62, blue: 0.58, alpha: 1)
        case .giantMachine: return UIColor(red: 0.91, green: 0.55, blue: 0.26, alpha: 1)
        case .bigBasket: return YumakInk.gold
        }
    }

    var backdrop: UIColor {
        switch self {
        case .sewingRoom: return UIColor(red: 0.96, green: 0.92, blue: 0.83, alpha: 1)
        case .buttonKingdom: return UIColor(red: 0.97, green: 0.86, blue: 0.88, alpha: 1)
        case .threadFactory: return UIColor(red: 0.83, green: 0.93, blue: 0.91, alpha: 1)
        case .giantMachine: return UIColor(red: 0.20, green: 0.27, blue: 0.32, alpha: 1)
        case .bigBasket: return UIColor(red: 0.82, green: 0.92, blue: 0.97, alpha: 1)
        }
    }

    var ground: UIColor {
        switch self {
        case .sewingRoom: return UIColor(red: 0.64, green: 0.40, blue: 0.24, alpha: 1)
        case .buttonKingdom: return UIColor(red: 0.56, green: 0.32, blue: 0.43, alpha: 1)
        case .threadFactory: return UIColor(red: 0.20, green: 0.42, blue: 0.42, alpha: 1)
        case .giantMachine: return UIColor(red: 0.29, green: 0.35, blue: 0.40, alpha: 1)
        case .bigBasket: return UIColor(red: 0.66, green: 0.42, blue: 0.25, alpha: 1)
        }
    }

    var groundTop: UIColor {
        switch self {
        case .sewingRoom: return UIColor(red: 0.82, green: 0.60, blue: 0.36, alpha: 1)
        case .buttonKingdom: return UIColor(red: 0.91, green: 0.66, blue: 0.70, alpha: 1)
        case .threadFactory: return UIColor(red: 0.55, green: 0.82, blue: 0.76, alpha: 1)
        case .giantMachine: return UIColor(red: 0.60, green: 0.65, blue: 0.68, alpha: 1)
        case .bigBasket: return UIColor(red: 0.91, green: 0.75, blue: 0.52, alpha: 1)
        }
    }

    var edge: UIColor {
        switch self {
        case .sewingRoom: return UIColor(red: 0.28, green: 0.18, blue: 0.12, alpha: 1)
        case .buttonKingdom: return UIColor(red: 0.31, green: 0.16, blue: 0.24, alpha: 1)
        case .threadFactory: return UIColor(red: 0.08, green: 0.23, blue: 0.25, alpha: 1)
        case .giantMachine: return UIColor(red: 0.09, green: 0.13, blue: 0.16, alpha: 1)
        case .bigBasket: return UIColor(red: 0.24, green: 0.15, blue: 0.10, alpha: 1)
        }
    }

    var detail: UIColor {
        switch self {
        case .sewingRoom: return UIColor(red: 0.95, green: 0.80, blue: 0.56, alpha: 1)
        case .buttonKingdom: return UIColor(red: 0.98, green: 0.82, blue: 0.68, alpha: 1)
        case .threadFactory: return UIColor(red: 0.78, green: 0.94, blue: 0.89, alpha: 1)
        case .giantMachine: return UIColor(red: 0.91, green: 0.64, blue: 0.38, alpha: 1)
        case .bigBasket: return UIColor(red: 0.99, green: 0.88, blue: 0.62, alpha: 1)
        }
    }
}

private let yumakLevelsPerChapter = 10
private let yumakYarnRushStep = 2

// MARK: - Level data

private struct YumakMoverSpec {
    enum Axis: Equatable { case horizontal, vertical }
    let x: Int
    let y: Int
    let width: Int
    let axis: Axis
    let distance: CGFloat
    let speed: CGFloat
}

private enum YumakBossKind: String, CaseIterable {
    case giantScissors
    case buttonGolem
    case spoolBeast
    case sewingRobot

    var title: String {
        switch self {
        case .giantScissors: return "DEV MAKAS"
        case .buttonGolem: return "DÜĞME ÖRÜMCEĞİ"
        case .spoolBeast: return "MAKARA CANAVARI"
        case .sewingRobot: return "ATÖLYE ROBOTU"
        }
    }

    var displayTitle: String {
        switch self {
        case .giantScissors: return "Dev Makas"
        case .buttonGolem: return "Düğme Örümceği"
        case .spoolBeast: return "Makara Canavarı"
        case .sewingRobot: return "Atölye Robotu"
        }
    }

    var subtitle: String {
        switch self {
        case .giantScissors: return "3 makas kilidini aç, sonra kırmızı çekirdeğe atla."
        case .buttonGolem: return "3 ipek düğümünü çöz, sonra kırmızı çekirdeğe atla."
        case .spoolBeast: return "3 iplik düğümünü çöz, sonra kırmızı çekirdeğe atla."
        case .sewingRobot: return "3 enerji düğmesini kapat, sonra kırmızı çekirdeğe atla."
        }
    }

    var mechanismTitle: String {
        switch self {
        case .giantScissors: return "makas kilidi"
        case .buttonGolem: return "ipek düğümü"
        case .spoolBeast: return "iplik düğümü"
        case .sewingRobot: return "enerji düğmesi"
        }
    }

    var tint: UIColor {
        switch self {
        case .giantScissors: return YumakInk.gold
        case .buttonGolem: return UIColor(red: 0.84, green: 0.34, blue: 0.47, alpha: 1)
        case .spoolBeast: return YumakInk.teal
        case .sewingRobot: return UIColor(red: 0.91, green: 0.55, blue: 0.26, alpha: 1)
        }
    }
}

private struct YumakLevelSpec {
    let name: String
    let chapter: Int
    let rows: [String]
    let movers: [YumakMoverSpec]
    let boss: YumakBossKind?
    let chase: Bool
    let trial: Bool
    let glide: Bool

    init(
        name: String,
        chapter: Int,
        rows: [String],
        movers: [YumakMoverSpec] = [],
        boss: YumakBossKind? = nil,
        chase: Bool = false,
        trial: Bool = false,
        glide: Bool = false
    ) {
        self.name = name
        self.chapter = chapter
        self.rows = rows
        self.movers = movers
        self.boss = boss
        self.chase = chase
        self.trial = trial
        self.glide = glide
    }

    var yarnTotal: Int { rows.joined().filter { $0 == "o" }.count }
    var hasEnemies: Bool { rows.joined().contains("e") }
    var hasSecret: Bool { rows.joined().contains("*") }
    var hasChase: Bool { chase }
    var hasSwing: Bool { rows.joined().contains("h") || rows.joined().contains("j") }
    var hasGlide: Bool { glide }
}

private enum YumakLevels {
    // 50 hand-authored levels: 5 worlds x 10 (trial at 7, boss at 10).
    // Every row is a full stage: no auto-appended bridge or filler finale.
    static let all: [YumakLevelSpec] = [
        // ---- World 1 - Yün Atölyesi ----
        YumakLevelSpec(
            name: "Raftan Kaçış", chapter: 0,
            rows: [
                "..................................................",
                "..................................................",
                "..................................................",
                "..................................................",
                "..................................................",
                "..................................................",
                ".........*........................................",
                "...............................o.o................",
                "..........o..................######...............",
                "..P...o######...^^o..o.....o.######o.e.o......G...",
                "########################..########################",
                "########################..########################"
            ]
        ),
        YumakLevelSpec(
            name: "İğneli Koridor", chapter: 0,
            rows: [
                "..............................................................",
                "..............................................................",
                "..............................................................",
                "..............................................................",
                "..............................................................",
                "..............................................................",
                ".....................*........................................",
                ".................................................o^o..........",
                "....................o.o........................######.........",
                "..P...o.^^.o..o...######.............o.^^o..o..######.....G...",
                "##########################.........###########################",
                "##########################.........###########################"
            ],
            movers: [
                YumakMoverSpec(x: 26, y: 9, width: 4, axis: .horizontal, distance: 5, speed: 100)
            ]
        ),
        YumakLevelSpec(
            name: "Gizemli Çekmece", chapter: 0,
            rows: [
                ".........................................................................................",
                ".........................................................................................",
                ".........................................................................................",
                ".........................................................................................",
                "....................*....................................................................",
                "..................o...o...o.....o........................................................",
                ".................=======.====..====......................................................",
                ".................................................o.....o.....o..............o.o..........",
                ".........o.o....................................====..====..====..........######.........",
                "..P...o######..........................^^o..o......................ox..o..######.....G...",
                "#########################################################################################",
                "#########################################################################################"
            ],
            movers: [
                YumakMoverSpec(x: 15, y: 9, width: 2, axis: .vertical, distance: 4, speed: 92)
            ]
        ),
        YumakLevelSpec(
            name: "Makas Parkuru", chapter: 0,
            rows: [
                ".......................................................................",
                ".......................................................................",
                ".......................................................................",
                ".......................................................................",
                ".................................*.....................................",
                ".......................................................................",
                "...............................o..o..o.................................",
                ".............................#########..............o.o................",
                "..................o.xo.......#########............######...............",
                "..P...oo.xo.xo..######..S....#########...o.xo.^o..######o.e.o......G...",
                "#######################################################################",
                "#######################################################################"
            ]
        ),
        YumakLevelSpec(
            name: "Yaylı Çıkış", chapter: 0,
            rows: [
                "..........................................................................................",
                "..........................................................................................",
                "..........................................................................................",
                "..........................................................................................",
                "............................*.............................................................",
                ".......................................................o..o..o............................",
                "..............o..o....o.....o.....o...................##########..........................",
                "............########.====..====..====.................##########.............o.o..........",
                "............########..................................##########...........######.........",
                "..P...oS....########.....................^^o..o..S....##########....ox..o..######.....G...",
                "##########################################################################################",
                "##########################################################################################"
            ]
        ),
        YumakLevelSpec(
            name: "İpek Rüzgârı", chapter: 0,
            rows: [
                "........................................................................",
                "........................................................................",
                "........................................................................",
                "........................................................................",
                "..................hj.hj.................................................",
                "...........................................*............................",
                "........................................................................",
                "...............................o.....o.....o...............o^o..........",
                ".........o.^o.................====..====..====...........######.........",
                "..P...o######...............o...................o.e.oe...######.....G...",
                "###############...........##############################################",
                "###############...........##############################################"
            ],
            movers: [
                YumakMoverSpec(x: 15, y: 9, width: 4, axis: .horizontal, distance: 7, speed: 108)
            ]
        ),
        YumakLevelSpec(
            name: "İğne Fırtınası", chapter: 0,
            rows: [
                "....................................................................................................",
                "....................................................................................................",
                "....................................................................................................",
                "....................................................................................................",
                "..........................................................*.........................................",
                ".....................................................................o.eo...........................",
                "........................................................o..o..o.....======..........................",
                "......................................................#########........................o^o..........",
                "....................o^.o..............................#########......................######.........",
                "..P...o.^^.o..o...#######..o.xo.xo..............oS....#########.............o.e.oe...######.....G...",
                "####################################..........######################################################",
                "####################################..........######################################################"
            ],
            movers: [
                YumakMoverSpec(x: 36, y: 9, width: 4, axis: .horizontal, distance: 6, speed: 110),
                YumakMoverSpec(x: 66, y: 9, width: 2, axis: .vertical, distance: 4, speed: 92)
            ],
            trial: true
        ),
        YumakLevelSpec(
            name: "Gölge Parkuru", chapter: 0,
            rows: [
                "................................................................................................",
                "................................................................................................",
                "................................................................................................",
                "................................................................................................",
                "................................................................................................",
                ".......................*........................................................................",
                "................................................................................................",
                ".................o.....o.....o............................o.....o.....o............o^o..........",
                ".........o.e....====..====..====.........................====..====..====........######.........",
                "..P...o######.....................o.xo.^o..............o...................o.e.o.######.....G...",
                "###########################################..........###########################################",
                "###########################################..........###########################################"
            ],
            movers: [
                YumakMoverSpec(x: 43, y: 9, width: 4, axis: .horizontal, distance: 6, speed: 110)
            ]
        ),
        YumakLevelSpec(
            name: "Sargıdan Kaçış", chapter: 0,
            rows: [
                "...............................................................................",
                "...............................................................................",
                "...............................................................................",
                "...............................................................................",
                ".....................*........................hj.h.............................",
                "...................o..eo.....o.................................................",
                "..................=======...====...............................................",
                "..................................................................o.o..........",
                "................................................................######.........",
                "..P...o.^^o..o....................o.e.oe...............o.ox..o..######.....G...",
                "###########################################..........##########################",
                "###########################################..........##########################"
            ],
            movers: [
                YumakMoverSpec(x: 16, y: 9, width: 2, axis: .vertical, distance: 4, speed: 92),
                YumakMoverSpec(x: 43, y: 9, width: 4, axis: .horizontal, distance: 6, speed: 112)
            ]
        ),
        YumakLevelSpec(
            name: "Dev Makas Mücadelesi", chapter: 0,
            rows: [
                "....................................................",
                "....................................................",
                "....................................................",
                "....................................................",
                "....................................................",
                "........................*...........................",
                "....................................................",
                ".....................m.o............................",
                "........mo........########..........................",
                "..P.o#######..ox..########...o..o.^..m...B.o.o..G...",
                "####################################################",
                "####################################################"
            ],
            boss: .giantScissors
        ),
        // ---- World 2 - Düğmeler Diyarı ----
        YumakLevelSpec(
            name: "Düğme Köprüsü", chapter: 1,
            rows: [
                "..........................................................................................",
                "..........................................................................................",
                "..........................................................................................",
                "..........................................................................................",
                "..........................................................................................",
                ".......................................................*..................................",
                "..........................................................................................",
                ".................................................o.....o.....o...............o^o..........",
                ".........................................o.eo...====..====..====...........######.........",
                "..P...o............^^o..o..............######.....................o.e.oe...######.....G...",
                "#######.........###########..........#####################################################",
                "#######.........###########..........#####################################################"
            ],
            movers: [
                YumakMoverSpec(x: 7, y: 9, width: 4, axis: .horizontal, distance: 5, speed: 102),
                YumakMoverSpec(x: 27, y: 9, width: 4, axis: .horizontal, distance: 6, speed: 110)
            ]
        ),
        YumakLevelSpec(
            name: "Zıplayan Adalar", chapter: 1,
            rows: [
                "..................................................................................",
                "..................................................................................",
                "..................................................................................",
                "..................................................................................",
                "..................................................................................",
                "................*.................................................................",
                "...................................o..o..o..o.....o.....o.........................",
                "..........o.....o......o.........#########.====..====..====..........o^o..........",
                "........=====..====..=====.......#########.........................######.........",
                "..P...o.....................S....#########...................o.e.o.######.....G...",
                "##################################################################################",
                "##################################################################################"
            ]
        ),
        YumakLevelSpec(
            name: "Gizli Düğme Sarayı", chapter: 1,
            rows: [
                "................................................................................................",
                "................................................................................................",
                "................................................................................................",
                "................................................................................................",
                ".........................*......................................................................",
                ".......................o..eo...o.....o..........................................................",
                "......................=======.====..====........................................................",
                ".......................................................o.....o......o..............o^o..........",
                ".....................................................=====..====..=====..........######.........",
                "..P...o............o.......................^^o..o.........................ox..o..######.....G...",
                "########..........##############################################################################",
                "########..........##############################################################################"
            ],
            movers: [
                YumakMoverSpec(x: 8, y: 9, width: 4, axis: .horizontal, distance: 6, speed: 108),
                YumakMoverSpec(x: 20, y: 9, width: 2, axis: .vertical, distance: 4, speed: 92)
            ]
        ),
        YumakLevelSpec(
            name: "Yuvarlanan Düğmeler", chapter: 1,
            rows: [
                ".............................................................................",
                ".............................................................................",
                ".............................................................................",
                ".............................................................................",
                "...........................................*.................................",
                ".............................................................................",
                ".........................................o..o..o.............................",
                ".......................................##########..............o.eo..........",
                "..................o.e.o................##########............#######.........",
                "..P...oo.e.oe...#######..o.e.oe...S....##########...o.e.oe...#######.....G...",
                "#############################################################################",
                "#############################################################################"
            ]
        ),
        YumakLevelSpec(
            name: "Asma İpler", chapter: 1,
            rows: [
                "...........................................................................",
                "...........................................................................",
                "...........................................................................",
                "...........................................................................",
                "..................h.jh.jh..................................................",
                "...............................................*...........................",
                "...........................................................................",
                ".........................................o.....o..............o^o..........",
                ".........o.^o...........................====..====..........######.........",
                "..P...o######................o.^^o..o...............o.e.o...######.....G...",
                "###############............################################################",
                "###############............################################################"
            ],
            movers: [
                YumakMoverSpec(x: 15, y: 9, width: 4, axis: .horizontal, distance: 8, speed: 105)
            ]
        ),
        YumakLevelSpec(
            name: "Rüzgârlı Bahçe", chapter: 1,
            rows: [
                "............................................................................................",
                "............................................................................................",
                "............................................................................................",
                "............................................................................................",
                "..........................................*.................................................",
                "............................................................................................",
                "........................................o..o..o.............................................",
                "......................................#########................................o^o..........",
                ".........o.^..........................#########..............................######.........",
                "..P...o######...............o..o.S....#########................o..o.o.xo..o..######.....G...",
                "###############...........#########################..........###############################",
                "###############...........#########################..........###############################"
            ],
            glide: true
        ),
        YumakLevelSpec(
            name: "Makara Labirenti", chapter: 1,
            rows: [
                ".....................................................................................................",
                ".....................................................................................................",
                ".....................................................................................................",
                ".....................................................................................................",
                "...................*.................................................................................",
                "....................o.eo...o.....o...................................................................",
                "..................=======.====..====.........o..o..o.................................................",
                "...........................................#########....................................o^o..........",
                "...........................................#########..................................######.........",
                "..P...o.^^o..o........................S....#########...o.xo.xo..............oo.e.oe...######.....G...",
                "################################################################..........###########################",
                "################################################################..........###########################"
            ],
            movers: [
                YumakMoverSpec(x: 16, y: 9, width: 2, axis: .vertical, distance: 4, speed: 92),
                YumakMoverSpec(x: 64, y: 9, width: 4, axis: .horizontal, distance: 6, speed: 112)
            ],
            trial: true
        ),
        YumakLevelSpec(
            name: "İz Peşinde", chapter: 1,
            rows: [
                "................................................................................",
                "................................................................................",
                "................................................................................",
                "................................................................................",
                "................................................................................",
                "...............*................................................................",
                "................................................................................",
                ".........o.....o.....o.............................................o^o..........",
                "........====..====..====.............o.eo........................######.........",
                "..P...o...................o.e.oe...######..............oo.xo.^o..######.....G...",
                "###########################################..........###########################",
                "###########################################..........###########################"
            ],
            movers: [
                YumakMoverSpec(x: 43, y: 9, width: 4, axis: .horizontal, distance: 6, speed: 110)
            ]
        ),
        YumakLevelSpec(
            name: "Bahçe Kapısı", chapter: 1,
            rows: [
                ".........................................................................................",
                ".........................................................................................",
                ".........................................................................................",
                ".........................................................................................",
                "...................hj.h...............*..................................................",
                ".........................................................................................",
                "....................................o..o..o..............................................",
                "..................................#########.....o.....o.....o...............o^o..........",
                "..................................#########....====..====..====...........######.........",
                "..P...o.^^o..o..............oS....#########......................o.e.oe...######.....G...",
                "################..........###############################################################",
                "################..........###############################################################"
            ],
            movers: [
                YumakMoverSpec(x: 16, y: 9, width: 4, axis: .horizontal, distance: 6, speed: 114)
            ]
        ),
        YumakLevelSpec(
            name: "Düğme Örümceği", chapter: 1,
            rows: [
                "....................................................",
                "....................................................",
                "....................................................",
                "....................................................",
                ".....................................*..............",
                "...................................om.o.............",
                ".................................=======............",
                ".....................m.o............................",
                "........mo........########..........................",
                "..P.o#######..ox..########..S.............B.o.o.G...",
                "####################################################",
                "####################################################"
            ],
            boss: .buttonGolem
        ),
        // ---- World 3 - İplik Fabrikası ----
        YumakLevelSpec(
            name: "Dönen Makaralar", chapter: 2,
            rows: [
                "................................................................................................",
                "................................................................................................",
                "................................................................................................",
                "................................................................................................",
                ".................*..............................................................................",
                ".............................................o.eo...o.....o.....................................",
                "..............o..o..o....o.....o.....o......======.====..====...................................",
                ".............########...====..====..====...........................................o.o..........",
                ".............########............................................................######.........",
                "..P...o.S....########...........................................^^o..o....ox..o..######.....G...",
                "################################################################################################",
                "################################################################################################"
            ],
            movers: [
                YumakMoverSpec(x: 42, y: 9, width: 2, axis: .vertical, distance: 4, speed: 92)
            ]
        ),
        YumakLevelSpec(
            name: "İplik Tüneli", chapter: 2,
            rows: [
                ".................................................................................................",
                ".................................................................................................",
                ".................................................................................................",
                ".................................................................................................",
                ".................................................................................................",
                "...............*.................................................................................",
                ".................................................................................................",
                ".........o.....o.....o...............o.....o.....o...............o.....o.....o...................",
                "........====..====..====............====..====..====............====..====..====.................",
                "..P...o....................^^o..o.....................o.e.oe.......................ox.^o.....G...",
                "#################################################################################################",
                "#################################################################################################"
            ]
        ),
        YumakLevelSpec(
            name: "Kayıp Hazine Odası", chapter: 2,
            rows: [
                "...............................................................................",
                "...............................................................................",
                "...............................................................................",
                "...............................................................................",
                "...........*...................................................................",
                "..........o..o...o.....o...................o..o..o.............................",
                ".........======.====..====................##########...........................",
                "..........................................##########..............o^o..........",
                "..........................................##########............######.........",
                "..P...o......................^^o..o..S....##########...o.xo.xo..######.....G...",
                "###############################################################################",
                "###############################################################################"
            ],
            movers: [
                YumakMoverSpec(x: 7, y: 9, width: 2, axis: .vertical, distance: 4, speed: 92)
            ]
        ),
        YumakLevelSpec(
            name: "Makara Fırtınası", chapter: 2,
            rows: [
                "................................................................................................",
                "................................................................................................",
                "................................................................................................",
                "................................................................................................",
                "................................................................................................",
                "....................................................................*...........................",
                "................................................................................................",
                "..............................................................o.....o..............o^o..........",
                ".............................................o.xo............====..====..........######.........",
                "..P...o............o.^^o..o...............o######..o.xo.xo...............o.e.o...######.....G...",
                "#######..........############...........########################################################",
                "#######..........############...........########################################################"
            ],
            movers: [
                YumakMoverSpec(x: 7, y: 9, width: 4, axis: .horizontal, distance: 6, speed: 120),
                YumakMoverSpec(x: 29, y: 9, width: 4, axis: .horizontal, distance: 7, speed: 124)
            ]
        ),
        YumakLevelSpec(
            name: "Rüzgâr Tüneli", chapter: 2,
            rows: [
                ".....................................................................................",
                ".....................................................................................",
                ".....................................................................................",
                ".....................................................................................",
                ".....................................................................................",
                ".....................................................................................",
                "...........*..................o..o..o....o.....o.....o...............................",
                ".............................########...====..====..====.............................",
                "..........o..o...............########................................................",
                "..P...o.######..........S....########......................ox..o.................G...",
                "################......############################################.......############",
                "################......############################################.......############"
            ],
            glide: true
        ),
        YumakLevelSpec(
            name: "Makara Rüzgârı", chapter: 2,
            rows: [
                "................................................................................",
                "................................................................................",
                "................................................................................",
                "................................................................................",
                "................*.............................hj.h..............................",
                "................................................................................",
                "..............o..o..o..o.....o..................................................",
                "............#########.====..====...................................o^o..........",
                "............#########............................................######.........",
                "..P...oS....#########..............^^o..o..............oo.e.oe...######.....G...",
                "###########################################..........###########################",
                "###########################################..........###########################"
            ],
            movers: [
                YumakMoverSpec(x: 43, y: 9, width: 4, axis: .horizontal, distance: 6, speed: 112)
            ]
        ),
        YumakLevelSpec(
            name: "Sarmaşık Hızı", chapter: 2,
            rows: [
                "............................................................................................",
                "............................................................................................",
                "............................................................................................",
                "............................................................................................",
                "............................................................................................",
                "....................................*.......o.eo............................................",
                "...........................................======.........o..o..o...........................",
                "..............................o.....o...................#########..............o^o..........",
                ".............................====..====.................#########............######.........",
                "..P...o.^^o..o.............o.......................S....#########...o.xo.xo..######.....G...",
                "################.........###################################################################",
                "################.........###################################################################"
            ],
            movers: [
                YumakMoverSpec(x: 16, y: 9, width: 4, axis: .horizontal, distance: 5, speed: 114),
                YumakMoverSpec(x: 41, y: 9, width: 2, axis: .vertical, distance: 4, speed: 92)
            ],
            trial: true
        ),
        YumakLevelSpec(
            name: "Makara Sıçrayışı", chapter: 2,
            rows: [
                "................................................................................................",
                "................................................................................................",
                "................................................................................................",
                "................................................................................................",
                "............................*...................................................................",
                ".................................................o..o..o....o.....o.............................",
                "..............o..o....o.....o...................##########.====..====...........................",
                "............########.====..====.................##########.........................o.o..........",
                "............########............................##########.......................######.........",
                "..P...oS....########...............^^o..o..S....##########..............o.xo.^o..######.....G...",
                "################################################################################################",
                "################################################################################################"
            ]
        ),
        YumakLevelSpec(
            name: "Rüzgâr İzi", chapter: 2,
            rows: [
                "..................................................................",
                "..................................................................",
                "..................................................................",
                "..................................................................",
                "..................hj.hj.h.........................................",
                "...............................*..................................",
                "..................................................................",
                ".........................o.....o.....o...............o^o..........",
                "........................====..====..====...........######.........",
                "..P...o.^^o..o.......o....................o.e.oe...######.....G...",
                "################....##############################################",
                "################....##############################################"
            ]
        ),
        YumakLevelSpec(
            name: "Makara Canavarı", chapter: 2,
            rows: [
                "..............................................",
                "..............................................",
                "..............................................",
                "..............................................",
                "..................*...........................",
                "................om.o..........................",
                "...............=====..........................",
                "..............................................",
                ".......m......................................",
                "..P..o###oS....x........o..m..o..B..o.o...G...",
                "##############################################",
                "##############################################"
            ],
            boss: .spoolBeast
        ),
        // ---- World 4 - Dev Makine ----
        YumakLevelSpec(
            name: "Dişli Köprüleri", chapter: 3,
            rows: [
                ".............................................................................................................",
                ".............................................................................................................",
                ".............................................................................................................",
                ".............................................................................................................",
                ".............*...............................................................................................",
                "...........o.eo...o.....o....................................................................................",
                "..........======.====..====........o..o..o...................................................................",
                "..................................########..........................o.....o.....o...............o^o..........",
                "..................................########.........................====..====..====...........######.........",
                "..P...o......................S....########...............^^o..o......................o.e.oe...######.....G...",
                "############################################..........#######################################################",
                "############################################..........#######################################################"
            ],
            movers: [
                YumakMoverSpec(x: 8, y: 9, width: 2, axis: .vertical, distance: 4, speed: 94),
                YumakMoverSpec(x: 44, y: 9, width: 4, axis: .horizontal, distance: 6, speed: 110)
            ]
        ),
        YumakLevelSpec(
            name: "Makine Koridoru", chapter: 3,
            rows: [
                "..........................................................................................",
                "..........................................................................................",
                "..........................................................................................",
                "..........................................................................................",
                "............*.............................................................................",
                "..........o..eo...o.....o.................................................................",
                ".........=======.====..====...............................................................",
                ".................................................o.....o.....o...............o^o..........",
                "................................................====..====..====...........######.........",
                "..P...o......................o.xo.xo...^^o..o.....................o.e.oe...######.....G...",
                "##########################################################################################",
                "##########################################################################################"
            ],
            movers: [
                YumakMoverSpec(x: 7, y: 9, width: 2, axis: .vertical, distance: 4, speed: 92)
            ]
        ),
        YumakLevelSpec(
            name: "Gizli Kontrol Odası", chapter: 3,
            rows: [
                "......................................................................................",
                "......................................................................................",
                "......................................................................................",
                "......................................................................................",
                "...................*..................................................................",
                "..................o..o...o.....o......................................................",
                ".................======.====..====..................o..o..o...........................",
                "..................................................#########..............o^o..........",
                "........o.^.o.....................................#########............######.........",
                "..P...o######........................^^o..o..S....#########...o.xo.^o..######.....G...",
                "######################################################################################",
                "######################################################################################"
            ],
            movers: [
                YumakMoverSpec(x: 15, y: 9, width: 2, axis: .vertical, distance: 4, speed: 92)
            ]
        ),
        YumakLevelSpec(
            name: "Büyük Makine Kaçışı", chapter: 3,
            rows: [
                "...............................................................................................",
                "...............................................................................................",
                "...............................................................................................",
                "...............................................................................................",
                ".................*.............................................................................",
                "..............o..o..o..........................................................................",
                ".............########..............o.....o.....o...............................................",
                ".............########............=====..====..====................................o.o..........",
                ".............########...........................................................######.........",
                "..P...o.S....########................................^^o..o..............ox..o..######.....G...",
                "#######################.......################################........#########################",
                "#######################.......################################........#########################"
            ],
            glide: true
        ),
        YumakLevelSpec(
            name: "Dişli Sırası", chapter: 3,
            rows: [
                "..........................................................................",
                "..........................................................................",
                "..........................................................................",
                "..........................................................................",
                "..........................................................................",
                "..........................*...............................................",
                "..........................................................................",
                ".........................o..eo..............................o.^o..........",
                ".........o.o............######.............o.eo...........#######.........",
                "..P...o######...^^o..o..######..o.xo.xo..######..o.e.oe...#######.....G...",
                "##########################################################################",
                "##########################################################################"
            ]
        ),
        YumakLevelSpec(
            name: "Dişli Rüzgârı", chapter: 3,
            rows: [
                "..............................................................................................",
                "..............................................................................................",
                "..............................................................................................",
                "..............................................................................................",
                "..............................................................................................",
                "................*...................................o..eo...o.....o...........................",
                "...................................................=======.====..====.........................",
                "..........o.....o.....o..........................................................o^o..........",
                ".........====..====..====......................................................######.........",
                "..P...o.................................^^o..o..........................ox..o..######.....G...",
                "###########################..........#########################################################",
                "###########################..........#########################################################"
            ],
            movers: [
                YumakMoverSpec(x: 27, y: 9, width: 4, axis: .horizontal, distance: 6, speed: 112),
                YumakMoverSpec(x: 49, y: 9, width: 2, axis: .vertical, distance: 4, speed: 92)
            ]
        ),
        YumakLevelSpec(
            name: "Gölge Dişlisi", chapter: 3,
            rows: [
                "...........................................................................................",
                "...........................................................................................",
                "...........................................................................................",
                "...........................................................................................",
                ".....................hj.h..........*.......................................................",
                ".................................o..eo...o.....o...........................................",
                "................................=======.====..====........o..o..o..........................",
                ".........................................................########.............o^o..........",
                ".........................................................########...........######.........",
                "..P...o..^^o..o.....................................S....########..o.xo.xo..######.....G...",
                "##################..........###############################################################",
                "##################..........###############################################################"
            ],
            movers: [
                YumakMoverSpec(x: 18, y: 9, width: 4, axis: .horizontal, distance: 6, speed: 112),
                YumakMoverSpec(x: 30, y: 9, width: 2, axis: .vertical, distance: 4, speed: 92)
            ],
            trial: true
        ),
        YumakLevelSpec(
            name: "Dişli Geçidi", chapter: 3,
            rows: [
                ".........................................................................................",
                ".........................................................................................",
                ".........................................................................................",
                ".........................................................................................",
                "...............................*.........................................................",
                "..............................o..o...o.....o.............................................",
                ".............................======.====..====.........o..o..o...........................",
                ".....................................................#########..............o^o..........",
                ".....................................................#########............######.........",
                "..P...o..........o.^^o..o.......................S....#########...o.xo.xo..######.....G...",
                "#######.........#########################################################################",
                "#######.........#########################################################################"
            ],
            movers: [
                YumakMoverSpec(x: 7, y: 9, width: 4, axis: .horizontal, distance: 5, speed: 112),
                YumakMoverSpec(x: 27, y: 9, width: 2, axis: .vertical, distance: 4, speed: 92)
            ]
        ),
        YumakLevelSpec(
            name: "Gölge Koridoru", chapter: 3,
            rows: [
                ".......................................................................................",
                ".......................................................................................",
                ".......................................................................................",
                ".......................................................................................",
                ".......................................................................................",
                "...................................................................*...................",
                ".......................................................................................",
                "............................................o.eo.............o.....o...................",
                ".........o.o..............................######............====..====.................",
                "..P...o######...^^o..o..o.xo.xo..o.e.oe...######...^^o..o................ox.^o.....G...",
                "#######################################################################################",
                "#######################################################################################"
            ]
        ),
        YumakLevelSpec(
            name: "Atölye Robotu", chapter: 3,
            rows: [
                "..............................................",
                "..............................................",
                "..............................................",
                "..............................................",
                "....................*.........................",
                "................om.o..........................",
                "...............======.........................",
                "..............................................",
                "..............................................",
                "..P..o.m..S...........o.x..m.o...o.B...o..G...",
                "##############################################",
                "##############################################"
            ],
            boss: .sewingRobot
        ),
        // ---- World 5 - Büyük Sepet ----
        YumakLevelSpec(
            name: "Sepete Giden Yol", chapter: 4,
            rows: [
                "....................................................................................................",
                "....................................................................................................",
                "....................................................................................................",
                "....................................................................................................",
                "....................................................................................................",
                ".....................................o..o..o........................................................",
                "..............o..o..o....*..........#########.......................................................",
                ".............########...............#########..............o.....o.....o...............o.o..........",
                ".............########....o.^o.......#########.............====..====..====...........######.........",
                "..P...o.S....########..######..S....#########...^^o..o......................o.e.oe...######.....G...",
                "####################################################################################################",
                "####################################################################################################"
            ]
        ),
        YumakLevelSpec(
            name: "Balonların Şehri", chapter: 4,
            rows: [
                "............................................................................................................",
                "............................................................................................................",
                "............................................................................................................",
                "............................................................................................................",
                "............................................................................................................",
                ".................*.................o..o..o..................................................................",
                "..................................########....o.....o.....o.................................................",
                "...........o.....o......o.........########...====..====..====..................................o.o..........",
                ".........=====..====..=====.......########...................................................######.........",
                "..P...o......................S....########..................................^^o..o....oe..o..######.....G...",
                "###############################################################..........###################################",
                "###############################################################..........###################################"
            ],
            movers: [
                YumakMoverSpec(x: 63, y: 9, width: 4, axis: .horizontal, distance: 6, speed: 106)
            ]
        ),
        YumakLevelSpec(
            name: "Kayıp İplikler", chapter: 4,
            rows: [
                ".........................................................................................",
                ".........................................................................................",
                ".........................................................................................",
                ".........................................................................................",
                "......................................hj.h...............................................",
                "...............*.........................................................................",
                ".........................................................................................",
                ".........o.....o.....o......................................................o^o..........",
                "........====..====..====..................................................######.........",
                "..P...o....................^^o..o..............oo.e.oe....^^o..o...ox..o..######.....G...",
                "###################################..........############################################",
                "###################################..........############################################"
            ],
            movers: [
                YumakMoverSpec(x: 35, y: 9, width: 4, axis: .horizontal, distance: 6, speed: 114)
            ]
        ),
        YumakLevelSpec(
            name: "Son Büyük Kaçış", chapter: 4,
            rows: [
                "...................................................................................................",
                "...................................................................................................",
                "...................................................................................................",
                "...................................................................................................",
                "...................................*...............................................................",
                ".......................................................................o..o..o.....................",
                ".............................o.....o.....o............................########.....................",
                "...........................=====..====..====..........................########.....................",
                "..........o..o........................................................########.....................",
                "..P...o.######.................................ox..o.............S....########.................G...",
                "################........##############################.........#################.......############",
                "################........##############################.........#################.......############"
            ],
            glide: true
        ),
        YumakLevelSpec(
            name: "Kelebek Festivali", chapter: 4,
            rows: [
                ".........................................................................................",
                ".........................................................................................",
                ".........................................................................................",
                ".........................................................................................",
                ".........................................................................................",
                ".............................................*...........................................",
                ".........................................................................................",
                "......................................o......o.....o...............o.eo..................",
                "....................o.e.o............====..=====..====...........#######.................",
                "..P...oo.e.oe.o...#######..o.e.oe.......................o.e.oe...#######..o.e.o......G...",
                "#########################################################################################",
                "#########################################################################################"
            ]
        ),
        YumakLevelSpec(
            name: "Balon Geçidi", chapter: 4,
            rows: [
                ".......................................................................................",
                ".......................................................................................",
                ".......................................................................................",
                ".......................................................................................",
                "..........hj.h..........*..............................................................",
                ".......................o.eo...o.....o..................................................",
                "......................======.====..====................................................",
                ".............................................................o.....o......o^o..........",
                "............................................................====..====..######.........",
                "..P...o............o......................^^o..o..o.e.oe................######.....G...",
                "#######..........######################################################################",
                "#######..........######################################################################"
            ],
            movers: [
                YumakMoverSpec(x: 7, y: 9, width: 4, axis: .horizontal, distance: 6, speed: 114),
                YumakMoverSpec(x: 20, y: 9, width: 2, axis: .vertical, distance: 4, speed: 92)
            ]
        ),
        YumakLevelSpec(
            name: "Son Salıncak", chapter: 4,
            rows: [
                "............................................................................................",
                "............................................................................................",
                "............................................................................................",
                "............................................................................................",
                "...................hj.h.jh...........*....................h.jh..............................",
                "............................................................................................",
                "...................................o..o..o..................................................",
                ".................................##########....................................o^o..........",
                ".................................##########..................................######.........",
                "..P...o.^^o..o.............oS....##########...o.xo.xo..............oo.e.oe...######.....G...",
                "################.........##############################..........###########################",
                "################.........##############################..........###########################"
            ],
            movers: [
                YumakMoverSpec(x: 16, y: 9, width: 4, axis: .horizontal, distance: 5, speed: 116),
                YumakMoverSpec(x: 55, y: 9, width: 4, axis: .horizontal, distance: 6, speed: 122)
            ],
            trial: true
        ),
        YumakLevelSpec(
            name: "Son Sıçrayış", chapter: 4,
            rows: [
                ".............................................................................................",
                ".............................................................................................",
                ".............................................................................................",
                ".............................................................................................",
                ".................*...........................................................................",
                "............................o..o..o..........................................................",
                "..............o..o.o.......########..........................o..o..o.........................",
                ".............#######.......########.........................########............o.o..........",
                ".............#######.......########..............o.^o.......########..........######.........",
                "..P...o.S....#######..S....########...^^o..o...######..S....########...ox..o..######.....G...",
                "#############################################################################################",
                "#############################################################################################"
            ]
        ),
        YumakLevelSpec(
            name: "Son Işık", chapter: 4,
            rows: [
                "..............................................................................................",
                "..............................................................................................",
                "..............................................................................................",
                "..............................................................................................",
                "...............................*..............................................................",
                ".........................o.....o..............................................................",
                "..............o..o..o...====..====............................................................",
                ".............########.........................................................................",
                ".............########.........................................................................",
                "..P...o.S....########..........................^^o..o...............oe..o.................G...",
                "####################################........############.........##########.......############",
                "####################################........############.........##########.......############"
            ],
            glide: true
        ),
        YumakLevelSpec(
            name: "Mırmır ile Final", chapter: 4,
            rows: [
                "................................................................................................",
                "................................................................................................",
                "................................................................................................",
                "................................................................................................",
                "...................hj.h.........*...............................................................",
                ".................................o.eo...o.......................................................",
                "...............................=======.====.........o..o..o.....................................",
                "..................................................##########.......................o^o..........",
                "..................................................##########.....................######.........",
                "..P...o.^^o..o..............o................S....##########...o.e.oe...o.xo.^o..######.....G...",
                "################..........######################################################################",
                "################..........######################################################################"
            ],
            movers: [
                YumakMoverSpec(x: 16, y: 9, width: 4, axis: .horizontal, distance: 6, speed: 114),
                YumakMoverSpec(x: 29, y: 9, width: 2, axis: .vertical, distance: 4, speed: 92)
            ]
        ),
    ]
}

// MARK: - Progress

private enum YumakChallenge: Int, CaseIterable {
    case finish = 1
    case allYarn = 2
    case clean = 4
    case enemies = 8
    case chase = 16
    case swing = 32
    case glide = 64
    case rush = 128

    var title: String {
        switch self {
        case .finish: return "Dokuma sepetine ulaş"
        case .allYarn: return "Tüm yünleri topla"
        case .clean: return "Hiç düşmeden bitir"
        case .enemies: return "İsteğe bağlı: yün sargılarını çöz"
        case .chase: return "İp fırtınasına yakalanmadan kaç"
        case .swing: return "İsteğe bağlı: salıncak halkasını kullan"
        case .glide: return "İsteğe bağlı: paraşütle süzül"
        case .rush: return "İp Gücü açıkken 3 yün topla"
        }
    }

    var short: String {
        switch self {
        case .finish: return "BİTİŞ"
        case .allYarn: return "YÜN"
        case .clean: return "TEMİZ"
        case .enemies: return "KELEBEK"
        case .chase: return "KAÇIŞ"
        case .swing: return "SALINÇAK"
        case .glide: return "PARAŞÜT"
        case .rush: return "İP USTASI"
        }
    }

    var symbol: String {
        switch self {
        case .finish: return "circle.dashed"
        case .allYarn: return "circle.hexagongrid.fill"
        case .clean: return "checkmark.seal.fill"
        case .enemies: return "sparkles"
        case .chase: return "tornado"
        case .swing: return "link"
        case .glide: return "wind"
        case .rush: return "bolt.fill"
        }
    }
}

private enum YumakDailyGoal {
    case allYarn
    case clean

    var title: String {
        switch self {
        case .allYarn: return "Tüm yünleri topla"
        case .clean: return "Hiç düşmeden bitir"
        }
    }

    var symbol: String {
        switch self {
        case .allYarn: return "circle.hexagongrid.fill"
        case .clean: return "checkmark.seal.fill"
        }
    }

    var challenge: YumakChallenge {
        switch self {
        case .allYarn: return .allYarn
        case .clean: return .clean
        }
    }
}

/// Seven bespoke daily-exclusive stages — one for each day of the week.
/// They never appear on the campaign board and are not stored in
/// YumakProgress; each stage is paired with its daily dream rule so
/// "Günün Oyunu" always feels like its own mode.
private enum YumakDailyLevels {
    static let dreams: [YumakDreamModifier] = [.floaty, .doubleJump, .magnet, .goldRush, .floaty, .doubleJump, .goldRush]

    static let all: [YumakLevelSpec] = [
        // Daily stage 1 — floaty
        YumakLevelSpec(
            name: "Bulut Bahçesi", chapter: 4,
            rows: [
                "....................................................................................................",
                "....................................................................................................",
                "....................................................................................................",
                "....................................................................................................",
                "...............*....................................................................................",
                ".................................................................................o..o..o............",
                "..............o..o.o....o.....o.....o...........................................########............",
                ".............#######...====..====..====.............o.....o.....o.....o.........########............",
                ".............#######...............................====..====..====..====.......########............",
                "..P...o.S....#######....................oo.e.oe............................S....########........G...",
                "####################################################################################################",
                "####################################################################################################"
            ]
        ),
        // Daily stage 2 — doubleJump
        YumakLevelSpec(
            name: "İkiz Kuleler", chapter: 3,
            rows: [
                "......................................................................................",
                "......................................................................................",
                "......................................................................................",
                "......................................................................................",
                "....................*.................................................................",
                "..................o.e.o...............................................................",
                ".................=======............................................o..o.o............",
                ".........o.o................o.....o.....o..............o.o^o.......#######............",
                "........#####..............====..====..====...........######.......#######............",
                "..P...o.#####...............................oo.xo..o..######..S....#######........G...",
                "######################################################################################",
                "######################################################################################"
            ],
            movers: [
                YumakMoverSpec(x: 15, y: 9, width: 2, axis: .vertical, distance: 4, speed: 92)
            ]
        ),
        // Daily stage 3 — magnet
        YumakLevelSpec(
            name: "Mıknatıs Çarşısı", chapter: 1,
            rows: [
                "...............................................................................................",
                "...............................................................................................",
                "...............................................................................................",
                "...............................................................................................",
                "...............................................................................................",
                "......................................*........................................................",
                "...............................................................................................",
                "................................o.....o.....o..................................................",
                "...............................====..====..====............o.o.o...............................",
                "..P...oo.^^o..o..............o...................o.xo.^o.o######............o.o.e.o........G...",
                "##################..........######################################.........####################",
                "##################..........######################################.........####################"
            ],
            movers: [
                YumakMoverSpec(x: 18, y: 9, width: 4, axis: .horizontal, distance: 6, speed: 108),
                YumakMoverSpec(x: 66, y: 9, width: 4, axis: .horizontal, distance: 5, speed: 104)
            ]
        ),
        // Daily stage 4 — goldRush
        YumakLevelSpec(
            name: "Altın Çilek Avı", chapter: 0,
            rows: [
                "......................................................................................................",
                "......................................................................................................",
                "......................................................................................................",
                "......................................................................................................",
                "..........................................................*...........................................",
                ".......................................................o.o.o.o........................................",
                "......................o.o.o.o.........................#########.......................................",
                ".....................########.............o.oeo.......#########....o.....o.....o......................",
                ".........o.o.o.......########............######.......#########...====..====..====....................",
                "..P...oo######.oS....########.o.^^o.o.o..######.oS....#########.....................o.e.oe........G...",
                "######################################################################################################",
                "######################################################################################################"
            ]
        ),
        // Daily stage 5 — floaty
        YumakLevelSpec(
            name: "Fener Yolu", chapter: 2,
            rows: [
                ".........................................................................................",
                ".........................................................................................",
                ".........................................................................................",
                ".........................................................................................",
                "...........hj.h..............*...........................................................",
                "..........................o..o..o...............o.eo...o.....o...........................",
                ".........................########..............======.====..====.........................",
                ".........................########...........................................o^o..........",
                ".........................########.........................................######.........",
                "..P...o............oS....########...^^o..o.........................ox..o..######.....G...",
                "########..........#######################################################################",
                "########..........#######################################################################"
            ],
            movers: [
                YumakMoverSpec(x: 8, y: 9, width: 4, axis: .horizontal, distance: 6, speed: 110),
                YumakMoverSpec(x: 45, y: 9, width: 2, axis: .vertical, distance: 4, speed: 92)
            ]
        ),
        // Daily stage 6 — doubleJump
        YumakLevelSpec(
            name: "Kurdele Tepesi", chapter: 1,
            rows: [
                ".......................................................................................................",
                ".......................................................................................................",
                ".......................................................................................................",
                ".......................................................................................................",
                ".......................................................................................................",
                ".......................................................................................................",
                "..........*................................o..o..o..o.....o.....o......................................",
                "...................o.....o......o.........########.====..====..====.......................o.o..........",
                ".........o.o^o...=====..====..=====.......########......................................######.........",
                "..P...oo######.......................S....########...................o.e.oe....^^o..o...######.....G...",
                "#######################################################################################################",
                "#######################################################################################################"
            ]
        ),
        // Daily stage 7 — goldRush
        YumakLevelSpec(
            name: "Yıldız Yağmuru", chapter: 4,
            rows: [
                "...................................................................................................",
                "...................................................................................................",
                "...................................................................................................",
                "...................................................................................................",
                ".................*.................................................................................",
                "..............o..o..o..............................................................................",
                ".............########............................................o..o..o...........................",
                ".............########....o.....o.....o..........................########..............o.o..........",
                ".............########...====..====..====............o.oeo.......########............######.........",
                "..P...ooS....########.o..................oo.xo..o..######.oS....########...^^o..o...######.....G...",
                "###################################################################################################",
                "###################################################################################################"
            ]
        )
    ]
}

private enum YumakExtraMode: String {
    case chill
    case speed

    var title: String {
        switch self {
        case .chill: return "Sakin Tur"
        case .speed: return "Hızlı Tur"
        }
    }

    var subtitle: String {
        switch self {
        case .chill: return "Tuzaklar zararsız"
        case .speed: return "Hedef süreye karşı"
        }
    }

    var symbol: String {
        switch self {
        case .chill: return "leaf.fill"
        case .speed: return "stopwatch.fill"
        }
    }
}

private enum YumakDreamModifier: Int, CaseIterable {
    case floaty
    case doubleJump
    case magnet
    case goldRush

    var title: String {
        switch self {
        case .floaty: return "Hafif Yün"
        case .doubleJump: return "Çift İp"
        case .magnet: return "Yün Mıknatısı"
        case .goldRush: return "Altın İp"
        }
    }

    var detail: String {
        switch self {
        case .floaty: return "Daha hafif yerçekimi, daha yüksek zıplama."
        case .doubleJump: return "Havada bir kez daha zıplayabilirsin."
        case .magnet: return "Yünler daha uzaktan toplanır."
        case .goldRush: return "Her yün İp Gücü'nü doldurur."
        }
    }

    var symbol: String {
        switch self {
        case .floaty: return "leaf.fill"
        case .doubleJump: return "arrow.up.arrow.down"
        case .magnet: return "circle.hexagongrid.fill"
        case .goldRush: return "bolt.fill"
        }
    }
}


private struct YumakRunResult {
    let level: Int
    let yarn: Int
    let yarnTotal: Int
    let falls: Int
    let seconds: Double
    let foundButton: Bool
    let enemiesDefeated: Int
    let enemyTotal: Int
    let chaseCleared: Bool
    let usedSwing: Bool
    let usedGlide: Bool
    let maxCombo: Int
    let bestRushChain: Int
}

private struct YumakScorePart: Identifiable {
    let id: String
    let title: String
    let symbol: String
    let points: Int
    let maximum: Int
}

private final class YumakProgress: ObservableObject {
    private struct Snapshot: Codable {
        var completed: Set<Int>
        var yarn: [Int: Int]
        var challenges: [Int: Int]
        var buttons: Set<Int>?
        var bestTimes: [Int: Double]?
        var speedSeals: Set<Int>?
        var bestScores: [Int: Int]?
        var levelCount: Int?
        var scoreModel: Int?
    }

    @Published private(set) var completed: Set<Int> = []
    @Published private(set) var yarn: [Int: Int] = [:]
    @Published private(set) var challenges: [Int: Int] = [:]
    @Published private(set) var buttons: Set<Int> = []
    @Published private(set) var bestTimes: [Int: Double] = [:]
    @Published private(set) var speedSeals: Set<Int> = []
    @Published private(set) var bestScores: [Int: Int] = [:]

    private let defaults = UserDefaults.standard
    private let key = "yumak.progress.v2"
    private let scoreModel = 2

    init() {
        if let data = defaults.data(forKey: key),
           let stored = try? JSONDecoder().decode(Snapshot.self, from: data) {
            let snapshot = migratedSnapshot(stored)
            completed = snapshot.completed
            yarn = snapshot.yarn
            challenges = snapshot.challenges
            buttons = snapshot.buttons ?? []
            bestTimes = snapshot.bestTimes ?? [:]
            speedSeals = snapshot.speedSeals ?? []
            bestScores = snapshot.bestScores ?? [:]

            // The optional glide/swing bonuses were removed from the score
            // model. Old records are not comparable with the new maximum, so
            // reset only the score records once; stars, times and crowns stay.
            if (stored.scoreModel ?? 1) < scoreModel {
                bestScores = [:]
                save()
            } else if stored.levelCount != snapshot.levelCount {
                save()
            }
            return
        }

        // Keep the little progress made in the old three-level build.
        let legacy = defaults.integer(forKey: "yumak.unlockedLevel")
        if legacy > 0 {
            for index in 0..<min(legacy, YumakLevels.all.count) {
                completed.insert(index)
                challenges[index] = YumakChallenge.finish.rawValue
            }
            save()
        }
    }

    var rows: Int { completed.count }
    var totalRows: Int { YumakLevels.all.count }
    var totalYarn: Int { yarn.values.reduce(0, +) }
    var buttonCount: Int { buttons.count }
    var totalButtons: Int { YumakLevels.all.reduce(0) { $0 + ($1.hasSecret ? 1 : 0) } }
    var speedSealCount: Int { speedSeals.count }
    var chaseMedalCount: Int {
        (0..<totalRows).filter { has(level: $0, challenge: .chase) }.count
    }
    var totalChaseLevels: Int { YumakLevels.all.filter { $0.hasChase }.count }
    var trialClearedCount: Int {
        (0..<totalRows).filter { YumakLevels.all[$0].trial && completed.contains($0) }.count
    }
    var totalTrialLevels: Int { YumakLevels.all.filter { $0.trial }.count }
    var nextTrialIndex: Int? {
        (0..<totalRows).first {
            YumakLevels.all[$0].trial
                && !completed.contains($0)
                && $0 <= unlockedIndex
        }
    }

    func bestTime(for level: Int) -> Double? {
        bestTimes[level]
    }

    func hasSpeedSeal(_ level: Int) -> Bool {
        speedSeals.contains(level)
    }

    func bestScore(for level: Int) -> Int {
        bestScores[level] ?? 0
    }

    var totalScore: Int {
        bestScores.values.reduce(0, +)
    }

    @discardableResult
    func recordScore(level: Int, points: Int) -> Bool {
        guard points > bestScore(for: level) else { return false }
        bestScores[level] = points
        save()
        return true
    }

    func speedTarget(for level: Int) -> Double {
        45.0 + Double(level / yumakLevelsPerChapter) * 5.0
    }

    var unlockedIndex: Int {
        if UserDefaults.standard.bool(forKey: "yumak.qaUnlockAll") {
            return YumakLevels.all.count - 1
        }
        let highestCompleted = completed.max() ?? -1
        var firstIncomplete = YumakLevels.all.count - 1
        for index in 0..<YumakLevels.all.count
        where !completed.contains(index) && !YumakLevels.all[index].trial {
            firstIncomplete = index
            break
        }
        return min(
            YumakLevels.all.count - 1,
            max(highestCompleted + 1, firstIncomplete)
        )
    }

    func isCompleted(_ level: Int) -> Bool { completed.contains(level) }
    func hasButton(_ level: Int) -> Bool { buttons.contains(level) }

    func foundSecret(level: Int) {
        guard buttons.insert(level).inserted else { return }
        save()
    }

    func mask(level: Int) -> Int { challenges[level] ?? 0 }

    func has(level: Int, challenge: YumakChallenge) -> Bool {
        mask(level: level) & challenge.rawValue != 0
    }

    func completedCount(chapter: Int) -> Int {
        let start = chapter * yumakLevelsPerChapter
        let range = start..<min(start + yumakLevelsPerChapter, YumakLevels.all.count)
        return range.filter { completed.contains($0) }.count
    }

    func stars(for level: Int) -> Int {
        guard isCompleted(level) else { return 0 }
        let allYarn = has(level: level, challenge: .allYarn)
        let clean = has(level: level, challenge: .clean)
        if allYarn && clean { return 3 }
        if allYarn || clean { return 2 }
        return 1
    }

    var earnedStars: Int {
        (0..<totalRows).reduce(0) { $0 + stars(for: $1) }
    }

    var totalStars: Int {
        totalRows * 3
    }

    @discardableResult
    func record(_ result: YumakRunResult) -> Bool {
        let wasComplete = completed.contains(result.level)
        completed.insert(result.level)
        yarn[result.level] = max(yarn[result.level] ?? 0, result.yarn)

        var value = mask(level: result.level) | YumakChallenge.finish.rawValue
        if result.yarn >= result.yarnTotal {
            value |= YumakChallenge.allYarn.rawValue
        }
        if result.falls == 0 {
            value |= YumakChallenge.clean.rawValue
        }
        if result.enemyTotal > 0, result.enemiesDefeated >= result.enemyTotal {
            value |= YumakChallenge.enemies.rawValue
        }
        if result.chaseCleared {
            value |= YumakChallenge.chase.rawValue
        }
        if result.usedSwing {
            value |= YumakChallenge.swing.rawValue
        }
        if result.usedGlide {
            value |= YumakChallenge.glide.rawValue
        }
        if result.bestRushChain >= 3 {
            value |= YumakChallenge.rush.rawValue
        }
        challenges[result.level] = value
        if result.foundButton {
            buttons.insert(result.level)
        }
        bestTimes[result.level] = min(bestTimes[result.level] ?? .greatestFiniteMagnitude, result.seconds)
        if result.seconds <= speedTarget(for: result.level) {
            speedSeals.insert(result.level)
        }
        save()
        return !wasComplete
    }

    private func save() {
        let snapshot = Snapshot(
            completed: completed,
            yarn: yarn,
            challenges: challenges,
            buttons: buttons,
            bestTimes: bestTimes,
            speedSeals: speedSeals,
            bestScores: bestScores,
            levelCount: YumakLevels.all.count,
            scoreModel: scoreModel
        )
        if let data = try? JSONEncoder().encode(snapshot) {
            defaults.set(data, forKey: key)
        }
    }

    private func migratedSnapshot(_ stored: Snapshot) -> Snapshot {
        let newCount = YumakLevels.all.count
        let oldCount = stored.levelCount ?? 24
        if oldCount == newCount { return stored }

        // Keep the old five-stage campaign intact when the chase levels are
        // inserted before each boss: stage 4 used to be the boss/finale and is
        // now stage 5.
        func mapped(_ index: Int) -> Int {
            if oldCount == 25, newCount == 30 {
                let chapter = index / 5
                let stage = index % 5
                return min(newCount - 1, chapter * 6 + (stage == 4 ? 5 : stage))
            }
            if oldCount == 30, newCount == 40 {
                let chapter = index / 6
                let stage = index % 6
                let newStage = stage < 4 ? stage : (stage == 4 ? 6 : 7)
                return min(newCount - 1, chapter * 8 + newStage)
            }
            if oldCount == 25, newCount == 40 {
                let chapter = index / 5
                let stage = index % 5
                return min(newCount - 1, chapter * 8 + (stage < 4 ? stage : 7))
            }
            if oldCount == 40, newCount == 50 {
                let chapter = index / 8
                let stage = index % 8
                let newStage: Int
                switch stage {
                case 0...4: newStage = stage
                case 5: newStage = 6
                case 6: newStage = 7
                default: newStage = 9
                }
                return min(newCount - 1, chapter * 10 + newStage)
            }
            guard newCount > 1, oldCount > 1 else { return 0 }
            let position = Double(index) * Double(newCount - 1) / Double(oldCount - 1)
            return min(newCount - 1, max(0, Int(position.rounded())))
        }

        var snapshot = stored
        snapshot.completed = Set(stored.completed.map(mapped))

        var yarn: [Int: Int] = [:]
        for (level, value) in stored.yarn {
            let target = mapped(level)
            yarn[target] = max(yarn[target] ?? 0, value)
        }
        snapshot.yarn = yarn

        var challenges: [Int: Int] = [:]
        for (level, value) in stored.challenges {
            let target = mapped(level)
            challenges[target] = (challenges[target] ?? 0) | value
        }
        snapshot.challenges = challenges

        snapshot.buttons = Set((stored.buttons ?? []).map(mapped))

        var bestTimes: [Int: Double] = [:]
        for (level, value) in stored.bestTimes ?? [:] {
            let target = mapped(level)
            bestTimes[target] = min(bestTimes[target] ?? .greatestFiniteMagnitude, value)
        }
        snapshot.bestTimes = bestTimes

        snapshot.speedSeals = Set((stored.speedSeals ?? []).map(mapped))
        var bestScores: [Int: Int] = [:]
        for (level, value) in stored.bestScores ?? [:] {
            let target = mapped(level)
            bestScores[target] = max(bestScores[target] ?? 0, value)
        }
        snapshot.bestScores = bestScores
        snapshot.levelCount = newCount
        return snapshot
    }
}

// MARK: - Story

private struct YumakStoryScene: Identifiable {
    let id: Int
    let kicker: String
    let title: String
    let body: String
    let art: YumakStoryArtKind
    let accent: Color
}

private enum YumakStoryArtKind {
    case atelier
    case chaos
    case waking
    case chase
    case worlds
}

private enum YumakStory {
    static let scenes: [YumakStoryScene] = [
        YumakStoryScene(
            id: 0,
            kicker: "YÜN ATÖLYESİ",
            title: "Mor atkı",
            body: "Renkli kumaşlar, dev makaralar ve yumuşacık ipliklerle dolu bir odada yaramaz kedi Mırmır yaşardı. En değerli hazinesi, mor örgü atkısıydı.",
            art: .atelier,
            accent: YumakPalette.gold
        ),
        YumakStoryScene(
            id: 1,
            kicker: "BÜYÜK KARMAŞA",
            title: "Atkı parçalandı",
            body: "Bir gün raflar sarsıldı; makaralar devrildi, iplikler birbirine karıştı. Mırmır’ın atkısı parçalanıp odanın dört bir yanına dağıldı.",
            art: .chaos,
            accent: YumakPalette.lavender
        ),
        YumakStoryScene(
            id: 2,
            kicker: "UYANAN YUMAK",
            title: "İlk iplik",
            body: "Rafta uyuyan küçük pembe yumak uyandı. Renkli iplikleri görünce merakla yuvarlanmaya başladı; her iplik gövdesine yeni bir yün olarak sarıldı.",
            art: .waking,
            accent: YumakPalette.mint
        ),
        YumakStoryScene(
            id: 3,
            kicker: "YANLIŞ ANLAMA",
            title: "Peşindeki kedi",
            body: "Mırmır atkısının kaybolduğunu fark etti. İplikleri toplayan Yumak’ı görünce onu hırsız sandı ve peşine düştü. Yumak’ın kaçacak çok yolu vardı.",
            art: .chase,
            accent: YumakPalette.lavender
        ),
        YumakStoryScene(
            id: 4,
            kicker: "BEŞ DÜNYA",
            title: "Kayıp atkının izinde",
            body: "Yolculuk ilerledikçe Yumak, ipliklerin sıradan yünler olmadığını anladı. Her parça kayıp atkının bir bölümüydü. Beş dünyaya yayılan macera ve saklı gerçek, ilk düğümde başlıyor.",
            art: .worlds,
            accent: YumakPalette.gold
        )
    ]
}

private struct YumakStoryIntro: View {
    let onFinish: () -> Void

    @State private var sceneIndex = 0
    @State private var reveal = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var safeInsets: UIEdgeInsets {
        let window = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }
        return window?.safeAreaInsets ?? .zero
    }

    private var scenes: [YumakStoryScene] { YumakStory.scenes }
    private var scene: YumakStoryScene { scenes[min(sceneIndex, scenes.count - 1)] }
    private var isLastScene: Bool { sceneIndex >= scenes.count - 1 }

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            let compact = size.height < 420
            let verticalSafe = max(safeInsets.top, safeInsets.bottom)
            let horizontal = max(44, size.width * 0.055)
                + max(safeInsets.left, safeInsets.right)
            let panelWidth = min(size.width * 0.34, compact ? 286 : 366)
            let artHeight = max(170, size.height - (compact ? 84 : 108) - verticalSafe)

            ZStack {
                YumakStoryBackdrop(accent: scene.accent, number: sceneIndex + 1)

                VStack(spacing: compact ? 7 : 11) {
                    topBar(compact: compact)

                    HStack(alignment: .top, spacing: compact ? 13 : 20) {
                        YumakStoryArt(kind: scene.art, accent: scene.accent)
                            .id(scene.id)
                            .transition(.opacity.combined(with: .scale(scale: 0.985)))
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .clipShape(RoundedRectangle(cornerRadius: compact ? 20 : 26, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: compact ? 20 : 26, style: .continuous)
                                    .strokeBorder(Color.white.opacity(0.14), lineWidth: 1)
                                    .allowsHitTesting(false)
                            )
                            .shadow(color: .black.opacity(0.34), radius: 24, y: 14)
                            .onTapGesture {
                                advance()
                            }
                            .accessibilityAddTraits(.isButton)
                            .accessibilityLabel("Hikâye resmi. Devam etmek için dokun.")

                        narrativePanel(compact: compact)
                            .id(sceneIndex)
                            .transition(.opacity.combined(with: .move(edge: .trailing)))
                            .frame(width: panelWidth)
                            .frame(maxHeight: .infinity)
                    }
                    .frame(height: artHeight)

                    progressLine(compact: compact)
                }
                .padding(.horizontal, horizontal)
                .padding(.vertical, (compact ? 10 : 16) + verticalSafe)
                .opacity(reveal ? 1 : 0)
            }
            .onAppear {
                guard !reduceMotion else {
                    reveal = true
                    return
                }
                withAnimation(.easeOut(duration: 0.7)) {
                    reveal = true
                }
            }
        }
    }

    private func topBar(compact: Bool) -> some View {
        HStack(spacing: compact ? 8 : 11) {
            Image("BrandMark")
                .resizable()
                .scaledToFit()
                .frame(width: compact ? 26 : 32, height: compact ? 26 : 32)
                .clipShape(RoundedRectangle(cornerRadius: compact ? 6 : 8, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: compact ? 6 : 8, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
                )

            VStack(alignment: .leading, spacing: 0) {
                Text("Mırmır'ın atkısı")
                    .font(.system(size: compact ? 12 : 14, weight: .heavy, design: .rounded))
                    .foregroundColor(YumakPalette.paper)
                Text("Hikâye")
                    .font(.system(size: compact ? 10 : 11, weight: .bold, design: .rounded))
                    .foregroundColor(YumakPalette.gold.opacity(0.9))
            }

            Spacer(minLength: 8)

            HStack(spacing: 5) {
                ForEach(0..<scenes.count, id: \.self) { index in
                    Capsule()
                        .fill(index == sceneIndex
                              ? YumakPalette.gold
                              : Color.white.opacity(index < sceneIndex ? 0.42 : 0.16))
                        .frame(width: index == sceneIndex ? 20 : 6, height: 5)
                        .animation(reduceMotion ? nil : .easeInOut(duration: 0.3), value: sceneIndex)
                }
            }

            Button {
                finish()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "forward.end.fill")
                        .font(.system(size: compact ? 7 : 8, weight: .bold))
                    Text("Atla")
                }
                .font(.system(size: compact ? 10.5 : 11.5, weight: .bold, design: .rounded))
                .foregroundColor(YumakPalette.paper.opacity(0.86))
                .padding(.horizontal, compact ? 12 : 14)
                .frame(minHeight: compact ? 38 : 42)
                .background(Capsule().fill(Color.white.opacity(0.08)))
                .overlay(Capsule().stroke(Color.white.opacity(0.14), lineWidth: 1))
            }
            .buttonStyle(.plain)
            .accessibilityHint("Hikâyeyi atlayıp ana menüye döner.")
        }
    }

    private func narrativePanel(compact: Bool) -> some View {
        VStack(alignment: .leading, spacing: compact ? 7 : 10) {
            HStack(spacing: 8) {
                Text(scene.kicker)
                    .font(.system(size: compact ? 9.5 : 10.5, weight: .heavy, design: .rounded))
                    .foregroundColor(scene.accent)
                Spacer(minLength: 4)
                Text("\(sceneIndex + 1) / \(scenes.count)")
                    .font(.system(size: compact ? 9.5 : 10.5, weight: .bold, design: .monospaced))
                    .foregroundColor(YumakPalette.paper.opacity(0.58))
            }

            Text(scene.title)
                .font(.system(size: compact ? 22 : 29, weight: .bold, design: .serif))
                .foregroundColor(YumakPalette.paper)
                .lineLimit(2)
                .minimumScaleFactor(0.72)
                .fixedSize(horizontal: false, vertical: true)

            Text(scene.body)
                .font(.system(size: compact ? 11 : 13.5, weight: .medium, design: .rounded))
                .foregroundColor(YumakPalette.paper.opacity(0.78))
                .lineSpacing(compact ? 2 : 3)
                .fixedSize(horizontal: false, vertical: true)

            chapterTrail(compact: compact)

            Spacer(minLength: 4)

            HStack(spacing: 7) {
                Button {
                    goBack()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: compact ? 11 : 12, weight: .black))
                        .foregroundColor(YumakPalette.paper.opacity(sceneIndex > 0 ? 0.86 : 0.22))
                        .frame(width: compact ? 38 : 42, height: compact ? 38 : 42)
                        .background(Circle().fill(Color.white.opacity(sceneIndex > 0 ? 0.08 : 0.03)))
                        .overlay(Circle().stroke(Color.white.opacity(sceneIndex > 0 ? 0.14 : 0.06), lineWidth: 1))
                }
                .buttonStyle(.plain)
                .disabled(sceneIndex == 0)
                .accessibilityLabel("Önceki hikâye sahnesi")

                Button {
                    if isLastScene {
                        finish()
                    } else {
                        advance()
                    }
                } label: {
                    HStack(spacing: 6) {
                        Text(isLastScene ? "Yolculuğa başla" : "Devam")
                        Image(systemName: isLastScene ? "play.fill" : "arrow.right")
                            .font(.system(size: compact ? 8 : 9, weight: .black))
                    }
                    .font(.system(size: compact ? 11 : 12.5, weight: .heavy, design: .rounded))
                    .foregroundColor(YumakPalette.ink)
                    .padding(.horizontal, compact ? 12 : 15)
                    .frame(maxWidth: .infinity, minHeight: compact ? 38 : 42)
                    .background(
                        Capsule().fill(
                            LinearGradient(
                                colors: [YumakPalette.gold, Color(red: 0.99, green: 0.87, blue: 0.58)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    )
                    .overlay(Capsule().stroke(Color.white.opacity(0.32), lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(compact ? 12 : 16)
        .background(
            RoundedRectangle(cornerRadius: compact ? 20 : 26, style: .continuous)
                .fill(Color.white.opacity(0.065))
        )
        .overlay(
            RoundedRectangle(cornerRadius: compact ? 20 : 26, style: .continuous)
                .strokeBorder(Color.white.opacity(0.11), lineWidth: 1)
        )
    }

    private func chapterTrail(compact: Bool) -> some View {
        HStack(spacing: compact ? 5 : 7) {
            ForEach(Array(YumakChapter.allCases.enumerated()), id: \.offset) { item in
                let index = item.offset
                let chapter = item.element
                let active = index == min(sceneIndex, YumakChapter.allCases.count - 1)
                ZStack {
                    Circle()
                        .fill(active
                              ? Color(uiColor: chapter.accent).opacity(0.26)
                              : Color.white.opacity(0.05))
                    Circle()
                        .stroke(
                            active
                                ? Color(uiColor: chapter.accent).opacity(0.8)
                                : Color.white.opacity(0.12),
                            lineWidth: active ? 1.2 : 0.8
                        )
                    Image(systemName: chapter.symbol)
                        .font(.system(size: compact ? 8 : 9, weight: .bold))
                        .foregroundColor(active
                                         ? Color(uiColor: chapter.accent)
                                         : YumakPalette.paper.opacity(0.42))
                }
                .frame(width: compact ? 21 : 24, height: compact ? 21 : 24)
            }

            Text("5 dünya")
                .font(.system(size: compact ? 8.5 : 9, weight: .semibold, design: .rounded))
                .foregroundColor(YumakPalette.paper.opacity(0.48))
                .padding(.leading, 2)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Beş dünyalık hikâye haritası")
    }

    private func progressLine(compact: Bool) -> some View {
        HStack(spacing: compact ? 8 : 10) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.10))
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [YumakPalette.mint, YumakPalette.gold],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: geo.size.width * CGFloat(sceneIndex + 1) / CGFloat(scenes.count))
                }
            }
            .frame(height: compact ? 3 : 4)

            Text("Sahne \(sceneIndex + 1)/\(scenes.count)  •  Devam etmek için dokun")
                .font(.system(size: compact ? 9 : 10, weight: .semibold, design: .rounded))
                .foregroundColor(YumakPalette.paper.opacity(0.54))
                .lineLimit(1)
        }
    }

    private func advance() {
        guard !isLastScene else { return }
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.55)) {
            sceneIndex = min(sceneIndex + 1, scenes.count - 1)
        }
    }

    private func goBack() {
        guard sceneIndex > 0 else { return }
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.45)) {
            sceneIndex -= 1
        }
    }

    private func finish() {
        onFinish()
    }
}

private struct YumakStoryBackdrop: View {
    let accent: Color
    let number: Int
    @State private var drift = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.035, green: 0.11, blue: 0.13),
                        Color(red: 0.055, green: 0.17, blue: 0.19),
                        Color(red: 0.04, green: 0.10, blue: 0.14)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                Circle()
                    .fill(accent.opacity(0.24))
                    .frame(width: size.height * 0.90)
                    .blur(radius: size.height * 0.16)
                    .offset(x: size.width * 0.30, y: -size.height * 0.18)

                Circle()
                    .fill(YumakPalette.mint.opacity(0.10))
                    .frame(width: size.height * 0.72)
                    .blur(radius: size.height * 0.18)
                    .offset(x: -size.width * 0.36, y: size.height * 0.24)

                ForEach(0..<9, id: \.self) { index in
                    Capsule()
                        .fill(
                            index % 2 == 0
                                ? accent.opacity(0.10)
                                : YumakPalette.paper.opacity(0.045)
                        )
                        .frame(width: 1, height: size.height * (0.26 + CGFloat(index % 4) * 0.12))
                        .rotationEffect(.degrees(drift ? Double(index * 7 - 16) : Double(index * 7 - 24)))
                        .position(
                            x: size.width * (0.08 + CGFloat(index) * 0.105),
                            y: size.height * (0.42 + CGFloat(index % 3) * 0.16)
                        )
                }

                ForEach(0..<14, id: \.self) { index in
                    Circle()
                        .fill(index % 3 == 0
                              ? YumakPalette.gold.opacity(0.16)
                              : YumakPalette.paper.opacity(0.09))
                        .frame(width: CGFloat(2 + index % 3))
                        .position(
                            x: size.width * (0.06 + CGFloat((index * 37) % 88) / 100),
                            y: size.height * (0.16 + CGFloat((index * 53) % 68) / 100)
                        )
                        .offset(y: drift ? CGFloat(-8 - index % 5) : CGFloat(8 + index % 5))
                        .opacity(drift ? 0.9 : 0.45)
                }

                Text(String(format: "%02d", number))
                    .font(.system(size: min(size.width, size.height) * 0.42, weight: .black, design: .rounded))
                    .foregroundColor(YumakPalette.paper.opacity(0.045))
                    .position(x: size.width * 0.86, y: size.height * 0.44)
                    .allowsHitTesting(false)

                RadialGradient(
                    colors: [.clear, Color.black.opacity(0.35)],
                    center: .center,
                    startRadius: size.height * 0.20,
                    endRadius: size.width * 0.62
                )
            }
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeInOut(duration: 9).repeatForever(autoreverses: true)) {
                    drift = true
                }
            }
        }
        .ignoresSafeArea()
    }
}

private struct YumakStoryAtelierArt: View {
    let size: CGSize
    @State private var breathe = false

    var body: some View {
        let w = size.width
        let h = size.height
        let s = min(w, h)
        let spoolColors: [Color] = [
            YumakPalette.rose,
            YumakPalette.gold,
            YumakPalette.mint,
            YumakPalette.lavender
        ]

        ZStack {
            Group {
                LinearGradient(
                    colors: [
                        Color(red: 1.00, green: 0.94, blue: 0.83),
                        Color(red: 0.97, green: 0.84, blue: 0.73),
                        Color(red: 0.82, green: 0.91, blue: 0.84)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                Circle()
                    .fill(YumakPalette.gold.opacity(0.36))
                    .frame(width: s * 0.58)
                    .blur(radius: s * 0.10)
                    .position(x: w * 0.18, y: h * 0.28)

                ZStack {
                    RoundedRectangle(cornerRadius: s * 0.16, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 1.00, green: 0.97, blue: 0.87),
                                    Color(red: 0.72, green: 0.88, blue: 0.84)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: s * 0.16, style: .continuous)
                                .strokeBorder(YumakPalette.wood.opacity(0.55), lineWidth: max(1.4, s * 0.009))
                        )
                    Capsule()
                        .fill(YumakPalette.wood.opacity(0.46))
                        .frame(width: w * 0.23, height: max(1, s * 0.007))
                    Capsule()
                        .fill(YumakPalette.wood.opacity(0.46))
                        .frame(width: max(1, s * 0.007), height: h * 0.49)
                }
                .frame(width: w * 0.25, height: h * 0.53)
                .position(x: w * 0.15, y: h * 0.32)

                ForEach(0..<3, id: \.self) { row in
                    let shelfY = h * (0.23 + CGFloat(row) * 0.16)
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [YumakPalette.wood, YumakPalette.woodDark],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(width: w * 0.50, height: max(3, h * 0.018))
                        .position(x: w * 0.67, y: shelfY)

                    ForEach(0..<4, id: \.self) { column in
                        YumakStorySpool(
                            color: spoolColors[(row * 4 + column) % spoolColors.count],
                            size: s * 0.115
                        )
                        .rotationEffect(.degrees(breathe ? Double((row + column) % 3 - 1) * 1.6 : 0))
                        .position(
                            x: w * (0.49 + CGFloat(column) * 0.105),
                            y: shelfY - s * 0.083
                        )
                    }
                }

                ForEach(0..<4, id: \.self) { index in
                    YumakStoryButton(
                        color: spoolColors[(index + 1) % spoolColors.count],
                        size: s * 0.048
                    )
                    .position(
                        x: w * (0.54 + CGFloat(index) * 0.09),
                        y: h * (0.67 + CGFloat(index % 2) * 0.025)
                    )
                }

                Path { path in
                    path.move(to: CGPoint(x: w * 0.21, y: h * 0.02))
                    path.addQuadCurve(
                        to: CGPoint(x: w * 0.29, y: h * 0.20),
                        control: CGPoint(x: w * 0.18, y: h * 0.11)
                    )
                    path.move(to: CGPoint(x: w * 0.56, y: h * 0.02))
                    path.addQuadCurve(
                        to: CGPoint(x: w * 0.52, y: h * 0.18),
                        control: CGPoint(x: w * 0.58, y: h * 0.10)
                    )
                }
                .stroke(YumakPalette.rose.opacity(0.38), style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
            }

            Ellipse()
                .fill(YumakPalette.rose.opacity(0.24))
                .frame(width: w * 0.58, height: h * 0.14)
                .position(x: w * 0.36, y: h * 0.87)

            Capsule()
                .fill(YumakPalette.woodDark.opacity(0.82))
                .frame(width: w * 0.22, height: max(3, h * 0.018))
                .position(x: w * 0.115, y: h * 0.885)

            YumakMirmirCat(size: s * 0.43, wearsScarf: true)
                .position(x: w * 0.33, y: h * 0.69)

            YumakStoryYarnFace(size: s * 0.18, awake: false)
                .rotationEffect(.degrees(breathe ? 4 : -4))
                .position(x: w * 0.115, y: h * 0.795)

            ForEach(0..<7, id: \.self) { index in
                Image(systemName: "sparkle")
                    .font(.system(size: s * (index == 2 ? 0.030 : 0.020), weight: .bold))
                    .foregroundColor(index % 2 == 0 ? YumakPalette.gold : YumakPalette.paper)
                    .opacity(breathe ? 0.95 : 0.45)
                    .position(
                        x: w * (0.08 + CGFloat(index) * 0.13),
                        y: h * (0.10 + CGFloat(index % 3) * 0.12)
                    )
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 2.8).repeatForever(autoreverses: true)) {
                breathe = true
            }
        }
    }
}

private struct YumakStoryChaosArt: View {
    let size: CGSize
    @State private var tremble = false

    var body: some View {
        let w = size.width
        let h = size.height
        let s = min(w, h)
        let spoolPalette: [Color] = [
            YumakPalette.gold,
            YumakPalette.mint,
            YumakPalette.lavender,
            YumakPalette.rose
        ]

        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.23, green: 0.11, blue: 0.22),
                    Color(red: 0.36, green: 0.16, blue: 0.28),
                    Color(red: 0.12, green: 0.10, blue: 0.18)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Circle()
                .fill(YumakPalette.rose.opacity(0.24))
                .frame(width: s * 0.78)
                .blur(radius: s * 0.14)
                .position(x: w * 0.62, y: h * 0.40)

            Capsule()
                .fill(YumakPalette.woodDark.opacity(0.85))
                .frame(width: w * 0.78, height: h * 0.022)
                .rotationEffect(.degrees(-13))
                .position(x: w * 0.49, y: h * 0.23)

            Capsule()
                .fill(YumakPalette.woodDark.opacity(0.55))
                .frame(width: w * 0.64, height: h * 0.018)
                .rotationEffect(.degrees(16))
                .position(x: w * 0.42, y: h * 0.18)

            Path { path in
                path.move(to: CGPoint(x: w * 0.04, y: h * 0.13))
                path.addCurve(
                    to: CGPoint(x: w * 0.82, y: h * 0.28),
                    control1: CGPoint(x: w * 0.28, y: h * 0.34),
                    control2: CGPoint(x: w * 0.54, y: h * 0.04)
                )
                path.move(to: CGPoint(x: w * 0.10, y: h * 0.46))
                path.addCurve(
                    to: CGPoint(x: w * 0.90, y: h * 0.16),
                    control1: CGPoint(x: w * 0.34, y: h * 0.18),
                    control2: CGPoint(x: w * 0.62, y: h * 0.54)
                )
                path.move(to: CGPoint(x: w * 0.02, y: h * 0.66))
                path.addCurve(
                    to: CGPoint(x: w * 0.72, y: h * 0.48),
                    control1: CGPoint(x: w * 0.24, y: h * 0.88),
                    control2: CGPoint(x: w * 0.46, y: h * 0.24)
                )
            }
            .stroke(
                YumakPalette.mint.opacity(0.44),
                style: StrokeStyle(lineWidth: 1.5, lineCap: .round)
            )

            let spools: [(CGFloat, CGFloat, Double)] = [
                (0.14, 0.35, -22), (0.27, 0.18, 18), (0.43, 0.30, -28),
                (0.60, 0.14, 26), (0.75, 0.31, -16), (0.86, 0.24, 21)
            ]
            ForEach(0..<spools.count, id: \.self) { index in
                let item = spools[index]
                YumakStorySpool(
                    color: spoolPalette[index % spoolPalette.count],
                    size: s * 0.11
                )
                .rotationEffect(.degrees(item.2 + (tremble ? Double(index % 2 == 0 ? 4 : -4) : 0)))
                .offset(y: tremble ? s * 0.018 : -s * 0.012)
                .position(x: w * item.0, y: h * item.1)
            }

            // The scarf has just been torn off: Mırmır sits without it while
            // the knitted pieces scatter around the room.
            YumakMirmirCat(size: s * 0.28, wearsScarf: false)
                .position(x: w * 0.50, y: h * 0.69)
                .shadow(color: .black.opacity(0.24), radius: s * 0.035, y: s * 0.014)

            ForEach(0..<4, id: \.self) { index in
                let pieceX: [CGFloat] = [0.15, 0.85, 0.24, 0.78]
                let pieceY: [CGFloat] = [0.62, 0.64, 0.88, 0.88]
                let pieceAngles: [Double] = [-28, 16, -12, 32]
                YumakStoryScarfPiece(
                    width: s * (index == 1 ? 0.24 : 0.19),
                    height: s * 0.06
                )
                .rotationEffect(.degrees(pieceAngles[index]))
                .position(
                    x: w * pieceX[index],
                    y: h * pieceY[index]
                )
            }

            YumakStoryScarfPiece(width: s * 0.30, height: s * 0.07)
                .rotationEffect(.degrees(-4))
                .position(x: w * 0.50, y: h * 0.92)

            ForEach(0..<8, id: \.self) { index in
                Capsule()
                    .fill(Color.white.opacity(0.20))
                    .frame(width: max(1, s * 0.006), height: s * (0.05 + CGFloat(index % 3) * 0.03))
                    .rotationEffect(.degrees(Double(index * 19)))
                    .position(
                        x: w * (0.08 + CGFloat(index) * 0.12),
                        y: h * (0.20 + CGFloat(index % 4) * 0.16)
                    )
                    .opacity(tremble ? 0.35 : 0.85)
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 0.42).repeatForever(autoreverses: true)) {
                tremble = true
            }
        }
    }
}

private struct YumakStoryWakingArt: View {
    let size: CGSize
    @State private var glow = false

    var body: some View {
        let w = size.width
        let h = size.height
        let s = min(w, h)
        let ringColors: [Color] = [
            YumakPalette.rose,
            YumakPalette.gold,
            YumakPalette.lavender
        ]

        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.78, green: 0.95, blue: 0.89),
                    Color(red: 0.49, green: 0.78, blue: 0.73),
                    Color(red: 0.16, green: 0.38, blue: 0.39)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Circle()
                .fill(YumakPalette.paper.opacity(0.55))
                .frame(width: s * 0.72)
                .blur(radius: s * 0.10)
                .position(x: w * 0.46, y: h * 0.52)

            Capsule()
                .fill(
                    LinearGradient(
                        colors: [YumakPalette.wood, YumakPalette.woodDark],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: w * 0.76, height: max(4, h * 0.024))
                .position(x: w * 0.46, y: h * 0.82)

            Path { path in
                path.move(to: CGPoint(x: 0, y: h * 0.30))
                path.addQuadCurve(
                    to: CGPoint(x: w * 0.35, y: h * 0.56),
                    control: CGPoint(x: w * 0.14, y: h * 0.42)
                )
                path.move(to: CGPoint(x: w, y: h * 0.20))
                path.addQuadCurve(
                    to: CGPoint(x: w * 0.61, y: h * 0.52),
                    control: CGPoint(x: w * 0.78, y: h * 0.36)
                )
                path.move(to: CGPoint(x: w * 0.14, y: h))
                path.addQuadCurve(
                    to: CGPoint(x: w * 0.44, y: h * 0.69),
                    control: CGPoint(x: w * 0.30, y: h * 0.91)
                )
                path.move(to: CGPoint(x: w * 0.92, y: h))
                path.addQuadCurve(
                    to: CGPoint(x: w * 0.58, y: h * 0.68),
                    control: CGPoint(x: w * 0.78, y: h * 0.86)
                )
            }
            .stroke(
                YumakPalette.gold.opacity(0.62),
                style: StrokeStyle(lineWidth: max(1.6, s * 0.012), lineCap: .round)
            )

            ForEach(0..<3, id: \.self) { index in
                Circle()
                    .trim(from: 0.05, to: 0.32)
                    .stroke(
                        ringColors[index].opacity(0.62),
                        style: StrokeStyle(lineWidth: max(1, s * 0.011), lineCap: .round)
                    )
                    .frame(width: s * (0.62 + CGFloat(index) * 0.08))
                    .rotationEffect(.degrees(glow ? Double(index * 32) : Double(index * 32 - 12)))
                    .position(x: w * 0.46, y: h * 0.54)
            }

            YumakStoryYarnFace(size: s * 0.46, awake: true)
                .scaleEffect(glow ? 1.025 : 0.975)
                .rotationEffect(.degrees(glow ? 2 : -2))
                .position(x: w * 0.46, y: h * 0.57)

            ForEach(0..<6, id: \.self) { index in
                Image(systemName: index == 0 ? "sparkles" : "sparkle")
                    .font(.system(size: s * (index == 0 ? 0.045 : 0.022), weight: .bold))
                    .foregroundColor(index % 2 == 0 ? YumakPalette.gold : YumakPalette.paper)
                    .opacity(glow ? 0.95 : 0.35)
                    .position(
                        x: w * (0.12 + CGFloat(index) * 0.15),
                        y: h * (0.16 + CGFloat(index % 3) * 0.10)
                    )
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 2.4).repeatForever(autoreverses: true)) {
                glow = true
            }
        }
    }
}

private struct YumakStoryChaseArt: View {
    let size: CGSize
    @State private var rush = false

    var body: some View {
        let w = size.width
        let h = size.height
        let s = min(w, h)
        let pieceAngles: [Double] = [-24, 18, -10]

        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.16, green: 0.18, blue: 0.35),
                    Color(red: 0.34, green: 0.22, blue: 0.42),
                    Color(red: 0.08, green: 0.16, blue: 0.20)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Circle()
                .fill(YumakPalette.gold.opacity(0.20))
                .frame(width: s * 0.34)
                .blur(radius: s * 0.06)
                .position(x: w * 0.86, y: h * 0.18)

            Path { path in
                path.move(to: CGPoint(x: 0, y: h * 0.76))
                path.addQuadCurve(
                    to: CGPoint(x: w, y: h * 0.70),
                    control: CGPoint(x: w * 0.54, y: h * 0.90)
                )
            }
            .stroke(YumakPalette.paper.opacity(0.16), style: StrokeStyle(lineWidth: max(2, s * 0.012), lineCap: .round))

            ForEach(0..<5, id: \.self) { index in
                Capsule()
                    .fill(YumakPalette.paper.opacity(0.20))
                    .frame(width: s * (0.10 + CGFloat(index % 2) * 0.06), height: max(1, s * 0.006))
                    .position(
                        x: w * (0.10 + CGFloat(index) * 0.07),
                        y: h * (0.44 + CGFloat(index) * 0.055)
                    )
                    .offset(x: rush ? -s * 0.02 : s * 0.01)
            }

            YumakMirmirCat(size: s * 0.46, running: true)
                .position(x: w * 0.27, y: h * 0.59)

            ForEach(0..<3, id: \.self) { index in
                YumakStoryScarfPiece(
                    width: s * (0.12 + CGFloat(index) * 0.025),
                    height: s * 0.045
                )
                .rotationEffect(.degrees(pieceAngles[index]))
                .position(
                    x: w * (0.41 + CGFloat(index) * 0.09),
                    y: h * (0.38 + CGFloat(index) * 0.07)
                )
                .offset(y: rush ? -s * 0.012 : s * 0.008)
            }

            YumakStoryYarnFace(size: s * 0.27, awake: true)
                .rotationEffect(.degrees(rush ? 16 : 8))
                .position(x: w * 0.76, y: h * 0.68)

            Path { path in
                path.move(to: CGPoint(x: w * 0.62, y: h * 0.73))
                path.addQuadCurve(
                    to: CGPoint(x: w * 0.54, y: h * 0.86),
                    control: CGPoint(x: w * 0.64, y: h * 0.84)
                )
                path.addQuadCurve(
                    to: CGPoint(x: w * 0.42, y: h * 0.79),
                    control: CGPoint(x: w * 0.47, y: h * 0.91)
                )
            }
            .stroke(YumakPalette.rose.opacity(0.60), style: StrokeStyle(lineWidth: max(1.4, s * 0.010), lineCap: .round))

            ZStack {
                Circle()
                    .fill(YumakPalette.paper)
                Text("!")
                    .font(.system(size: s * 0.10, weight: .black, design: .rounded))
                    .foregroundColor(YumakPalette.ink)
            }
            .frame(width: s * 0.13, height: s * 0.13)
            .position(x: w * 0.10, y: h * 0.25)
            .offset(y: rush ? -s * 0.008 : s * 0.004)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 0.55).repeatForever(autoreverses: true)) {
                rush = true
            }
        }
    }
}

private struct YumakStoryWorldsArt: View {
    let size: CGSize
    let accent: Color
    @State private var pulse = false

    var body: some View {
        let w = size.width
        let h = size.height
        let s = min(w, h)
        let positions: [(CGFloat, CGFloat)] = [
            (0.15, 0.64), (0.33, 0.39), (0.50, 0.57), (0.67, 0.35), (0.85, 0.60)
        ]
        let colors: [Color] = [
            YumakPalette.gold,
            YumakPalette.mint,
            YumakPalette.lavender,
            YumakPalette.rose,
            YumakPalette.paper
        ]
        let symbols = [
            "circle.hexagongrid.fill",
            "leaf.fill",
            "house.fill",
            "moon.stars.fill",
            "sparkles"
        ]

        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.04, green: 0.15, blue: 0.18),
                    Color(red: 0.12, green: 0.22, blue: 0.33),
                    Color(red: 0.20, green: 0.15, blue: 0.29)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            ForEach(0..<16, id: \.self) { index in
                Circle()
                    .fill(YumakPalette.paper.opacity(index % 3 == 0 ? 0.28 : 0.12))
                    .frame(width: s * (index % 4 == 0 ? 0.014 : 0.008))
                    .position(
                        x: w * (0.06 + CGFloat(index) * 0.061),
                        y: h * (0.08 + CGFloat(index % 5) * 0.13)
                    )
            }

            Path { path in
                path.move(to: CGPoint(x: w * positions[0].0, y: h * positions[0].1))
                path.addCurve(
                    to: CGPoint(x: w * positions[1].0, y: h * positions[1].1),
                    control1: CGPoint(x: w * 0.20, y: h * 0.38),
                    control2: CGPoint(x: w * 0.27, y: h * 0.48)
                )
                path.addCurve(
                    to: CGPoint(x: w * positions[2].0, y: h * positions[2].1),
                    control1: CGPoint(x: w * 0.40, y: h * 0.64),
                    control2: CGPoint(x: w * 0.43, y: h * 0.42)
                )
                path.addCurve(
                    to: CGPoint(x: w * positions[3].0, y: h * positions[3].1),
                    control1: CGPoint(x: w * 0.58, y: h * 0.46),
                    control2: CGPoint(x: w * 0.60, y: h * 0.59)
                )
                path.addCurve(
                    to: CGPoint(x: w * positions[4].0, y: h * positions[4].1),
                    control1: CGPoint(x: w * 0.75, y: h * 0.40),
                    control2: CGPoint(x: w * 0.79, y: h * 0.48)
                )
            }
            .stroke(
                YumakPalette.rose.opacity(0.78),
                style: StrokeStyle(lineWidth: max(2, s * 0.018), lineCap: .round, dash: [s * 0.03, s * 0.025])
            )

            ForEach(0..<5, id: \.self) { index in
                let position = positions[index]
                let tint = colors[index]
                ZStack {
                    Circle()
                        .fill(tint.opacity(0.18))
                        .frame(width: s * 0.20)
                    Circle()
                        .stroke(tint.opacity(0.75), lineWidth: max(1.2, s * 0.010))
                        .frame(width: s * 0.19)
                    Image(systemName: symbols[index])
                        .font(.system(size: s * 0.072, weight: .bold))
                        .foregroundColor(tint)
                    Circle()
                        .fill(YumakPalette.rose)
                        .frame(width: s * 0.034)
                        .overlay(Circle().stroke(YumakPalette.paper.opacity(0.7), lineWidth: 1))
                        .offset(x: s * 0.085, y: -s * 0.075)
                }
                .scaleEffect(pulse ? (index == 2 ? 1.05 : 1.0) : (index == 2 ? 0.97 : 0.94))
                .position(x: w * position.0, y: h * position.1)
            }

            Text("BEŞ DÜNYA · TEK ATKI")
                .font(.system(size: max(7, s * 0.032), weight: .heavy, design: .rounded))
                .tracking(max(1, s * 0.004))
                .foregroundColor(accent.opacity(0.90))
                .position(x: w * 0.50, y: h * 0.90)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }
}

private struct YumakStorySpool: View {
    let color: Color
    let size: CGFloat

    var body: some View {
        ZStack {
            Capsule()
                .fill(
                    LinearGradient(
                        colors: [color.opacity(0.95), color.opacity(0.64)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: size, height: size * 1.05)
                .overlay(
                    VStack(spacing: size * 0.13) {
                        ForEach(0..<3, id: \.self) { _ in
                            Capsule()
                                .fill(Color.white.opacity(0.22))
                                .frame(width: size * 0.86, height: max(1, size * 0.035))
                        }
                    }
                )
                .overlay(
                    Capsule().stroke(YumakPalette.ink.opacity(0.18), lineWidth: max(1, size * 0.012))
                )

            VStack {
                Capsule()
                    .fill(YumakPalette.woodDark)
                    .frame(width: size * 1.12, height: size * 0.18)
                Spacer(minLength: 0)
                Capsule()
                    .fill(YumakPalette.woodDark)
                    .frame(width: size * 1.12, height: size * 0.18)
            }
            .frame(height: size * 1.12)
        }
        .frame(width: size * 1.14, height: size * 1.18)
    }
}

private struct YumakStoryButton: View {
    let color: Color
    let size: CGFloat

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: [color.opacity(0.92), color.opacity(0.58)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(Circle().stroke(YumakPalette.ink.opacity(0.22), lineWidth: max(1, size * 0.045)))

            ForEach(0..<4, id: \.self) { index in
                Circle()
                    .fill(YumakPalette.ink.opacity(0.46))
                    .frame(width: size * 0.13, height: size * 0.13)
                    .offset(
                        x: index % 2 == 0 ? -size * 0.19 : size * 0.19,
                        y: index < 2 ? -size * 0.19 : size * 0.19
                    )
            }
        }
        .frame(width: size, height: size)
    }
}

private struct YumakMirmirCat: View {
    let size: CGFloat
    var running = false
    var wearsScarf = false
    @State private var sway = false
    @State private var breathe = false

    private let furLight = Color(red: 1.00, green: 0.96, blue: 0.88)
    private let fur = Color(red: 0.97, green: 0.89, blue: 0.75)
    private let furShade = Color(red: 0.90, green: 0.77, blue: 0.60)
    private let furShadow = Color(red: 0.82, green: 0.66, blue: 0.50)
    private let stripe = Color(red: 0.80, green: 0.56, blue: 0.38)
    private let amber = Color(red: 0.97, green: 0.69, blue: 0.25)
    private let amberDeep = Color(red: 0.76, green: 0.42, blue: 0.14)
    private let ink = YumakPalette.ink
    private let rose = YumakPalette.rose

    var body: some View {
        let s = size
        let outline: CGFloat = max(1, s * 0.0038)

        ZStack {
            Ellipse()
                .fill(ink.opacity(0.14))
                .frame(width: s * 0.54, height: s * 0.075)
                .position(x: s * 0.50, y: s * 0.858)

            ZStack {
                YumakTailShape()
                    .stroke(furShadow, style: StrokeStyle(lineWidth: s * 0.092, lineCap: .round))
                YumakTailShape()
                    .stroke(fur, style: StrokeStyle(lineWidth: s * 0.070, lineCap: .round))
                YumakTailShape()
                    .stroke(furLight, style: StrokeStyle(lineWidth: s * 0.024, lineCap: .round))
            }
            .frame(width: s * 0.34, height: s * 0.26)
            .rotationEffect(.degrees(sway ? 3 : -2), anchor: .bottomLeading)
            .position(x: s * 0.68, y: s * 0.72)

            Ellipse()
                .fill(
                    LinearGradient(
                        colors: [furLight, fur, furShade],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .overlay(Ellipse().strokeBorder(ink.opacity(0.30), lineWidth: outline))
                .frame(width: s * 0.40, height: s * 0.38)
                .scaleEffect(breathe ? 1.012 : 1.0, anchor: .bottom)
                .position(x: s * 0.50, y: s * 0.65)

            Ellipse()
                .fill(ink.opacity(0.08))
                .frame(width: s * 0.30, height: s * 0.08)
                .position(x: s * 0.50, y: s * 0.555)

            Ellipse()
                .fill(furLight.opacity(0.96))
                .frame(width: s * 0.21, height: s * 0.23)
                .position(x: s * 0.50, y: s * 0.68)

            ForEach(0..<2, id: \.self) { index in
                ZStack {
                    Ellipse()
                        .fill(furLight)
                        .overlay(Ellipse().strokeBorder(ink.opacity(0.26), lineWidth: outline))
                    Capsule()
                        .fill(ink.opacity(0.22))
                        .frame(width: max(0.6, s * 0.003), height: s * 0.032)
                }
                .frame(width: s * 0.115, height: s * 0.078)
                .position(x: index == 0 ? s * 0.415 : s * 0.585, y: s * 0.835)
            }

            if wearsScarf {
                ZStack {
                    RoundedRectangle(cornerRadius: s * 0.038, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.76, green: 0.52, blue: 0.96),
                                    YumakPalette.scarfPurple,
                                    YumakPalette.scarfDeep
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: s * 0.038, style: .continuous)
                                .strokeBorder(YumakPalette.gold.opacity(0.80), lineWidth: max(0.9, s * 0.0048))
                        )
                        .frame(width: s * 0.365, height: s * 0.085)
                    HStack(spacing: s * 0.045) {
                        ForEach(0..<6, id: \.self) { _ in
                            Capsule()
                                .fill(Color.white.opacity(0.30))
                                .frame(width: s * 0.0045, height: s * 0.052)
                        }
                    }
                }
                .position(x: s * 0.50, y: s * 0.57)

                ZStack(alignment: .bottom) {
                    RoundedRectangle(cornerRadius: s * 0.022, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.74, green: 0.50, blue: 0.94),
                                    YumakPalette.scarfPurple,
                                    YumakPalette.scarfDeep
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(width: s * 0.072, height: s * 0.16)
                        .overlay(
                            RoundedRectangle(cornerRadius: s * 0.022, style: .continuous)
                                .strokeBorder(YumakPalette.gold.opacity(0.78), lineWidth: max(0.8, s * 0.0042))
                        )
                    HStack(spacing: s * 0.012) {
                        ForEach(0..<3, id: \.self) { _ in
                            Capsule()
                                .fill(YumakPalette.gold.opacity(0.86))
                                .frame(width: s * 0.009, height: s * 0.032)
                        }
                    }
                    .offset(y: s * 0.026)
                }
                .rotationEffect(.degrees(sway ? -8 : -14), anchor: .top)
                .position(x: s * 0.615, y: s * 0.64)
            }

            ForEach(0..<2, id: \.self) { index in
                ZStack {
                    YumakCatEarShape()
                        .fill(
                            LinearGradient(
                                colors: [furLight, fur],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .overlay(
                            YumakCatEarShape()
                                .stroke(ink.opacity(0.32), lineWidth: outline)
                        )
                    YumakCatEarShape()
                        .fill(rose.opacity(0.52))
                        .scaleEffect(0.55)
                        .offset(y: s * 0.020)
                }
                .frame(width: s * 0.145, height: s * 0.17)
                .rotationEffect(.degrees((index == 0 ? -15 : 15) + (running ? (index == 0 ? -5 : 5) : 0)))
                .position(x: index == 0 ? s * 0.385 : s * 0.615, y: s * 0.16)
            }

            Ellipse()
                .fill(
                    LinearGradient(
                        colors: [furLight, fur],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(Ellipse().strokeBorder(ink.opacity(0.30), lineWidth: outline))
                .frame(width: s * 0.46, height: s * 0.40)
                .position(x: s * 0.50, y: s * 0.35)

            ForEach(0..<3, id: \.self) { index in
                Capsule()
                    .fill(stripe.opacity(0.72))
                    .frame(width: s * 0.018, height: s * 0.052)
                    .rotationEffect(.degrees(Double(index - 1) * 9))
                    .position(x: s * (0.47 + CGFloat(index) * 0.03), y: s * 0.225)
            }

            ForEach(0..<2, id: \.self) { side in
                ForEach(0..<2, id: \.self) { index in
                    Capsule()
                        .fill(stripe.opacity(0.48))
                        .frame(width: s * 0.055, height: s * 0.012)
                        .rotationEffect(.degrees(side == 0 ? -14 : 14))
                        .position(
                            x: side == 0 ? s * 0.345 : s * 0.655,
                            y: s * (0.345 + CGFloat(index) * 0.028)
                        )
                }
            }

            ForEach(0..<2, id: \.self) { index in
                ZStack {
                    Ellipse()
                        .fill(
                            LinearGradient(
                                colors: [amber, amberDeep],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .overlay(Ellipse().stroke(ink.opacity(0.55), lineWidth: outline))
                    Ellipse()
                        .fill(ink)
                        .frame(width: s * 0.030, height: s * 0.060)
                    Circle()
                        .fill(Color.white.opacity(0.92))
                        .frame(width: s * 0.022)
                        .offset(x: -s * 0.012, y: -s * 0.020)
                    Circle()
                        .fill(Color.white.opacity(0.55))
                        .frame(width: s * 0.010)
                        .offset(x: s * 0.013, y: s * 0.019)
                }
                .frame(width: s * 0.080, height: s * 0.105)
                .position(x: index == 0 ? s * 0.425 : s * 0.575, y: s * 0.34)
            }

            Circle()
                .fill(rose.opacity(0.28))
                .frame(width: s * 0.055)
                .blur(radius: max(0.5, s * 0.004))
                .position(x: s * 0.375, y: s * 0.405)
            Circle()
                .fill(rose.opacity(0.28))
                .frame(width: s * 0.055)
                .blur(radius: max(0.5, s * 0.004))
                .position(x: s * 0.625, y: s * 0.405)

            Ellipse()
                .fill(furLight.opacity(0.96))
                .frame(width: s * 0.125, height: s * 0.090)
                .position(x: s * 0.455, y: s * 0.435)
            Ellipse()
                .fill(furLight.opacity(0.96))
                .frame(width: s * 0.125, height: s * 0.090)
                .position(x: s * 0.545, y: s * 0.435)

            YumakNoseShape()
                .fill(rose)
                .frame(width: s * 0.036, height: s * 0.025)
                .position(x: s * 0.50, y: s * 0.418)

            YumakSmileShape()
                .stroke(ink.opacity(0.58), style: StrokeStyle(lineWidth: max(0.8, s * 0.005), lineCap: .round))
                .frame(width: s * 0.066, height: s * 0.027)
                .position(x: s * 0.50, y: s * 0.441)

            Path { path in
                path.move(to: CGPoint(x: s * 0.385, y: s * 0.428))
                path.addQuadCurve(
                    to: CGPoint(x: s * 0.245, y: s * 0.415),
                    control: CGPoint(x: s * 0.315, y: s * 0.415)
                )
                path.move(to: CGPoint(x: s * 0.385, y: s * 0.448))
                path.addQuadCurve(
                    to: CGPoint(x: s * 0.255, y: s * 0.468),
                    control: CGPoint(x: s * 0.320, y: s * 0.460)
                )
                path.move(to: CGPoint(x: s * 0.615, y: s * 0.428))
                path.addQuadCurve(
                    to: CGPoint(x: s * 0.755, y: s * 0.415),
                    control: CGPoint(x: s * 0.685, y: s * 0.415)
                )
                path.move(to: CGPoint(x: s * 0.615, y: s * 0.448))
                path.addQuadCurve(
                    to: CGPoint(x: s * 0.745, y: s * 0.468),
                    control: CGPoint(x: s * 0.680, y: s * 0.460)
                )
            }
            .stroke(ink.opacity(0.24), style: StrokeStyle(lineWidth: max(0.6, s * 0.0035), lineCap: .round))

            Image(systemName: "heart.fill")
                .font(.system(size: s * 0.030, weight: .bold))
                .foregroundColor(YumakPalette.gold.opacity(0.9))
                .position(x: s * 0.615, y: s * 0.565)
        }
        .frame(width: s, height: s)
        .scaleEffect(breathe ? 1.006 : 1.0, anchor: .bottom)
        .rotationEffect(.degrees(running ? -6 : 0))
        .onAppear {
            withAnimation(.easeInOut(duration: 2.8).repeatForever(autoreverses: true)) {
                breathe = true
            }
            withAnimation(.easeInOut(duration: 2.0).repeatForever(autoreverses: true)) {
                sway = true
            }
        }
    }
}

private struct YumakStoryYarnFace: View {
    let size: CGFloat
    var awake = true
    @State private var blink = false

    var body: some View {
        let s = size
        ZStack {
            YumakBallMark(size: s, skin: .pink)

            HStack(spacing: s * 0.13) {
                ForEach(0..<2, id: \.self) { _ in
                    if awake {
                        ZStack {
                            Capsule()
                                .fill(Color(uiColor: YumakInk.ink))
                                .frame(width: s * 0.050, height: blink ? s * 0.016 : s * 0.085)
                            Circle()
                                .fill(Color.white.opacity(0.90))
                                .frame(width: s * 0.018)
                                .offset(x: -s * 0.010, y: -s * 0.024)
                        }
                    } else {
                        Capsule()
                            .fill(Color(uiColor: YumakInk.ink).opacity(0.72))
                            .frame(width: s * 0.075, height: max(1.2, s * 0.008))
                    }
                }
            }
            .offset(y: -s * 0.04)

            Path { path in
                path.addArc(
                    center: CGPoint(x: s * 0.5, y: s * 0.56),
                    radius: s * 0.065,
                    startAngle: .degrees(20),
                    endAngle: .degrees(160),
                    clockwise: false
                )
            }
            .stroke(Color(uiColor: YumakInk.ink).opacity(0.78), style: StrokeStyle(lineWidth: max(1.2, s * 0.010), lineCap: .round))

            HStack(spacing: s * 0.29) {
                Circle()
                    .fill(YumakPalette.rose.opacity(0.42))
                    .frame(width: s * 0.07)
                Circle()
                    .fill(YumakPalette.rose.opacity(0.42))
                    .frame(width: s * 0.07)
            }
            .offset(y: s * 0.09)

            ForEach(0..<3, id: \.self) { index in
                Capsule()
                    .fill(YumakPalette.paper.opacity(0.34))
                    .frame(width: s * 0.16, height: max(1, s * 0.008))
                    .rotationEffect(.degrees(Double(index * 42 - 38)))
                    .offset(y: -s * 0.01)
            }
        }
        .frame(width: s, height: s)
        .onAppear {
            withAnimation(.easeInOut(duration: 0.16).repeatForever(autoreverses: true).delay(2.0)) {
                blink = true
            }
        }
    }
}

private struct YumakStoryScarfPiece: View {
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        ZStack {
            Capsule()
                .fill(
                    LinearGradient(
                        colors: [
                            YumakPalette.scarfPurple,
                            YumakPalette.scarfDeep
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    Capsule().stroke(YumakPalette.ink.opacity(0.18), lineWidth: 1)
                )

            Capsule()
                .fill(YumakPalette.paper.opacity(0.32))
                .frame(width: width * 0.72, height: max(1, height * 0.08))

            HStack(spacing: max(1, width * 0.014)) {
                ForEach(0..<3, id: \.self) { _ in
                    Capsule()
                        .fill(YumakPalette.scarfPurple)
                        .frame(width: max(1, width * 0.018), height: height * 0.62)
                }
            }
            .offset(x: width * 0.52, y: height * 0.35)
        }
        .frame(width: width * 1.08, height: height)
    }
}

private struct YumakStoryArt: View {
    let kind: YumakStoryArtKind
    let accent: Color

    var body: some View {
        GeometryReader { geo in
            Group {
                switch kind {
                case .atelier:
                    YumakStoryAtelierArt(size: geo.size)
                case .chaos:
                    YumakStoryChaosArt(size: geo.size)
                case .waking:
                    YumakStoryWakingArt(size: geo.size)
                case .chase:
                    YumakStoryChaseArt(size: geo.size)
                case .worlds:
                    YumakStoryWorldsArt(size: geo.size, accent: accent)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }
}

// MARK: - Finale

private struct YumakFinaleView: View {
    let size: CGSize
    let completedLevels: Int
    let totalLevels: Int
    let earnedStars: Int
    let totalStars: Int
    let crowns: Int
    let totalScore: Int
    let onFinish: () -> Void

    @State private var step = 0
    @State private var reveal = false
    @State private var celebrate = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var safeInsets: UIEdgeInsets {
        let window = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }
        return window?.safeAreaInsets ?? .zero
    }

    private let beats: [(String, String, String)] = [
        (
            "YANLIŞ ANLAMA",
            "Mırmır’ın korkusu",
            "Mırmır atkısını kaybetmekten korkuyordu. Yumak’ın iplikleri topladığını görünce onu suçladı."
        ),
        (
            "GERÇEK",
            "İplikler atkıya aitti",
            "Yumak hiçbir şey çalmadı. Topladığı her iplik, parçalanan atkının bir parçasıydı."
        ),
        (
            "SON İLMEKLER",
            "Atkı yeniden örülüyor",
            "Mırmır yanlış anladığını fark etti. Yumak son ilmekleri ördü; mor atkı Mırmır’ın boynuna dolandı."
        ),
        (
            "ATKI TAMAM",
            "Mırmır atkısına kavuştu",
            "Beş dünya, elli bölüm ve sayısız ilmek geride kaldı. Mırmır’ın atkısı yeniden tek parça ve artık boynunda; Yumak atölyenin kalbi."
        )
    ]

    private var isLast: Bool { step >= beats.count - 1 }

    var body: some View {
        let compact = size.height < 420
        let verticalSafe = max(safeInsets.top, safeInsets.bottom)
        let horizontal = max(44, size.width * 0.055)
            + max(safeInsets.left, safeInsets.right)

        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.06, green: 0.13, blue: 0.16),
                    Color(red: 0.12, green: 0.24, blue: 0.24),
                    Color(red: 0.24, green: 0.12, blue: 0.20)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            Circle()
                .fill(YumakPalette.gold.opacity(0.18))
                .frame(width: size.height * 0.80)
                .blur(radius: size.height * 0.12)
                .offset(x: size.width * 0.28, y: -size.height * 0.22)

            VStack(spacing: compact ? 9 : 14) {
                HStack(spacing: 10) {
                    Image("BrandMark")
                        .resizable()
                        .scaledToFit()
                        .frame(width: compact ? 26 : 32, height: compact ? 26 : 32)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    Text("Final  •  Mırmır ile Yumak")
                        .font(.system(size: compact ? 11 : 12, weight: .heavy, design: .rounded))
                        .foregroundColor(YumakPalette.paper.opacity(0.90))
                    Spacer(minLength: 8)
                    Button {
                        onFinish()
                    } label: {
                        Text("Atla")
                            .font(.system(size: compact ? 10.5 : 11.5, weight: .bold, design: .rounded))
                            .foregroundColor(YumakPalette.paper.opacity(0.82))
                            .padding(.horizontal, 13)
                            .frame(minHeight: compact ? 38 : 42)
                            .background(Capsule().fill(Color.white.opacity(0.08)))
                            .overlay(Capsule().stroke(Color.white.opacity(0.14), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }

                HStack(spacing: compact ? 16 : 24) {
                    finaleArt(compact: compact)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(
                            RoundedRectangle(cornerRadius: 26, style: .continuous)
                                .fill(Color.white.opacity(0.06))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 26, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
                        )

                    VStack(alignment: .leading, spacing: compact ? 8 : 12) {
                        Text(beats[step].0)
                            .font(.system(size: compact ? 9.5 : 10.5, weight: .heavy, design: .rounded))
                            .foregroundColor(YumakPalette.gold)
                        Text(beats[step].1)
                            .font(.system(size: compact ? 24 : 32, weight: .bold, design: .serif))
                            .foregroundColor(YumakPalette.paper)
                            .lineLimit(2)
                            .minimumScaleFactor(0.72)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(beats[step].2)
                            .font(.system(size: compact ? 11.5 : 14, weight: .medium, design: .rounded))
                            .foregroundColor(YumakPalette.paper.opacity(0.80))
                            .lineSpacing(compact ? 2 : 4)
                            .fixedSize(horizontal: false, vertical: true)

                        if isLast {
                            finaleStats(compact: compact)
                                .transition(.opacity.combined(with: .move(edge: .bottom)))
                        }

                        Spacer(minLength: 6)
                        HStack(spacing: 8) {
                            ForEach(0..<beats.count, id: \.self) { index in
                                Capsule()
                                    .fill(index == step
                                          ? YumakPalette.gold
                                          : Color.white.opacity(index < step ? 0.42 : 0.16))
                                    .frame(width: index == step ? 20 : 6, height: 5)
                            }
                            Spacer(minLength: 4)
                            Button {
                                if isLast {
                                    onFinish()
                                } else {
                                    withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.45)) {
                                        step += 1
                                    }
                                }
                            } label: {
                                HStack(spacing: 6) {
                                    Text(isLast ? "Sonucu gör" : "Devam")
                                    Image(systemName: isLast ? "sparkles" : "arrow.right")
                                        .font(.system(size: 9, weight: .black))
                                }
                                .font(.system(size: compact ? 11 : 12.5, weight: .heavy, design: .rounded))
                                .foregroundColor(YumakPalette.ink)
                                .padding(.horizontal, 14)
                                .frame(minHeight: compact ? 42 : 44)
                                .background(
                                    Capsule().fill(
                                        LinearGradient(
                                            colors: [YumakPalette.gold, Color(red: 0.99, green: 0.87, blue: 0.58)],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .frame(width: min(size.width * 0.34, compact ? 292 : 370), alignment: .leading)
                    .frame(maxHeight: .infinity, alignment: .top)
                }
                .frame(height: max(180, size.height - (compact ? 84 : 108) - verticalSafe))
                .opacity(reveal ? 1 : 0)
            }
            .padding(.horizontal, horizontal)
            .padding(.vertical, (compact ? 10 : 16) + verticalSafe)
        }
        .onAppear {
            guard !reduceMotion else {
                reveal = true
                return
            }
            withAnimation(.easeOut(duration: 0.7)) {
                reveal = true
            }
        }
        .onChange(of: step) { value in
            guard value == 3 else { return }
            guard !reduceMotion else {
                celebrate = true
                return
            }
            withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) {
                celebrate = true
            }
        }
    }

    private func finaleStats(compact: Bool) -> some View {
        HStack(spacing: compact ? 4 : 6) {
            finaleStat("\(completedLevels)/\(totalLevels)", label: "Bölüm", compact: compact)
            finaleStat("\(earnedStars)/\(totalStars)", label: "Yıldız", compact: compact)
            finaleStat("\(crowns)", label: "Taç", compact: compact)
            finaleStat("\(totalScore)", label: "Puan", compact: compact)
        }
    }

    private func finaleStat(_ value: String, label: String, compact: Bool) -> some View {
        VStack(spacing: 1) {
            Text(value)
                .font(.system(size: compact ? 11 : 12.5, weight: .black, design: .rounded))
                .foregroundColor(YumakPalette.gold)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(label)
                .font(.system(size: compact ? 7.5 : 8, weight: .semibold, design: .rounded))
                .foregroundColor(YumakPalette.paper.opacity(0.58))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, compact ? 5 : 6)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(Color.white.opacity(0.06))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.8)
        )
    }

    private func finaleArt(compact: Bool) -> some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let s = min(w, h)

            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 1.00, green: 0.94, blue: 0.84),
                        Color(red: 0.96, green: 0.82, blue: 0.84),
                        Color(red: 0.82, green: 0.91, blue: 0.87)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                Circle()
                    .fill(YumakPalette.gold.opacity(0.28))
                    .frame(width: s * 0.64)
                    .blur(radius: s * 0.10)
                    .position(x: w * 0.50, y: h * 0.44)

                YumakMirmirCat(size: s * 0.54, running: false, wearsScarf: step >= 2)
                    .rotationEffect(.degrees(step == 0 ? -7 : 0))
                    .position(
                        x: step >= 2 ? w * 0.42 : w * 0.34,
                        y: h * (step == 3 ? 0.60 : 0.63)
                    )

                YumakStoryYarnFace(size: s * 0.30, awake: true)
                    .rotationEffect(.degrees(step == 0 ? 8 : 0))
                    .position(
                        x: step >= 2 ? w * 0.61 : w * 0.76,
                        y: h * (step == 3 ? 0.63 : 0.66)
                    )

                if step == 1 {
                    ForEach(0..<3, id: \.self) { index in
                        YumakStoryScarfPiece(
                            width: s * (0.16 + CGFloat(index) * 0.03),
                            height: s * 0.052
                        )
                        .rotationEffect(.degrees(Double([-24, 18, -10][index])))
                        .position(
                            x: w * (0.42 + CGFloat(index) * 0.10),
                            y: h * (0.35 + CGFloat(index) * 0.07)
                        )
                    }
                }

                if step >= 2 {
                    ForEach(0..<11, id: \.self) { index in
                        Image(systemName: index % 3 == 0 ? "sparkles" : "heart.fill")
                            .font(.system(size: s * (index % 2 == 0 ? 0.055 : 0.035), weight: .bold))
                            .foregroundColor(index % 2 == 0 ? YumakPalette.rose : YumakPalette.gold)
                            .position(
                                x: w * (0.12 + CGFloat(index) * 0.075),
                                y: h * (0.16 + CGFloat(index % 4) * 0.085)
                            )
                            .opacity(celebrate ? 0.95 : 0.45)
                            .scaleEffect(celebrate ? 1.15 : 0.85)
                    }
                }

                if step == 3 {
                    Path { path in
                        path.move(to: CGPoint(x: w * 0.28, y: h * 0.50))
                        path.addCurve(
                            to: CGPoint(x: w * 0.72, y: h * 0.48),
                            control1: CGPoint(x: w * 0.42, y: h * 0.34),
                            control2: CGPoint(x: w * 0.58, y: h * 0.66)
                        )
                    }
                    .stroke(
                        LinearGradient(
                            colors: [
                                YumakPalette.scarfPurple,
                                YumakPalette.gold,
                                YumakPalette.scarfPurple
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        ),
                        style: StrokeStyle(lineWidth: s * 0.055, lineCap: .round)
                    )
                    .opacity(celebrate ? 1 : 0.65)

                    Text("ATKI TAMAM")
                        .font(.system(size: max(9, s * 0.045), weight: .black, design: .rounded))
                        .tracking(1.6)
                        .foregroundColor(YumakPalette.ink)
                        .padding(.horizontal, s * 0.035)
                        .padding(.vertical, s * 0.014)
                        .background(Capsule().fill(YumakPalette.gold.opacity(0.94)))
                        .overlay(Capsule().stroke(Color.white.opacity(0.5), lineWidth: 0.8))
                        .position(x: w * 0.50, y: h * 0.16)
                        .scaleEffect(celebrate ? 1 : 0.86)
                }

                Text("MIRMIR  ♥  YUMAK")
                    .font(.system(size: max(7, s * 0.032), weight: .heavy, design: .rounded))
                    .tracking(1.2)
                    .foregroundColor(YumakPalette.teal.opacity(0.72))
                    .position(x: w * 0.50, y: h * 0.91)
            }
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
    }
}

// MARK: - Pages

private enum YumakPage {
    case ballSelect
    case home
    case levels
    case settings
    case introduction
    case game
    case complete
}

private struct YumakLaunchOverlay: View {
    let skin: YumakSkin
    let onFinish: () -> Void

    @State private var ringIn = false
    @State private var ballIn = false
    @State private var threadIn = false
    @State private var textIn = false
    @State private var lineIn = false
    @State private var exit = false

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let s = min(w, h)

            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.025, green: 0.085, blue: 0.10),
                        Color(red: 0.05, green: 0.22, blue: 0.22),
                        Color(red: 0.16, green: 0.10, blue: 0.22)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                Circle()
                    .fill(YumakPalette.mint.opacity(0.22))
                    .frame(width: s * 0.95)
                    .blur(radius: s * 0.12)
                    .offset(x: -w * 0.26, y: -h * 0.22)

                Circle()
                    .fill(YumakPalette.lavender.opacity(0.20))
                    .frame(width: s * 0.85)
                    .blur(radius: s * 0.12)
                    .offset(x: w * 0.28, y: h * 0.20)

                Circle()
                    .fill(YumakPalette.gold.opacity(0.13))
                    .frame(width: s * 0.55)
                    .blur(radius: s * 0.10)
                    .offset(x: w * 0.12, y: -h * 0.32)

                Circle()
                    .stroke(YumakPalette.gold.opacity(0.38), lineWidth: max(1.4, s * 0.006))
                    .frame(width: s * 0.60, height: s * 0.60)
                    .position(x: w * 0.35, y: h * 0.52)
                    .scaleEffect(ringIn ? 1 : 0.68)
                    .opacity(ringIn ? 1 : 0)

                Circle()
                    .trim(from: 0.05, to: 0.30)
                    .stroke(
                        YumakPalette.mint.opacity(0.78),
                        style: StrokeStyle(lineWidth: max(1, s * 0.007), lineCap: .round)
                    )
                    .frame(width: s * 0.67, height: s * 0.67)
                    .rotationEffect(.degrees(-30))
                    .position(x: w * 0.35, y: h * 0.52)
                    .opacity(ringIn ? 1 : 0)

                Circle()
                    .trim(from: 0.60, to: 0.76)
                    .stroke(
                        YumakPalette.gold.opacity(0.65),
                        style: StrokeStyle(lineWidth: max(1, s * 0.006), lineCap: .round)
                    )
                    .frame(width: s * 0.67, height: s * 0.67)
                    .rotationEffect(.degrees(42))
                    .position(x: w * 0.35, y: h * 0.52)
                    .opacity(ringIn ? 1 : 0)

                Path { path in
                    path.move(to: CGPoint(x: w * 0.40, y: h * 0.58))
                    path.addCurve(
                        to: CGPoint(x: w * 0.64, y: h * 0.39),
                        control1: CGPoint(x: w * 0.48, y: h * 0.62),
                        control2: CGPoint(x: w * 0.56, y: h * 0.44)
                    )
                }
                .trim(from: 0, to: threadIn ? 1 : 0)
                .stroke(
                    YumakPalette.gold.opacity(0.72),
                    style: StrokeStyle(lineWidth: max(1, s * 0.004), lineCap: .round, dash: [3, 7])
                )

                YumakBallMark(size: s * 0.29, skin: skin)
                    .rotationEffect(.degrees(ballIn ? 0 : -18))
                    .scaleEffect(ballIn ? 1 : 0.68)
                    .opacity(ballIn ? 1 : 0)
                    .position(x: w * 0.35, y: h * 0.56)
                    .shadow(color: .black.opacity(0.35), radius: s * 0.05, y: s * 0.02)

                VStack(alignment: .leading, spacing: s * 0.012) {
                    Text("Yumak")
                        .font(.system(size: s * 0.145, weight: .bold, design: .serif))
                        .foregroundColor(YumakPalette.paper)
                    Text("MIRMIR'IN ATKISI")
                        .font(.system(size: s * 0.028, weight: .heavy, design: .rounded))
                        .tracking(s * 0.008)
                        .foregroundColor(YumakPalette.gold)
                    Text("Bir yumak, bir atkı,\nelli bölüm.")
                        .font(.system(size: s * 0.038, weight: .semibold, design: .rounded))
                        .foregroundColor(YumakPalette.paper.opacity(0.66))
                        .lineSpacing(s * 0.008)
                        .padding(.top, s * 0.012)
                }
                .frame(width: w * 0.34, alignment: .leading)
                .position(x: w * 0.70, y: h * 0.48)
                .opacity(textIn ? 1 : 0)
                .offset(y: textIn ? 0 : s * 0.035)

                VStack {
                    Spacer()
                    HStack {
                        Capsule()
                            .fill(YumakPalette.paper.opacity(0.12))
                            .frame(width: w * 0.30, height: 3)
                            .overlay(alignment: .leading) {
                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            colors: [YumakPalette.mint, YumakPalette.gold],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                    .frame(width: w * (lineIn ? 0.30 : 0.02), height: 3)
                            }
                        Spacer()
                        Text("DOKUNARAK GEÇ")
                            .font(.system(size: s * 0.022, weight: .heavy, design: .rounded))
                            .tracking(s * 0.006)
                            .foregroundColor(YumakPalette.paper.opacity(0.42))
                    }
                    .padding(.horizontal, w * 0.06)
                    .padding(.bottom, h * 0.045)
                }
                .opacity(textIn ? 1 : 0)
            }
            .opacity(exit ? 0 : 1)
            .scaleEffect(exit ? 1.025 : 1)
            .contentShape(Rectangle())
            .onTapGesture { finish() }
            .onAppear { begin() }
        }
        .ignoresSafeArea()
    }

    private func begin() {
        withAnimation(.spring(response: 0.72, dampingFraction: 0.82)) {
            ringIn = true
        }
        withAnimation(.easeOut(duration: 0.55).delay(0.12)) {
            ballIn = true
        }
        withAnimation(.easeInOut(duration: 0.80).delay(0.42)) {
            threadIn = true
        }
        withAnimation(.easeOut(duration: 0.55).delay(0.62)) {
            textIn = true
        }
        withAnimation(.easeInOut(duration: 1.1).delay(0.75)) {
            lineIn = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.05) {
            finish()
        }
    }

    private func finish() {
        guard !exit else { return }
        withAnimation(.easeInOut(duration: 0.45)) {
            exit = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.48) {
            onFinish()
        }
    }
}

private struct YumakResultStars: View {
    let runStars: Int
    let starSize: CGFloat
    @State private var shown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: starSize * 0.20) {
            ForEach(0..<3, id: \.self) { index in
                Image(systemName: index < runStars ? "star.fill" : "star")
                    .font(.system(size: starSize, weight: .bold))
                    .foregroundColor(
                        index < runStars
                            ? YumakPalette.gold
                            : YumakPalette.ink.opacity(0.14)
                    )
                    .shadow(
                        color: index < runStars ? YumakPalette.gold.opacity(0.28) : Color.clear,
                        radius: starSize * 0.12,
                        y: starSize * 0.06
                    )
                    .scaleEffect(shown ? 1 : 0.72)
                    .opacity(shown ? 1 : 0)
                    .animation(
                        reduceMotion
                            ? nil
                            : .spring(response: 0.42, dampingFraction: 0.62)
                                .delay(Double(index) * 0.09),
                        value: shown
                    )
            }
        }
        .onAppear { shown = true }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(runStars) yıldız kazandın")
    }
}

struct YumakRootView: View {
    @StateObject private var progress = YumakProgress()
    @AppStorage("yumak.ballSkin") private var skinID = "pink"
    @AppStorage("yumak.dailyLastDay") private var dailyLastDay = -1
    @AppStorage("yumak.dailyStreak") private var dailyStreak = 0
    @AppStorage("yumak.dailyLevelDay") private var dailyLevelDay = -1
    @AppStorage("yumak.dailyLevelIndex") private var dailyLevelIndex = 0
    @AppStorage("yumak.dailyBestScore") private var dailyBestScore = 0
    @AppStorage("yumak.dailyStageVersion") private var dailyStageVersion = 0
    @State private var page: YumakPage = .home
    @State private var currentLevel = 0
    @State private var currentDailyStage = 0
    @State private var extraMode: YumakExtraMode? = nil
    @State private var lastExtraMode: YumakExtraMode? = nil
    @State private var lastExtraLevel = 0
    @State private var lastExtraSuccess = false
    @State private var lastResult: YumakRunResult? = nil
    @State private var lastWasNew = true
    @State private var lastScore = 0
    @State private var lastScoreWasRecord = false
    @State private var isDailyRun = false
    @State private var lastDailyAttempted = false
    @State private var lastDailySuccess = false
    @AppStorage("yumak.tutorialSeen") private var tutorialSeen = false
    @AppStorage("yumak.storyIntroSeen") private var storyIntroSeen = false
    @State private var storyIntroActive = false
    @State private var tutorialRun = false
    @State private var sharePresented = false
    @State private var showFinale = false
    @State private var gameSession = 0
    @State private var levelChapter = 0
    @State private var levelLockedNotice: String?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    private var selectedSkin: YumakSkin {
        YumakSkin(rawValue: skinID) ?? .pink
    }

    private var shareItems: [Any] {
        var items: [Any] = [
            "Yumak - Kendi yolunu ör.\nMırmır'ın atkısı \(progress.rows)/\(progress.totalRows) sıra • \(progress.earnedStars)/\(progress.totalStars) yıldız • \(progress.buttonCount)/\(progress.totalButtons) dokuma ipi\nSon tur: \(lastScore) puan • Toplam: \(progress.totalScore) puan\nGünlük seri: \(dailyStreak) • Sürüm \(YumakVersion.display)"
        ]
        if let image = UIImage(named: "BrandMark") {
            items.append(image)
        }
        return items
    }

    private var parachuteLevelList: String {
        let numbers = YumakLevels.all.enumerated()
            .filter { $0.element.hasGlide }
            .map { String(format: "%02d", $0.offset + 1) }
        return numbers.joined(separator: " • ")
    }

    private var windowSafeInsets: UIEdgeInsets {
        let window = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }
        return window?.safeAreaInsets ?? .zero
    }

    /// Menu screens draw edge-to-edge paper backdrops, so their content has to
    /// add the window's safe area back on top of the design padding. Using the
    /// larger horizontal inset on both sides keeps the layout from jumping when
    /// the phone rotates between the two landscape orientations.
    private func screenPadding(horizontal: CGFloat, vertical: CGFloat) -> EdgeInsets {
        let safe = windowSafeInsets
        let side = max(safe.left, safe.right)
        return EdgeInsets(
            top: vertical + safe.top,
            leading: horizontal + side,
            bottom: vertical + safe.bottom,
            trailing: horizontal + side
        )
    }

    private var todayNumber: Int {
        Calendar.current.ordinality(of: .day, in: .era, for: Date()) ?? 0
    }

    /// Günün Oyunu is a bespoke, daily-exclusive stage from YumakDailyLevels.
    /// It never reuses a campaign tile and is always available, regardless of
    /// campaign progress. Each stage is paired with its own dream modifier.
    private var dailyStageCount: Int {
        max(1, YumakDailyLevels.all.count)
    }

    private func storedDailyIndexIsValid() -> Bool {
        YumakDailyLevels.all.indices.contains(dailyLevelIndex)
    }

    private var dailyIndex: Int {
        if dailyStageVersion >= 2, dailyLevelDay == todayNumber, storedDailyIndexIsValid() {
            // Keep the day's stage stable for the whole day.
            return dailyLevelIndex
        }
        return abs(todayNumber) % dailyStageCount
    }

    private func prepareDailyLevel() {
        // The daily mode moved from campaign tiles to bespoke stages. Reset
        // the old day marker once so today's brand-new daily stage is playable
        // even if the previous build already marked today's old daily as done.
        if dailyStageVersion < 2 {
            dailyStageVersion = 2
            dailyLevelDay = -1
            dailyLastDay = -1
        }
        if dailyLevelDay == todayNumber, storedDailyIndexIsValid() { return }
        dailyLevelIndex = abs(todayNumber) % dailyStageCount
        dailyLevelDay = todayNumber
    }

    private var dailyGoal: YumakDailyGoal {
        todayNumber % 2 == 0 ? .allYarn : .clean
    }

    private var dailyDream: YumakDreamModifier {
        guard !YumakDailyLevels.dreams.isEmpty else { return .floaty }
        let index = max(0, min(dailyIndex, YumakDailyLevels.dreams.count - 1))
        return YumakDailyLevels.dreams[index]
    }

    private var unlockedNormalIndices: [Int] {
        let total = YumakLevels.all.count
        guard total > 0 else { return [0] }
        let maxIndex = max(0, min(total - 1, progress.unlockedIndex))
        let normal = (0...maxIndex).filter { index in
            let spec = YumakLevels.all[index]
            return !spec.trial && spec.boss == nil && index < total - 1
        }
        return normal.isEmpty ? [min(maxIndex, total - 1)] : normal
    }

    private func startExtraRun(_ mode: YumakExtraMode) {
        let pick = unlockedNormalIndices.randomElement() ?? 0
        beginGame(level: pick, extra: mode)
    }

    private func startRandomRun() {
        let pick = unlockedNormalIndices.randomElement() ?? 0
        beginGame(level: pick)
    }

    private var dailyDone: Bool {
        dailyLastDay == todayNumber
    }

    private var pageAnimation: Animation? {
        guard !reduceMotion else { return nil }
        return page == .game ? nil : .easeInOut(duration: 0.32)
    }

    private var overlayAnimation: Animation? {
        reduceMotion ? nil : .easeInOut(duration: 0.45)
    }

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                if !storyIntroSeen || storyIntroActive {
                    YumakStoryIntro {
                        storyIntroSeen = true
                        storyIntroActive = false
                        page = .home
                    }
                    .transition(.opacity)
                } else {
                    Group {
                    switch page {
                    case .ballSelect:
                        ballSelect(size: geometry.size)
                    case .home:
                        home(size: geometry.size)
                    case .levels:
                        levelSelect(size: geometry.size)
                    case .settings:
                        settings(size: geometry.size)
                    case .introduction:
                        introduction(size: geometry.size)
                    case .game:
                        YumakGameView(
                            levelIndex: currentLevel,
                            skin: selectedSkin,
                            crowns: progress.trialClearedCount,
                            tutorial: tutorialRun,
                            dreamModifier: isDailyRun ? dailyDream : nil,
                            dailyStageIndex: isDailyRun ? currentDailyStage : nil,
                            extraMode: extraMode,
                            onSecretFound: { level in
                                if !isDailyRun, extraMode == nil {
                                    progress.foundSecret(level: level)
                                }
                            },
                            onComplete: { result in
                                let completingExtra = extraMode
                                lastResult = result
                                lastExtraMode = completingExtra
                                lastExtraLevel = result.level
                                if isDailyRun {
                                    dailyLevelIndex = max(0, min(currentDailyStage, dailyStageCount - 1))
                                    dailyLevelDay = todayNumber
                                    lastDailyAttempted = true
                                    lastDailySuccess = dailyGoal.challenge == .allYarn
                                        ? result.yarn >= result.yarnTotal
                                        : result.falls == 0
                                    lastExtraSuccess = false
                                    lastWasNew = false
                                    if lastDailySuccess, dailyLastDay != todayNumber {
                                        dailyStreak = dailyLastDay == todayNumber - 1 ? dailyStreak + 1 : 1
                                        dailyLastDay = todayNumber
                                    }
                                } else if let extra = completingExtra {
                                    lastDailyAttempted = false
                                    lastDailySuccess = false
                                    lastWasNew = false
                                    lastExtraSuccess = extra == .speed
                                        ? result.seconds <= progress.speedTarget(for: result.level)
                                        : true
                                } else {
                                    lastDailyAttempted = false
                                    lastDailySuccess = false
                                    lastExtraSuccess = false
                                    lastWasNew = progress.record(result)
                                }
                                let points = runScore(result)
                                lastScore = points
                                if isDailyRun {
                                    lastScoreWasRecord = points > dailyBestScore
                                    if lastScoreWasRecord { dailyBestScore = points }
                                } else if completingExtra != nil {
                                    lastScoreWasRecord = false
                                } else {
                                    lastScoreWasRecord = progress.recordScore(level: result.level, points: points)
                                }
                                page = .complete
                                if !isDailyRun, completingExtra == nil,
                                   result.level == YumakLevels.all.count - 1 {
                                    showFinale = true
                                }
                            },
                            onExit: {
                                isDailyRun = false
                                extraMode = nil
                                openLevels(at: currentLevel)
                            },
                            onTutorialDismissed: {
                                tutorialSeen = true
                            }
                        )
                        .id(gameSession)
                    case .complete:
                        completion(size: geometry.size)
                    }
                    }
                    .transition(.opacity.combined(with: .scale(scale: 0.99)))
                }

                if showFinale {
                    YumakFinaleView(
                        size: geometry.size,
                        completedLevels: progress.rows,
                        totalLevels: progress.totalRows,
                        earnedStars: progress.earnedStars,
                        totalStars: progress.totalStars,
                        crowns: progress.trialClearedCount,
                        totalScore: progress.totalScore
                    ) {
                        showFinale = false
                    }
                    .transition(.opacity)
                    .zIndex(5)
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .clipped()
            .animation(overlayAnimation, value: storyIntroActive)
            .animation(overlayAnimation, value: storyIntroSeen)
            .animation(overlayAnimation, value: showFinale)
            .animation(pageAnimation, value: page)
        }
        .ignoresSafeArea()
        .preferredColorScheme(.light)
        .statusBarHidden()
        .onAppear {
            YumakAudio.shared.start()
            prepareDailyLevel()
        }
        .onChange(of: page) { newPage in
            if newPage == .home {
                prepareDailyLevel()
            }
        }
        .onChange(of: scenePhase) { phase in
            if phase == .active {
                prepareDailyLevel()
            }
        }
        .sheet(isPresented: $sharePresented) {
            YumakShareSheet(items: shareItems)
        }
    }

    // MARK: Ball selection

    private func ballSelect(size: CGSize) -> some View {
        ZStack {
            YumakPaperBackground()

            VStack(spacing: max(10, size.height * 0.026)) {
                HStack(spacing: 12) {
                    Button {
                        page = .home
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(YumakPalette.teal)
                            .frame(width: 44, height: 44)
                            .background(Circle().fill(Color.white.opacity(0.62)))
                            .overlay(
                                Circle()
                                    .stroke(YumakPalette.teal.opacity(0.16), lineWidth: 1)
                                    .allowsHitTesting(false)
                            )
                    }
                    .buttonStyle(YumakNavButtonStyle())
                    .accessibilityLabel("Atölyeye dön")

                    VStack(alignment: .leading, spacing: 1) {
                        Text("Yumağını seç")
                            .font(.system(size: size.height < 360 ? 24 : 28, weight: .bold, design: .serif))
                            .foregroundColor(YumakPalette.ink)
                        Text("Aynı yuvarlanış, farklı bir Yumak. İstediğin zaman değiştirebilirsin.")
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundColor(YumakPalette.ink.opacity(0.64))
                    }

                    Spacer(minLength: 8)

                    HStack(spacing: 6) {
                        YumakBallMark(size: 26, skin: selectedSkin)
                        Text(selectedSkin.name)
                            .font(.system(size: 11, weight: .heavy, design: .rounded))
                            .foregroundColor(YumakPalette.teal)
                    }
                    .padding(.horizontal, 11)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Color.white.opacity(0.56)))
                    .overlay(Capsule().stroke(YumakPalette.teal.opacity(0.14), lineWidth: 1))
                }

                HStack(spacing: 8) {
                    ForEach(YumakSkin.allCases) { skin in
                        skinCard(skin, screenHeight: size.height)
                    }
                }

                Spacer(minLength: 0)

                HStack(spacing: 12) {
                    Text("Yumak sadece görünümü değiştirir; hız ve zıplama aynı kalır.")
                        .font(.system(size: 11.5, weight: .medium, design: .rounded))
                        .foregroundColor(YumakPalette.ink.opacity(0.62))
                    Spacer(minLength: 8)
                    Button {
                        beginGame(
                            level: min(progress.unlockedIndex, YumakLevels.all.count - 1),
                            tutorial: !tutorialSeen && progress.rows == 0
                        )
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.right")
                            Text("Bu yumakla oyna")
                        }
                        .frame(minWidth: 150, minHeight: 44)
                    }
                    .buttonStyle(YumakPrimaryButtonStyle())
                }
            }
            .padding(screenPadding(
                horizontal: max(26, size.width * 0.06),
                vertical: max(12, size.height * 0.035)
            ))
        }
    }

    private func skinCard(_ skin: YumakSkin, screenHeight: CGFloat) -> some View {
        let selected = selectedSkin == skin
        let ballSize = min(64, screenHeight * 0.165)
        let tint = Color(uiColor: skin.primary)

        return Button {
            skinID = skin.rawValue
        } label: {
            VStack(spacing: 4) {
                ZStack(alignment: .topTrailing) {
                    YumakBallMark(size: ballSize, skin: skin)
                    if selected {
                        Image(systemName: "checkmark")
                            .font(.system(size: 8, weight: .black))
                            .foregroundColor(.white)
                            .frame(width: 16, height: 16)
                            .background(Circle().fill(YumakPalette.teal))
                            .offset(x: 3, y: -3)
                    }
                }

                Text(skin.name)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundColor(YumakPalette.ink)
                    .lineLimit(1)

                Text(skin.subtitle)
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundColor(YumakPalette.ink.opacity(0.62))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 4)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(selected ? tint.opacity(0.14) : Color.white.opacity(0.52))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(selected ? YumakPalette.teal : YumakPalette.teal.opacity(0.12), lineWidth: selected ? 1.8 : 1)
            )
            .scaleEffect(selected ? 1.0 : 0.98)
        }
        .buttonStyle(YumakCardButtonStyle())
        .accessibilityLabel(skin.name)
        .accessibilityHint(selected ? "Seçili Yumak" : "Bu Yumağı seç")
    }

    // MARK: Home

    private func home(size: CGSize) -> some View {
        let compact = size.height < 360
        let chapterCounts = YumakChapter.allCases.map {
            progress.completedCount(chapter: $0.rawValue)
        }
        let safe = windowSafeInsets
        let horizontalPadding = max(
            max(compact ? 22 : 28, size.width * 0.052),
            max(safe.left + 8, safe.right + 8)
        )
        let verticalPadding: CGFloat = compact ? 8 : 12
        let bottomInset = max(safe.bottom, safe.top)
        let topBarHeight: CGFloat = compact ? 46 : 50
        let rowGap: CGFloat = compact ? 6 : 10
        let columnGap = max(compact ? 10 : 14, size.width * 0.026)
        let innerWidth = max(1, size.width - 2 * horizontalPadding)
        // The enlarged right column matches the width of the top-right nav
        // bar (Bölümler / Yumak / Hikâye / Nasıl? / Ayarlar) exactly.
        let navBarWidth = (compact ? 52.0 : 56.0) * 5.0 + 6.0
        let rightWidth = min(navBarWidth, max(1, innerWidth - columnGap - 190))
        let leftWidth = max(1, innerWidth - columnGap - rightWidth)
        let contentHeight = max(
            220,
            size.height - 2 * verticalPadding - safe.top - bottomInset - topBarHeight - rowGap
        )
        let stackGap: CGFloat = compact ? 6 : 8
        let dailyHeight = compact
            ? min(84, max(74, contentHeight * 0.32))
            : max(88, contentHeight * 0.30)
        let journeyHeight = max(120, contentHeight - stackGap - dailyHeight)

        return ZStack {
            YumakModernBackdrop()

            VStack(spacing: rowGap) {
                HStack(alignment: .center, spacing: 12) {
                    modernBrandLockup(markSize: compact ? 36 : 42)
                    Spacer(minLength: 8)
                    modernHomeNav(compact: compact)
                        .zIndex(2)
                }
                .frame(height: topBarHeight)
                .zIndex(1)

                // Two equal columns: editorial panel on the left and an
                // enlarged, symmetric journey + daily stack on the right.
                HStack(alignment: .top, spacing: columnGap) {
                    homeHeroPanel(compact: compact, dense: size.height < 420)
                    .frame(width: leftWidth, height: contentHeight)

                    VStack(spacing: stackGap) {
                        YumakHomeHero(
                            width: rightWidth,
                            height: journeyHeight,
                            compact: compact,
                            skin: selectedSkin,
                            rows: progress.rows,
                            totalRows: progress.totalRows,
                            chapterCounts: chapterCounts,
                            chapterTotal: yumakLevelsPerChapter,
                            earnedStars: progress.earnedStars,
                            totalStars: progress.totalStars
                        )

                        modernDailyCard(compact: compact, height: dailyHeight)
                            .frame(width: rightWidth, height: dailyHeight)
                    }
                    .frame(width: rightWidth, height: contentHeight, alignment: .top)
                }
                .frame(width: innerWidth, height: contentHeight)
            }
            .padding(.horizontal, horizontalPadding)
            .padding(.top, verticalPadding + safe.top)
            .padding(.bottom, verticalPadding + bottomInset)
        }
    }

    private func homeHeroPanel(compact: Bool, dense: Bool) -> some View {
        let nextIndex = min(progress.unlockedIndex, max(0, YumakLevels.all.count - 1))
        let nextSpec = YumakLevels.all[min(nextIndex, YumakLevels.all.count - 1)]
        let small = compact || dense
        let titleSize: CGFloat = compact ? 26 : (dense ? 30 : 38)
        let bodySize: CGFloat = compact ? 10.2 : (dense ? 11.0 : 12.8)
        let stackGap: CGFloat = compact ? 4 : (dense ? 6 : 9)

        return VStack(alignment: .leading, spacing: stackGap) {
            HStack(spacing: 6) {
                Circle()
                    .fill(YumakPalette.gold)
                    .frame(width: 5, height: 5)
                Text("EL YAPIMI YÜN DÜNYASI")
                    .font(.system(size: compact ? 7.4 : (dense ? 7.8 : 9), weight: .heavy, design: .rounded))
                    .tracking(1.15)
                    .foregroundColor(YumakPalette.gold.opacity(0.92))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Spacer(minLength: 4)
            }

            Text("Kendi yolunu ör.")
                .font(.system(size: titleSize, weight: .heavy, design: .rounded))
                .tracking(-0.5)
                .foregroundStyle(
                    LinearGradient(
                        colors: [
                            YumakPalette.paper,
                            Color(red: 1.00, green: 0.93, blue: 0.79)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .lineLimit(1)
                .minimumScaleFactor(0.62)
                .shadow(color: YumakPalette.gold.opacity(0.16), radius: 6, y: 2)

            heroThreadUnderline
                .frame(width: compact ? 130 : (dense ? 152 : 196), height: dense ? 7 : 9)

            Text("Mırmır’ın atkısını yeniden ör. Bölümleri tamamla, yıldızları topla, atölyenin sırrını keşfet.")
                .font(.system(size: bodySize, weight: .medium, design: .rounded))
                .foregroundColor(YumakPalette.paper.opacity(0.76))
                .lineSpacing(1.5)
                .lineLimit(dense ? 2 : 3)
                .minimumScaleFactor(0.82)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: 430, alignment: .leading)

            HStack(spacing: compact ? 5 : (dense ? 6 : 8)) {
                homeStatTile(
                    symbol: "square.grid.2x2.fill",
                    title: "BÖLÜM",
                    value: "\(progress.rows)/\(progress.totalRows)",
                    tint: YumakPalette.gold,
                    compact: small
                )
                homeStatTile(
                    symbol: "star.fill",
                    title: "YILDIZ",
                    value: "\(progress.earnedStars)/\(progress.totalStars)",
                    tint: YumakPalette.gold,
                    compact: small
                )
                homeStatTile(
                    symbol: "circle.hexagongrid.fill",
                    title: "DOKUMA",
                    value: "\(progress.buttonCount)/\(progress.totalButtons)",
                    tint: YumakPalette.mint,
                    compact: small
                )
            }

            Spacer(minLength: 0)

            HStack(spacing: 8) {
                modernPlayButton(compact: small)
                VStack(alignment: .leading, spacing: 1) {
                    Text("KALDIĞIN YER")
                        .font(.system(size: compact ? 6.4 : 7.2, weight: .heavy, design: .rounded))
                        .tracking(0.8)
                        .foregroundColor(YumakPalette.gold.opacity(0.72))
                    Text(progress.rows >= progress.totalRows
                         ? "Tüm bölümler tamam"
                         : "Bölüm \(nextIndex + 1) • \(nextSpec.name)")
                        .font(.system(size: compact ? 9.2 : 10.5, weight: .bold, design: .rounded))
                        .foregroundColor(YumakPalette.paper.opacity(0.84))
                        .lineLimit(1)
                        .minimumScaleFactor(0.62)
                }
                Spacer(minLength: 0)
            }

            VStack(alignment: .leading, spacing: dense ? 3 : 5) {
                HStack(spacing: 5) {
                    Image(systemName: "sparkles")
                        .font(.system(size: compact ? 7 : 8, weight: .bold))
                        .foregroundColor(YumakPalette.mint)
                    Text("KAFA DAĞIT")
                        .font(.system(size: compact ? 6.8 : 7.6, weight: .heavy, design: .rounded))
                        .tracking(1.0)
                        .foregroundColor(YumakPalette.mint.opacity(0.92))
                    Spacer(minLength: 2)
                    Text("Farklı hızlı turlar")
                        .font(.system(size: compact ? 6.4 : 7.2, weight: .semibold, design: .rounded))
                        .foregroundColor(YumakPalette.paper.opacity(0.46))
                        .lineLimit(1)
                }
                HStack(spacing: compact ? 5 : (dense ? 6 : 8)) {
                    extraChallengeButton(mode: .chill, tint: YumakPalette.mint, compact: small)
                    extraChallengeButton(mode: .speed, tint: YumakPalette.gold, compact: small)
                    randomChallengeButton(compact: small)
                }
            }
        }
        .padding(.horizontal, compact ? 10 : 16)
        .padding(.vertical, compact ? 7 : (dense ? 9 : 14))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.10),
                                Color.white.opacity(0.035)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                Circle()
                    .fill(YumakPalette.gold.opacity(0.12))
                    .frame(width: 170)
                    .blur(radius: 40)
                    .offset(x: 48, y: -64)
                Circle()
                    .fill(YumakPalette.scarfPurple.opacity(0.16))
                    .frame(width: 150)
                    .blur(radius: 42)
                    .offset(x: -70, y: 90)
            }
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(Color.white.opacity(0.14), lineWidth: 1)
                .allowsHitTesting(false)
        )
        .shadow(color: Color.black.opacity(0.20), radius: 16, y: 8)
    }

    private func extraChallengeButton(
        mode: YumakExtraMode,
        tint: Color,
        compact: Bool
    ) -> some View {
        Button {
            startExtraRun(mode)
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Image(systemName: mode.symbol)
                        .font(.system(size: compact ? 8.5 : 9.5, weight: .bold))
                        .foregroundColor(tint)
                    Text(mode.title)
                        .font(.system(size: compact ? 9.2 : 10.2, weight: .heavy, design: .rounded))
                        .foregroundColor(YumakPalette.paper.opacity(0.94))
                        .lineLimit(1)
                        .minimumScaleFactor(0.68)
                }
                Text(mode.subtitle)
                    .font(.system(size: compact ? 6.8 : 7.6, weight: .semibold, design: .rounded))
                    .foregroundColor(YumakPalette.paper.opacity(0.60))
                    .lineLimit(1)
                    .minimumScaleFactor(0.68)
            }
            .padding(.horizontal, compact ? 6 : 8)
            .padding(.vertical, compact ? 5 : 7)
            .frame(maxWidth: .infinity, minHeight: compact ? 38 : 44, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(tint.opacity(0.12))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(tint.opacity(0.28), lineWidth: 0.9)
            )
        }
        .buttonStyle(YumakCardButtonStyle())
        .accessibilityLabel("\(mode.title): \(mode.subtitle)")
        .accessibilityHint("Rastgele bir bölümde bu turu başlat")
    }

    private func randomChallengeButton(compact: Bool) -> some View {
        Button {
            startRandomRun()
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Image(systemName: "shuffle")
                        .font(.system(size: compact ? 8.5 : 9.5, weight: .bold))
                        .foregroundColor(YumakPalette.lavender)
                    Text("Rastgele")
                        .font(.system(size: compact ? 9.2 : 10.2, weight: .heavy, design: .rounded))
                        .foregroundColor(YumakPalette.paper.opacity(0.94))
                        .lineLimit(1)
                        .minimumScaleFactor(0.68)
                }
                Text("Karışık bölüm")
                    .font(.system(size: compact ? 6.8 : 7.6, weight: .semibold, design: .rounded))
                    .foregroundColor(YumakPalette.paper.opacity(0.60))
                    .lineLimit(1)
                    .minimumScaleFactor(0.68)
            }
            .padding(.horizontal, compact ? 6 : 8)
            .padding(.vertical, compact ? 5 : 7)
            .frame(maxWidth: .infinity, minHeight: compact ? 38 : 44, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(YumakPalette.lavender.opacity(0.12))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(YumakPalette.lavender.opacity(0.28), lineWidth: 0.9)
            )
        }
        .buttonStyle(YumakCardButtonStyle())
        .accessibilityLabel("Rastgele bölüm")
        .accessibilityHint("Açık normal bölümlerden rastgele birini başlat")
    }

    private func homeStatTile(
        symbol: String,
        title: String,
        value: String,
        tint: Color,
        compact: Bool
    ) -> some View {
        VStack(alignment: .leading, spacing: compact ? 2 : 3) {
            HStack(spacing: 4) {
                Image(systemName: symbol)
                    .font(.system(size: compact ? 8.5 : 9.5, weight: .bold))
                    .foregroundColor(tint)
                Text(title)
                    .font(.system(size: compact ? 6.6 : 7.4, weight: .heavy, design: .rounded))
                    .tracking(0.7)
                    .foregroundColor(YumakPalette.paper.opacity(0.55))
                    .lineLimit(1)
            }
            Text(value)
                .font(.system(size: compact ? 15 : 18, weight: .heavy, design: .rounded))
                .foregroundColor(YumakPalette.paper.opacity(0.96))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.horizontal, compact ? 7 : 9)
        .padding(.vertical, compact ? 5 : 7)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.white.opacity(0.065))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.8)
        )
    }

    private var heroThreadUnderline: some View {
        GeometryReader { geo in
            Path { path in
                path.move(to: CGPoint(x: 0, y: 5))
                path.addCurve(
                    to: CGPoint(x: geo.size.width, y: 4),
                    control1: CGPoint(x: geo.size.width * 0.30, y: -2),
                    control2: CGPoint(x: geo.size.width * 0.70, y: 10)
                )
            }
            .stroke(
                YumakPalette.gold.opacity(0.78),
                style: StrokeStyle(lineWidth: 2.2, lineCap: .round, dash: [7, 5])
            )
        }
        .accessibilityHidden(true)
    }

    private func modernBrandLockup(markSize: CGFloat) -> some View {
        HStack(spacing: 9) {
            Image("BrandMark")
                .resizable()
                .scaledToFit()
                .frame(width: markSize, height: markSize)
                .clipShape(RoundedRectangle(cornerRadius: markSize * 0.24, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: markSize * 0.24, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
                )
                .shadow(color: YumakPalette.mint.opacity(0.20), radius: 10, y: 4)

            VStack(alignment: .leading, spacing: 1) {
                Text("Yumak")
                    .font(.system(size: markSize * 0.74, weight: .black, design: .rounded))
                    .tracking(0.3)
                    .foregroundStyle(
                        LinearGradient(
                            colors: [YumakPalette.paper, Color(red: 1.00, green: 0.90, blue: 0.70)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .shadow(color: YumakPalette.gold.opacity(0.20), radius: 5, y: 2)
                Text("Mırmır'ın atkısı")
                    .font(.system(size: max(9, markSize * 0.17), weight: .heavy, design: .rounded))
                    .tracking(0.5)
                    .foregroundColor(YumakPalette.gold.opacity(0.88))
            }
        }
    }

    /// Starts every level, trial and daily run with a brand-new view identity.
    /// Reusing a previous game host could preserve stale scene state in some
    /// navigation paths (notably challenges and the daily run), leaving Yumak
    /// hidden; bumping `gameSession` guarantees a clean scene every single time.
    private func beginGame(
        level: Int,
        daily: Bool = false,
        tutorial: Bool = false,
        dailyStage: Int? = nil,
        extra: YumakExtraMode? = nil
    ) {
        gameSession &+= 1
        isDailyRun = daily
        extraMode = daily ? nil : extra
        tutorialRun = tutorial && !daily && extra == nil
        if daily {
            currentDailyStage = max(0, min(dailyStage ?? dailyIndex, dailyStageCount - 1))
            currentLevel = 0
        } else {
            currentLevel = max(0, min(level, YumakLevels.all.count - 1))
        }
        showFinale = false
        page = .game
    }

    private func openLevels(at index: Int? = nil) {
        isDailyRun = false
        extraMode = nil
        tutorialRun = false
        let target = index ?? progress.unlockedIndex
        levelChapter = min(
            YumakChapter.allCases.count - 1,
            max(0, target / yumakLevelsPerChapter)
        )
        page = .levels
    }

    private func modernHomeNav(compact: Bool) -> some View {
        HStack(spacing: 0) {
            modernNavButton(title: "Bölümler", symbol: "square.grid.2x2.fill", compact: compact) {
                openLevels()
            }

            Button {
                page = .ballSelect
            } label: {
                VStack(spacing: 2) {
                    YumakBallMark(size: compact ? 18 : 20, skin: selectedSkin)
                        .frame(height: compact ? 20 : 22)
                    Text("Yumak")
                        .font(.system(size: compact ? 9 : 10, weight: .bold, design: .rounded))
                }
                .foregroundColor(YumakPalette.paper.opacity(0.86))
                .frame(width: compact ? 52 : 56, height: compact ? 46 : 50)
                .contentShape(Rectangle())
            }
            .buttonStyle(YumakNavButtonStyle())

            modernNavButton(title: "Hikâye", symbol: "book.closed.fill", compact: compact) {
                storyIntroActive = true
            }
            modernNavButton(title: "Nasıl?", symbol: "questionmark.circle.fill", compact: compact) {
                page = .introduction
            }
            modernNavButton(title: "Ayarlar", symbol: "gearshape.fill", compact: compact) {
                page = .settings
            }
        }
        .padding(.horizontal, 3)
        .padding(.vertical, 3)
        .background(
            Capsule()
                .fill(Color.white.opacity(0.07))
                .allowsHitTesting(false)
        )
        .overlay(
            Capsule()
                .stroke(Color.white.opacity(0.12), lineWidth: 1)
                .allowsHitTesting(false)
        )
    }

    private func modernNavButton(
        title: String,
        symbol: String,
        compact: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Image(systemName: symbol)
                    .font(.system(size: compact ? 14 : 15.5, weight: .semibold))
                    .frame(height: compact ? 18 : 20)
                Text(title)
                    .font(.system(size: compact ? 9 : 10, weight: .bold, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .foregroundColor(YumakPalette.paper.opacity(0.86))
            .frame(width: compact ? 52 : 56, height: compact ? 46 : 50)
            .contentShape(Rectangle())
        }
        .buttonStyle(YumakNavButtonStyle())
    }

    private func modernPlayButton(compact: Bool, fullWidth: Bool = false) -> some View {
        Button {
            // Mark the tutorial as seen only when it is finished or skipped.
            // Exiting early should bring the short guide back next time.
            beginGame(
                level: min(progress.unlockedIndex, YumakLevels.all.count - 1),
                tutorial: !tutorialSeen && progress.rows == 0
            )
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "play.fill")
                    .font(.system(size: compact ? 10 : 11.5, weight: .black))
                Text("Oyna")
                    .lineLimit(1)
                if fullWidth {
                    Spacer(minLength: 0)
                    Image(systemName: "arrow.right")
                        .font(.system(size: compact ? 10 : 11.5, weight: .black))
                }
            }
            .font(.system(size: compact ? 12.5 : 14, weight: .heavy, design: .rounded))
            .foregroundColor(YumakPalette.ink)
            .padding(.horizontal, compact ? 13 : 17)
            .frame(
                minWidth: compact ? 102 : 124,
                maxWidth: fullWidth ? .infinity : nil,
                minHeight: compact ? 40 : 44
            )
            .background(
                Capsule().fill(
                    LinearGradient(
                        colors: [YumakPalette.gold, Color(red: 0.99, green: 0.86, blue: 0.55)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            )
            .overlay(Capsule().stroke(Color.white.opacity(0.42), lineWidth: 1))
            .shadow(color: YumakPalette.gold.opacity(0.24), radius: 8, y: 4)
        }
        .buttonStyle(YumakCardButtonStyle())
    }

    private func modernLevelsButton(compact: Bool) -> some View {
        Button {
            openLevels()
        } label: {
            HStack(spacing: 5) {
                Image(systemName: "square.grid.2x2.fill")
                    .font(.system(size: compact ? 9 : 10, weight: .bold))
                Text("Bölümler")
            }
            .font(.system(size: compact ? 11 : 12.5, weight: .bold, design: .rounded))
            .foregroundColor(YumakPalette.paper.opacity(0.86))
            .padding(.horizontal, compact ? 11 : 14)
            .frame(minHeight: compact ? 38 : 44)
            .background(Capsule().fill(Color.white.opacity(0.07)))
            .overlay(Capsule().stroke(Color.white.opacity(0.14), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func modernProgressPanel(compact: Bool, restoredCount: Int) -> some View {
        let fraction: CGFloat = progress.totalRows > 0
            ? min(1, max(0, CGFloat(progress.rows) / CGFloat(progress.totalRows)))
            : 0

        return VStack(alignment: .leading, spacing: compact ? 4 : 6) {
            HStack(spacing: 6) {
                Text("MIRMIR'IN ATKISI")
                    .font(.system(size: compact ? 7 : 8, weight: .heavy, design: .rounded))
                    .tracking(1.2)
                    .foregroundColor(YumakPalette.paper.opacity(0.50))
                Spacer(minLength: 6)
                Text("\(progress.rows)/\(progress.totalRows)")
                    .font(.system(size: compact ? 8 : 9, weight: .heavy, design: .rounded))
                    .foregroundColor(YumakPalette.paper.opacity(0.9))
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.12))
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [YumakPalette.mint, YumakPalette.gold],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(0, geo.size.width * fraction))
                }
            }
            .frame(height: 5)

            HStack(spacing: 5) {
                modernMetric(
                    "YILDIZ",
                    "\(progress.earnedStars)/\(progress.totalStars)",
                    symbol: "star.fill",
                    tint: YumakPalette.gold,
                    compact: compact
                )
                modernMetric(
                    "DOKUMA",
                    "\(progress.buttonCount)/\(progress.totalButtons)",
                    symbol: "square.grid.3x3.fill",
                    tint: YumakPalette.mint,
                    compact: compact
                )
                modernMetric(
                    "ONARIM",
                    "\(restoredCount)/\(YumakChapter.allCases.count)",
                    symbol: "hammer.fill",
                    tint: YumakPalette.lavender,
                    compact: compact
                )
                modernMetric(
                    "USTALIK",
                    "\(progress.trialClearedCount)/\(progress.totalTrialLevels)",
                    symbol: "crown.fill",
                    tint: YumakPalette.lavender,
                    compact: compact
                )
            }

            HStack(spacing: 4) {
                Image(systemName: "trophy.fill")
                    .font(.system(size: compact ? 6.5 : 7.5, weight: .bold))
                    .foregroundColor(YumakPalette.gold)
                Text("TOPLAM PUAN")
                    .font(.system(size: compact ? 6 : 6.8, weight: .heavy, design: .rounded))
                    .tracking(0.8)
                    .foregroundColor(YumakPalette.paper.opacity(0.40))
                Spacer(minLength: 4)
                Text("\(progress.totalScore)")
                    .font(.system(size: compact ? 8 : 9, weight: .heavy, design: .rounded))
                    .foregroundColor(YumakPalette.gold)
            }
        }
        .padding(.horizontal, compact ? 9 : 11)
        .padding(.vertical, compact ? 7 : 9)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.white.opacity(0.065)))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
        )
    }

    private func modernMetric(
        _ title: String,
        _ value: String,
        symbol: String,
        tint: Color,
        compact: Bool
    ) -> some View {
        HStack(spacing: 4) {
            Image(systemName: symbol)
                .font(.system(size: compact ? 7 : 8, weight: .bold))
                .foregroundColor(tint)
                .frame(width: compact ? 9 : 11)
            VStack(alignment: .leading, spacing: 0) {
                Text(title)
                    .font(.system(size: compact ? 5.5 : 6.2, weight: .heavy, design: .rounded))
                    .tracking(0.6)
                    .foregroundColor(YumakPalette.paper.opacity(0.38))
                Text(value)
                    .font(.system(size: compact ? 8 : 9, weight: .bold, design: .rounded))
                    .foregroundColor(YumakPalette.paper.opacity(0.88))
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func modernDailyCard(compact: Bool, height: CGFloat) -> some View {
        let level = YumakDailyLevels.all[min(dailyIndex, YumakDailyLevels.all.count - 1)]
        let done = dailyDone
        let corner: CGFloat = compact ? 18 : 22

        return Button {
            guard !done else { return }
            beginGame(level: 0, daily: true, dailyStage: dailyIndex)
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: corner, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.16, green: 0.12, blue: 0.29),
                                Color(red: 0.08, green: 0.24, blue: 0.26),
                                Color(red: 0.05, green: 0.13, blue: 0.17)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )

                Circle()
                    .fill(YumakPalette.lavender.opacity(0.42))
                    .frame(width: height * 1.25)
                    .blur(radius: 20)
                    .offset(x: -height * 0.55, y: height * 0.25)

                Circle()
                    .fill(YumakPalette.gold.opacity(0.28))
                    .frame(width: height * 0.95)
                    .blur(radius: 18)
                    .offset(x: height * 1.18, y: -height * 0.24)

                Path { path in
                    path.move(to: CGPoint(x: 0, y: height * 0.82))
                    path.addCurve(
                        to: CGPoint(x: height * 2.4, y: height * 0.22),
                        control1: CGPoint(x: height * 0.7, y: height * 0.34),
                        control2: CGPoint(x: height * 1.5, y: height * 1.05)
                    )
                }
                .stroke(
                    YumakPalette.paper.opacity(0.16),
                    style: StrokeStyle(lineWidth: 1, dash: [3, 6])
                )

                HStack(spacing: compact ? 6 : 7) {
                    ZStack {
                        Circle().fill(YumakPalette.paper.opacity(0.12))
                        Circle().stroke(YumakPalette.paper.opacity(0.16), lineWidth: 0.8)
                        if case .allYarn = dailyGoal {
                            YumakYarnSkeinMark(size: compact ? 17 : 20)
                        } else {
                            Image(systemName: dailyGoal.symbol)
                                .font(.system(size: compact ? 10 : 12, weight: .bold))
                                .foregroundColor(YumakPalette.gold)
                        }
                    }
                    .frame(width: compact ? 26 : 29, height: compact ? 26 : 29)

                    VStack(alignment: .leading, spacing: 1.5) {
                        HStack(spacing: 4) {
                            Text("GÜNÜN OYUNU")
                                .font(.system(size: compact ? 7.2 : 8.0, weight: .heavy, design: .rounded))
                                .tracking(0.8)
                                .foregroundColor(YumakPalette.gold)
                                .lineLimit(1)
                                .minimumScaleFactor(0.68)
                            Text(dailyStreak > 0 ? "ÖZEL • SERİ \(dailyStreak)" : "ÖZEL BÖLÜM")
                                .font(.system(size: compact ? 6.2 : 6.8, weight: .heavy, design: .rounded))
                                .foregroundColor(YumakPalette.paper.opacity(0.86))
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                                .padding(.horizontal, 4.5)
                                .padding(.vertical, 1.4)
                                .background(Capsule().fill(YumakPalette.mint.opacity(0.22)))
                                .overlay(Capsule().strokeBorder(YumakPalette.mint.opacity(0.34), lineWidth: 0.6))
                        }
                        Text(level.name)
                            .font(.system(size: compact ? 11.0 : 12.4, weight: .heavy, design: .rounded))
                            .foregroundColor(YumakPalette.paper)
                            .lineLimit(1)
                            .minimumScaleFactor(0.64)
                        Text("\(dailyGoal.title)  •  \(dailyDream.title)")
                            .font(.system(size: compact ? 8.0 : 9.0, weight: .semibold, design: .rounded))
                            .foregroundColor(YumakPalette.paper.opacity(0.78))
                            .lineLimit(2)
                            .minimumScaleFactor(0.68)
                    }
                    .layoutPriority(1)

                    Spacer(minLength: 0)

                    if done {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: compact ? 17 : 20, weight: .bold))
                            .foregroundColor(YumakPalette.mint)
                    } else {
                        ZStack {
                            Circle().fill(
                                LinearGradient(
                                    colors: [
                                        YumakPalette.gold,
                                        Color(red: 0.99, green: 0.86, blue: 0.55)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            Image(systemName: "play.fill")
                                .font(.system(size: compact ? 8 : 9, weight: .black))
                                .foregroundColor(YumakPalette.ink)
                        }
                        .frame(width: compact ? 24 : 27, height: compact ? 24 : 27)
                        .overlay(Circle().stroke(Color.white.opacity(0.35), lineWidth: 0.8))
                        .shadow(color: YumakPalette.gold.opacity(0.25), radius: 5, y: 2)
                    }
                }
                .padding(.horizontal, compact ? 8 : 9)
                .padding(.vertical, compact ? 6 : 8)
            }
            .frame(maxWidth: .infinity, minHeight: height, maxHeight: height)
            .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: corner, style: .continuous)
                    .strokeBorder(YumakPalette.paper.opacity(0.15), lineWidth: 1)
                    .allowsHitTesting(false)
            )
            .shadow(color: Color.black.opacity(0.24), radius: 12, y: 6)
        }
        .buttonStyle(YumakCardButtonStyle())
        .disabled(done)
        .accessibilityLabel("Günün oyunu özel bölümü: \(level.name)")
        .accessibilityHint("\(dailyGoal.title), \(dailyDream.title). Yalnızca bugüne özel günlük bölüm.")
    }

    private func homeDock() -> some View {
        HStack(spacing: 2) {
            dockButton("Bölümler", "square.grid.2x2.fill") {
                openLevels()
            }
            ballDockButton
            dockButton("Ayarlar", "gearshape.fill") {
                page = .settings
            }
            dockButton("Nasıl?", "questionmark.circle.fill") {
                page = .introduction
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(YumakPalette.paper.opacity(0.88))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(YumakPalette.teal.opacity(0.12), lineWidth: 1)
        )
        .shadow(color: YumakPalette.ink.opacity(0.12), radius: 12, y: 6)
    }

    private func dockButton(_ title: String, _ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Image(systemName: symbol)
                    .font(.system(size: 16, weight: .semibold))
                    .frame(height: 19)
                Text(title)
                    .font(.system(size: 8.5, weight: .bold, design: .rounded))
            }
            .foregroundColor(YumakPalette.teal.opacity(0.78))
            .frame(maxWidth: .infinity, minHeight: 40)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var ballDockButton: some View {
        Button {
            page = .ballSelect
        } label: {
            VStack(spacing: 3) {
                YumakBallMark(size: 18, skin: selectedSkin)
                    .frame(height: 19)
                Text("Yumak")
                    .font(.system(size: 8.5, weight: .bold, design: .rounded))
            }
            .foregroundColor(YumakPalette.teal.opacity(0.78))
            .frame(maxWidth: .infinity, minHeight: 40)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func journeyCard(
        _ title: String,
        _ value: String,
        symbol: String,
        accent: Color,
        done: Bool
    ) -> some View {
        HStack(spacing: 5) {
            Image(systemName: done ? "checkmark.circle.fill" : symbol)
                .font(.system(size: done ? 10 : 9.5, weight: .bold))
                .foregroundColor(done ? accent : accent.opacity(0.82))
                .frame(width: 14)
            VStack(alignment: .leading, spacing: 0) {
                Text(title)
                    .font(.system(size: 7.5, weight: .heavy, design: .rounded))
                    .tracking(0.9)
                    .foregroundColor(YumakPalette.teal.opacity(0.55))
                Text(value)
                    .font(.system(size: 10.5, weight: .bold, design: .rounded))
                    .foregroundColor(YumakPalette.ink.opacity(done ? 0.86 : 0.72))
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(done ? accent.opacity(0.14) : Color.white.opacity(0.52))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .strokeBorder(done ? accent.opacity(0.32) : YumakPalette.teal.opacity(0.10), lineWidth: 1)
        )
    }

    private var dailyCard: some View {
        let level = YumakDailyLevels.all[min(dailyIndex, YumakDailyLevels.all.count - 1)]
        let done = dailyDone

        return Button {
            guard !done else { return }
            beginGame(level: 0, daily: true, dailyStage: dailyIndex)
        } label: {
            HStack(spacing: 8) {
                Image(systemName: dailyGoal.symbol)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(YumakPalette.gold)
                    .frame(width: 24)

                VStack(alignment: .leading, spacing: 1) {
                    Text("GÜNÜN OYUNU")
                        .font(.system(size: 7.5, weight: .heavy, design: .rounded))
                        .tracking(1.1)
                        .foregroundColor(YumakPalette.teal.opacity(0.7))
                    Text("ÖZEL  \(level.name)  •  \(dailyGoal.title)  •  \(dailyDream.title)")
                        .font(.system(size: 8.5, weight: .semibold, design: .rounded))
                        .foregroundColor(YumakPalette.ink.opacity(0.7))
                        .lineLimit(1)
                        .minimumScaleFactor(0.62)
                }

                Spacer(minLength: 2)

                VStack(alignment: .trailing, spacing: 1) {
                    if done {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(YumakPalette.mint)
                    } else {
                        Text("BAŞLA")
                            .font(.system(size: 8, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(YumakPalette.teal))
                    }
                    Text("SERİ \(dailyStreak)")
                        .font(.system(size: 7, weight: .bold, design: .rounded))
                        .foregroundColor(YumakPalette.ink.opacity(0.4))
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white.opacity(0.82)))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(YumakPalette.gold.opacity(done ? 0.20 : 0.42), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .disabled(done)
    }

    private func brandLockup(markSize: CGFloat) -> some View {
        HStack(spacing: 10) {
            Image("BrandMark")
                .resizable()
                .scaledToFit()
                .frame(width: markSize, height: markSize)
                .clipShape(RoundedRectangle(cornerRadius: markSize * 0.23, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: markSize * 0.23, style: .continuous)
                        .strokeBorder(YumakPalette.teal.opacity(0.14), lineWidth: 0.8)
                )
                .shadow(color: YumakPalette.ink.opacity(0.18), radius: 5, y: 3)

            VStack(alignment: .leading, spacing: 0) {
                Text("Yumak")
                    .font(.system(size: markSize * 0.70, weight: .bold, design: .serif))
                    .foregroundColor(YumakPalette.ink)
                Text("MIRMIR'IN ATKISI")
                    .font(.system(size: max(7.5, markSize * 0.15), weight: .heavy, design: .rounded))
                    .tracking(1.6)
                    .foregroundColor(YumakPalette.teal.opacity(0.72))
            }
        }
    }

    // MARK: Levels

    private func levelMiniStat(_ symbol: String, _ value: String, tint: Color) -> some View {
        HStack(spacing: 4) {
            Image(systemName: symbol)
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(tint)
            Text(value)
                .font(.system(size: 11.5, weight: .heavy, design: .rounded))
                .foregroundColor(YumakPalette.ink.opacity(0.78))
        }
    }

    private var levelStatDivider: some View {
        Rectangle()
            .fill(YumakPalette.ink.opacity(0.12))
            .frame(width: 1, height: 10)
    }

    private func levelSelect(size: CGSize) -> some View {
        let compact = size.height < 360
        let horizontal = compact ? 22 : max(24, min(size.width * 0.055, 48))
        let vertical = max(10, size.height * 0.028)

        return ZStack {
            YumakPaperBackground()

            VStack(spacing: compact ? 5 : max(7, size.height * 0.018)) {
                levelScreenHeader(compact: compact)
                nextLevelCard(compact: compact)

                ScrollViewReader { proxy in
                    ScrollView(.vertical, showsIndicators: false) {
                        levelBoard()
                            .padding(.bottom, 28)
                    }
                    .frame(maxHeight: .infinity, alignment: .top)
                    .onAppear {
                        scrollLevelBoard(proxy)
                    }
                    .onChange(of: levelChapter) { _ in
                        scrollLevelBoard(proxy)
                    }
                }
            }
            .frame(maxWidth: 860)
            .padding(screenPadding(horizontal: horizontal, vertical: vertical))
        }
        .overlay(alignment: .bottom) {
            if let notice = levelLockedNotice {
                Text(notice)
                    .font(.system(size: 11.5, weight: .bold, design: .rounded))
                    .foregroundColor(YumakPalette.paper)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(YumakPalette.ink.opacity(0.86)))
                    .overlay(Capsule().strokeBorder(YumakPalette.gold.opacity(0.34), lineWidth: 1))
                    .padding(.bottom, 30 + max(windowSafeInsets.bottom, windowSafeInsets.top))
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: levelLockedNotice)
    }

    private func levelScreenHeader(compact: Bool) -> some View {
        HStack(alignment: .center, spacing: 12) {
            Button {
                page = .home
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(YumakPalette.teal)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(Color.white.opacity(0.64)))
                    .overlay(
                        Circle()
                            .strokeBorder(YumakPalette.teal.opacity(0.14), lineWidth: 1)
                            .allowsHitTesting(false)
                    )
            }
            .buttonStyle(YumakNavButtonStyle())
            .accessibilityLabel("Atölyeye dön")

            VStack(alignment: .leading, spacing: 3) {
                Text("Bölümler")
                    .font(.system(size: compact ? 28 : 33, weight: .bold, design: .serif))
                    .foregroundColor(YumakPalette.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                HStack(spacing: 8) {
                    levelMiniStat("square.grid.3x3.fill", "\(progress.rows)/\(progress.totalRows)", tint: YumakPalette.teal)
                    levelStatDivider
                    levelMiniStat("star.fill", "\(progress.earnedStars)/\(progress.totalStars)", tint: YumakPalette.gold)
                    levelStatDivider
                    levelMiniStat("crown.fill", "\(progress.trialClearedCount)/\(progress.totalTrialLevels)", tint: YumakPalette.lavender)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(
                    "\(progress.rows) / \(progress.totalRows) bölüm, "
                        + "\(progress.earnedStars) / \(progress.totalStars) yıldız, "
                        + "\(progress.trialClearedCount) / \(progress.totalTrialLevels) taç"
                )
            }

            Spacer(minLength: 6)

            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.58))
                Circle()
                    .strokeBorder(YumakPalette.teal.opacity(0.12), lineWidth: 1)
                YumakBallMark(size: compact ? 30 : 36, skin: selectedSkin)
            }
            .frame(width: compact ? 46 : 52, height: compact ? 46 : 52)
            .shadow(color: YumakPalette.ink.opacity(0.10), radius: 8, y: 4)
            .accessibilityHidden(true)
        }
    }

    private func nextLevelCard(compact: Bool) -> some View {
        let index = min(progress.unlockedIndex, progress.totalRows - 1)
        let spec = YumakLevels.all[index]
        let chapterIndex = min(YumakChapter.allCases.count - 1, index / yumakLevelsPerChapter)
        let chapter = YumakChapter(rawValue: chapterIndex) ?? .sewingRoom
        let accent = Color(uiColor: chapter.accent)
        let stars = progress.stars(for: index)
        let allDone = progress.rows >= progress.totalRows
        let target = timeString(progress.speedTarget(for: index))
        let title = allDone ? "Atölyeye dön" : spec.name

        return Button {
            if allDone {
                page = .home
            } else {
                beginGame(
                    level: index,
                    tutorial: !tutorialSeen && progress.rows == 0 && index == 0
                )
            }
        } label: {
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(accent.opacity(0.18))
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(accent.opacity(0.28), lineWidth: 1)
                    Text(String(format: "%02d", index + 1))
                        .font(.system(size: compact ? 15 : 17, weight: .heavy, design: .rounded))
                        .foregroundColor(YumakPalette.ink)
                }
                .frame(width: compact ? 38 : 42, height: compact ? 38 : 42)

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(allDone ? "Yolculuk tamam" : "Sıradaki bölüm")
                            .font(.system(size: compact ? 8 : 8.8, weight: .heavy, design: .rounded))
                            .foregroundColor(YumakPalette.teal.opacity(0.88))
                        Text(chapter.displayName)
                            .font(.system(size: compact ? 8 : 8.8, weight: .semibold, design: .rounded))
                            .foregroundColor(YumakPalette.ink.opacity(0.54))
                            .lineLimit(1)
                        Spacer(minLength: 4)
                        HStack(spacing: 2.5) {
                            ForEach(0..<3, id: \.self) { star in
                                Image(systemName: star < stars ? "star.fill" : "star")
                                    .font(.system(size: compact ? 10 : 11, weight: .bold))
                                    .foregroundColor(star < stars ? YumakPalette.gold : YumakPalette.ink.opacity(0.22))
                                    .shadow(color: star < stars ? YumakPalette.gold.opacity(0.36) : .clear, radius: 2, y: 1)
                            }
                        }
                    }
                    HStack(spacing: 6) {
                        Text(title)
                            .font(.system(size: compact ? 14.5 : 16, weight: .bold, design: .serif))
                            .foregroundColor(YumakPalette.ink)
                            .lineLimit(1)
                            .minimumScaleFactor(0.72)
                        Spacer(minLength: 4)
                        HStack(spacing: 3) {
                            Image(systemName: "stopwatch")
                                .font(.system(size: compact ? 8 : 9, weight: .bold))
                            Text(target)
                                .font(.system(size: compact ? 9 : 10, weight: .bold, design: .rounded))
                        }
                        .foregroundColor(YumakPalette.teal.opacity(0.86))
                    }
                }

                Image(systemName: allDone ? "house.fill" : "play.fill")
                    .font(.system(size: 11, weight: .black))
                    .foregroundColor(.white)
                    .frame(width: compact ? 32 : 36, height: compact ? 32 : 36)
                    .background(
                        Circle().fill(
                            LinearGradient(
                                colors: [YumakPalette.gold, Color(red: 0.91, green: 0.60, blue: 0.24)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    )
                    .overlay(Circle().strokeBorder(Color.white.opacity(0.50), lineWidth: 1))
                    .shadow(color: YumakPalette.gold.opacity(0.28), radius: 5, y: 2)
            }
            .padding(.horizontal, 11)
            .padding(.vertical, compact ? 6 : 7)
            .background(
                RoundedRectangle(cornerRadius: 17, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color.white.opacity(0.78), accent.opacity(0.09)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 17, style: .continuous)
                    .strokeBorder(accent.opacity(0.20), lineWidth: 1)
                    .allowsHitTesting(false)
            )
            .shadow(color: YumakPalette.ink.opacity(0.07), radius: 8, y: 4)
        }
        .buttonStyle(YumakCardButtonStyle())
        .accessibilityLabel(allDone ? "Atölyeye dön" : "Sıradaki bölüm: \(spec.name)")
        .accessibilityValue(allDone ? "" : "\(stars) yıldız, hız hedefi \(target)")
        .accessibilityHint(allDone ? "" : "Bölümü başlat")
    }

    private func scrollLevelBoard(_ proxy: ScrollViewProxy) {
        DispatchQueue.main.async {
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.35)) {
                proxy.scrollTo(levelChapter, anchor: .center)
            }
        }
    }

    private func levelBoard() -> some View {
        VStack(spacing: 7) {
            ForEach(YumakChapter.allCases, id: \.rawValue) { chapter in
                levelWorldStrip(chapter)
                    .id(chapter.rawValue)
            }
        }
    }

    private func levelWorldStrip(_ chapter: YumakChapter) -> some View {
        let count = progress.completedCount(chapter: chapter.rawValue)
        let accent = Color(uiColor: chapter.accent)
        let selected = chapter.rawValue == levelChapter
        let shortName: String
        switch chapter {
        case .sewingRoom: shortName = "Yün"
        case .buttonKingdom: shortName = "Düğme"
        case .threadFactory: shortName = "İplik"
        case .giantMachine: shortName = "Makine"
        case .bigBasket: shortName = "Sepet"
        }

        return HStack(spacing: 9) {
            VStack(spacing: 1) {
                ZStack {
                    Circle().fill(accent.opacity(selected ? 0.24 : 0.16))
                    Image(systemName: chapter.symbol)
                        .font(.system(size: 12.5, weight: .bold))
                        .foregroundColor(accent)
                }
                .frame(width: 27, height: 27)

                Text(shortName)
                    .font(.system(size: 10, weight: .heavy, design: .rounded))
                    .foregroundColor(YumakPalette.teal)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)

                Text("\(count)/\(yumakLevelsPerChapter)")
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .foregroundColor(YumakPalette.ink.opacity(0.68))
            }
            .frame(width: 52)
            .padding(.vertical, 5)
            .background(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [accent.opacity(selected ? 0.18 : 0.10), accent.opacity(selected ? 0.06 : 0.03)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .strokeBorder(selected ? accent.opacity(0.38) : accent.opacity(0.10), lineWidth: selected ? 1.2 : 0.8)
            )
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(shortName) dünyası, \(count) / \(yumakLevelsPerChapter) bölüm tamam")

            HStack(spacing: 4) {
                ForEach(0..<yumakLevelsPerChapter, id: \.self) { offset in
                    levelSquare(
                        index: chapter.rawValue * yumakLevelsPerChapter + offset
                    )
                }
            }
        }
        .padding(selected ? 7 : 6)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(selected ? 0.80 : 0.58),
                            accent.opacity(selected ? 0.12 : 0.05)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(
                    selected ? accent.opacity(0.40) : YumakPalette.ink.opacity(0.07),
                    lineWidth: selected ? 1.4 : 1
                )
        )
        .shadow(color: selected ? accent.opacity(0.18) : YumakPalette.ink.opacity(0.07), radius: selected ? 10 : 6, y: 4)
    }

    private func levelSquare(index: Int) -> some View {
        let spec = YumakLevels.all[index]
        let done = progress.isCompleted(index)
        let unlocked = index <= progress.unlockedIndex || done
        let current = index == progress.unlockedIndex && !done
        let starCount = progress.stars(for: index)
        let starFills = (0..<3).map { $0 < starCount }
        let tileAccent = levelTileAccent(index: index)
        let tileColors: [Color] = current
            ? [Color(red: 0.12, green: 0.46, blue: 0.49), YumakPalette.teal]
            : (done
                ? [tileAccent.opacity(0.36), tileAccent.opacity(0.13)]
                : [Color.white.opacity(0.66), Color.white.opacity(0.34)])

        return Button {
            guard unlocked else {
                let notice = "Bölüm \(index + 1) kilitli. Önce \(index). bölümü tamamla."
                levelLockedNotice = notice
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) {
                    if levelLockedNotice == notice { levelLockedNotice = nil }
                }
                return
            }
            beginGame(
                level: index,
                tutorial: !tutorialSeen && progress.rows == 0 && index == 0
            )
        } label: {
            GeometryReader { geo in
                let side = max(1, min(geo.size.width, geo.size.height))
                let numberSize = max(13, min(18, side * 0.27))
                let starSize = max(9.5, min(13, side * 0.20))
                ZStack {
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: tileColors,
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .strokeBorder(
                            current
                                ? Color.white.opacity(0.42)
                                : (done ? tileAccent.opacity(0.52) : YumakPalette.ink.opacity(0.08)),
                            lineWidth: current ? 1.3 : 1
                        )

                    if current {
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .strokeBorder(YumakPalette.gold.opacity(0.90), lineWidth: 1.5)
                            .padding(2)
                            .allowsHitTesting(false)
                    }

                    VStack(spacing: max(2, side * 0.045)) {
                        Text(String(format: "%02d", index + 1))
                            .font(.system(size: numberSize, weight: .heavy, design: .rounded))
                            .foregroundColor(current ? .white : (done ? YumakPalette.ink : YumakPalette.ink.opacity(0.46)))

                        if unlocked {
                            HStack(spacing: max(2, side * 0.03)) {
                                ForEach(0..<3, id: \.self) { star in
                                    Image(systemName: starFills[star] ? "star.fill" : "star")
                                        .font(.system(size: starSize, weight: .bold))
                                        .foregroundColor(starFills[star]
                                                         ? YumakPalette.gold
                                                         : (current ? Color.white.opacity(0.44) : YumakPalette.ink.opacity(0.24)))
                                        .shadow(
                                            color: starFills[star] ? YumakPalette.gold.opacity(0.46) : .clear,
                                            radius: 2,
                                            y: 1
                                        )
                                }
                            }
                        } else {
                            Image(systemName: "lock.fill")
                                .font(.system(size: max(10, side * 0.17), weight: .bold))
                                .foregroundColor(YumakPalette.ink.opacity(0.34))
                        }
                    }
                    .padding(.vertical, max(3, side * 0.055))
                }
                .frame(width: geo.size.width, height: geo.size.height)
                .shadow(
                    color: current
                        ? YumakPalette.teal.opacity(0.28)
                        : YumakPalette.ink.opacity(done ? 0.10 : 0.05),
                    radius: current ? 7 : 4,
                    y: 3
                )
            }
            .aspectRatio(1, contentMode: .fit)
        }
        .buttonStyle(YumakCardButtonStyle())
        .opacity(unlocked ? 1 : 0.60)
        .accessibilityLabel("Bölüm \(index + 1): \(spec.name)")
        .accessibilityHint(unlocked ? "Bölümü başlat" : "Önce önceki bölümü tamamla")
        .accessibilityValue(
            unlocked
                ? "\(starCount) yıldız"
                    + (progress.hasSpeedSeal(index) ? ", hız mührü" : "")
                    + (progress.has(level: index, challenge: .rush) ? ", ip ustası" : "")
                : "Kilitli"
        )
    }

    private func levelTileAccent(index: Int) -> Color {
        let palette: [Color] = [
            YumakPalette.mint,
            YumakPalette.gold,
            YumakPalette.lavender,
            YumakPalette.rose,
            YumakPalette.teal,
            Color(red: 0.46, green: 0.72, blue: 0.86),
            Color(red: 0.93, green: 0.62, blue: 0.40),
            Color(red: 0.64, green: 0.78, blue: 0.46)
        ]
        return palette[index % palette.count]
    }

    // MARK: Settings

    private func settings(size: CGSize) -> some View {
        ZStack {
            YumakPaperBackground()

            ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: max(12, size.height * 0.03)) {
                HStack(spacing: 12) {
                    Button {
                        page = .home
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(YumakPalette.teal)
                            .frame(width: 44, height: 44)
                            .background(Circle().fill(Color.white.opacity(0.62)))
                            .overlay(
                                Circle()
                                    .stroke(YumakPalette.teal.opacity(0.16), lineWidth: 1)
                                    .allowsHitTesting(false)
                            )
                    }
                    .buttonStyle(YumakNavButtonStyle())
                    .accessibilityLabel("Atölyeye dön")

                    VStack(alignment: .leading, spacing: 1) {
                        Text("Ayarlar")
                            .font(.system(size: size.height < 360 ? 24 : 28, weight: .bold, design: .serif))
                            .foregroundColor(YumakPalette.ink)
                        Text("Ses, titreşim ve kontrol düzeni.")
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundColor(YumakPalette.ink.opacity(0.64))
                    }

                    Spacer()
                }

                HStack(alignment: .top, spacing: 14) {
                    VStack(alignment: .leading, spacing: 8) {
                        settingsSectionHeader("Ses", symbol: "speaker.wave.2.fill", tint: YumakPalette.teal)

                        YumakSettingsPanel(section: .audio)
                            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.white.opacity(0.62)))
                            .overlay(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .strokeBorder(YumakPalette.teal.opacity(0.12), lineWidth: 1)
                                    .allowsHitTesting(false)
                            )

                        Text("Müzik ve ses hemen uygulanır.")
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .foregroundColor(YumakPalette.ink.opacity(0.62))
                    }
                    .frame(maxWidth: .infinity, alignment: .topLeading)

                    VStack(alignment: .leading, spacing: 8) {
                        settingsSectionHeader("Kontrol ve bilgi", symbol: "slider.horizontal.3", tint: YumakPalette.lavender)

                        YumakSettingsPanel(showsVersion: true, section: .controls)
                            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.white.opacity(0.62)))
                            .overlay(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .strokeBorder(YumakPalette.lavender.opacity(0.14), lineWidth: 1)
                                    .allowsHitTesting(false)
                            )

                        Text("Sol el düzeni bir sonraki bölümde geçerli olur.")
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .foregroundColor(YumakPalette.ink.opacity(0.62))
                    }
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                }
                .frame(maxWidth: 740)

                Text("Marka: Phosphor Icons (MIT) · Arayüz: SF Symbols")
                    .font(.system(size: 9.5, weight: .medium, design: .rounded))
                    .foregroundColor(YumakPalette.ink.opacity(0.56))
                    .frame(maxWidth: 740)

                Spacer(minLength: 0)
            }
            .padding(screenPadding(
                horizontal: max(26, size.width * 0.06),
                vertical: max(12, size.height * 0.035)
            ))
            }
        }
    }

    private func settingsSectionHeader(_ title: String, symbol: String, tint: Color) -> some View {
        HStack(spacing: 6) {
            Image(systemName: symbol)
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(tint)
            Text(title)
                .font(.system(size: 11, weight: .heavy, design: .rounded))
                .foregroundColor(YumakPalette.ink.opacity(0.62))
        }
    }

    // MARK: Introduction

    private func introduction(size: CGSize) -> some View {
        let compact = size.height < 360
        let horizontalPadding = max(28, size.width * 0.055)
        let cardHeight: CGFloat = compact ? 112 : 128

        return ZStack {
            YumakModernBackdrop()

            VStack(spacing: compact ? 7 : 9) {
                HStack(alignment: .center, spacing: 10) {
                    Image("BrandMark")
                        .resizable()
                        .scaledToFit()
                        .frame(width: compact ? 28 : 34, height: compact ? 28 : 34)
                        .clipShape(RoundedRectangle(cornerRadius: compact ? 7 : 8.5, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: compact ? 7 : 8.5, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
                        )

                    VStack(alignment: .leading, spacing: 1) {
                        Text("Nasıl oynanır?")
                            .font(.system(size: compact ? 23 : 27, weight: .bold, design: .serif))
                            .foregroundColor(YumakPalette.paper)
                        Text("Sekiz kısa adımda oyunu öğren. Kartları kaydır.")
                            .font(.system(size: compact ? 11 : 12, weight: .medium, design: .rounded))
                            .foregroundColor(YumakPalette.paper.opacity(0.70))
                    }

                    Spacer(minLength: 8)

                    Button {
                        page = .home
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "xmark")
                                .font(.system(size: compact ? 8 : 9, weight: .bold))
                            Text("Kapat")
                        }
                        .font(.system(size: compact ? 11 : 12, weight: .bold, design: .rounded))
                        .foregroundColor(YumakPalette.paper.opacity(0.88))
                        .padding(.horizontal, compact ? 13 : 16)
                        .frame(minHeight: 44)
                        .background(Capsule().fill(Color.white.opacity(0.08)))
                        .overlay(Capsule().stroke(Color.white.opacity(0.14), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }

                ScrollView(.vertical, showsIndicators: false) {
                    LazyVGrid(
                        columns: [
                            GridItem(.flexible(), spacing: 8),
                            GridItem(.flexible(), spacing: 8)
                        ],
                        spacing: compact ? 6 : 8
                    ) {
                        guideCard(
                            kind: .move,
                            number: "01",
                            title: "Yuvarla ve zıpla",
                            text: "Sol/sağ oklarla yuvarlan, büyük altın ZIPLA düğmesiyle zıpla. Üç canın var; iğnelerden ve boşluklardan uzak dur.",
                            height: cardHeight,
                            compact: compact
                        )
                        guideCard(
                            kind: .collect,
                            number: "02",
                            title: "Yün topla",
                            text: "Her 2 yün İp Gücü verir; güç sırasında yün toplamak süreyi uzatır. Yıldızlar bölüm sonunda açılır.",
                            height: cardHeight,
                            compact: compact
                        )
                        guideCard(
                            kind: .stomp,
                            number: "03",
                            title: "Kırmızı kelebeği ez",
                            text: "Kırmızı-turuncu dikenli kelebekler yerde gezinir; çarparsan yanarsın. Üstüne inince sargı çözülür, kelebek özgür kalır.",
                            height: cardHeight,
                            compact: compact
                        )
                        guideCard(
                            kind: .goal,
                            number: "04",
                            title: "Köprü ve sepet",
                            text: "Bölüm sonunda geniş bir boşluk var: hareketli platforma bin, dur, karşıya geç. Bayrak ilerlemeyi kaydeder; sepete gir.",
                            height: cardHeight,
                            compact: compact
                        )
                        guideCard(
                            kind: .swing,
                            number: "05",
                            title: "İp salıncağı",
                            text: "İsteğe bağlı: salıncak halkası yakınında havadayken ZIPLA’ya tekrar bas. İpe tutun, sallan; bırakmak için tekrar bas.",
                            height: cardHeight,
                            compact: compact
                        )
                        guideCard(
                            kind: .glide,
                            number: "06",
                            title: "Yün paraşütü",
                            text: "İsteğe bağlı: \(parachuteLevelList) bölümlerinde havadayken ZIPLA’ya bir kez bas; paraşüt açılır ve inişe kadar açık kalır. Yıldız ve puanı etkilemez.",
                            height: cardHeight,
                            compact: compact
                        )
                        guideCard(
                            kind: .trial,
                            number: "07",
                            title: "Ustalık turu",
                            text: "İnternet gerektirmez, tek kişiliktir. Her dünyada ekstra zorlu bir tur; 3 canın olur, bitirince taç kazanırsın.",
                            height: cardHeight,
                            compact: compact
                        )
                        guideCard(
                            kind: .boss,
                            number: "08",
                            title: "Dev engeli durdur",
                            text: "Dünyanın sonunda dev bir engel var: 3 mekanizmayı aç, kırmızı çekirdeğe zıpla, sepet açılsın.",
                            height: cardHeight,
                            compact: compact
                        )
                    }
                    .padding(.bottom, 2)
                }
                .frame(maxHeight: .infinity)

                HStack(spacing: 8) {
                    Text("1★ bitiş  •  2★ tüm yün veya 0 düşme  •  3★ tüm yün ve 0 düşme")
                        .font(.system(size: compact ? 9.5 : 10.5, weight: .semibold, design: .rounded))
                        .foregroundColor(YumakPalette.paper.opacity(0.72))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)

                    Spacer(minLength: 8)
                    modernPlayButton(compact: compact)
                }
            }
            .padding(screenPadding(
                horizontal: horizontalPadding,
                vertical: compact ? 9 : 12
            ))
        }
    }

    private func guideCard(
        kind: YumakGuideKind,
        number: String,
        title: String,
        text: String,
        height: CGFloat,
        compact: Bool
    ) -> some View {
        HStack(spacing: compact ? 8 : 10) {
            YumakGuideArtView(kind: kind, size: compact ? 66 : 88)

            VStack(alignment: .leading, spacing: compact ? 1 : 2) {
                Text(number)
                    .font(.system(size: compact ? 8.5 : 9, weight: .heavy, design: .rounded))
                    .tracking(0.8)
                    .foregroundColor(YumakPalette.gold)
                Text(title)
                    .font(.system(size: compact ? 12 : 13, weight: .heavy, design: .rounded))
                    .foregroundColor(YumakPalette.paper)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Text(text)
                    .font(.system(size: compact ? 10 : 11, weight: .medium, design: .rounded))
                    .foregroundColor(YumakPalette.paper.opacity(0.76))
                    .lineLimit(4)
                    .minimumScaleFactor(0.80)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }

            Spacer(minLength: 0)
        }
        .padding(compact ? 7 : 9)
        .frame(maxWidth: .infinity, minHeight: height, maxHeight: height, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.white.opacity(0.065)))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
        )
    }

    private func guidePanel<Content: View>(
        title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 9, weight: .heavy, design: .rounded))
                .tracking(1.1)
                .foregroundColor(YumakPalette.teal)
            content()
        }
        .padding(11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.white.opacity(0.60)))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(YumakPalette.teal.opacity(0.14), style: StrokeStyle(lineWidth: 1, dash: [5, 5]))
        )
    }

    private func starGuide(number: String, text: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: "star.fill")
                .font(.system(size: 7, weight: .bold))
                .foregroundColor(YumakPalette.gold)
            Text(number)
                .font(.system(size: 8, weight: .heavy, design: .rounded))
                .foregroundColor(YumakPalette.gold)
            Text(text)
                .font(.system(size: 9.5, weight: .medium, design: .rounded))
                .foregroundColor(YumakPalette.ink.opacity(0.72))
                .lineLimit(1)
                .minimumScaleFactor(0.72)
        }
    }

    private func guideRow(symbol: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 5) {
            Image(systemName: symbol)
                .font(.system(size: 9, weight: .semibold))
                .foregroundColor(YumakPalette.teal)
                .frame(width: 12)
            Text(text)
                .font(.system(size: 9.5, weight: .medium, design: .rounded))
                .foregroundColor(YumakPalette.ink.opacity(0.72))
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func introCard(symbol: String, title: String, text: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: symbol)
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(YumakPalette.teal)
                .frame(width: 44, height: 44)
                .background(RoundedRectangle(cornerRadius: 10).fill(YumakPalette.paleMint.opacity(0.7)))
            Text(title)
                .font(.system(size: 9.8, weight: .heavy, design: .rounded))
                .tracking(1.2)
                .foregroundColor(YumakPalette.teal)
            Text(text)
                .font(.system(size: 11.2, weight: .medium, design: .rounded))
                .foregroundColor(YumakPalette.ink.opacity(0.78))
                .fixedSize(horizontal: false, vertical: true)
                .lineSpacing(1)
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.white.opacity(0.58)))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
            .strokeBorder(YumakPalette.teal.opacity(0.16), style: StrokeStyle(lineWidth: 1, dash: [5, 5])))
    }

    // MARK: Complete

    private func scoreParts(_ result: YumakRunResult) -> [YumakScorePart] {
        var parts: [YumakScorePart] = [
            YumakScorePart(id: "finish", title: "Bitiş", symbol: "flag.checkered", points: 300, maximum: 300)
        ]

        let yarnRatio = result.yarnTotal > 0
            ? min(1.0, Double(result.yarn) / Double(result.yarnTotal))
            : 1.0
        let yarnPoints = result.yarn >= result.yarnTotal
            ? 300
            : Int(200 * yarnRatio)
        parts.append(YumakScorePart(
            id: "yarn",
            title: "Yün",
            symbol: "circle.hexagongrid.fill",
            points: yarnPoints,
            maximum: 300
        ))

        let cleanPoints = result.falls == 0
            ? 350
            : max(0, 150 - result.falls * 50)
        parts.append(YumakScorePart(
            id: "clean",
            title: "Temiz",
            symbol: "checkmark.seal.fill",
            points: cleanPoints,
            maximum: 350
        ))

        let target = progress.speedTarget(for: result.level)
        let speedPoints: Int
        if result.seconds <= target {
            speedPoints = 300 + min(100, max(0, Int((target - result.seconds) * 10)))
        } else {
            speedPoints = max(0, Int(300 * (1 - (result.seconds - target) / target)))
        }
        parts.append(YumakScorePart(
            id: "speed",
            title: "Hız",
            symbol: "stopwatch.fill",
            points: speedPoints,
            maximum: 400
        ))

        // Paraşüt, salıncak, kurtarma ve benzeri isteğe bağlı stiller
        // bilinçli olarak puana katılmıyor. Oyuncu bunları kullanmadan da
        // tam puan hedefleyebilir.
        if result.maxCombo >= 3 {
            parts.append(YumakScorePart(
                id: "combo",
                title: "Kombo",
                symbol: "flame.fill",
                points: min(150, (result.maxCombo - 2) * 25),
                maximum: 150
            ))
        }

        var stageBonus = 0
        if !lastDailyAttempted, lastExtraMode == nil {
            let spec = YumakLevels.all[min(result.level, YumakLevels.all.count - 1)]
            if spec.trial { stageBonus += 150 }
            if spec.boss != nil { stageBonus += 250 }
        }
        if lastDailyAttempted, lastDailySuccess { stageBonus += 150 }
        if stageBonus > 0 {
            parts.append(YumakScorePart(
                id: "stage",
                title: "Ekstra",
                symbol: "sparkles",
                points: stageBonus,
                maximum: max(1, stageBonus)
            ))
        }

        return parts
    }

    private func runScore(_ result: YumakRunResult) -> Int {
        scoreParts(result).reduce(0) { $0 + $1.points }
    }

    private func completion(size: CGSize) -> some View {
        let result = lastResult
        let level = result?.level ?? currentLevel
        let dailyResult = lastDailyAttempted
        let extraResult = lastExtraMode
        let dailySpec = YumakDailyLevels.all[min(currentDailyStage, YumakDailyLevels.all.count - 1)]
        let campaignSpec = YumakLevels.all[min(level, YumakLevels.all.count - 1)]
        let finalLevel = !dailyResult && extraResult == nil && level == progress.totalRows - 1
        let chapterIndex = min(
            YumakChapter.allCases.count - 1,
            (dailyResult ? dailySpec.chapter : campaignSpec.chapter)
        )
        let chapter = YumakChapter(rawValue: chapterIndex) ?? .sewingRoom
        let chapterDone = !dailyResult && extraResult == nil && progress.isCompleted(
            chapterIndex * yumakLevelsPerChapter + yumakLevelsPerChapter - 1
        )
        let compact = size.height < 440
        let tight = size.height < 360
        let runStars = completionRunStars(result)
        let allYarn = result.map { $0.yarn >= $0.yarnTotal }
            ?? ((dailyResult || extraResult != nil) ? false : progress.has(level: level, challenge: .allYarn))
        let clean = result.map { $0.falls == 0 }
            ?? ((dailyResult || extraResult != nil) ? false : progress.has(level: level, challenge: .clean))
        let artCaption: String? = dailyResult
            ? "GÜNÜN OYUNU"
            : (extraResult == .chill ? "SAKİN TUR" : (extraResult == .speed ? "HIZLI TUR" : nil))

        let cheer: String
        if extraResult == .speed, !lastExtraSuccess {
            cheer = "İyi deneme!"
        } else if runStars >= 3 {
            cheer = "Mükemmel!"
        } else if runStars == 2 {
            cheer = "Harika!"
        } else {
            cheer = "Tamamlandı!"
        }
        let context: String
        if let extra = extraResult {
            if extra == .chill {
                context = "Sakin tur tamamlandı • Tuzaklar zararsızdı."
            } else {
                let target = Int(progress.speedTarget(for: lastExtraLevel))
                context = lastExtraSuccess
                    ? "Hızlı tur tamam! Hedef süreyi geçtin."
                    : "Hızlı tur • Hedef süre \(target) sn"
            }
        } else if dailyResult {
            context = lastDailySuccess
                ? "Günün oyunu tamam! Seri \(dailyStreak)."
                : "Günün oyunu denemesi kaydedildi."
        } else if finalLevel {
            context = "Atkı tamamlandı!"
        } else if let boss = campaignSpec.boss {
            context = "\(boss.displayTitle) durdu!"
        } else if campaignSpec.trial {
            context = "Ustalık turu tamam! Taç kazandın."
        } else if chapterDone {
            context = "\(chapter.displayName) tamam!"
        } else {
            context = "Bölüm \(level + 1) tamamlandı"
        }
        let tip: String
        if let extra = extraResult {
            if extra == .chill {
                tip = "Kendi hızında oynadın; tuzaklar sana zarar vermedi."
            } else {
                let target = Int(progress.speedTarget(for: lastExtraLevel))
                let seconds = result?.seconds ?? 0
                tip = lastExtraSuccess
                    ? "Hedef \(target) sn • süren \(timeString(seconds))"
                    : "Hedef \(target) sn • süren \(timeString(seconds)) • tekrar dene"
            }
        } else if dailyResult {
            tip = lastDailySuccess
                ? "Günün hedefi tamamlandı; yarın yeni bir özel bölüm geliyor."
                : "Günün hedefi: \(dailyGoal.title) • yarın yeni bir özel bölüm."
        } else if runStars >= 3 {
            tip = "Tüm yünü topladın ve hiç düşmedin."
        } else if allYarn {
            tip = "Tüm yünü topladın. 3. yıldız için hiç düşme."
        } else if clean {
            tip = "Hiç düşmedin. 3. yıldız için tüm yünü topla."
        } else {
            tip = "2. yıldız için tüm yünü topla ya da hiç düşme."
        }

        let artWidth = min(
            size.width * (compact ? 0.26 : 0.27),
            compact ? (tight ? 140 : 168) : 232
        )
        let sideSpacing: CGFloat = compact ? 12 : max(18, size.width * 0.03)
        let panelPadding: CGFloat = tight ? 11 : (compact ? 14 : 18)
        let sectionSpacing: CGFloat = tight ? 5 : (compact ? 8 : 10)

        return ZStack {
            YumakPaperBackground()
            YumakCelebrationBackdrop()

            HStack(alignment: .center, spacing: sideSpacing) {
                VStack(spacing: compact ? 5 : 8) {
                    ZStack {
                        if finalLevel {
                            YumakMirmirArt(size: artWidth, skin: selectedSkin)
                                .frame(width: artWidth, height: artWidth)
                                .shadow(color: YumakPalette.ink.opacity(0.14), radius: 18, y: 11)
                        } else {
                            YumakVictoryArt(
                                size: artWidth,
                                skin: selectedSkin,
                                stars: runStars,
                                levelNumber: level + 1,
                                tint: Color(uiColor: chapter.accent),
                                caption: artCaption
                            )
                            .frame(width: artWidth, height: artWidth)
                        }
                    }
                    .frame(width: artWidth, height: artWidth)

                    if let result = result {
                        completionScorePill(result, compact: compact, tight: tight)
                    }
                }
                .frame(width: artWidth)

                VStack(alignment: .leading, spacing: sectionSpacing) {
                    VStack(alignment: .leading, spacing: tight ? 1 : 2) {
                        Text(cheer)
                            .font(.system(
                                size: tight ? 26 : (compact ? 30 : 36),
                                weight: .bold,
                                design: .serif
                            ))
                            .foregroundColor(YumakPalette.ink)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                        Text(context)
                            .font(.system(
                                size: tight ? 11 : (compact ? 12 : 14),
                                weight: .semibold,
                                design: .rounded
                            ))
                            .foregroundColor(YumakPalette.teal.opacity(0.86))
                            .lineLimit(1)
                            .minimumScaleFactor(0.78)
                    }

                    YumakResultStars(
                        runStars: runStars,
                        starSize: tight ? 34 : (compact ? 42 : 50)
                    )

                    Text(tip)
                        .font(.system(
                            size: tight ? 10.5 : (compact ? 11.5 : 13),
                            weight: .medium,
                            design: .rounded
                        ))
                        .foregroundColor(YumakPalette.ink.opacity(0.68))
                        .lineLimit(2)
                        .minimumScaleFactor(0.82)
                        .fixedSize(horizontal: false, vertical: true)

                    if lastDailyAttempted {
                        HStack(spacing: 5) {
                            Image(systemName: lastDailySuccess ? "checkmark.seal.fill" : "exclamationmark.circle.fill")
                                .font(.system(size: tight ? 9 : 10.5, weight: .bold))
                            Text(lastDailySuccess
                                 ? "Günün oyunu tamam • seri \(dailyStreak)"
                                 : "Günün hedefi: \(dailyGoal.title)")
                                .font(.system(size: tight ? 9.5 : 10.5, weight: .bold, design: .rounded))
                                .lineLimit(1)
                                .minimumScaleFactor(0.78)
                        }
                        .foregroundColor(lastDailySuccess ? YumakPalette.wood : YumakPalette.teal)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(
                            Capsule().fill(
                                (lastDailySuccess ? YumakPalette.gold : YumakPalette.teal).opacity(0.10)
                            )
                        )
                        .overlay(
                            Capsule().strokeBorder(
                                (lastDailySuccess ? YumakPalette.gold : YumakPalette.teal).opacity(0.24),
                                lineWidth: 0.9
                            )
                        )
                    } else if let extra = extraResult {
                        HStack(spacing: 5) {
                            Image(systemName: extra.symbol)
                                .font(.system(size: tight ? 9 : 10.5, weight: .bold))
                            Text(extra == .chill
                                 ? "Sakin tur • serbest mod"
                                 : (lastExtraSuccess
                                    ? "Hızlı tur • hedef tamam"
                                    : "Hızlı tur • hedef \(Int(progress.speedTarget(for: lastExtraLevel))) sn"))
                                .font(.system(size: tight ? 9.5 : 10.5, weight: .bold, design: .rounded))
                                .lineLimit(1)
                                .minimumScaleFactor(0.78)
                        }
                        .foregroundColor(extra == .chill ? YumakPalette.teal : YumakPalette.wood)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(
                            Capsule().fill(
                                (extra == .chill ? YumakPalette.mint : YumakPalette.gold).opacity(0.14)
                            )
                        )
                        .overlay(
                            Capsule().strokeBorder(
                                (extra == .chill ? YumakPalette.mint : YumakPalette.gold).opacity(0.30),
                                lineWidth: 0.9
                            )
                        )
                    }

                    completionActions(
                        level: level,
                        finalLevel: finalLevel,
                        compact: compact,
                        tight: tight
                    )
                }
                .padding(panelPadding)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .fill(Color.white.opacity(0.78))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .strokeBorder(
                            lastScoreWasRecord ? YumakPalette.gold.opacity(0.44) : YumakPalette.teal.opacity(0.14),
                            lineWidth: lastScoreWasRecord ? 1.4 : 1
                        )
                        .allowsHitTesting(false)
                )
                .shadow(
                    color: lastScoreWasRecord ? YumakPalette.gold.opacity(0.16) : YumakPalette.ink.opacity(0.10),
                    radius: 18,
                    y: 10
                )
            }
            .padding(screenPadding(
                horizontal: max(18, size.width * 0.05),
                vertical: tight ? 7 : (compact ? 8 : max(12, size.height * 0.03))
            ))
        }
    }

    private func completionActions(
        level: Int,
        finalLevel: Bool,
        compact: Bool,
        tight: Bool
    ) -> some View {
        let specialResult = lastExtraMode != nil || lastDailyAttempted
        let primaryTitle: String
        let primarySymbol: String
        if lastExtraMode != nil {
            primaryTitle = "Ana ekrana dön"
            primarySymbol = "house.fill"
        } else if lastDailyAttempted {
            primaryTitle = lastDailySuccess ? "Ana ekrana dön" : "Hedefi tekrar dene"
            primarySymbol = lastDailySuccess ? "house.fill" : "arrow.clockwise"
        } else if finalLevel {
            primaryTitle = "Atölyeye dön"
            primarySymbol = "house.fill"
        } else {
            primaryTitle = "Sıradaki bölüm"
            primarySymbol = "arrow.right"
        }

        return VStack(spacing: tight ? 5 : 7) {
            Button {
                if lastExtraMode != nil {
                    returnHomeFromCompletion()
                } else if lastDailyAttempted, !lastDailySuccess {
                    beginGame(level: 0, daily: true, dailyStage: currentDailyStage)
                } else if finalLevel || specialResult {
                    returnHomeFromCompletion()
                } else {
                    beginGame(level: min(progress.totalRows - 1, level + 1))
                }
            } label: {
                HStack(spacing: 7) {
                    Text(primaryTitle)
                    Image(systemName: primarySymbol)
                        .font(.system(size: compact ? 10 : 11, weight: .bold))
                }
                .frame(maxWidth: .infinity, minHeight: tight ? 48 : 54)
            }
            .buttonStyle(YumakGoldButtonStyle(fontSize: tight ? 15 : 16))

            HStack(spacing: 8) {
                Button {
                    if let _ = lastExtraMode {
                        openLevels(at: lastExtraLevel)
                    } else if lastDailyAttempted {
                        openLevels()
                    } else {
                        openLevels(at: level)
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "square.grid.2x2.fill")
                            .font(.system(size: 10, weight: .bold))
                        Text("Bölümler")
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .font(.system(size: tight ? 11 : 12, weight: .heavy, design: .rounded))
                    .foregroundColor(YumakPalette.ink.opacity(0.82))
                    .frame(maxWidth: .infinity, minHeight: tight ? 40 : 46)
                    .background(Capsule().fill(Color.white.opacity(0.72)))
                    .overlay(Capsule().strokeBorder(YumakPalette.teal.opacity(0.18), lineWidth: 1.2))
                }
                .buttonStyle(YumakCardButtonStyle())

                Button {
                    if let extra = lastExtraMode {
                        beginGame(level: lastExtraLevel, extra: extra)
                    } else if lastDailyAttempted {
                        beginGame(level: 0, daily: true, dailyStage: currentDailyStage)
                    } else {
                        beginGame(level: level)
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 10, weight: .bold))
                        Text("Tekrar oyna")
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .font(.system(size: tight ? 11 : 12, weight: .heavy, design: .rounded))
                    .foregroundColor(YumakPalette.ink.opacity(0.82))
                    .frame(maxWidth: .infinity, minHeight: tight ? 40 : 46)
                    .background(Capsule().fill(Color.white.opacity(0.72)))
                    .overlay(Capsule().strokeBorder(YumakPalette.teal.opacity(0.18), lineWidth: 1.2))
                }
                .buttonStyle(YumakCardButtonStyle())

                Button {
                    YumakAudio.shared.play("click")
                    sharePresented = true
                } label: {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(YumakPalette.teal)
                        .frame(width: tight ? 40 : 46, height: tight ? 40 : 46)
                        .background(Circle().fill(Color.white.opacity(0.72)))
                        .overlay(Circle().strokeBorder(YumakPalette.teal.opacity(0.18), lineWidth: 1.2))
                }
                .buttonStyle(YumakCardButtonStyle())
                .accessibilityLabel("Sonucu paylaş")
            }
        }
    }

    private func returnHomeFromCompletion() {
        isDailyRun = false
        extraMode = nil
        tutorialRun = false
        lastDailyAttempted = false
        lastDailySuccess = false
        lastExtraMode = nil
        lastExtraSuccess = false
        page = .home
    }

    private func completionScorePill(
        _ result: YumakRunResult,
        compact: Bool,
        tight: Bool
    ) -> some View {
        let best = lastDailyAttempted ? dailyBestScore : progress.bestScore(for: result.level)
        return HStack(alignment: .center, spacing: compact ? 7 : 9) {
            VStack(alignment: .leading, spacing: 2) {
                Text("PUAN")
                    .font(.system(size: tight ? 8 : 9, weight: .heavy, design: .rounded))
                    .tracking(1.2)
                    .foregroundColor(YumakPalette.gold)
                if lastScoreWasRecord {
                    Text("Yeni rekor")
                        .font(.system(size: tight ? 8.5 : 9.5, weight: .heavy, design: .rounded))
                        .foregroundColor(YumakPalette.ink)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(YumakPalette.gold))
                } else if lastExtraMode != nil {
                    Text("Tur puanı")
                        .font(.system(size: tight ? 8.5 : 9.5, weight: .semibold, design: .rounded))
                        .foregroundColor(YumakPalette.paper.opacity(0.68))
                        .lineLimit(1)
                } else {
                    Text(lastDailyAttempted ? "Günün en iyisi \(best)" : "En iyi \(best)")
                        .font(.system(size: tight ? 8.5 : 9.5, weight: .semibold, design: .rounded))
                        .foregroundColor(YumakPalette.paper.opacity(0.68))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
            }
            Spacer(minLength: 2)
            Text("\(lastScore)")
                .font(.system(
                    size: tight ? 25 : (compact ? 29 : 34),
                    weight: .heavy,
                    design: .rounded
                ))
                .foregroundColor(YumakPalette.paper)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .padding(.horizontal, tight ? 9 : 11)
        .padding(.vertical, tight ? 7 : 9)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.05, green: 0.16, blue: 0.18),
                            Color(red: 0.10, green: 0.20, blue: 0.22)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(
                    lastScoreWasRecord ? YumakPalette.gold.opacity(0.5) : YumakPalette.paper.opacity(0.12),
                    lineWidth: 1
                )
                .allowsHitTesting(false)
        )
        .shadow(color: YumakPalette.ink.opacity(0.16), radius: 9, y: 5)
    }

    private func completionRunStars(_ result: YumakRunResult?) -> Int {
        guard let result = result else { return 0 }
        let allYarn = result.yarn >= result.yarnTotal
        let clean = result.falls == 0
        if allYarn && clean { return 3 }
        if allYarn || clean { return 2 }
        return 1
    }

    private func timeString(_ seconds: Double) -> String {
        let total = max(0, Int(seconds.rounded()))
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}

// MARK: - Hand-drawn UI pieces

private struct YumakScarfBar: View {
    let done: Int
    let total: Int

    var body: some View {
        HStack(spacing: 3) {
            ForEach(0..<max(1, total), id: \.self) { index in
                RoundedRectangle(cornerRadius: 2.4, style: .continuous)
                    .fill(stitchColor(index))
                    .overlay(
                        RoundedRectangle(cornerRadius: 2.4, style: .continuous)
                            .strokeBorder(index < done ? Color.white.opacity(0.28) : YumakPalette.ink.opacity(0.04), lineWidth: 0.8)
                    )
                    .frame(minWidth: 3, maxWidth: .infinity)
            }
        }
        .frame(maxWidth: .infinity)
        .animation(.easeOut(duration: 0.35), value: done)
        .accessibilityLabel("Atkı \(done) / \(total) sıra")
    }

    private func stitchColor(_ index: Int) -> Color {
        guard index < done else { return YumakPalette.ink.opacity(0.09) }
        switch index % 4 {
        case 0: return YumakPalette.mint
        case 1: return YumakPalette.lavender.opacity(0.9)
        case 2: return YumakPalette.gold.opacity(0.92)
        default: return YumakPalette.mint.opacity(0.72)
        }
    }
}

private struct YumakCelebrationBackdrop: View {
    @State private var drift = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geo in
            ZStack {
                RadialGradient(
                    colors: [YumakPalette.gold.opacity(0.18), .clear],
                    center: .topTrailing,
                    startRadius: 12,
                    endRadius: max(geo.size.width, geo.size.height) * 0.78
                )

                Canvas { context, size in
                    for index in 0..<4 {
                        let y = size.height * (0.16 + CGFloat(index) * 0.22)
                        var path = Path()
                        path.move(to: CGPoint(x: -20, y: y))
                        path.addCurve(
                            to: CGPoint(x: size.width + 20, y: y - 18),
                            control1: CGPoint(x: size.width * 0.28, y: y - 34),
                            control2: CGPoint(x: size.width * 0.68, y: y + 30)
                        )
                        context.stroke(
                            path,
                            with: .color(YumakPalette.gold.opacity(0.10)),
                            style: StrokeStyle(lineWidth: 1.2, lineCap: .round, dash: [2, 10])
                        )
                    }
                }

                ForEach(0..<18, id: \.self) { index in
                    Circle()
                        .fill(index % 3 == 0
                              ? YumakPalette.gold
                              : (index % 3 == 1 ? YumakPalette.lavender : YumakPalette.mint))
                        .frame(width: CGFloat(3 + (index % 3) * 2))
                        .blur(radius: 0.6)
                        .position(
                            x: geo.size.width * (0.04 + CGFloat((index * 29) % 92) / 100),
                            y: geo.size.height * (0.08 + CGFloat((index * 47) % 84) / 100)
                        )
                        .offset(y: drift ? CGFloat(-9 - (index % 5) * 3) : CGFloat(9 + (index % 5) * 3))
                        .opacity(drift ? 0.62 : 0.24)
                }

                ForEach(0..<6, id: \.self) { index in
                    Image(systemName: index % 2 == 0 ? "sparkle" : "star.fill")
                        .font(.system(size: index == 0 ? 14 : 8, weight: .bold))
                        .foregroundColor(index % 3 == 0
                                         ? YumakPalette.gold
                                         : YumakPalette.lavender.opacity(0.70))
                        .position(
                            x: geo.size.width * (0.10 + CGFloat(index) * 0.16),
                            y: geo.size.height * (0.18 + CGFloat(index % 3) * 0.25)
                        )
                        .offset(y: drift ? CGFloat(-6 - index * 2) : CGFloat(6 + index * 2))
                        .opacity(drift ? 0.74 : 0.28)
                }
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 5.5).repeatForever(autoreverses: true)) {
                drift = true
            }
        }
    }
}

private struct YumakPaperBackground: View {
    var body: some View {
        GeometryReader { geo in
            ZStack {
                YumakPalette.paper
                RadialGradient(
                    gradient: Gradient(colors: [Color.white.opacity(0.6), Color.clear]),
                    center: .topLeading,
                    startRadius: 18,
                    endRadius: max(geo.size.width, geo.size.height) * 0.92
                )
                Circle()
                    .fill(YumakPalette.mint.opacity(0.10))
                    .frame(width: geo.size.height * 1.05)
                    .offset(x: geo.size.width * 0.36, y: -geo.size.height * 0.38)
                Circle()
                    .fill(YumakPalette.gold.opacity(0.07))
                    .frame(width: geo.size.height * 0.82)
                    .offset(x: -geo.size.width * 0.44, y: geo.size.height * 0.56)
                Path { path in
                    var y: CGFloat = 0
                    while y <= geo.size.height {
                        path.move(to: CGPoint(x: 0, y: y))
                        path.addLine(to: CGPoint(x: geo.size.width, y: y))
                        y += 8
                    }
                }
                .stroke(YumakPalette.ink.opacity(0.026), lineWidth: 1)
            }
        }
        .ignoresSafeArea()
    }
}

private struct YumakAtelierBackground: View {
    var body: some View {
        GeometryReader { geo in
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.99, green: 0.965, blue: 0.91),
                        Color(red: 0.94, green: 0.89, blue: 0.80)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                Circle()
                    .fill(YumakPalette.mint.opacity(0.15))
                    .frame(width: geo.size.height * 1.05)
                    .blur(radius: 70)
                    .offset(x: -geo.size.width * 0.36, y: -geo.size.height * 0.34)

                Circle()
                    .fill(YumakPalette.lavender.opacity(0.15))
                    .frame(width: geo.size.height * 0.92)
                    .blur(radius: 62)
                    .offset(x: geo.size.width * 0.42, y: geo.size.height * 0.05)

                Circle()
                    .fill(YumakPalette.gold.opacity(0.13))
                    .frame(width: geo.size.height * 0.74)
                    .blur(radius: 55)
                    .offset(x: geo.size.width * 0.10, y: geo.size.height * 0.46)

                Canvas { context, size in
                    for index in 0..<16 {
                        let x = CGFloat(index) * size.width / 15
                        var line = Path()
                        line.move(to: CGPoint(x: x, y: 0))
                        line.addLine(to: CGPoint(x: x, y: size.height))
                        context.stroke(line, with: .color(YumakPalette.ink.opacity(0.016)), lineWidth: 1)
                    }
                    for index in 0..<9 {
                        let y = CGFloat(index) * size.height / 8
                        var line = Path()
                        line.move(to: CGPoint(x: 0, y: y))
                        line.addLine(to: CGPoint(x: size.width, y: y))
                        context.stroke(line, with: .color(YumakPalette.ink.opacity(0.016)), lineWidth: 1)
                    }

                    let radius = min(size.width, size.height) * 0.40
                    let center = CGPoint(x: size.width * 0.83, y: size.height * 0.44)
                    let ringRect = CGRect(
                        x: center.x - radius,
                        y: center.y - radius,
                        width: radius * 2,
                        height: radius * 2
                    )
                    context.stroke(
                        Path(ellipseIn: ringRect),
                        with: .color(YumakPalette.teal.opacity(0.11)),
                        style: StrokeStyle(lineWidth: 1.4, dash: [7, 9])
                    )

                    let smallRadius = radius * 0.72
                    let smallCenter = CGPoint(x: size.width * 0.08, y: size.height * 0.83)
                    let smallRect = CGRect(
                        x: smallCenter.x - smallRadius,
                        y: smallCenter.y - smallRadius,
                        width: smallRadius * 2,
                        height: smallRadius * 2
                    )
                    context.stroke(
                        Path(ellipseIn: smallRect),
                        with: .color(YumakPalette.lavender.opacity(0.12)),
                        style: StrokeStyle(lineWidth: 1.2, dash: [5, 8])
                    )
                }
            }
        }
        .ignoresSafeArea()
    }
}

private struct YumakModernBackdrop: View {
    @State private var drift = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geo in
            let orbTints: [Color] = [
                YumakPalette.mint,
                YumakPalette.lavender,
                YumakPalette.gold,
                YumakPalette.rose,
                YumakPalette.paleMint,
                YumakPalette.gold
            ]
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.035, green: 0.10, blue: 0.12),
                        Color(red: 0.05, green: 0.20, blue: 0.21),
                        Color(red: 0.04, green: 0.12, blue: 0.16)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                Circle()
                    .fill(YumakPalette.mint.opacity(0.22))
                    .frame(width: geo.size.height * 0.95)
                    .blur(radius: 75)
                    .offset(x: -geo.size.width * 0.34, y: -geo.size.height * 0.30)
                    .opacity(drift ? 1.0 : 0.82)

                Circle()
                    .fill(YumakPalette.lavender.opacity(0.17))
                    .frame(width: geo.size.height * 0.86)
                    .blur(radius: 68)
                    .offset(x: geo.size.width * 0.39, y: geo.size.height * 0.10)
                    .opacity(drift ? 0.82 : 1.0)

                Circle()
                    .fill(YumakPalette.gold.opacity(0.12))
                    .frame(width: geo.size.height * 0.66)
                    .blur(radius: 60)
                    .offset(x: geo.size.width * 0.08, y: geo.size.height * 0.48)
                    .opacity(drift ? 0.95 : 0.80)

                Canvas { context, size in
                    let minSide = min(size.width, size.height)
                    let center = CGPoint(x: size.width * 0.82, y: size.height * 0.37)
                    for index in 0..<3 {
                        let radius = minSide * (0.21 + CGFloat(index) * 0.065)
                        let rect = CGRect(
                            x: center.x - radius,
                            y: center.y - radius,
                            width: radius * 2,
                            height: radius * 2
                        )
                        context.stroke(
                            Path(ellipseIn: rect),
                            with: .color(YumakPalette.paper.opacity(0.055)),
                            style: StrokeStyle(lineWidth: 1.1, dash: [5, 9])
                        )
                    }

                    for index in 0..<5 {
                        let y = size.height * (0.16 + CGFloat(index) * 0.17)
                        var path = Path()
                        path.move(to: CGPoint(x: -20, y: y))
                        path.addCurve(
                            to: CGPoint(x: size.width + 20, y: y - 24),
                            control1: CGPoint(x: size.width * 0.30, y: y - 34),
                            control2: CGPoint(x: size.width * 0.68, y: y + 28)
                        )
                        context.stroke(
                            path,
                            with: .color(
                                (index % 2 == 0 ? YumakPalette.paleMint : YumakPalette.lavender)
                                    .opacity(0.045)
                            ),
                            style: StrokeStyle(lineWidth: 1.2, lineCap: .round, dash: [2, 13])
                        )
                    }

                    for index in 0..<14 {
                        let x = size.width * (0.04 + CGFloat((index * 37) % 100) / 100 * 0.92)
                        let y = size.height * (0.08 + CGFloat((index * 53) % 100) / 100 * 0.84)
                        var sparkle = Path()
                        sparkle.move(to: CGPoint(x: x - 2, y: y))
                        sparkle.addLine(to: CGPoint(x: x + 2, y: y))
                        sparkle.move(to: CGPoint(x: x, y: y - 2))
                        sparkle.addLine(to: CGPoint(x: x, y: y + 2))
                        context.stroke(
                            sparkle,
                            with: .color(YumakPalette.paper.opacity(index % 3 == 0 ? 0.16 : 0.08)),
                            style: StrokeStyle(lineWidth: 1, lineCap: .round)
                        )
                    }
                }

                ForEach(0..<6, id: \.self) { index in
                    Circle()
                        .fill(orbTints[index].opacity(0.16))
                        .frame(width: CGFloat(8 + (index % 3) * 4))
                        .blur(radius: 1.4)
                        .position(
                            x: geo.size.width * (0.10 + CGFloat(index) * 0.145),
                            y: geo.size.height * (0.22 + CGFloat(index % 4) * 0.17)
                        )
                        .offset(y: drift ? CGFloat(-8 - index * 2) : CGFloat(8 + index * 2))
                        .opacity(drift ? 0.85 : 0.35)
                }

                LinearGradient(
                    colors: [.clear, YumakPalette.ink.opacity(0.30)],
                    startPoint: .center,
                    endPoint: .bottom
                )
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 7.5).repeatForever(autoreverses: true)) {
                drift = true
            }
        }
    }
}

private struct YumakBallMark: View {
    let size: CGFloat
    let skin: YumakSkin

    init(size: CGFloat, skin: YumakSkin = .pink) {
        self.size = size
        self.skin = skin
    }

    var body: some View {
        ZStack {
            switch skin.style {
            case .yarn:
                glyphBall
            case .smooth:
                ballBase
                smoothLayer
            case .night:
                ballBase
                yarnLayer
                nightLayer
            case .cloud:
                cloudLayer
            case .button:
                buttonLayer
            }

            finish
        }
        .frame(width: size, height: size)
    }

    private var glyphBall: some View {
        ZStack {
            Circle()
                .fill(Color(uiColor: skin.deep))

            Image("YarnGlyph")
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .foregroundColor(Color(uiColor: skin.light))
                .frame(width: size * 1.02, height: size * 1.02)

            Circle()
                .stroke(Color(uiColor: skin.ink), lineWidth: max(1.6, size * 0.016))

            Ellipse()
                .fill(Color.white.opacity(0.18))
                .frame(width: size * 0.30, height: size * 0.14)
                .offset(x: -size * 0.16, y: -size * 0.23)
                .blur(radius: 1.2)
        }
    }

    private var ballBase: some View {
        ZStack {
            Circle()
                .fill(LinearGradient(
                    gradient: Gradient(colors: [Color(uiColor: skin.light), Color(uiColor: skin.primary)]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ))

            Circle()
                .stroke(Color(uiColor: skin.ink), lineWidth: max(1.6, size * 0.016))

            Circle()
                .trim(from: 0.54, to: 0.82)
                .stroke(
                    Color(uiColor: skin.thread).opacity(0.38),
                    style: StrokeStyle(lineWidth: max(1, size * 0.018), lineCap: .round)
                )
                .rotationEffect(.degrees(24))

            Ellipse()
                .fill(Color.white.opacity(0.20))
                .frame(width: size * 0.34, height: size * 0.18)
                .offset(x: -size * 0.16, y: -size * 0.23)
                .blur(radius: 1.2)
        }
    }

    private var finish: some View {
        YumakStarShape()
            .fill(Color.white.opacity(0.52))
            .frame(width: size * 0.085, height: size * 0.085)
            .offset(x: -size * 0.27, y: -size * 0.25)
            .blur(radius: 0.2)
    }

    private var yarnLayer: some View {
        ZStack {
            YumakYarnLines()
                .stroke(Color(uiColor: skin.thread).opacity(0.9), lineWidth: max(2, size * 0.034))
                .clipShape(Circle())
                .padding(size * 0.035)

            YumakYarnLines()
                .stroke(Color(uiColor: skin.deep).opacity(0.30), lineWidth: max(1, size * 0.014))
                .clipShape(Circle())
                .padding(size * 0.035)
                .rotationEffect(.degrees(17))

            Circle()
                .trim(from: 0.08, to: 0.38)
                .stroke(
                    Color(uiColor: skin.thread).opacity(0.58),
                    style: StrokeStyle(lineWidth: max(1.2, size * 0.018), lineCap: .round)
                )
                .frame(width: size * 0.44, height: size * 0.44)
                .rotationEffect(.degrees(24))
        }
    }

    private var smoothLayer: some View {
        ZStack {
            YumakSweepShape()
                .stroke(Color(uiColor: skin.thread).opacity(0.82), style: StrokeStyle(lineWidth: max(2, size * 0.030), lineCap: .round))
                .clipShape(Circle())
                .padding(size * 0.04)

            Circle()
                .fill(Color.white.opacity(0.72))
                .frame(width: size * 0.065, height: size * 0.065)
                .offset(x: size * 0.12, y: -size * 0.12)
        }
    }

    private var nightLayer: some View {
        ZStack {
            star(width: size * 0.105, x: -0.22, y: 0.20)
            star(width: size * 0.070, x: 0.18, y: 0.28)
            star(width: size * 0.060, x: -0.10, y: -0.24)
            star(width: size * 0.050, x: 0.28, y: -0.12)
            star(width: size * 0.042, x: -0.28, y: -0.10)
            star(width: size * 0.048, x: 0.02, y: 0.06)

            Circle()
                .fill(Color(uiColor: skin.thread))
                .frame(width: size * 0.16, height: size * 0.16)
                .offset(x: size * 0.24, y: -size * 0.17)

            Circle()
                .fill(Color(uiColor: skin.primary))
                .frame(width: size * 0.14, height: size * 0.14)
                .offset(x: size * 0.27, y: -size * 0.20)
        }
        .clipShape(Circle())
    }

    private func star(width: CGFloat, x: CGFloat, y: CGFloat) -> some View {
        YumakStarShape()
            .fill(Color(uiColor: skin.thread))
            .frame(width: width, height: width)
            .offset(x: size * x, y: size * y)
    }

    private var cloudLayer: some View {
        ZStack {
            Circle()
                .fill(Color(uiColor: skin.primary))
                .frame(width: size * 0.62, height: size * 0.62)
                .offset(x: -size * 0.16, y: size * 0.06)
            Circle()
                .fill(Color(uiColor: skin.light))
                .frame(width: size * 0.54, height: size * 0.54)
                .offset(x: size * 0.16, y: size * 0.06)
            Circle()
                .fill(Color(uiColor: skin.primary))
                .frame(width: size * 0.58, height: size * 0.58)
                .offset(x: size * 0.02, y: -size * 0.18)
            Circle()
                .fill(Color(uiColor: skin.light))
                .frame(width: size * 0.48, height: size * 0.48)
                .offset(x: size * 0.24, y: -size * 0.06)
            Ellipse()
                .fill(Color(uiColor: skin.primary))
                .frame(width: size * 0.78, height: size * 0.58)

            YumakSweepShape()
                .stroke(Color(uiColor: skin.thread).opacity(0.4), style: StrokeStyle(lineWidth: max(1.5, size * 0.020), lineCap: .round))
                .clipShape(Circle())
                .padding(size * 0.12)
        }
        .shadow(color: Color(uiColor: skin.ink).opacity(0.12), radius: size * 0.05, y: size * 0.035)
    }

    private var buttonLayer: some View {
        ZStack {
            Circle()
                .fill(LinearGradient(
                    gradient: Gradient(colors: [Color(uiColor: skin.light), Color(uiColor: skin.primary)]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ))
            Circle()
                .stroke(Color(uiColor: skin.ink), lineWidth: max(1.6, size * 0.016))
            Circle()
                .stroke(Color(uiColor: skin.deep).opacity(0.8), lineWidth: max(1.1, size * 0.014))
                .padding(size * 0.11)

            ForEach(0..<4, id: \.self) { index in
                Circle()
                    .fill(Color(uiColor: skin.deep))
                    .frame(width: size * 0.075, height: size * 0.075)
                    .offset(
                        x: (index == 0 || index == 3) ? -size * 0.15 : size * 0.15,
                        y: (index < 2) ? -size * 0.15 : size * 0.15
                    )
            }

            Capsule()
                .fill(Color(uiColor: skin.thread))
                .frame(width: size * 0.50, height: max(1.2, size * 0.018))
                .rotationEffect(.degrees(45))
            Capsule()
                .fill(Color(uiColor: skin.thread))
                .frame(width: size * 0.50, height: max(1.2, size * 0.018))
                .rotationEffect(.degrees(-45))
        }
    }

}

private struct YumakStarShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let center = CGPoint(x: rect.midX, y: rect.midY)
        path.move(to: CGPoint(x: center.x, y: rect.minY))
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: center.y),
            control: CGPoint(x: center.x + rect.width * 0.08, y: center.y - rect.height * 0.08)
        )
        path.addQuadCurve(
            to: CGPoint(x: center.x, y: rect.maxY),
            control: CGPoint(x: center.x + rect.width * 0.08, y: center.y + rect.height * 0.08)
        )
        path.addQuadCurve(
            to: CGPoint(x: rect.minX, y: center.y),
            control: CGPoint(x: center.x - rect.width * 0.08, y: center.y + rect.height * 0.08)
        )
        path.addQuadCurve(
            to: CGPoint(x: center.x, y: rect.minY),
            control: CGPoint(x: center.x - rect.width * 0.08, y: center.y - rect.height * 0.08)
        )
        return path
    }
}

private struct YumakSweepShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX - rect.width * 0.06, y: rect.minY + rect.height * 0.61))
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX + rect.width * 0.06, y: rect.minY + rect.height * 0.61),
            control: CGPoint(x: rect.midX, y: rect.maxY + rect.height * 0.10)
        )
        return path
    }
}

private struct YumakYarnLines: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        for index in 0..<5 {
            let y = rect.minY + rect.height * (0.18 + CGFloat(index) * 0.16)
            path.move(to: CGPoint(x: rect.minX - rect.width * 0.08, y: y))
            path.addQuadCurve(
                to: CGPoint(x: rect.maxX + rect.width * 0.08, y: y + rect.height * 0.02),
                control: CGPoint(x: rect.midX, y: y - rect.height * 0.13)
            )
        }
        return path
    }
}

private enum YumakGuideKind {
    case move
    case collect
    case stomp
    case goal
    case swing
    case glide
    case chase
    case trial
    case boss
}

private struct YumakYarnLoop: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.maxX, y: rect.midY))
        path.addCurve(
            to: CGPoint(x: rect.minX, y: rect.midY - rect.height * 0.08),
            control1: CGPoint(x: rect.maxX - rect.width * 0.24, y: rect.minY),
            control2: CGPoint(x: rect.minX + rect.width * 0.08, y: rect.minY + rect.height * 0.06)
        )
        path.addCurve(
            to: CGPoint(x: rect.maxX, y: rect.midY),
            control1: CGPoint(x: rect.minX, y: rect.maxY - rect.height * 0.04),
            control2: CGPoint(x: rect.maxX - rect.width * 0.20, y: rect.maxY)
        )
        path.closeSubpath()
        return path
    }
}

/// The same two-loop yarn bow collected in levels, drawn for SwiftUI cards and
/// guide art. Keeping one silhouette makes HUD, guide and gameplay consistent.
private struct YumakYarnSkeinMark: View {
    let size: CGFloat
    var first: Color = YumakPalette.mint
    var second: Color = YumakPalette.lavender

    var body: some View {
        ZStack {
            Circle()
                .fill(YumakPalette.gold.opacity(0.16))
                .frame(width: size * 0.80, height: size * 0.80)
                .blur(radius: size * 0.10)

            yarnLoop(first, mirrored: false)
                .offset(x: -size * 0.16, y: -size * 0.06)
            yarnLoop(second, mirrored: true)
                .offset(x: size * 0.16, y: -size * 0.06)

            Path { path in
                path.move(to: CGPoint(x: size * 0.52, y: size * 0.58))
                path.addCurve(
                    to: CGPoint(x: size * 0.72, y: size * 0.80),
                    control1: CGPoint(x: size * 0.62, y: size * 0.66),
                    control2: CGPoint(x: size * 0.74, y: size * 0.72)
                )
                path.addQuadCurve(
                    to: CGPoint(x: size * 0.64, y: size * 0.90),
                    control: CGPoint(x: size * 0.60, y: size * 0.84)
                )
            }
            .stroke(
                first,
                style: StrokeStyle(lineWidth: max(1, size * 0.055), lineCap: .round)
            )

            Circle()
                .fill(YumakPalette.gold)
                .frame(width: size * 0.11, height: size * 0.11)
                .offset(x: size * 0.14, y: size * 0.40)

            ZStack {
                ForEach(-1...1, id: \.self) { index in
                    Capsule()
                        .fill(YumakPalette.ink.opacity(0.34))
                        .frame(width: size * 0.34, height: max(0.6, size * 0.036))
                        .rotationEffect(.degrees(24))
                        .offset(y: CGFloat(index) * size * 0.062)
                }
                Circle()
                    .fill(YumakPalette.gold)
                    .frame(width: size * 0.24, height: size * 0.24)
                    .overlay(
                        Circle()
                            .strokeBorder(YumakPalette.ink.opacity(0.38), lineWidth: max(0.8, size * 0.030))
                    )
            }

            YumakStarShape()
                .fill(Color.white.opacity(0.86))
                .frame(width: size * 0.16, height: size * 0.16)
                .offset(x: size * 0.28, y: -size * 0.26)
        }
        .frame(width: size, height: size)
    }

    private func yarnLoop(_ color: Color, mirrored: Bool) -> some View {
        YumakYarnLoop()
            .fill(color)
            .frame(width: size * 0.52, height: size * 0.46)
            .overlay(
                YumakYarnLoop()
                    .stroke(YumakPalette.ink.opacity(0.46), lineWidth: max(0.8, size * 0.042))
            )
            .overlay(
                YumakYarnLoop()
                    .stroke(Color.white.opacity(0.34), lineWidth: max(0.6, size * 0.022))
                    .padding(size * 0.10)
            )
            .scaleEffect(x: mirrored ? -1 : 1)
    }
}

private struct YumakGuideArtView: View {
    let kind: YumakGuideKind
    let size: CGFloat

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.22, style: .continuous)
                .fill(background)
            content
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: size * 0.22, style: .continuous)
                .strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.16), radius: 7, y: 4)
    }

    private var background: LinearGradient {
        switch kind {
        case .move:
            return LinearGradient(
                colors: [Color(red: 0.70, green: 0.92, blue: 0.86), Color(red: 0.38, green: 0.72, blue: 0.67)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .collect:
            return LinearGradient(
                colors: [Color(red: 1.00, green: 0.92, blue: 0.66), Color(red: 0.95, green: 0.72, blue: 0.38)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .stomp:
            return LinearGradient(
                colors: [Color(red: 0.97, green: 0.92, blue: 0.80), Color(red: 0.62, green: 0.82, blue: 0.74)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .goal:
            return LinearGradient(
                colors: [Color(red: 0.99, green: 0.96, blue: 0.88), Color(red: 0.94, green: 0.84, blue: 0.66)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .swing:
            return LinearGradient(
                colors: [Color(red: 0.89, green: 0.84, blue: 0.99), Color(red: 0.63, green: 0.51, blue: 0.86)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .glide:
            return LinearGradient(
                colors: [Color(red: 0.78, green: 0.93, blue: 0.98), Color(red: 0.53, green: 0.70, blue: 0.91)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .chase:
            return LinearGradient(
                colors: [Color(red: 0.35, green: 0.22, blue: 0.49), Color(red: 0.16, green: 0.10, blue: 0.26)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .trial:
            return LinearGradient(
                colors: [Color(red: 0.98, green: 0.89, blue: 0.60), Color(red: 0.79, green: 0.61, blue: 0.88)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .boss:
            return LinearGradient(
                colors: [Color(red: 0.46, green: 0.55, blue: 0.58), Color(red: 0.24, green: 0.29, blue: 0.34)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    @ViewBuilder
    private var content: some View {
        switch kind {
        case .move:
            moveScene
        case .collect:
            collectScene
        case .stomp:
            stompScene
        case .goal:
            goalScene
        case .swing:
            swingScene
        case .glide:
            glideScene
        case .chase:
            chaseScene
        case .trial:
            trialScene
        case .boss:
            bossScene
        }
    }

    private var moveScene: some View {
        let s = size
        return ZStack {
            Circle()
                .fill(YumakPalette.paper.opacity(0.24))
                .frame(width: s * 0.46)
                .position(x: s * 0.76, y: s * 0.20)

            Capsule()
                .fill(YumakPalette.teal.opacity(0.68))
                .frame(width: s * 0.44, height: s * 0.06)
                .position(x: s * 0.27, y: s * 0.80)

            Capsule()
                .fill(YumakPalette.teal.opacity(0.48))
                .frame(width: s * 0.30, height: s * 0.055)
                .position(x: s * 0.80, y: s * 0.63)

            ForEach(0..<2, id: \.self) { index in
                Capsule()
                    .fill(YumakPalette.rose.opacity(0.90))
                    .frame(width: s * 0.022, height: s * 0.15)
                    .position(x: s * (0.10 + CGFloat(index) * 0.075), y: s * 0.71)
                Circle()
                    .fill(YumakPalette.gold)
                    .frame(width: s * 0.035)
                    .position(x: s * (0.10 + CGFloat(index) * 0.075), y: s * 0.635)
            }

            Path { path in
                path.move(to: CGPoint(x: s * 0.36, y: s * 0.58))
                path.addQuadCurve(
                    to: CGPoint(x: s * 0.73, y: s * 0.44),
                    control: CGPoint(x: s * 0.54, y: s * 0.16)
                )
            }
            .stroke(
                YumakPalette.ink.opacity(0.35),
                style: StrokeStyle(lineWidth: 1.2, lineCap: .round, dash: [3, 3])
            )

            YumakBallMark(size: s * 0.30, skin: .mint)
                .position(x: s * 0.29, y: s * 0.64)

            ForEach(0..<2, id: \.self) { index in
                Capsule()
                    .fill(YumakPalette.paper.opacity(0.35))
                    .frame(width: s * 0.10, height: s * 0.012)
                    .rotationEffect(.degrees(-12))
                    .position(x: s * (0.12 + CGFloat(index) * 0.055), y: s * (0.58 + CGFloat(index) * 0.045))
            }

            Image(systemName: "arrow.up.right")
                .font(.system(size: s * 0.13, weight: .black))
                .foregroundColor(YumakPalette.gold)
                .position(x: s * 0.78, y: s * 0.36)
        }
    }

    private var collectScene: some View {
        let s = size
        return ZStack {
            Circle()
                .fill(YumakPalette.paper.opacity(0.18))
                .frame(width: s * 0.52)
                .position(x: s * 0.74, y: s * 0.24)

            YumakYarnSkeinMark(
                size: s * 0.36,
                first: YumakPalette.mint,
                second: YumakPalette.lavender
            )
                .position(x: s * 0.29, y: s * 0.38)
            YumakYarnSkeinMark(
                size: s * 0.29,
                first: YumakPalette.gold,
                second: YumakPalette.rose
            )
                .position(x: s * 0.67, y: s * 0.30)
            YumakYarnSkeinMark(
                size: s * 0.38,
                first: YumakPalette.rose,
                second: YumakPalette.mint
            )
                .position(x: s * 0.52, y: s * 0.68)

            ForEach(0..<4, id: \.self) { index in
                Image(systemName: "sparkle")
                    .font(.system(size: s * (index == 1 ? 0.10 : 0.07), weight: .bold))
                    .foregroundColor(Color.white.opacity(index % 2 == 0 ? 0.85 : 0.55))
                    .position(
                        x: s * (0.14 + CGFloat(index) * 0.22),
                        y: s * (0.14 + CGFloat(index % 2) * 0.12)
                    )
            }
        }
    }

    private var stompScene: some View {
        let s = size
        return ZStack {
            Circle()
                .fill(YumakPalette.paper.opacity(0.24))
                .frame(width: s * 0.48)
                .position(x: s * 0.24, y: s * 0.22)

            YumakBallMark(size: s * 0.24, skin: .mint)
                .position(x: s * 0.47, y: s * 0.20)

            Image(systemName: "arrow.down")
                .font(.system(size: s * 0.17, weight: .black))
                .foregroundColor(YumakPalette.paper.opacity(0.88))
                .position(x: s * 0.47, y: s * 0.40)

            // Same crimson/orange danger butterfly as the ground hazard in every level.
            Ellipse()
                .fill(YumakPalette.danger.opacity(0.96))
                .frame(width: s * 0.26, height: s * 0.18)
                .overlay(Ellipse().stroke(YumakPalette.dangerDeep.opacity(0.8), lineWidth: max(1, s * 0.012)))
                .rotationEffect(.degrees(-24))
                .position(x: s * 0.35, y: s * 0.68)
            Ellipse()
                .fill(YumakPalette.dangerHot.opacity(0.96))
                .frame(width: s * 0.24, height: s * 0.17)
                .overlay(Ellipse().stroke(YumakPalette.dangerDeep.opacity(0.8), lineWidth: max(1, s * 0.012)))
                .rotationEffect(.degrees(24))
                .position(x: s * 0.61, y: s * 0.68)

            ZStack {
                Capsule()
                    .fill(YumakPalette.ink)
                    .frame(width: s * 0.105, height: s * 0.24)
                    .overlay(Capsule().stroke(YumakPalette.dangerHot.opacity(0.78), lineWidth: max(0.8, s * 0.012)))

                Circle()
                    .fill(YumakPalette.danger)
                    .frame(width: s * 0.09)
                    .offset(y: -s * 0.135)
                    .overlay(
                        Circle()
                            .stroke(YumakPalette.dangerDeep, lineWidth: max(0.7, s * 0.010))
                            .offset(y: -s * 0.135)
                    )

                ForEach(0..<2, id: \.self) { index in
                    Circle()
                        .fill(YumakPalette.paper)
                        .frame(width: s * 0.030)
                        .overlay(
                            Circle()
                                .fill(YumakPalette.ink)
                                .frame(width: s * 0.015)
                        )
                        .offset(
                            x: CGFloat(index == 0 ? -1 : 1) * s * 0.022,
                            y: -s * 0.145
                        )

                    Capsule()
                        .fill(YumakPalette.dangerHot)
                        .frame(width: s * 0.008, height: s * 0.085)
                        .rotationEffect(.degrees(index == 0 ? -22 : 22))
                        .offset(
                            x: CGFloat(index == 0 ? -1 : 1) * s * 0.065,
                            y: -s * 0.22
                        )
                }

                ForEach(0..<3, id: \.self) { index in
                    Capsule()
                        .fill(index == 0
                              ? YumakPalette.dangerHot
                              : (index == 1 ? YumakPalette.danger : YumakPalette.dangerLight))
                        .frame(width: s * 0.36, height: s * 0.017)
                        .rotationEffect(.degrees(index == 0 ? -10 : (index == 1 ? 8 : -4)))
                        .offset(y: CGFloat(index - 1) * s * 0.058)
                }
            }
            .position(x: s * 0.48, y: s * 0.69)

            Image(systemName: "arrow.up")
                .font(.system(size: s * 0.12, weight: .black))
                .foregroundColor(YumakPalette.ink.opacity(0.44))
                .position(x: s * 0.76, y: s * 0.58)

            ForEach(0..<4, id: \.self) { index in
                Image(systemName: "sparkle")
                    .font(.system(size: s * 0.07, weight: .bold))
                    .foregroundColor(YumakPalette.paper.opacity(0.86))
                    .position(
                        x: s * (0.22 + CGFloat(index) * 0.19),
                        y: s * (0.47 + CGFloat(index % 2) * 0.10)
                    )
            }
        }
    }

    private var goalScene: some View {
        let s = size
        return ZStack {
            Capsule()
                .fill(YumakPalette.wood.opacity(0.78))
                .frame(width: s * 0.018, height: s * 0.40)
                .position(x: s * 0.17, y: s * 0.48)

            ZStack {
                RoundedRectangle(cornerRadius: s * 0.03, style: .continuous)
                    .fill(YumakPalette.lavender)
                    .frame(width: s * 0.27, height: s * 0.20)
                Image("BrandMark")
                    .resizable()
                    .scaledToFit()
                    .frame(width: s * 0.16, height: s * 0.16)
                    .clipShape(RoundedRectangle(cornerRadius: s * 0.03, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: s * 0.03, style: .continuous)
                            .stroke(YumakPalette.paper.opacity(0.9), lineWidth: 1)
                    )
            }
            .position(x: s * 0.31, y: s * 0.35)

            ZStack {
                Circle()
                    .trim(from: 0.05, to: 0.45)
                    .stroke(
                        YumakPalette.wood.opacity(0.75),
                        style: StrokeStyle(lineWidth: s * 0.024, lineCap: .round)
                    )
                    .frame(width: s * 0.24, height: s * 0.24)
                    .offset(y: -s * 0.07)

                RoundedRectangle(cornerRadius: s * 0.04, style: .continuous)
                    .fill(YumakPalette.paperDeep)
                    .frame(width: s * 0.30, height: s * 0.20)

                ForEach(0..<3, id: \.self) { index in
                    Capsule()
                        .fill(YumakPalette.wood.opacity(0.34))
                        .frame(width: s * 0.27, height: s * 0.014)
                        .offset(y: -s * 0.04 + CGFloat(index) * s * 0.045)
                }

                Capsule()
                    .fill(YumakPalette.gold)
                    .frame(width: s * 0.33, height: s * 0.035)
                    .offset(y: -s * 0.105)

                YumakBallMark(size: s * 0.18, skin: .mint)
                    .offset(y: -s * 0.24)
            }
            .position(x: s * 0.70, y: s * 0.68)

            Image(systemName: "arrow.right")
                .font(.system(size: s * 0.10, weight: .black))
                .foregroundColor(YumakPalette.wood.opacity(0.55))
                .position(x: s * 0.51, y: s * 0.48)
        }
    }

    private var swingScene: some View {
        let s = size
        return ZStack {
            Circle()
                .fill(YumakPalette.paper.opacity(0.18))
                .frame(width: s * 0.56)
                .position(x: s * 0.56, y: s * 0.28)

            Circle()
                .stroke(YumakPalette.gold, lineWidth: s * 0.026)
                .frame(width: s * 0.19, height: s * 0.19)
                .position(x: s * 0.60, y: s * 0.21)

            Path { path in
                path.move(to: CGPoint(x: s * 0.60, y: s * 0.30))
                path.addLine(to: CGPoint(x: s * 0.43, y: s * 0.59))
            }
            .stroke(
                YumakPalette.paper.opacity(0.78),
                style: StrokeStyle(lineWidth: s * 0.012, lineCap: .round)
            )

            Path { path in
                path.move(to: CGPoint(x: s * 0.30, y: s * 0.55))
                path.addQuadCurve(
                    to: CGPoint(x: s * 0.49, y: s * 0.39),
                    control: CGPoint(x: s * 0.34, y: s * 0.38)
                )
            }
            .stroke(
                YumakPalette.mint.opacity(0.8),
                style: StrokeStyle(lineWidth: s * 0.018, lineCap: .round, dash: [4, 4])
            )

            YumakBallMark(size: s * 0.24, skin: .mint)
                .position(x: s * 0.42, y: s * 0.64)

            Image(systemName: "arrow.up")
                .font(.system(size: s * 0.10, weight: .black))
                .foregroundColor(YumakPalette.gold)
                .position(x: s * 0.80, y: s * 0.53)
        }
    }

    private var glideScene: some View {
        let s = size
        return ZStack {
            ForEach(0..<3, id: \.self) { index in
                Capsule()
                    .fill(YumakPalette.paper.opacity(0.28))
                    .frame(width: s * 0.18, height: s * 0.012)
                    .position(
                        x: s * (0.16 + CGFloat(index) * 0.05),
                        y: s * (0.56 + CGFloat(index) * 0.10)
                    )
            }

            Path { path in
                path.move(to: CGPoint(x: s * 0.28, y: s * 0.38))
                path.addCurve(
                    to: CGPoint(x: s * 0.72, y: s * 0.38),
                    control1: CGPoint(x: s * 0.30, y: s * 0.12),
                    control2: CGPoint(x: s * 0.70, y: s * 0.12)
                )
                path.closeSubpath()
            }
            .fill(YumakPalette.scarfPurple)

            Path { path in
                path.move(to: CGPoint(x: s * 0.28, y: s * 0.38))
                path.addCurve(
                    to: CGPoint(x: s * 0.72, y: s * 0.38),
                    control1: CGPoint(x: s * 0.30, y: s * 0.12),
                    control2: CGPoint(x: s * 0.70, y: s * 0.12)
                )
                path.closeSubpath()
            }
            .stroke(YumakPalette.ink.opacity(0.30), lineWidth: 1.2)

            Path { path in
                path.move(to: CGPoint(x: s * 0.33, y: s * 0.37))
                path.addLine(to: CGPoint(x: s * 0.47, y: s * 0.55))
                path.move(to: CGPoint(x: s * 0.50, y: s * 0.37))
                path.addLine(to: CGPoint(x: s * 0.50, y: s * 0.55))
                path.move(to: CGPoint(x: s * 0.67, y: s * 0.37))
                path.addLine(to: CGPoint(x: s * 0.53, y: s * 0.55))
            }
            .stroke(YumakPalette.paper.opacity(0.72), lineWidth: 1.1)

            YumakBallMark(size: s * 0.23, skin: .mint)
                .position(x: s * 0.50, y: s * 0.67)

            Image(systemName: "wind")
                .font(.system(size: s * 0.10, weight: .bold))
                .foregroundColor(YumakPalette.paper.opacity(0.75))
                .position(x: s * 0.82, y: s * 0.62)
        }
    }

    private var chaseScene: some View {
        let s = size
        return ZStack {
            ForEach(0..<4, id: \.self) { index in
                Path { path in
                    let x = s * (0.10 + CGFloat(index) * 0.055)
                    path.move(to: CGPoint(x: x, y: s * 0.18))
                    path.addCurve(
                        to: CGPoint(x: x + s * 0.06, y: s * 0.84),
                        control1: CGPoint(x: x + s * 0.16, y: s * 0.36),
                        control2: CGPoint(x: x - s * 0.10, y: s * 0.66)
                    )
                }
                .stroke(
                    index % 2 == 0 ? YumakPalette.lavender : YumakPalette.gold.opacity(0.75),
                    style: StrokeStyle(lineWidth: s * 0.026, lineCap: .round)
                )
            }

            ForEach(0..<4, id: \.self) { index in
                Circle()
                    .fill(index % 2 == 0 ? YumakPalette.lavender : YumakPalette.paper)
                    .frame(width: s * (index == 1 ? 0.10 : 0.065))
                    .position(
                        x: s * (0.13 + CGFloat(index) * 0.05),
                        y: s * (0.26 + CGFloat(index) * 0.16)
                    )
            }

            YumakBallMark(size: s * 0.23, skin: .pink)
                .position(x: s * 0.68, y: s * 0.62)

            Image(systemName: "arrow.left")
                .font(.system(size: s * 0.13, weight: .black))
                .foregroundColor(YumakPalette.gold)
                .position(x: s * 0.48, y: s * 0.36)

            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: s * 0.10, weight: .bold))
                .foregroundColor(YumakPalette.gold.opacity(0.92))
                .position(x: s * 0.82, y: s * 0.28)
        }
    }

    private var trialScene: some View {
        let s = size
        return ZStack {
            RoundedRectangle(cornerRadius: s * 0.12, style: .continuous)
                .fill(YumakPalette.paper.opacity(0.26))
                .frame(width: s * 0.66, height: s * 0.72)
                .position(x: s * 0.50, y: s * 0.52)

            // Yumak is always part of the mastery-run illustration too.
            YumakBallMark(size: s * 0.29, skin: .mint)
                .position(x: s * 0.29, y: s * 0.58)

            Image(systemName: "crown.fill")
                .font(.system(size: s * 0.18, weight: .bold))
                .foregroundColor(YumakPalette.gold)
                .position(x: s * 0.71, y: s * 0.29)

            HStack(spacing: s * 0.035) {
                ForEach(0..<3, id: \.self) { _ in
                    Image(systemName: "heart.fill")
                        .font(.system(size: s * 0.085, weight: .bold))
                        .foregroundColor(YumakPalette.rose)
                        .shadow(color: YumakPalette.paper.opacity(0.5), radius: 1, y: 0.5)
                }
            }
            .position(x: s * 0.50, y: s * 0.20)

            Text("3 CAN")
                .font(.system(size: s * 0.060, weight: .black, design: .rounded))
                .tracking(s * 0.006)
                .foregroundColor(YumakPalette.ink.opacity(0.66))
                .position(x: s * 0.50, y: s * 0.80)

            Image(systemName: "flag.checkered")
                .font(.system(size: s * 0.12, weight: .bold))
                .foregroundColor(YumakPalette.ink.opacity(0.52))
                .position(x: s * 0.78, y: s * 0.64)
        }
    }

    private var bossScene: some View {
        let s = size
        return ZStack {
            RoundedRectangle(cornerRadius: s * 0.12, style: .continuous)
                .fill(Color(red: 0.31, green: 0.38, blue: 0.43))
                .frame(width: s * 0.50, height: s * 0.42)
                .overlay(
                    RoundedRectangle(cornerRadius: s * 0.12, style: .continuous)
                        .strokeBorder(YumakPalette.ink.opacity(0.30), lineWidth: 1)
                )
                .position(x: s * 0.50, y: s * 0.56)

            Capsule()
                .fill(YumakPalette.paper.opacity(0.65))
                .frame(width: s * 0.012, height: s * 0.10)
                .position(x: s * 0.50, y: s * 0.31)

            Circle()
                .fill(YumakPalette.gold)
                .frame(width: s * 0.055)
                .position(x: s * 0.50, y: s * 0.255)

            ForEach(0..<2, id: \.self) { index in
                Circle()
                    .fill(YumakPalette.gold)
                    .frame(width: s * 0.045)
                    .position(x: s * (0.40 + CGFloat(index) * 0.20), y: s * 0.50)
            }

            Circle()
                .fill(YumakPalette.rose)
                .frame(width: s * 0.15)
                .overlay(Circle().strokeBorder(YumakPalette.paper.opacity(0.9), lineWidth: 1.4))
                .position(x: s * 0.50, y: s * 0.60)

            Text("!")
                .font(.system(size: s * 0.105, weight: .black, design: .rounded))
                .foregroundColor(YumakPalette.paper)
                .position(x: s * 0.50, y: s * 0.597)

            HStack(spacing: s * 0.022) {
                ForEach(0..<3, id: \.self) { index in
                    Capsule()
                        .fill(index < 2 ? YumakPalette.gold : Color.white.opacity(0.22))
                        .frame(width: s * 0.075, height: s * 0.018)
                }
            }
            .position(x: s * 0.50, y: s * 0.80)

            YumakBallMark(size: s * 0.14, skin: .mint)
                .position(x: s * 0.50, y: s * 0.125)

            Image(systemName: "arrow.down")
                .font(.system(size: s * 0.095, weight: .black))
                .foregroundColor(YumakPalette.paper.opacity(0.80))
                .position(x: s * 0.50, y: s * 0.225)
        }
    }

}

private struct YumakHeroRibbon: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        var path = Path()
        path.move(to: CGPoint(x: 0, y: h * 0.68))
        path.addCurve(
            to: CGPoint(x: w * 0.52, y: h * 0.36),
            control1: CGPoint(x: w * 0.20, y: h * 0.16),
            control2: CGPoint(x: w * 0.37, y: h * 0.64)
        )
        path.addCurve(
            to: CGPoint(x: w, y: h * 0.54),
            control1: CGPoint(x: w * 0.68, y: h * 0.10),
            control2: CGPoint(x: w * 0.84, y: h * 0.80)
        )
        return path
    }
}

private struct YumakVictoryArt: View {
    let size: CGFloat
    let skin: YumakSkin
    let stars: Int
    let levelNumber: Int
    let tint: Color
    var caption: String? = nil
    @State private var reveal = false
    @State private var float = false
    @State private var spin = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let s = size
        let gold = YumakPalette.gold
        let paper = YumakPalette.paper
        let lavender = YumakPalette.lavender
        let mint = YumakPalette.mint

        ZStack {
            RoundedRectangle(cornerRadius: s * 0.12, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.045, green: 0.15, blue: 0.17),
                            Color(red: 0.08, green: 0.24, blue: 0.24),
                            Color(red: 0.16, green: 0.11, blue: 0.23)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            ZStack {
                ForEach(0..<16, id: \.self) { index in
                    Capsule()
                        .fill((index % 2 == 0 ? gold : lavender)
                            .opacity(index % 2 == 0 ? 0.10 : 0.05))
                        .frame(width: s * 0.010, height: s * 0.52)
                        .offset(y: -s * 0.18)
                        .rotationEffect(.degrees(Double(index) * 360.0 / 16.0))
                }
            }
            .rotationEffect(.degrees(spin ? 360 : 0))

            Circle()
                .fill(tint.opacity(0.20))
                .frame(width: s * 0.56)
                .blur(radius: s * 0.10)

            Circle()
                .fill(gold.opacity(0.18))
                .frame(width: s * 0.38)
                .blur(radius: s * 0.07)

            Circle()
                .stroke(gold.opacity(0.55), lineWidth: max(1, s * 0.006))
                .frame(width: s * 0.47)
                .scaleEffect(float ? 1.03 : 0.97)

            Circle()
                .stroke(paper.opacity(0.10), style: StrokeStyle(lineWidth: 1, dash: [3, 7]))
                .frame(width: s * 0.54)
                .rotationEffect(.degrees(float ? 5 : -5))

            YumakHeroRibbon()
                .stroke(
                    LinearGradient(
                        colors: [
                            lavender.opacity(0.92),
                            mint.opacity(0.82),
                            gold.opacity(0.92)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    ),
                    style: StrokeStyle(lineWidth: s * 0.070, lineCap: .round)
                )
                .frame(width: s * 0.78, height: s * 0.22)
                .rotationEffect(.degrees(float ? -4 : 4))
                .position(x: s * 0.50, y: s * 0.67)

            YumakStorySpool(color: YumakPalette.rose, size: s * 0.060)
                .rotationEffect(.degrees(float ? 7 : -5))
                .offset(y: float ? s * 0.008 : -s * 0.008)
                .position(x: s * 0.135, y: s * 0.30)

            YumakStorySpool(color: lavender, size: s * 0.050)
                .rotationEffect(.degrees(float ? -6 : 4))
                .offset(y: float ? -s * 0.006 : s * 0.006)
                .position(x: s * 0.865, y: s * 0.26)

            YumakStoryButton(color: gold, size: s * 0.048)
                .rotationEffect(.degrees(float ? 9 : -7))
                .position(x: s * 0.87, y: s * 0.64)

            YumakStoryButton(color: mint, size: s * 0.036)
                .rotationEffect(.degrees(float ? -8 : 6))
                .position(x: s * 0.16, y: s * 0.47)

            YumakBallMark(size: s * 0.36, skin: skin)
                .rotationEffect(.degrees(float ? -4 : 4))
                .position(x: s * 0.38, y: s * 0.54)
                .offset(y: float ? -s * 0.010 : s * 0.010)
                .shadow(color: .black.opacity(0.28), radius: s * 0.05, y: s * 0.025)

            YumakMirmirCat(size: s * 0.30)
                .position(x: s * 0.73, y: s * 0.58)
                .offset(y: float ? s * 0.007 : -s * 0.007)
                .shadow(color: .black.opacity(0.22), radius: s * 0.04, y: s * 0.018)

            HStack(spacing: s * 0.030) {
                ForEach(0..<3, id: \.self) { index in
                    Image(systemName: index < stars ? "star.fill" : "star")
                        .font(.system(size: s * 0.058, weight: .bold))
                        .foregroundColor(index < stars ? gold : paper.opacity(0.18))
                        .shadow(color: index < stars ? gold.opacity(0.45) : .clear, radius: s * 0.02)
                        .scaleEffect(reveal ? 1 : 0.35)
                        .opacity(reveal ? 1 : 0)
                        .animation(
                            reduceMotion
                                ? nil
                                : .spring(response: 0.42, dampingFraction: 0.62)
                                    .delay(0.12 + Double(index) * 0.08),
                            value: reveal
                        )
                }
            }
            .position(x: s * 0.50, y: s * 0.145)

            Text(caption ?? String(format: "BÖLÜM %02d", levelNumber))
                .font(.system(size: max(8, s * 0.034), weight: .heavy, design: .rounded))
                .tracking(max(0.6, s * 0.004))
                .foregroundColor(paper.opacity(0.72))
                .position(x: s * 0.50, y: s * 0.82)

            HStack(spacing: s * 0.012) {
                Image(systemName: "sparkles")
                    .font(.system(size: max(8, s * 0.034), weight: .bold))
                Text("TAMAM")
                    .font(.system(size: max(8.5, s * 0.036), weight: .black, design: .rounded))
                    .tracking(s * 0.003)
            }
            .foregroundColor(YumakPalette.ink)
            .padding(.horizontal, s * 0.042)
            .padding(.vertical, s * 0.014)
            .background(Capsule().fill(gold.opacity(0.94)))
            .overlay(Capsule().stroke(paper.opacity(0.45), lineWidth: 0.8))
            .position(x: s * 0.50, y: s * 0.895)

            ForEach(0..<10, id: \.self) { index in
                Circle()
                    .fill(index % 3 == 0
                          ? gold
                          : (index % 3 == 1 ? lavender : mint))
                    .frame(width: s * (index % 3 == 0 ? 0.014 : 0.010))
                    .position(
                        x: s * (0.10 + CGFloat((index * 37) % 82) / 100),
                        y: s * (0.20 + CGFloat((index * 53) % 58) / 100)
                    )
                    .offset(y: float
                            ? CGFloat(-5 - (index % 4) * 2)
                            : CGFloat(5 + (index % 4) * 2))
                    .opacity(float ? 0.70 : 0.28)
            }
        }
        .frame(width: s, height: s)
        .clipShape(RoundedRectangle(cornerRadius: s * 0.12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: s * 0.12, style: .continuous)
                .strokeBorder(paper.opacity(0.16), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.32), radius: s * 0.055, y: s * 0.028)
        .opacity(reveal ? 1 : 0)
        .scaleEffect(reveal ? 1 : 0.97)
        .onAppear {
            guard !reduceMotion else {
                reveal = true
                return
            }
            withAnimation(.easeOut(duration: 0.45)) {
                reveal = true
            }
            withAnimation(.easeInOut(duration: 3.4).repeatForever(autoreverses: true)) {
                float = true
            }
            withAnimation(.linear(duration: 26).repeatForever(autoreverses: false)) {
                spin = true
            }
        }
    }
}

private struct YumakHomeHero: View {
    let width: CGFloat
    let height: CGFloat
    let compact: Bool
    let skin: YumakSkin
    let rows: Int
    let totalRows: Int
    let chapterCounts: [Int]
    let chapterTotal: Int
    let earnedStars: Int
    let totalStars: Int

    @State private var float = false
    @State private var reveal = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let w = max(1, width)
        let h = max(1, height)
        let artSide = max(1, min(h - 2, w * 0.50))
        let leftWidth = max(1, w - artSide)
        let chapters = YumakChapter.allCases
        let chapterTints = chapters.map { Color(uiColor: $0.accent) }
        let fraction: CGFloat = totalRows > 0
            ? min(1, max(0, CGFloat(rows) / CGFloat(totalRows)))
            : 0
        let gold = YumakPalette.gold
        let mint = YumakPalette.mint
        let paper = YumakPalette.paper
        let ink = YumakPalette.ink
        let corner: CGFloat = compact ? 18 : 22

        return ZStack {
            RoundedRectangle(cornerRadius: corner, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.06, green: 0.08, blue: 0.17),
                            Color(red: 0.15, green: 0.11, blue: 0.29),
                            Color(red: 0.24, green: 0.10, blue: 0.23)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            Circle()
                .fill(gold.opacity(0.20))
                .frame(width: h * 0.95)
                .blur(radius: h * 0.15)
                .offset(x: w * 0.27, y: -h * 0.27)
                .opacity(float ? 0.95 : 0.58)
                .allowsHitTesting(false)

            Circle()
                .fill(YumakPalette.scarfPurple.opacity(0.26))
                .frame(width: h * 0.82)
                .blur(radius: h * 0.15)
                .offset(x: -w * 0.34, y: -h * 0.24)
                .allowsHitTesting(false)

            Circle()
                .fill(YumakPalette.rose.opacity(0.18))
                .frame(width: h * 0.85)
                .blur(radius: h * 0.17)
                .offset(x: w * 0.34, y: h * 0.29)
                .allowsHitTesting(false)

            RoundedRectangle(cornerRadius: max(8, corner - 4), style: .continuous)
                .strokeBorder(paper.opacity(0.12), style: StrokeStyle(lineWidth: 1, dash: [3, 6]))
                .padding(6)

            HStack(spacing: 0) {
                Spacer(minLength: 0)
                YumakJourneyArtwork(
                    size: artSide,
                    skin: skin,
                    float: float,
                    wearsScarf: rows >= totalRows
                )
                    .frame(width: artSide, height: h)
            }
            .frame(width: w, height: h)
            .allowsHitTesting(false)

            HStack(spacing: 0) {
                VStack(alignment: .leading, spacing: compact ? 4 : 6) {
                    Text("YOLCULUK")
                        .font(.system(size: compact ? 7.4 : 8.6, weight: .heavy, design: .rounded))
                        .tracking(compact ? 1.0 : 1.25)
                        .foregroundColor(gold)
                        .lineLimit(1)

                    Text("Mırmır'ın Dünyaları")
                        .font(.system(
                            size: compact ? 14 : (h < 185 ? 15.5 : 18),
                            weight: .heavy,
                            design: .rounded
                        ))
                        .tracking(-0.2)
                        .foregroundColor(paper.opacity(0.96))
                        .lineLimit(2)
                        .minimumScaleFactor(0.70)
                        .fixedSize(horizontal: false, vertical: true)

                    Text("5 DÜNYA • \(totalRows) BÖLÜM")
                        .font(.system(size: compact ? 6.6 : 7.4, weight: .heavy, design: .rounded))
                        .tracking(0.7)
                        .foregroundColor(paper.opacity(0.82))
                        .lineLimit(1)
                        .padding(.horizontal, compact ? 6 : 8)
                        .padding(.vertical, compact ? 2.5 : 3.5)
                        .background(Capsule().fill(paper.opacity(0.09)))
                        .overlay(Capsule().stroke(paper.opacity(0.14), lineWidth: 0.8))

                    Spacer(minLength: 2)

                    VStack(alignment: .leading, spacing: compact ? 4 : 5) {
                        HStack(alignment: .center, spacing: 4) {
                            VStack(alignment: .leading, spacing: 0) {
                                Text("TAMAMLANAN")
                                    .font(.system(size: compact ? 6.5 : 7.2, weight: .heavy, design: .rounded))
                                    .tracking(0.9)
                                    .foregroundColor(paper.opacity(0.62))
                                Text("\(rows) / \(totalRows)")
                                    .font(.system(
                                        size: compact ? 15 : (h < 185 ? 17 : 20),
                                        weight: .heavy,
                                        design: .rounded
                                    ))
                                    .foregroundColor(paper.opacity(0.96))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.66)
                            }

                            Spacer(minLength: 2)

                            HStack(spacing: 3) {
                                Image(systemName: "star.fill")
                                    .font(.system(size: compact ? 7.5 : 8.5, weight: .bold))
                                    .foregroundColor(gold)
                                Text("\(earnedStars)/\(totalStars)")
                                    .font(.system(size: compact ? 7.8 : 8.8, weight: .heavy, design: .rounded))
                                    .foregroundColor(paper.opacity(0.92))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.7)
                            }
                            .padding(.horizontal, compact ? 5 : 7)
                            .padding(.vertical, compact ? 3 : 4)
                            .background(Capsule().fill(gold.opacity(0.14)))
                            .overlay(Capsule().stroke(gold.opacity(0.30), lineWidth: 0.8))
                        }

                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(paper.opacity(0.12))
                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            colors: [mint, gold],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                    .frame(width: max(6, geo.size.width * fraction))
                            }
                        }
                        .frame(height: compact ? 5 : 6)

                        HStack(spacing: compact ? 3 : 4) {
                            ForEach(0..<chapters.count, id: \.self) { index in
                                let count = index < chapterCounts.count ? chapterCounts[index] : 0
                                let complete = chapterTotal > 0 && count >= chapterTotal
                                Capsule()
                                    .fill(complete
                                          ? chapterTints[index].opacity(0.95)
                                          : paper.opacity(0.16))
                                    .frame(height: compact ? 3.5 : 4)
                            }
                        }
                    }
                    .padding(.horizontal, compact ? 7 : 9)
                    .padding(.vertical, compact ? 6 : 8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: compact ? 11 : 14, style: .continuous)
                            .fill(ink.opacity(0.32))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: compact ? 11 : 14, style: .continuous)
                            .strokeBorder(paper.opacity(0.12), lineWidth: 0.9)
                    )
                }
                .padding(.leading, compact ? 10 : 13)
                .padding(.top, compact ? 9 : 12)
                .padding(.bottom, compact ? 8 : 11)
                .padding(.trailing, 3)
                .frame(width: leftWidth, height: h, alignment: .topLeading)

                Spacer(minLength: 0)
            }
            .frame(width: w, height: h)
        }
        .frame(width: w, height: h)
        .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: corner, style: .continuous)
                .strokeBorder(paper.opacity(0.16), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.30), radius: 14, y: 8)
        .opacity(reveal ? 1 : 0)
        .scaleEffect(reveal ? 1 : 0.97)
        .onAppear {
            guard !reduceMotion else {
                reveal = true
                float = false
                return
            }
            withAnimation(.easeOut(duration: 0.45)) {
                reveal = true
            }
            withAnimation(.easeInOut(duration: 3.2).repeatForever(autoreverses: true)) {
                float = true
            }
        }
    }
}

private struct YumakJourneyArtwork: View {
    let size: CGFloat
    let skin: YumakSkin
    let float: Bool
    let wearsScarf: Bool

    var body: some View {
        let s = max(1, size)
        let gold = YumakPalette.gold
        let paper = YumakPalette.paper
        let lavender = YumakPalette.lavender
        let ink = YumakPalette.ink

        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [gold.opacity(0.24), gold.opacity(0.05), .clear],
                        center: .center,
                        startRadius: 0,
                        endRadius: s * 0.44
                    )
                )
                .frame(width: s * 0.92, height: s * 0.92)
                .opacity(float ? 0.96 : 0.68)

            Circle()
                .stroke(paper.opacity(0.14), style: StrokeStyle(lineWidth: 1, dash: [3, 7]))
                .frame(width: s * 0.80, height: s * 0.80)
                .rotationEffect(.degrees(float ? 8 : -8))

            Circle()
                .stroke(gold.opacity(0.84), lineWidth: max(1.5, s * 0.010))
                .frame(width: s * 0.66, height: s * 0.66)
                .scaleEffect(float ? 1.025 : 0.975)

            Circle()
                .trim(from: 0.06, to: 0.32)
                .stroke(
                    YumakPalette.scarfPurple.opacity(0.80),
                    style: StrokeStyle(lineWidth: max(1, s * 0.010), lineCap: .round)
                )
                .frame(width: s * 0.80, height: s * 0.80)
                .rotationEffect(.degrees(-24.0 + (float ? 10.0 : -6.0)))

            Circle()
                .trim(from: 0.62, to: 0.74)
                .stroke(
                    gold.opacity(0.64),
                    style: StrokeStyle(lineWidth: max(1, s * 0.008), lineCap: .round)
                )
                .frame(width: s * 0.80, height: s * 0.80)
                .rotationEffect(.degrees(38.0 + (float ? -8.0 : 8.0)))

            ForEach(0..<6, id: \.self) { index in
                let angle = Double(index) * 60.0 * Double.pi / 180.0
                Circle()
                    .fill(index % 2 == 0 ? gold : lavender)
                    .frame(width: s * (index % 3 == 0 ? 0.026 : 0.017))
                    .shadow(
                        color: (index % 2 == 0 ? gold : lavender).opacity(0.45),
                        radius: s * 0.02
                    )
                    .offset(
                        x: CGFloat(cos(angle)) * s * 0.33,
                        y: CGFloat(sin(angle)) * s * 0.33
                    )
                    .scaleEffect(float ? 1.16 : 0.86)
                    .opacity(float ? 0.88 : 0.42)
            }

            YumakHeroRibbon()
                .stroke(
                    LinearGradient(
                        colors: [
                            Color(red: 0.86, green: 0.76, blue: 1.00),
                            YumakPalette.scarfPurple,
                            gold
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    ),
                    style: StrokeStyle(lineWidth: max(5, s * 0.082), lineCap: .round)
                )
                .frame(width: s * 0.66, height: s * 0.23)
                .rotationEffect(.degrees(float ? -5 : 5))
                .offset(x: -s * 0.05, y: s * 0.14)
                .shadow(color: gold.opacity(0.20), radius: s * 0.028, y: s * 0.012)

            YumakHeroRibbon()
                .stroke(
                    paper.opacity(0.36),
                    style: StrokeStyle(
                        lineWidth: max(1, s * 0.004),
                        lineCap: .round,
                        dash: [2, 6]
                    )
                )
                .frame(width: s * 0.66, height: s * 0.23)
                .rotationEffect(.degrees(float ? -5 : 5))
                .offset(x: -s * 0.05, y: s * 0.14)

            YumakStorySpool(color: YumakPalette.rose, size: s * 0.092)
                .rotationEffect(.degrees(float ? 7 : -5))
                .offset(x: -s * 0.31, y: float ? -s * 0.24 : -s * 0.27)

            YumakStorySpool(color: lavender, size: s * 0.078)
                .rotationEffect(.degrees(float ? -6 : 4))
                .offset(x: s * 0.31, y: float ? -s * 0.28 : -s * 0.25)

            YumakStoryButton(color: gold, size: s * 0.074)
                .rotationEffect(.degrees(float ? 10 : -8))
                .offset(x: -s * 0.35, y: s * 0.02)

            YumakStoryButton(color: YumakPalette.rose, size: s * 0.058)
                .rotationEffect(.degrees(float ? -9 : 7))
                .offset(x: -s * 0.08, y: float ? -s * 0.36 : -s * 0.33)

            YumakMirmirCat(size: s * 0.42, wearsScarf: wearsScarf)
                .offset(x: s * 0.20, y: s * 0.14)
                .shadow(color: .black.opacity(0.24), radius: s * 0.045, y: s * 0.018)

            Ellipse()
                .fill(ink.opacity(0.28))
                .frame(width: s * 0.36, height: s * 0.085)
                .blur(radius: s * 0.018)
                .offset(y: s * 0.22)

            YumakBallMark(size: s * 0.38, skin: skin)
                .rotationEffect(.degrees(float ? -5 : 5))
                .offset(x: -s * 0.02, y: float ? -s * 0.025 : s * 0.01)
                .shadow(color: .black.opacity(0.28), radius: s * 0.05, y: s * 0.025)
        }
        .frame(width: s, height: s)
        .clipped()
    }
}

private struct YumakMirmirArt: View {
    let size: CGFloat
    var skin: YumakSkin = .mint
    @State private var glow = false
    @State private var artIn = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let s = size
        ZStack {
            RoundedRectangle(cornerRadius: s * 0.115, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 1.00, green: 0.97, blue: 0.89),
                            Color(red: 0.96, green: 0.87, blue: 0.74)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: s * 0.115, style: .continuous)
                        .strokeBorder(YumakPalette.teal.opacity(0.13), lineWidth: 1.2)
                )
                .shadow(color: YumakPalette.ink.opacity(0.18), radius: 22, y: 14)

            ForEach(0..<14, id: \.self) { index in
                Capsule()
                    .fill(YumakPalette.gold.opacity(glow ? 0.16 : 0.08))
                    .frame(width: s * 0.012, height: s * 0.50)
                    .offset(y: -s * 0.13)
                    .rotationEffect(.degrees(Double(index) * 360.0 / 14.0))
            }

            Circle()
                .fill(YumakPalette.mint.opacity(0.15))
                .frame(width: s * 0.66)
                .blur(radius: s * 0.05)

            finalePortrait

            ForEach(0..<5, id: \.self) { index in
                Image(systemName: "sparkle")
                    .font(.system(size: s * (index == 2 ? 0.034 : 0.024), weight: .bold))
                    .foregroundColor(index % 2 == 0 ? YumakPalette.gold : YumakPalette.lavender)
                    .position(
                        x: s * (index < 2 ? 0.20 + CGFloat(index) * 0.05 : 0.76 + CGFloat(index - 2) * 0.055),
                        y: s * (0.20 + CGFloat(index % 2) * 0.12)
                    )
                    .opacity(glow ? 0.95 : 0.40)
            }

            Text("ATKI TAMAM")
                .font(.system(size: s * 0.031, weight: .black, design: .rounded))
                .tracking(s * 0.004)
                .foregroundColor(YumakPalette.teal)
                .padding(.horizontal, s * 0.038)
                .padding(.vertical, s * 0.013)
                .background(Capsule().fill(YumakPalette.gold.opacity(0.92)))
                .position(x: s * 0.50, y: s * 0.932)

            RoundedRectangle(cornerRadius: s * 0.095, style: .continuous)
                .strokeBorder(YumakPalette.lavender.opacity(0.34), style: StrokeStyle(lineWidth: 1, dash: [4, 5]))
                .padding(s * 0.045)
        }
        .frame(width: s, height: s)
        .clipShape(RoundedRectangle(cornerRadius: s * 0.115, style: .continuous))
        .opacity(artIn ? 1 : 0)
        .scaleEffect(artIn ? 1 : 0.97)
        .onAppear {
            guard !reduceMotion else {
                artIn = true
                return
            }
            withAnimation(.easeOut(duration: 0.5)) {
                artIn = true
            }
            withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) {
                glow = true
            }
        }
    }

    private var finalePortrait: some View {
        ZStack {
            YumakMirmirCat(size: size * 0.56, wearsScarf: true)
                .position(x: size * 0.64, y: size * 0.61)
                .shadow(color: .black.opacity(0.16), radius: size * 0.035, y: size * 0.015)

            YumakBallMark(size: size * 0.27, skin: skin)
                .position(x: size * 0.30, y: size * 0.64)
                .shadow(color: .black.opacity(0.16), radius: size * 0.035, y: size * 0.015)

            Image(systemName: "heart.fill")
                .font(.system(size: size * 0.040, weight: .bold))
                .foregroundColor(YumakPalette.rose.opacity(glow ? 0.94 : 0.58))
                .position(x: size * 0.48, y: size * 0.47)
                .scaleEffect(glow ? 1.08 : 0.92)
        }
        .frame(width: size, height: size)
    }
}

private struct YumakTailShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY * 0.78))
        path.addCurve(
            to: CGPoint(x: rect.maxX * 0.86, y: rect.minY + rect.height * 0.16),
            control1: CGPoint(x: rect.maxX * 0.52, y: rect.maxY * 1.04),
            control2: CGPoint(x: rect.maxX * 1.02, y: rect.maxY * 0.56)
        )
        return path
    }
}

private struct YumakCatEarShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addQuadCurve(
            to: CGPoint(x: rect.midX, y: rect.minY),
            control: CGPoint(x: rect.minX + rect.width * 0.14, y: rect.minY + rect.height * 0.30)
        )
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rect.maxY),
            control: CGPoint(x: rect.maxX - rect.width * 0.14, y: rect.minY + rect.height * 0.30)
        )
        path.closeSubpath()
        return path
    }
}

private struct YumakNoseShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addQuadCurve(
            to: CGPoint(x: rect.midX, y: rect.maxY),
            control: CGPoint(x: rect.maxX - rect.width * 0.15, y: rect.maxY * 0.65)
        )
        path.closeSubpath()
        return path
    }
}

private struct YumakSmileShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addQuadCurve(
            to: CGPoint(x: rect.minX, y: rect.maxY * 0.55),
            control: CGPoint(x: rect.minX + rect.width * 0.30, y: rect.maxY)
        )
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rect.maxY * 0.55),
            control: CGPoint(x: rect.maxX - rect.width * 0.30, y: rect.maxY)
        )
        return path
    }
}

private struct YumakShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

private enum YumakSettingsSection: Equatable {
    case all
    case audio
    case controls
}

private struct YumakSettingsPanel: View {
    var showsVersion: Bool = false
    var section: YumakSettingsSection = .all
    var compact: Bool = false
    var onPreferencesChanged: (() -> Void)? = nil

    @AppStorage("yumak.music") private var music = true
    @AppStorage("yumak.sound") private var sound = true
    @AppStorage("yumak.haptics") private var haptics = true
    @AppStorage("yumak.leftHanded") private var leftHanded = false
    @AppStorage("yumak.qaUnlockAll") private var qaUnlockAll = false

    var body: some View {
        VStack(spacing: 0) {
            if section != .controls {
                row("Müzik", symbol: "music.note", isOn: $music)
                divider
                row("Ses efektleri", symbol: "speaker.wave.2.fill", isOn: $sound)
                divider
                row("Titreşim", symbol: "hand.tap.fill", isOn: $haptics)
            }
            if section == .all {
                divider
            }
            if section != .audio {
                row("Sol el düzeni", symbol: "hand.left.fill", isOn: $leftHanded)
                if section == .controls {
                    divider
                    hintRow("Yön için pedler arasında sürükle", symbol: "hand.draw.fill")
                    if !showsVersion {
                        divider
                        hintRow("Zıplamak için altın pede dokun", symbol: "arrow.up.circle.fill")
                    }
                }
            }
            if showsVersion {
                divider
                infoRow("Sürüm", symbol: "number", value: YumakVersion.display, testMode: qaUnlockAll)
                    .contentShape(Rectangle())
                    .onTapGesture(count: 7) {
                        // A build-time test switch is useful while authoring
                        // levels, but it must never be a visible user setting.
                        qaUnlockAll.toggle()
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    }
            }
        }
        .onChange(of: music) { _ in
            YumakAudio.shared.applyMusicPreference()
        }
        .onChange(of: leftHanded) { _ in
            onPreferencesChanged?()
        }
    }

    private func row(_ title: String, symbol: String, isOn: Binding<Bool>) -> some View {
        HStack(spacing: compact ? 8 : 10) {
            Image(systemName: symbol)
                .font(.system(size: compact ? 12 : 13, weight: .semibold))
                .foregroundColor(YumakPalette.teal)
                .frame(width: compact ? 19 : 22)
            Text(title)
                .font(.system(size: compact ? 12 : 12.5, weight: .semibold, design: .rounded))
                .foregroundColor(YumakPalette.ink.opacity(0.78))
            Spacer(minLength: 8)
            Toggle("", isOn: isOn)
                .labelsHidden()
                .toggleStyle(SwitchToggleStyle(tint: YumakPalette.teal))
                .accessibilityLabel(title)
        }
        .padding(.horizontal, compact ? 10 : 12)
        .frame(height: compact ? 36 : 42)
    }

    private func infoRow(
        _ title: String,
        symbol: String,
        value: String,
        testMode: Bool = false
    ) -> some View {
        HStack(spacing: compact ? 8 : 10) {
            Image(systemName: symbol)
                .font(.system(size: compact ? 11 : 12, weight: .semibold))
                .foregroundColor(YumakPalette.teal.opacity(0.72))
                .frame(width: compact ? 19 : 22)
            Text(title)
                .font(.system(size: compact ? 12 : 12.5, weight: .semibold, design: .rounded))
                .foregroundColor(YumakPalette.ink.opacity(0.62))
            Spacer(minLength: 8)
            if testMode {
                Text("TEST")
                    .font(.system(size: 7, weight: .heavy, design: .rounded))
                    .foregroundColor(YumakPalette.gold)
                    .padding(.horizontal, 4)
                    .padding(.vertical, 1.5)
                    .background(Capsule().fill(YumakPalette.gold.opacity(0.12)))
            }
            Text(value)
                .font(.system(size: compact ? 11 : 11.5, weight: .bold, design: .monospaced))
                .foregroundColor(YumakPalette.teal)
        }
        .padding(.horizontal, compact ? 10 : 12)
        .frame(height: compact ? 32 : 36)
    }

    private func hintRow(_ text: String, symbol: String) -> some View {
        HStack(spacing: compact ? 8 : 10) {
            Image(systemName: symbol)
                .font(.system(size: compact ? 10.5 : 11.5, weight: .semibold))
                .foregroundColor(YumakPalette.teal.opacity(0.72))
                .frame(width: compact ? 19 : 22)
            Text(text)
                .font(.system(size: compact ? 10.5 : 11, weight: .medium, design: .rounded))
                .foregroundColor(YumakPalette.ink.opacity(0.66))
                .lineLimit(2)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, compact ? 10 : 12)
        .frame(minHeight: compact ? 29 : 33)
    }

    private var divider: some View {
        Rectangle()
            .fill(YumakPalette.ink.opacity(0.06))
            .frame(height: 1)
            .padding(.leading, 44)
    }
}

private struct YumakPauseOverlay: View {
    let onResume: () -> Void
    let onRestart: () -> Void
    let onExit: () -> Void
    let onPreferencesChanged: () -> Void

    var body: some View {
        GeometryReader { geometry in
            let compact = geometry.size.height < 380

            ZStack {
                Color.black.opacity(0.42).ignoresSafeArea()

                VStack(spacing: compact ? 6 : 9) {
                    HStack {
                        Text("Mola")
                            .font(.system(size: compact ? 19 : 22, weight: .bold, design: .serif))
                            .foregroundColor(YumakPalette.ink)
                        Spacer()
                        Text("Yumak")
                            .font(.system(size: 10, weight: .semibold, design: .rounded))
                            .foregroundColor(YumakPalette.teal.opacity(0.55))

                        Button(action: onResume) {
                            Image(systemName: "xmark")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(YumakPalette.teal.opacity(0.78))
                                .frame(width: compact ? 40 : 44, height: compact ? 40 : 44)
                                .background(Circle().fill(YumakPalette.teal.opacity(0.08)))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Molayı kapat ve oyuna dön")
                    }

                    HStack(alignment: .top, spacing: compact ? 8 : 10) {
                        YumakSettingsPanel(
                            section: .audio,
                            compact: compact,
                            onPreferencesChanged: onPreferencesChanged
                        )
                        .frame(maxWidth: .infinity)
                        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.white.opacity(0.55)))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(YumakPalette.teal.opacity(0.10), lineWidth: 1)
                                .allowsHitTesting(false)
                        )

                        YumakSettingsPanel(
                            section: .controls,
                            compact: compact,
                            onPreferencesChanged: onPreferencesChanged
                        )
                        .frame(maxWidth: .infinity)
                        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.white.opacity(0.55)))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(YumakPalette.lavender.opacity(0.12), lineWidth: 1)
                                .allowsHitTesting(false)
                        )
                    }

                    YumakMechanicLegend(compact: compact)

                    HStack(spacing: 10) {
                        Button {
                            onResume()
                        } label: {
                            Text("Sürdür")
                                .frame(minWidth: 92, minHeight: compact ? 42 : 46)
                        }
                        .buttonStyle(YumakPrimaryButtonStyle())

                        Button {
                            onRestart()
                        } label: {
                            Text("Baştan")
                                .frame(minWidth: 86, minHeight: compact ? 42 : 46)
                        }
                        .buttonStyle(YumakSecondaryButtonStyle())

                        Button {
                            onExit()
                        } label: {
                            Text("Çıkış")
                                .font(.system(size: 12.5, weight: .bold, design: .rounded))
                                .foregroundColor(YumakPalette.teal.opacity(0.76))
                                .padding(.horizontal, 10)
                                .frame(minHeight: compact ? 42 : 46)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(compact ? 11 : 15)
                .frame(maxWidth: compact ? 580 : 620)
                .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(YumakPalette.paper.opacity(0.97)))
                .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(YumakPalette.teal.opacity(0.15), lineWidth: 1))
                .shadow(color: YumakPalette.ink.opacity(0.22), radius: 24, y: 12)
                .padding(compact ? 10 : 20)
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
    }
}

private struct YumakMechanicLegend: View {
    var compact: Bool = false

    var body: some View {
        HStack(spacing: compact ? 5 : 6) {
            chip(
                tint: YumakPalette.mint,
                symbol: "circle",
                title: "İP GÜCÜ",
                detail: "2 yün"
            )
            chip(
                tint: YumakPalette.gold,
                symbol: "circle",
                title: "KORUMA",
                detail: "düşüş sonrası"
            )
            chip(
                tint: YumakPalette.teal,
                symbol: "wind",
                title: "PARAŞÜT",
                detail: "havada ZIPLA"
            )
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("İp Gücü iki yünde açılır. Düşüş sonrası altın koruma halkası gelir. Paraşüt için havada zıpla.")
    }

    private func chip(tint: Color, symbol: String, title: String, detail: String) -> some View {
        HStack(spacing: 5) {
            ZStack {
                if symbol == "wind" {
                    Image(systemName: symbol)
                        .font(.system(size: 8, weight: .bold))
                        .foregroundColor(tint)
                } else {
                    Circle()
                        .stroke(tint, lineWidth: 1.8)
                        .frame(width: 13, height: 13)
                }
            }
            .frame(width: 15, height: 15)

            VStack(alignment: .leading, spacing: 0) {
                Text(title)
                    .font(.system(size: compact ? 6.1 : 6.4, weight: .heavy, design: .rounded))
                    .tracking(0.5)
                    .foregroundColor(YumakPalette.ink.opacity(0.76))
                Text(detail)
                    .font(.system(size: compact ? 5.9 : 6.2, weight: .medium, design: .rounded))
                    .foregroundColor(YumakPalette.ink.opacity(0.58))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, compact ? 4 : 5)
        .frame(maxWidth: .infinity, minHeight: compact ? 23 : 26)
        .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Color.white.opacity(0.55)))
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .strokeBorder(tint.opacity(0.20), lineWidth: 0.8)
        )
    }
}

private struct YumakPatternSwatch: View {
    let kind: Int
    let color: Color
    let active: Bool

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .fill(color.opacity(active ? 0.16 : 0.05))

            switch kind % 4 {
            case 0:
                VStack(spacing: 2) {
                    ForEach(0..<3, id: \.self) { _ in
                        Capsule().fill(color.opacity(active ? 0.80 : 0.16)).frame(height: 1.4)
                    }
                }
                .padding(.horizontal, 3)

            case 1:
                HStack(spacing: 2) {
                    ForEach(0..<3, id: \.self) { _ in
                        Capsule().fill(color.opacity(active ? 0.80 : 0.16)).frame(width: 1.4)
                    }
                }
                .rotationEffect(.degrees(38))
                .padding(3)

            case 2:
                VStack(spacing: 2) {
                    ForEach(0..<2, id: \.self) { _ in
                        HStack(spacing: 2) {
                            ForEach(0..<2, id: \.self) { _ in
                                Circle().fill(color.opacity(active ? 0.80 : 0.16)).frame(width: 2.2, height: 2.2)
                            }
                        }
                    }
                }

            default:
                GeometryReader { geo in
                    Path { path in
                        let mid = geo.size.height / 2
                        path.move(to: CGPoint(x: 1, y: mid))
                        path.addLine(to: CGPoint(x: geo.size.width * 0.25, y: mid - 4))
                        path.addLine(to: CGPoint(x: geo.size.width * 0.50, y: mid + 4))
                        path.addLine(to: CGPoint(x: geo.size.width * 0.75, y: mid - 4))
                        path.addLine(to: CGPoint(x: geo.size.width - 1, y: mid))
                    }
                    .stroke(color.opacity(active ? 0.80 : 0.16), style: StrokeStyle(lineWidth: 1.4, lineCap: .round, lineJoin: .round))
                }
            }
        }
    }
}

private struct YumakNavButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.90 : 1)
            .opacity(configuration.isPressed ? 0.66 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

private struct YumakCardButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .opacity(configuration.isPressed ? 0.94 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

private struct YumakGoldButtonStyle: ButtonStyle {
    var fontSize: CGFloat = 13.5

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: fontSize, weight: .heavy, design: .rounded))
            .foregroundColor(YumakPalette.ink)
            .padding(.horizontal, 16)
            .background(
                Capsule().fill(
                    LinearGradient(
                        colors: [YumakPalette.gold, Color(red: 0.99, green: 0.86, blue: 0.55)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            )
            .overlay(Capsule().stroke(Color.white.opacity(0.36), lineWidth: 1))
            .shadow(
                color: YumakPalette.gold.opacity(configuration.isPressed ? 0.12 : 0.26),
                radius: configuration.isPressed ? 4 : 9,
                y: configuration.isPressed ? 2 : 5
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

private struct YumakPrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13.5, weight: .bold, design: .rounded))
            .foregroundColor(.white)
            .padding(.horizontal, 16)
            .background(Capsule().fill(YumakPalette.teal.opacity(configuration.isPressed ? 0.78 : 1)))
            .overlay(Capsule().stroke(Color.white.opacity(0.28), lineWidth: 1))
            .shadow(color: YumakPalette.teal.opacity(0.16), radius: 7, y: 4)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
    }
}

private struct YumakSecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13.5, weight: .bold, design: .rounded))
            .foregroundColor(YumakPalette.ink)
            .padding(.horizontal, 15)
            .background(Capsule().fill(Color.white.opacity(configuration.isPressed ? 0.62 : 0.78)))
            .overlay(Capsule().stroke(YumakPalette.teal.opacity(0.22), lineWidth: 1.2))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
    }
}

// MARK: - Game host

private struct YumakGameView: View {
    let levelIndex: Int
    let skin: YumakSkin
    let crowns: Int
    let tutorial: Bool
    let dreamModifier: YumakDreamModifier?
    let dailyStageIndex: Int?
    let extraMode: YumakExtraMode?
    let onSecretFound: (Int) -> Void
    let onComplete: (YumakRunResult) -> Void
    let onExit: () -> Void
    let onTutorialDismissed: () -> Void
    @State private var scene: YumakGameScene
    @StateObject private var controlFeedback: YumakControlFeedback
    @State private var paused = false
    @AppStorage("yumak.leftHanded") private var leftHanded = false
    @Environment(\.scenePhase) private var scenePhase

    private var safeInsets: UIEdgeInsets {
        let window = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }
        return window?.safeAreaInsets ?? .zero
    }

    init(
        levelIndex: Int,
        skin: YumakSkin,
        crowns: Int = 0,
        tutorial: Bool,
        dreamModifier: YumakDreamModifier? = nil,
        dailyStageIndex: Int? = nil,
        extraMode: YumakExtraMode? = nil,
        onSecretFound: @escaping (Int) -> Void,
        onComplete: @escaping (YumakRunResult) -> Void,
        onExit: @escaping () -> Void,
        onTutorialDismissed: @escaping () -> Void = {}
    ) {
        self.levelIndex = levelIndex
        self.skin = skin
        self.crowns = crowns
        self.tutorial = tutorial
        self.dreamModifier = dreamModifier
        self.dailyStageIndex = dailyStageIndex
        self.extraMode = extraMode
        self.onSecretFound = onSecretFound
        self.onComplete = onComplete
        self.onExit = onExit
        self.onTutorialDismissed = onTutorialDismissed
        let screen = UIScreen.main.bounds.size
        let landscape = CGSize(width: max(screen.width, screen.height), height: min(screen.width, screen.height))
        let feedback = YumakControlFeedback()
        let scene = YumakGameScene(size: landscape)
        scene.controlFeedback = feedback
        _controlFeedback = StateObject(wrappedValue: feedback)
        scene.scaleMode = .resizeFill
        scene.levelIndex = levelIndex
        scene.skin = skin
        scene.crowns = crowns
        scene.tutorial = tutorial
        scene.dreamModifier = dreamModifier
        scene.dailyStageIndex = dailyStageIndex
        scene.extraMode = extraMode
        scene.onSecretFound = onSecretFound
        scene.onComplete = onComplete
        scene.onExit = onExit
        scene.onTutorialDismissed = onTutorialDismissed
        _scene = State(initialValue: scene)
    }

    private var activeSpec: YumakLevelSpec {
        if let stage = dailyStageIndex {
            return YumakDailyLevels.all[max(0, min(stage, YumakDailyLevels.all.count - 1))]
        }
        return YumakLevels.all[max(0, min(levelIndex, YumakLevels.all.count - 1))]
    }

    private var gameIdentity: String {
        "\(levelIndex)-\(dailyStageIndex ?? -1)-\(extraMode?.rawValue ?? "normal")"
    }

    var body: some View {
        ZStack {
            SpriteView(scene: scene, options: [.ignoresSiblingOrder])
                .id(gameIdentity)
                .ignoresSafeArea()
                .onAppear {
                    scene.isPaused = false
                    scene.prepareForPresentation(
                        levelIndex: levelIndex,
                        skin: skin,
                        crowns: crowns,
                        tutorial: tutorial,
                        dreamModifier: dreamModifier,
                        dailyStageIndex: dailyStageIndex,
                        extraMode: extraMode
                    )
                    scene.focusOnBall()
                    scene.onPause = {
                        scene.clearInputState()
                        paused = true
                        scene.isPaused = true
                    }
                }

            // Touch controls stay in SwiftUI above SpriteKit so they are always
            // crisp and responsive while Yumak himself is drawn in the world.
            if !paused, !controlFeedback.failed {
                YumakTouchControls(
                    leftHanded: leftHanded,
                    glideLevel: activeSpec.glide,
                    feedback: controlFeedback
                )
                .allowsHitTesting(false)
                .transition(.opacity)
                .zIndex(3)
            }

            if paused {
                YumakPauseOverlay(
                    onResume: {
                        paused = false
                        scene.isPaused = false
                        scene.applyPreferences()
                    },
                    onRestart: {
                        paused = false
                        scene.isPaused = false
                        scene.restartFromMenu()
                    },
                    onExit: onExit,
                    onPreferencesChanged: {
                        scene.applyPreferences()
                    }
                )
            }
        }
        .overlay(alignment: .topTrailing) {
            if !paused, !controlFeedback.failed {
                pauseButton
                    .padding(.top, 26 + safeInsets.top)
                    .padding(.trailing, 12 + safeInsets.right)
            }
        }
        .onChange(of: scenePhase) { phase in
            if phase != .active {
                scene.clearInputState()
                if !paused, !scene.isPaused, !controlFeedback.failed {
                    paused = true
                    scene.isPaused = true
                }
            }
        }
        .onChange(of: levelIndex) { newLevel in
            // Defensive reset for the case where SwiftUI keeps this host alive
            // between two level entries. Rebuilding here guarantees that the
            // new level gets its own fresh world and ball.
            paused = false
            scene.isPaused = false
            scene.prepareForPresentation(
                levelIndex: newLevel,
                skin: skin,
                crowns: crowns,
                tutorial: tutorial,
                dreamModifier: dreamModifier,
                dailyStageIndex: dailyStageIndex,
                extraMode: extraMode
            )
        }
    }

    private var pauseButton: some View {
        Button {
            scene.clearInputState()
            paused = true
            scene.isPaused = true
        } label: {
            Image(systemName: "pause.fill")
                .font(.system(size: 18, weight: .black))
                .foregroundColor(YumakPalette.paper.opacity(0.95))
                .frame(width: 52, height: 52)
                .background(Circle().fill(YumakPalette.ink.opacity(0.58)))
                .overlay(
                    Circle().strokeBorder(
                        YumakPalette.paper.opacity(0.30),
                        lineWidth: 1.2
                    )
                )
                .overlay(
                    Circle()
                        .strokeBorder(Color.white.opacity(0.10), lineWidth: 1)
                        .padding(4)
                )
                .shadow(color: .black.opacity(0.18), radius: 6, y: 3)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Molaya al")
    }
}

private final class YumakControlFeedback: ObservableObject {
    @Published var left = false
    @Published var right = false
    @Published var jump = false
    @Published var failed = false
}

private struct YumakTouchControls: View {
    let leftHanded: Bool
    let glideLevel: Bool
    @ObservedObject var feedback: YumakControlFeedback

    var body: some View {
        GeometryReader { geometry in
            let safe = safeInsets
            HStack(alignment: .bottom, spacing: 10) {
                if leftHanded {
                    jumpPad
                    Spacer(minLength: 40)
                    directionPads
                } else {
                    directionPads
                    Spacer(minLength: 40)
                    jumpPad
                }
            }
            .padding(.leading, 16 + safe.left)
            .padding(.trailing, 16 + safe.right)
            .padding(.bottom, 6 + safe.bottom)
            .frame(width: geometry.size.width, height: geometry.size.height, alignment: .bottom)
        }
        .ignoresSafeArea()
    }

    private var safeInsets: UIEdgeInsets {
        let window = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }
        return window?.safeAreaInsets ?? .zero
    }

    private var directionPads: some View {
        HStack(spacing: 10) {
            YumakControlPad(
                symbol: "chevron.left",
                label: nil,
                fill: YumakPalette.ink.opacity(0.30),
                tint: YumakPalette.paper.opacity(0.82),
                size: 76,
                pressed: feedback.left
            )
            .accessibilityLabel("Sola git")
            YumakControlPad(
                symbol: "chevron.right",
                label: nil,
                fill: YumakPalette.ink.opacity(0.30),
                tint: YumakPalette.paper.opacity(0.82),
                size: 76,
                pressed: feedback.right
            )
            .accessibilityLabel("Sağa git")
        }
    }

    private var jumpPad: some View {
        YumakControlPad(
            symbol: "arrow.up",
            label: "ZIPLA",
            fill: YumakPalette.gold.opacity(0.50),
            tint: YumakPalette.ink,
            size: 96,
            pressed: feedback.jump,
            glideHint: glideLevel
        )
    }
}

private struct YumakControlPad: View {
    let symbol: String
    let label: String?
    let fill: Color
    let tint: Color
    let size: CGFloat
    let pressed: Bool
    var glideHint: Bool = false

    var body: some View {
        ZStack {
            Circle()
                .fill(fill)
                .overlay(
                    Circle().strokeBorder(
                        tint.opacity(pressed ? 0.92 : 0.52),
                        lineWidth: pressed ? 2.8 : 1.8
                    )
                )
                .overlay(
                    Circle()
                        .strokeBorder(Color.white.opacity(pressed ? 0.24 : 0.12), lineWidth: 1)
                        .padding(4)
                )
                .brightness(pressed ? 0.06 : 0)
                .shadow(
                    color: .black.opacity(pressed ? 0.10 : 0.16),
                    radius: pressed ? 3 : 7,
                    y: pressed ? 1 : 3
                )

            VStack(spacing: 1) {
                Image(systemName: symbol)
                    .font(.system(size: size * 0.30, weight: .black))
                if let label = label {
                    Text(label)
                        .font(.system(size: size * 0.095, weight: .heavy, design: .rounded))
                        .tracking(0.7)
                }
                if glideHint {
                    Text("PARAŞÜT")
                        .font(.system(size: size * 0.078, weight: .heavy, design: .rounded))
                        .tracking(0.4)
                        .opacity(0.82)
                }
            }
            .foregroundColor(tint)
        }
        .frame(width: size, height: size)
        .scaleEffect(pressed ? 0.94 : 1)
        .overlay(
            Circle()
                .stroke(Color.white.opacity(pressed ? 0.75 : 0), lineWidth: 3)
                .scaleEffect(pressed ? 1.08 : 0.98)
        )
        .animation(.easeOut(duration: 0.09), value: pressed)
        .accessibilityLabel(label ?? symbol)
    }
}

// MARK: - Game scene

private final class YumakGameScene: SKScene, SKPhysicsContactDelegate {
    private enum Category {
        static let ball: UInt32 = 1 << 0
        static let ground: UInt32 = 1 << 1
        static let yarn: UInt32 = 1 << 2
        static let goal: UInt32 = 1 << 3
        static let hazard: UInt32 = 1 << 4
        static let spring: UInt32 = 1 << 5
        static let enemy: UInt32 = 1 << 6
        static let checkpoint: UInt32 = 1 << 7
        static let mover: UInt32 = 1 << 8
        static let button: UInt32 = 1 << 9
        static let mechanism: UInt32 = 1 << 10
        static let weakPoint: UInt32 = 1 << 11
    }

    var levelIndex = 0
    var skin: YumakSkin = .mint
    var crowns = 0
    var tutorial = false
    var dreamModifier: YumakDreamModifier?
    var dailyStageIndex: Int?
    var extraMode: YumakExtraMode?
    weak var controlFeedback: YumakControlFeedback?
    var onSecretFound: ((Int) -> Void)?
    var onComplete: ((YumakRunResult) -> Void)?
    var onExit: (() -> Void)?
    var onPause: (() -> Void)?
    var onTutorialDismissed: (() -> Void)?

    private let cell: CGFloat = 56
    private let worldRows = 12
    private let ballRadius: CGFloat = 24
    // SpriteKit gravity is measured in metres per second squared and is
    // scaled by roughly 150 points per metre. The platforming tuning below
    // uses points, so -1850 pt/s² is about -12.33 here. Setting -1850
    // directly made the jump last a single frame.
    private let gravity: CGFloat = -12.33
    private let maxSpeed: CGFloat = 370
    private let jumpSpeed: CGFloat = 790
    private var activeJumpSpeed: CGFloat {
        jumpSpeed * (dreamModifier == .floaty ? 1.06 : 1)
    }

    private var yarnRushStep: Int {
        dreamModifier == .goldRush ? 1 : yumakYarnRushStep
    }

    private var spec: YumakLevelSpec {
        if let stage = dailyStageIndex {
            return YumakDailyLevels.all[max(0, min(stage, YumakDailyLevels.all.count - 1))]
        }
        return YumakLevels.all[max(0, min(levelIndex, YumakLevels.all.count - 1))]
    }

    /// Daily runs always carry a bespoke daily stage (and a dream modifier).
    /// Normal, mastery and extra challenge runs never use daily presentation.
    private var isDailyMode: Bool { dailyStageIndex != nil || dreamModifier != nil }
    private var isTrialLevel: Bool { spec.trial && !isDailyMode }
    private var isChillMode: Bool { extraMode == .chill }
    private var isSpeedMode: Bool { extraMode == .speed }

    /// Stable theme index for sky, tint, motifs and surprise families. Daily
    /// stages use their own slice so they never borrow a campaign level's look.
    private var visualLevelIndex: Int {
        if let stage = dailyStageIndex { return 70 + stage * 7 }
        return levelIndex
    }

    private var levelSpeedTarget: Double {
        45.0 + Double(levelIndex / yumakLevelsPerChapter) * 5.0
    }

    private var chapter: YumakChapter {
        YumakChapter(rawValue: spec.chapter) ?? .sewingRoom
    }
    private var isBossLevel: Bool { spec.boss != nil }
    private var bossKind: YumakBossKind? { spec.boss }

    /// Extra world-space margin shown to the left of every stage so Yumak's
    /// spawn sits clear of the touch pads instead of underneath the left pad.
    private let backdropLeftOverscan: CGFloat = 340
    private let bossMechanismsNeeded = 3
    private var bossMechanismsActivated = 0
    private var bossMechanismBuilt = 0
    private var bossDefeated = false
    private var bossNode: SKNode?
    private var bossSockets: [SKShapeNode] = []
    private var bossCore: SKNode?
    private var bossCoreReady = false
    private var goalNode: SKNode?
    private var worldWidth: CGFloat = 0
    private var worldHeight: CGFloat { CGFloat(worldRows) * cell }
    private var backdropGoalX: CGFloat = 0

    private let worldLayer = SKNode()
    private let hudLayer = SKNode()
    private let cameraNode = SKCameraNode()

    private var ballNode: SKNode!
    private var visualNode: SKNode!
    private var bodyNode: SKNode!
    private var tailOutline: SKShapeNode?
    private var tailInner: SKShapeNode?
    private var ballShadow: SKShapeNode?

    private var titleChip: SKNode?
    private var livesChip: SKNode?
    private var yarnChip: SKShapeNode?
    private var titleLabel: SKLabelNode?
    private let hudChipHeight: CGFloat = 38
    private let hudTitleWidth: CGFloat = 196
    private let hudLivesWidth: CGFloat = 132
    private let hudYarnWidth: CGFloat = 92
    private let hudTimerWidth: CGFloat = 62
    private let hudChipGap: CGFloat = 5
    private var yarnLabel: SKLabelNode?
    private var yarnTitleLabel: SKLabelNode?
    private var yarnChargeDots: [SKShapeNode] = []
    private var hintChip: SKNode?
    private var hintLabel: SKLabelNode?
    private var explainedRush = false
    private var explainedGrace = false
    private var glideTipShown = false
    private var showedRescueHint = false
    private var toastChip: SKNode?
    private var toastLabel: SKLabelNode?
    private var controls: [String: SKShapeNode] = [:]

    private var timerChip: SKShapeNode?
    private var timerLabel: SKLabelNode?
    private var timerRefresh: CGFloat = 0
    private var bridgeHintX: CGFloat = 0
    private var didShowBridgeHint = false

    private struct EnemyState {
        let node: SKNode
        let homeX: CGFloat
        let baseY: CGFloat
        var direction: CGFloat
        var phase: CGFloat
        var dead: Bool
    }

    private struct MoverState {
        let node: SKNode
        let spec: YumakMoverSpec
        let base: CGPoint
        let width: CGFloat
        var phase: CGFloat
    }

    private var enemies: [EnemyState] = []
    private var movers: [MoverState] = []
    private var activatedCheckpoints = Set<ObjectIdentifier>()
    private var checkpointNodes: [SKNode] = []
    private var farParallax: SKNode?
    private var midParallax: SKNode?
    private var yarnIndex = 0
    private var tutorialActive = false
    private var tutorialStep = 0
    private var tutorialSkip: SKShapeNode?

    private var swingAnchors: [SKNode] = []
    private var swingAnchor: SKNode?
    private var swingRopeLength: CGFloat = 0
    private var swingLine: SKShapeNode?
    private var swingCandidate: SKNode?
    private var swingBadge: SKShapeNode?
    private var swingBadgeLabel: SKLabelNode?
    private var swingCooldown: CGFloat = 0
    private var didShowSwingHint = false
    private var didSwing = false
    private var didGlide = false
    private var glideTime: CGFloat = 0
    private var glideRequested = false
    private var wasGliding = false

    private var spawnPoint = CGPoint.zero
    private var respawnPoint = CGPoint.zero
    private var collectedYarn = 0
    private var totalYarn = 0
    private var falls = 0
    private var lives = 3
    private var didFail = false
    private var hasCheckpoint = false
    private var heartDots: [SKShapeNode] = []
    private var graceRing: SKShapeNode?
    private var rushGlow: SKShapeNode?
    private var rushGauge: SKNode?
    private var rushGaugeSegments: [SKShapeNode] = []
    private var rushGaugeLabel: SKLabelNode?
    private var rushTrailTimer: CGFloat = 0
    private var didShowRushChargeHint = false
    private var glideCanopy: SKNode?
    private var glideCue: SKNode?
    private var yarnRushTimer: CGFloat = 0
    private var rushChain = 0
    private var bestRushChain = 0
    private var comboCount = 0
    private var comboTimer: CGFloat = 0
    private var maxCombo = 0
    private var retryButton: SKNode?
    private var exitFailButton: SKNode?
    private var foundButton = false
    private var enemiesDefeated = 0
    private var didComplete = false
    private var pendingComplete = false
    private var goalCaptureActive = false

    // İp fırtınası chase and the playable reconciliation finale.
    private var chaseNode: SKNode?
    private var chaseChip: SKNode?
    private var chaseMeterFill: SKShapeNode?
    private var chaseDanger: SKShapeNode?
    private var chaseActive = false
    private var chaseStarted = false
    private var chaseStartDelay: CGFloat = 1.5
    private var chasePulseTimer: CGFloat = 0
    private var chasePhase: CGFloat = 0
    private var chaseSurgeTimer: CGFloat = 7.0
    private var chaseWasCaught = false
    private var finaleStarted = false
    private var finaleButton: SKNode?
    private var finaleCaption: SKLabelNode?
    private var finishCenter: CGPoint?
    private var completionDelay: CGFloat = 0
    private var startedAt: TimeInterval = 0
    private var lastUpdate: TimeInterval = 0
    private var elapsed: TimeInterval = 0
    private var springCooldown: CGFloat = 0
    private var groundContacts = 0
    private var heldDirections: [ObjectIdentifier: CGFloat] = [:]
    private var jumpTouches = Set<ObjectIdentifier>()
    private var jumpBuffer: CGFloat = 0
    private var jumpAssist: CGFloat = 0
    private var trailTimer: CGFloat = 0
    private var coyote: CGFloat = 0
    private var airJumpUsed = false
    private var deadTimer: CGFloat = 0
    private var invulnerableTimer: CGFloat = 0
    private var squashX: CGFloat = 1
    private var squashY: CGFloat = 1
    private var previousBallVelocityY: CGFloat = 0
    private var tailPhase: CGFloat = 0
    private var screenShake: CGFloat = 0
    private var safeInsets = UIEdgeInsets.zero

    private let hapticLight = UIImpactFeedbackGenerator(style: .light)
    private let hapticMedium = UIImpactFeedbackGenerator(style: .medium)
    private let hapticSuccess = UINotificationFeedbackGenerator()
    private static var mirmirSeatedTexture: SKTexture?
    private static var mirmirRunningTexture: SKTexture?
    private static var mirmirSeatedScarfTexture: SKTexture?
    private static var mirmirRunningScarfTexture: SKTexture?

    private let yarnTints: [UIColor] = [
        YumakInk.mint,
        YumakInk.lavender,
        YumakInk.gold,
        UIColor(red: 0.87, green: 0.66, blue: 0.62, alpha: 1)
    ]

    private var isFinalLevel: Bool {
        !isDailyMode && extraMode == nil && levelIndex == YumakLevels.all.count - 1
    }
    private var goalWord: String {
        if isFinalLevel { return "Atkıyı tamamla" }
        if let boss = bossKind { return "\(boss.displayTitle) durdur" }
        return "Dokuma sepetine gir"
    }

    private var levelHook: String {
        if let boss = bossKind {
            return boss.subtitle
        }
        switch visualLevelIndex % yumakLevelsPerChapter {
        case 0: return "Işıkla dokunan bir başlangıç"
        case 1: return "İpliklerin izinde"
        case 2: return "Sessiz bir köşe"
        case 3: return "Rüzgârın bıraktığı iz"
        case 4: return "Kanatlanma zamanı"
        case 5: return "İpek rüzgârı"
        case 6: return "Ustalık sınavı"
        case 7: return "İzlerin kesiştiği yer"
        case 8: return "Son bir sıçrayış"
        default: return "Dokumanın kalbi"
        }
    }

    private var backdropAccent: UIColor {
        let palette = [YumakInk.mint, YumakInk.gold, YumakInk.lavender, YumakInk.rose]
        return palette[visualLevelIndex % palette.count]
    }

    private var levelTint: UIColor {
        let palette: [UIColor] = [
            UIColor(red: 0.96, green: 0.70, blue: 0.52, alpha: 1),
            UIColor(red: 0.57, green: 0.82, blue: 0.72, alpha: 1),
            UIColor(red: 0.78, green: 0.64, blue: 0.91, alpha: 1),
            UIColor(red: 0.95, green: 0.80, blue: 0.40, alpha: 1),
            UIColor(red: 0.90, green: 0.58, blue: 0.62, alpha: 1),
            UIColor(red: 0.53, green: 0.73, blue: 0.86, alpha: 1),
            UIColor(red: 0.66, green: 0.78, blue: 0.46, alpha: 1),
            UIColor(red: 0.93, green: 0.63, blue: 0.40, alpha: 1),
            UIColor(red: 0.60, green: 0.75, blue: 0.78, alpha: 1),
            UIColor(red: 0.82, green: 0.68, blue: 0.56, alpha: 1)
        ]
        return palette[visualLevelIndex % palette.count]
    }

    private var levelScene: Int {
        ((visualLevelIndex % yumakLevelsPerChapter) + chapter.rawValue) % 4
    }

    private var levelSky: (top: UIColor, bottom: UIColor) {
        if isDailyMode {
            let dailySkies: [(UIColor, UIColor)] = [
                (UIColor(red: 1.00, green: 0.86, blue: 0.94, alpha: 1), UIColor(red: 0.99, green: 0.77, blue: 0.68, alpha: 1)),
                (UIColor(red: 0.22, green: 0.15, blue: 0.38, alpha: 1), UIColor(red: 0.10, green: 0.07, blue: 0.18, alpha: 1)),
                (UIColor(red: 0.80, green: 0.97, blue: 0.96, alpha: 1), UIColor(red: 0.99, green: 0.87, blue: 0.74, alpha: 1)),
                (UIColor(red: 1.00, green: 0.95, blue: 0.72, alpha: 1), UIColor(red: 0.98, green: 0.72, blue: 0.52, alpha: 1))
            ]
            return dailySkies[(dailyStageIndex ?? 0) % dailySkies.count]
        }
        let atelier: [(UIColor, UIColor)] = [
            (UIColor(red: 0.99, green: 0.96, blue: 0.91, alpha: 1), UIColor(red: 0.93, green: 0.86, blue: 0.75, alpha: 1)),
            (UIColor(red: 0.85, green: 0.97, blue: 0.92, alpha: 1), UIColor(red: 0.69, green: 0.88, blue: 0.81, alpha: 1)),
            (UIColor(red: 0.96, green: 0.91, blue: 1.00, alpha: 1), UIColor(red: 0.84, green: 0.78, blue: 0.95, alpha: 1)),
            (UIColor(red: 1.00, green: 0.94, blue: 0.82, alpha: 1), UIColor(red: 0.98, green: 0.76, blue: 0.66, alpha: 1)),
            (UIColor(red: 0.88, green: 0.95, blue: 1.00, alpha: 1), UIColor(red: 0.71, green: 0.84, blue: 0.91, alpha: 1)),
            (UIColor(red: 0.92, green: 0.83, blue: 0.92, alpha: 1), UIColor(red: 0.70, green: 0.60, blue: 0.77, alpha: 1)),
            (UIColor(red: 0.99, green: 0.93, blue: 0.78, alpha: 1), UIColor(red: 0.91, green: 0.79, blue: 0.55, alpha: 1)),
            (UIColor(red: 0.99, green: 0.86, blue: 0.87, alpha: 1), UIColor(red: 0.92, green: 0.72, blue: 0.76, alpha: 1))
        ]
        let garden: [(UIColor, UIColor)] = [
            (UIColor(red: 0.92, green: 0.97, blue: 0.90, alpha: 1), UIColor(red: 0.81, green: 0.90, blue: 0.80, alpha: 1)),
            (UIColor(red: 1.00, green: 0.92, blue: 0.91, alpha: 1), UIColor(red: 0.95, green: 0.77, blue: 0.79, alpha: 1)),
            (UIColor(red: 0.87, green: 0.97, blue: 0.93, alpha: 1), UIColor(red: 0.68, green: 0.88, blue: 0.80, alpha: 1)),
            (UIColor(red: 0.99, green: 0.97, blue: 0.82, alpha: 1), UIColor(red: 0.88, green: 0.91, blue: 0.67, alpha: 1)),
            (UIColor(red: 0.91, green: 0.94, blue: 1.00, alpha: 1), UIColor(red: 0.76, green: 0.84, blue: 0.96, alpha: 1)),
            (UIColor(red: 1.00, green: 0.89, blue: 0.76, alpha: 1), UIColor(red: 0.95, green: 0.71, blue: 0.61, alpha: 1)),
            (UIColor(red: 0.94, green: 0.90, blue: 1.00, alpha: 1), UIColor(red: 0.82, green: 0.76, blue: 0.94, alpha: 1)),
            (UIColor(red: 1.00, green: 0.95, blue: 0.88, alpha: 1), UIColor(red: 0.96, green: 0.82, blue: 0.70, alpha: 1))
        ]
        let rooftop: [(UIColor, UIColor)] = [
            (UIColor(red: 0.11, green: 0.24, blue: 0.31, alpha: 1), UIColor(red: 0.04, green: 0.10, blue: 0.16, alpha: 1)),
            (UIColor(red: 0.20, green: 0.17, blue: 0.34, alpha: 1), UIColor(red: 0.06, green: 0.08, blue: 0.18, alpha: 1)),
            (UIColor(red: 0.27, green: 0.15, blue: 0.17, alpha: 1), UIColor(red: 0.08, green: 0.06, blue: 0.11, alpha: 1)),
            (UIColor(red: 0.08, green: 0.26, blue: 0.28, alpha: 1), UIColor(red: 0.03, green: 0.11, blue: 0.16, alpha: 1)),
            (UIColor(red: 0.15, green: 0.21, blue: 0.38, alpha: 1), UIColor(red: 0.05, green: 0.08, blue: 0.18, alpha: 1)),
            (UIColor(red: 0.26, green: 0.21, blue: 0.16, alpha: 1), UIColor(red: 0.08, green: 0.09, blue: 0.11, alpha: 1)),
            (UIColor(red: 0.09, green: 0.18, blue: 0.30, alpha: 1), UIColor(red: 0.03, green: 0.07, blue: 0.14, alpha: 1)),
            (UIColor(red: 0.30, green: 0.18, blue: 0.15, alpha: 1), UIColor(red: 0.09, green: 0.06, blue: 0.09, alpha: 1))
        ]
        let palette: [(UIColor, UIColor)]
        switch chapter {
        case .sewingRoom: palette = atelier
        case .buttonKingdom: palette = garden
        case .threadFactory: palette = atelier
        case .giantMachine: palette = rooftop
        case .bigBasket: palette = garden
        }
        return palette[visualLevelIndex % palette.count]
    }

    // MARK: Lifecycle

    override func didMove(to view: SKView) {
        let gravityScale: CGFloat = dreamModifier == .floaty ? 0.82 : 1
        physicsWorld.gravity = CGVector(dx: 0, dy: gravity * gravityScale)
        physicsWorld.contactDelegate = self
        view.isMultipleTouchEnabled = true
        safeInsets = view.window?.safeAreaInsets ?? view.safeAreaInsets
        hapticLight.prepare()
        hapticMedium.prepare()
        YumakAudio.shared.start()
        if ballNode == nil {
            buildWorld()
        }
        // SpriteView can present its scene before the final view size is
        // applied. Re-center once after presentation so the camera can never
        // leave Yumak off-screen on the first frame.
        run(.sequence([
            .wait(forDuration: 0.12),
            .run { [weak self] in self?.focusOnBall() }
        ]))
        // Second guarded check after the intro card has settled. This catches
        // any SpriteView whose final size arrives late without snapping a
        // camera that is already following the ball normally.
        run(.sequence([
            .wait(forDuration: 0.48),
            .run { [weak self] in self?.ensureBallVisible() }
        ]))
        if let dream = dreamModifier {
            showToast(isDailyMode ? "Günün Oyunu • \(dream.title)" : "Rüya • \(dream.title)")
        }
    }

    override func didChangeSize(_ oldSize: CGSize) {
        safeInsets = view?.window?.safeAreaInsets ?? view?.safeAreaInsets ?? .zero
        layoutHUD()
        guard ballNode != nil else { return }
        updateCamera(immediate: true)
    }

    // MARK: Build

    private func buildWorld() {
        hudLayer.removeFromParent()
        worldLayer.removeFromParent()
        cameraNode.removeFromParent()
        removeAllChildren()

        worldLayer.removeAllChildren()
        hudLayer.removeAllChildren()
        controls.removeAll()
        enemies.removeAll()
        movers.removeAll()
        activatedCheckpoints.removeAll()
        checkpointNodes.removeAll()
        heldDirections.removeAll()
        jumpTouches.removeAll()
        syncControlFeedback()
        controlFeedback?.failed = false
        farParallax = nil
        midParallax = nil

        yarnIndex = 0
        collectedYarn = 0
        falls = 0
        lives = 3
        didFail = false
        hasCheckpoint = false
        heartDots.removeAll()
        yarnChargeDots.removeAll()
        graceRing = nil
        rushGlow = nil
        rushGauge = nil
        rushGaugeSegments.removeAll()
        rushGaugeLabel = nil
        rushTrailTimer = 0
        didShowRushChargeHint = false
        glideCanopy = nil
        glideCue = nil
        yarnRushTimer = 0
        rushChain = 0
        bestRushChain = 0
        comboCount = 0
        comboTimer = 0
        maxCombo = 0
        bossNode = nil
        goalNode = nil
        backdropGoalX = 0
        bossSockets.removeAll()
        bossCore = nil
        bossCoreReady = false
        bossMechanismsActivated = 0
        bossMechanismBuilt = 0
        bossDefeated = false
        titleChip = nil
        livesChip = nil
        yarnChip = nil
        timerChip = nil
        timerLabel = nil
        timerRefresh = 0
        bridgeHintX = 0
        didShowBridgeHint = false
        retryButton = nil
        exitFailButton = nil
        foundButton = false
        enemiesDefeated = 0
        chaseNode?.removeFromParent()
        chaseNode = nil
        chaseChip = nil
        chaseMeterFill = nil
        chaseDanger = nil
        chaseActive = false
        chaseStarted = false
        chaseStartDelay = 2.0
        chasePulseTimer = 0
        chasePhase = 0
        chaseWasCaught = false
        finaleStarted = false
        finaleButton = nil
        finaleCaption = nil
        tutorialActive = false
        tutorialStep = 0
        swingAnchors.removeAll()
        swingAnchor = nil
        swingLine = nil
        swingCandidate = nil
        swingBadge = nil
        swingBadgeLabel = nil
        swingRopeLength = 0
        swingCooldown = 0
        didShowSwingHint = false
        didSwing = false
        didGlide = false
        glideTime = 0
        glideRequested = false
        wasGliding = false
        explainedRush = false
        explainedGrace = false
        glideTipShown = false
        showedRescueHint = false
        didComplete = false
        pendingComplete = false
        goalCaptureActive = false
        finishCenter = nil
        completionDelay = 0
        springCooldown = 0
        groundContacts = 0
        jumpBuffer = 0
        coyote = 0
        airJumpUsed = false
        deadTimer = 0
        invulnerableTimer = 0
        squashX = 1
        squashY = 1
        tailPhase = 0
        jumpAssist = 0
        trailTimer = 0
        screenShake = 0
        worldLayer.position = .zero

        addChild(worldLayer)
        addChild(cameraNode)
        camera = cameraNode
        addChild(hudLayer)
        hudLayer.position = cameraNode.position
        hudLayer.zPosition = 1000
        worldLayer.zPosition = 0

        let sourceRows = spec.rows
        let baseWidth = sourceRows.map { $0.count }.max() ?? 32
        var width = baseWidth

        var grid: [[Character]] = sourceRows.map { row in
            var chars = Array(row)
            while chars.count < baseWidth { chars.append(".") }
            if chars.count > baseWidth { chars = Array(chars.prefix(baseWidth)) }
            return chars
        }
        while grid.count < worldRows {
            grid.append(Array(repeating: ".", count: baseWidth))
        }
        if grid.count > worldRows {
            grid = Array(grid.prefix(worldRows))
        }

        // Every level is a complete hand-authored stage. No filler act, no
        // automatic bridge and no injected collectibles: what the editor grid
        // shows is exactly what the player gets.
        width = baseWidth

        var goalColumn = 0
        for row in 0..<worldRows {
            for col in 0..<width where grid[row][col] == "G" {
                goalColumn = col
            }
        }
        if goalColumn > 0 {
            backdropGoalX = CGFloat(goalColumn) * cell + cell / 2
        }
        sanitizeGridForGameplay(
            grid: &grid,
            width: width,
            goalColumn: goalColumn
        )

        // First moving platform / lift drives the one-time helper toast.
        bridgeHintX = spec.movers.map { CGFloat($0.x) * cell }.min() ?? 0

        worldWidth = CGFloat(width) * cell

        backgroundColor = chapter.backdrop
        addBackdrop()
        addDust()

        var spawn: CGPoint?
        var goalCell: (Int, Int)?
        var mechanismCells: [(col: Int, row: Int)] = []

        for row in 0..<worldRows {
            for col in 0..<width {
                switch grid[row][col] {
                case "P":
                    spawn = CGPoint(
                        x: CGFloat(col) * cell + cell / 2,
                        y: cellBottom(row: row) + ballRadius + 1
                    )
                case "G":
                    goalCell = (col, row)
                case "^":
                    addPins(col: col, row: row)
                case "o":
                    addYarn(col: col, row: row)
                case "S":
                    addSpring(col: col, row: row)
                case "m":
                    mechanismCells.append((col, row))
                case "B":
                    addBossNode(col: col, row: row)
                case "e":
                    addEnemy(col: col, row: row)
                case "h":
                    addAnchor(col: col, row: row)
                case "j":
                    addAnchor(col: col, row: row, moving: true)
                case "f":
                    break
                case "x":
                    addScissorHazard(col: col, row: row)
                case "*":
                    addHiddenButton(col: col, row: row)
                default:
                    break
                }
            }
        }

        mechanismCells.sort {
            $0.col == $1.col ? $0.row < $1.row : $0.col < $1.col
        }
        for cell in mechanismCells {
            addBossMechanism(col: cell.col, row: cell.row)
        }

        buildTerrain(grid: grid, width: width)
        addAutoCheckpointIfNeeded(grid: grid, width: width)
        for mover in spec.movers {
            addMover(spec: mover, isBridge: true)
        }
        if goalCell == nil {
            let fallbackCol = max(2, width - 3)
            grid[9][fallbackCol] = "G"
            goalCell = (fallbackCol, 9)
        }
        if let goalCell = goalCell {
            addGoal(col: goalCell.0, row: goalCell.1)
        }

        spawnPoint = spawn ?? CGPoint(x: 150, y: 140)
        respawnPoint = spawnPoint
        addMechanicSigns()
        totalYarn = grid.joined().filter { $0 == "o" }.count

        addBall(at: spawnPoint)
        invulnerableTimer = 1.0
        setupHUD()
        updateHUD()
        setupChase()
        layoutHUD()
        scheduleHUDReflow()

        startedAt = CACurrentMediaTime()
        lastUpdate = startedAt
        elapsed = 0

        updateCamera(immediate: true)
        if tutorial {
            startTutorial()
        } else {
            showLevelIntro()
            showHint()
        }
    }

    private func cellBottom(row: Int) -> CGFloat {
        worldHeight - CGFloat(row + 1) * cell
    }

    private func cellCenter(col: Int, row: Int) -> CGPoint {
        CGPoint(x: CGFloat(col) * cell + cell / 2, y: cellBottom(row: row) + cell / 2)
    }

    private func sanitizeGridForGameplay(
        grid: inout [[Character]],
        width: Int,
        goalColumn: Int
    ) {
        func clear(_ row: Int, _ column: Int, _ characters: Set<Character>) {
            guard row >= 0, row < worldRows, column >= 0, column < width else { return }
            if characters.contains(grid[row][column]) {
                grid[row][column] = "."
            }
        }

        let hazards: Set<Character> = ["^", "e", "S", "x"]

        var spawnColumns: [Int] = []
        for row in 0..<worldRows {
            for column in 0..<width where grid[row][column] == "P" {
                spawnColumns.append(column)
            }
        }
        for spawnColumn in spawnColumns {
            for column in max(0, spawnColumn - 2)...min(width - 1, spawnColumn + 2) {
                for row in 0..<worldRows {
                    clear(row, column, hazards)
                }
            }
        }

        if goalColumn > 0 {
            for column in max(0, goalColumn - 5)..<goalColumn {
                for row in 0..<worldRows {
                    clear(row, column, hazards)
                }
            }
        }

        for row in 1..<(worldRows - 1) {
            for column in 1..<(width - 1) where grid[row][column] == "S" {
                let blockedAbove = (1...2).contains { offset in
                    row - offset >= 0
                        && (grid[row - offset][column] == "#" || grid[row - offset][column] == "=")
                }
                let supportedBelow = (1...3).contains { offset in
                    row + offset < worldRows
                        && (grid[row + offset][column] == "#" || grid[row + offset][column] == "=")
                }

                if blockedAbove || !supportedBelow {
                    grid[row][column] = "."
                } else {
                    for adjacentColumn in max(0, column - 1)...min(width - 1, column + 1) {
                        clear(row, adjacentColumn, ["^", "e", "x"])
                        if row + 1 < worldRows {
                            clear(row + 1, adjacentColumn, ["^", "e", "x"])
                        }
                    }
                }
            }
        }
    }

    // MARK: Terrain

    private func buildTerrain(grid: [[Character]], width: Int) {
        var visited = Set<Int>()

        for row in 0..<worldRows {
            for col in 0..<width {
                let key = row * width + col
                guard grid[row][col] == "#", !visited.contains(key) else { continue }

                var blockWidth = 0
                while col + blockWidth < width,
                      grid[row][col + blockWidth] == "#",
                      !visited.contains(row * width + col + blockWidth) {
                    blockWidth += 1
                }

                var blockHeight = 1
                while row + blockHeight < worldRows {
                    var solidRow = true
                    for x in col..<(col + blockWidth) {
                        if grid[row + blockHeight][x] != "#" || visited.contains((row + blockHeight) * width + x) {
                            solidRow = false
                            break
                        }
                    }
                    if !solidRow { break }
                    blockHeight += 1
                }

                for y in row..<(row + blockHeight) {
                    for x in col..<(col + blockWidth) {
                        visited.insert(y * width + x)
                    }
                }

                addSolidRect(col: col, row: row, width: blockWidth, height: blockHeight)
            }
        }

        for row in 0..<worldRows {
            var col = 0
            while col < width {
                guard grid[row][col] == "=" else { col += 1; continue }
                let start = col
                while col < width, grid[row][col] == "=" { col += 1 }
                addPlank(col: start, row: row, width: col - start)
            }
        }
    }

    private func addSolidRect(col: Int, row: Int, width: Int, height: Int) {
        let w = CGFloat(width) * cell
        let h = CGFloat(height) * cell
        let bottom = cellBottom(row: row + height - 1)
        let node = SKShapeNode(rectOf: CGSize(width: w, height: h), cornerRadius: 12)
        node.position = CGPoint(x: CGFloat(col) * cell + w / 2, y: bottom + h / 2)
        node.fillColor = chapter.ground
        node.strokeColor = chapter.edge
        node.lineWidth = 2
        node.zPosition = 10

        let shadow = SKShapeNode(rectOf: CGSize(width: w, height: h), cornerRadius: 12)
        shadow.position = CGPoint(x: 0, y: -6)
        shadow.fillColor = YumakInk.ink.withAlphaComponent(0.08)
        shadow.strokeColor = .clear
        shadow.zPosition = -1
        node.addChild(shadow)

        let mood = SKShapeNode(rectOf: CGSize(width: w, height: h), cornerRadius: 12)
        mood.fillColor = levelTint.withAlphaComponent(0.045)
        mood.strokeColor = .clear
        mood.zPosition = 2
        node.addChild(mood)

        let top = SKShapeNode(rectOf: CGSize(width: max(4, w - 6), height: 9), cornerRadius: 3)
        top.position = CGPoint(x: 0, y: h / 2 - 4.5)
        top.fillColor = chapter.groundTop
        top.strokeColor = .clear
        top.zPosition = 1
        node.addChild(top)

        let topLight = SKShapeNode(rectOf: CGSize(width: max(4, w - 12), height: 2), cornerRadius: 1)
        topLight.position = CGPoint(x: 0, y: h / 2 - 1.2)
        topLight.fillColor = YumakInk.paper.withAlphaComponent(0.74)
        topLight.strokeColor = .clear
        topLight.zPosition = 3
        node.addChild(topLight)

        let tintLine = SKShapeNode(rectOf: CGSize(width: max(4, w - 24), height: 1.4), cornerRadius: 0.7)
        tintLine.position = CGPoint(x: 0, y: h / 2 - 7)
        tintLine.fillColor = levelTint.withAlphaComponent(0.36)
        tintLine.strokeColor = .clear
        tintLine.zPosition = 3
        node.addChild(tintLine)

        var grainY = h / 2 - 23
        while grainY > -h / 2 + 10 {
            var grainX = -w / 2 + 26
            while grainX < w / 2 - 20 {
                let grain = SKShapeNode(rectOf: CGSize(width: 26, height: 2.2), cornerRadius: 1)
                grain.position = CGPoint(x: grainX, y: grainY)
                grain.fillColor = chapter.detail.withAlphaComponent(0.18)
                grain.strokeColor = .clear
                grain.zPosition = 1
                node.addChild(grain)
                grainX += 62
            }
            grainY -= 24
        }

        if chapter == .buttonKingdom || chapter == .bigBasket {
            var x = -w / 2 + 10
            while x < w / 2 - 8 {
                let path = CGMutablePath()
                path.move(to: CGPoint(x: x - 5, y: h / 2))
                path.addLine(to: CGPoint(x: x, y: h / 2 + 7))
                path.addLine(to: CGPoint(x: x + 5, y: h / 2))
                path.closeSubpath()
                let tuft = SKShapeNode(path: path)
                tuft.fillColor = chapter.detail.withAlphaComponent(0.65)
                tuft.strokeColor = .clear
                tuft.zPosition = 2
                node.addChild(tuft)
                x += 28
            }
        } else if chapter == .giantMachine {
            for offset in [h / 2 - 20, h / 2 - 40] {
                let line = SKShapeNode(rectOf: CGSize(width: max(4, w - 10), height: 1.5))
                line.position = CGPoint(x: 0, y: offset)
                line.fillColor = YumakInk.white.withAlphaComponent(0.07)
                line.strokeColor = .clear
                line.zPosition = 1
                node.addChild(line)
            }
        } else {
            var x = -w / 2 + 18
            while x < w / 2 - 10 {
                let stitch = SKShapeNode(rectOf: CGSize(width: 3, height: 8), cornerRadius: 1.5)
                stitch.position = CGPoint(x: x, y: h / 2 - 15)
                stitch.fillColor = chapter.detail.withAlphaComponent(0.24)
                stitch.strokeColor = .clear
                stitch.zPosition = 1
                node.addChild(stitch)
                x += 34
            }
        }

        addPlatformTheme(to: node, width: w, height: h, isPlank: false)

        let body = SKPhysicsBody(rectangleOf: CGSize(width: w, height: h))
        body.isDynamic = false
        body.friction = 0
        body.categoryBitMask = Category.ground
        body.collisionBitMask = Category.ball
        body.contactTestBitMask = Category.ball
        node.physicsBody = body

        worldLayer.addChild(node)
    }

    private func addPlank(col: Int, row: Int, width: Int) {
        let w = CGFloat(width) * cell
        let node = SKShapeNode(rectOf: CGSize(width: w, height: 16), cornerRadius: 9)
        node.position = CGPoint(x: CGFloat(col) * cell + w / 2, y: cellBottom(row: row) + cell - 8)
        node.fillColor = chapter.groundTop
        node.strokeColor = chapter.edge
        node.lineWidth = 2
        node.zPosition = 12

        let shadow = SKShapeNode(rectOf: CGSize(width: w, height: 16), cornerRadius: 9)
        shadow.position = CGPoint(x: 0, y: -5)
        shadow.fillColor = YumakInk.ink.withAlphaComponent(0.08)
        shadow.strokeColor = .clear
        shadow.zPosition = -1
        node.addChild(shadow)

        let mood = SKShapeNode(rectOf: CGSize(width: w, height: 16), cornerRadius: 9)
        mood.fillColor = levelTint.withAlphaComponent(0.045)
        mood.strokeColor = .clear
        mood.zPosition = 2
        node.addChild(mood)

        let topLight = SKShapeNode(rectOf: CGSize(width: max(4, w - 10), height: 2), cornerRadius: 1)
        topLight.position = CGPoint(x: 0, y: 6.4)
        topLight.fillColor = YumakInk.paper.withAlphaComponent(0.72)
        topLight.strokeColor = .clear
        topLight.zPosition = 3
        node.addChild(topLight)

        let tintLine = SKShapeNode(rectOf: CGSize(width: max(4, w - 20), height: 1.4), cornerRadius: 0.7)
        tintLine.position = CGPoint(x: 0, y: 4.4)
        tintLine.fillColor = levelTint.withAlphaComponent(0.34)
        tintLine.strokeColor = .clear
        tintLine.zPosition = 3
        node.addChild(tintLine)

        let accentLine = SKShapeNode(rectOf: CGSize(width: max(4, w - 22), height: 1.2), cornerRadius: 0.6)
        accentLine.position = CGPoint(x: 0, y: 4.2)
        accentLine.fillColor = chapter.accent.withAlphaComponent(0.55)
        accentLine.strokeColor = .clear
        accentLine.zPosition = 3
        node.addChild(accentLine)

        let rope = CGMutablePath()
        rope.move(to: CGPoint(x: -w / 2 + 9, y: -10))
        rope.addQuadCurve(
            to: CGPoint(x: w / 2 - 9, y: -10),
            control: CGPoint(x: 0, y: -27)
        )
        let ropeNode = SKShapeNode(path: rope)
        ropeNode.strokeColor = chapter.accent.withAlphaComponent(0.52)
        ropeNode.lineWidth = 2
        ropeNode.lineCap = .round
        ropeNode.fillColor = .clear
        ropeNode.zPosition = -2
        node.addChild(ropeNode)

        for side: CGFloat in [-1, 1] {
            let post = SKShapeNode(rectOf: CGSize(width: 2.4, height: 17), cornerRadius: 1.2)
            post.position = CGPoint(x: side * (w / 2 - 9), y: -14)
            post.fillColor = chapter.edge.withAlphaComponent(0.62)
            post.strokeColor = .clear
            post.zPosition = -1
            node.addChild(post)
        }

        let ornamentColors: [UIColor] = [
            chapter.accent,
            YumakInk.gold,
            YumakInk.lavender,
            YumakInk.mint
        ]
        var ornamentX = -w / 2 + 28
        var ornamentIndex = 0
        while ornamentX < w / 2 - 24 {
            let thread = SKShapeNode(rectOf: CGSize(width: 1.2, height: 9), cornerRadius: 0.6)
            thread.position = CGPoint(x: ornamentX, y: -18)
            thread.fillColor = YumakInk.ink.withAlphaComponent(0.28)
            thread.strokeColor = .clear
            thread.zPosition = -1
            node.addChild(thread)

            let bead = SKShapeNode(circleOfRadius: ornamentIndex % 2 == 0 ? 3.4 : 2.6)
            bead.position = CGPoint(x: ornamentX, y: -24)
            bead.fillColor = ornamentColors[ornamentIndex % ornamentColors.count]
                .withAlphaComponent(0.88)
            bead.strokeColor = YumakInk.ink.withAlphaComponent(0.26)
            bead.lineWidth = 0.7
            bead.zPosition = -1
            node.addChild(bead)

            let glow = SKShapeNode(circleOfRadius: 7)
            glow.position = bead.position
            glow.fillColor = ornamentColors[ornamentIndex % ornamentColors.count]
                .withAlphaComponent(0.12)
            glow.strokeColor = .clear
            glow.zPosition = -2
            node.addChild(glow)

            ornamentX += 34
            ornamentIndex += 1
        }

        var x = -w / 2 + 16
        while x < w / 2 - 10 {
            let stitch = SKShapeNode(rectOf: CGSize(width: 12, height: 3), cornerRadius: 1.5)
            stitch.position = CGPoint(x: x, y: 2)
            stitch.fillColor = YumakInk.white.withAlphaComponent(0.38)
            stitch.strokeColor = .clear
            stitch.zPosition = 1
            node.addChild(stitch)
            x += 30
        }

        for side: CGFloat in [-1, 1] {
            let edgeX = side * (w / 2 - 14)
            switch chapter {
            case .sewingRoom, .threadFactory:
                for index in 0..<3 {
                    let tassel = SKShapeNode(rectOf: CGSize(width: 1.6, height: 10 + CGFloat(index % 2) * 3), cornerRadius: 0.8)
                    tassel.position = CGPoint(x: edgeX + CGFloat(index - 1) * 5, y: -14 - CGFloat(index % 2) * 2)
                    tassel.fillColor = (index % 2 == 0 ? YumakInk.lavender : YumakInk.gold)
                        .withAlphaComponent(0.55)
                    tassel.strokeColor = .clear
                    tassel.zPosition = 2
                    node.addChild(tassel)
                }
            case .buttonKingdom, .bigBasket:
                let vine = CGMutablePath()
                vine.move(to: CGPoint(x: edgeX, y: -7))
                vine.addQuadCurve(
                    to: CGPoint(x: edgeX + side * 7, y: -25),
                    control: CGPoint(x: edgeX - side * 7, y: -18)
                )
                let vineNode = SKShapeNode(path: vine)
                vineNode.strokeColor = UIColor(red: 0.36, green: 0.58, blue: 0.38, alpha: 0.42)
                vineNode.lineWidth = 1.8
                vineNode.fillColor = .clear
                vineNode.zPosition = 2
                node.addChild(vineNode)
                for index in 0..<2 {
                    let leaf = SKShapeNode(ellipseOf: CGSize(width: 11, height: 5))
                    leaf.position = CGPoint(
                        x: edgeX + side * CGFloat(index == 0 ? 4 : -1),
                        y: -16 - CGFloat(index) * 7
                    )
                    leaf.zRotation = side * 0.45
                    leaf.fillColor = UIColor(red: 0.36, green: 0.58, blue: 0.38, alpha: 0.38)
                    leaf.strokeColor = .clear
                    leaf.zPosition = 2
                    node.addChild(leaf)
                }
            case .giantMachine:
                let wire = SKShapeNode(rectOf: CGSize(width: 1.2, height: 18))
                wire.position = CGPoint(x: edgeX, y: -15)
                wire.fillColor = YumakInk.gold.withAlphaComponent(0.16)
                wire.strokeColor = .clear
                wire.zPosition = 2
                node.addChild(wire)
                for index in 0..<3 {
                    let light = SKShapeNode(circleOfRadius: 1.7)
                    light.position = CGPoint(x: edgeX, y: -10 - CGFloat(index) * 6)
                    light.fillColor = YumakInk.gold.withAlphaComponent(0.52)
                    light.strokeColor = .clear
                    light.zPosition = 2
                    node.addChild(light)
                }
            }
        }

        addPlatformTheme(to: node, width: w, height: 16, isPlank: true)

        let body = SKPhysicsBody(rectangleOf: CGSize(width: w, height: 16))
        body.isDynamic = false
        body.friction = 0
        body.categoryBitMask = Category.ground
        body.collisionBitMask = Category.ball
        body.contactTestBitMask = Category.ball
        node.physicsBody = body

        worldLayer.addChild(node)
    }

    private func addPlatformTheme(to node: SKNode, width: CGFloat, height: CGFloat, isPlank: Bool) {
        guard width > 40 else { return }
        let y = isPlank ? CGFloat(-1) : -height / 2 + 18
        let step: CGFloat = isPlank ? 58 : 92
        var x = -width / 2 + 24
        var index = 0

        while x < width / 2 - 18 {
            switch chapter {
            case .sewingRoom:
                let patch = SKShapeNode(rectOf: CGSize(width: 15, height: 11), cornerRadius: 2)
                patch.position = CGPoint(x: x, y: y)
                patch.fillColor = levelTint.withAlphaComponent(0.18)
                patch.strokeColor = chapter.detail.withAlphaComponent(0.36)
                patch.lineWidth = 0.7
                patch.zPosition = 2
                node.addChild(patch)

                for offset in [CGFloat(-2.2), CGFloat(2.2)] {
                    let stitch = SKShapeNode(rectOf: CGSize(width: 9, height: 1), cornerRadius: 0.5)
                    stitch.position = CGPoint(x: x, y: y + offset)
                    stitch.zRotation = offset < 0 ? 0.5 : -0.5
                    stitch.fillColor = chapter.detail.withAlphaComponent(0.42)
                    stitch.strokeColor = .clear
                    stitch.zPosition = 3
                    node.addChild(stitch)
                }

            case .buttonKingdom:
                let button = SKShapeNode(circleOfRadius: 6.4)
                button.position = CGPoint(x: x, y: y)
                button.fillColor = (index % 2 == 0 ? chapter.detail : levelTint)
                    .withAlphaComponent(0.48)
                button.strokeColor = chapter.edge.withAlphaComponent(0.34)
                button.lineWidth = 0.7
                button.zPosition = 2
                node.addChild(button)

                for hole in 0..<4 {
                    let dot = SKShapeNode(circleOfRadius: 1.35)
                    dot.position = CGPoint(
                        x: x + (hole % 2 == 0 ? -2.1 : 2.1),
                        y: y + (hole < 2 ? 2.1 : -2.1)
                    )
                    dot.fillColor = YumakInk.ink.withAlphaComponent(0.42)
                    dot.strokeColor = .clear
                    dot.zPosition = 3
                    node.addChild(dot)
                }

            case .threadFactory:
                let band = SKShapeNode(rectOf: CGSize(width: 20, height: 4), cornerRadius: 2)
                band.position = CGPoint(x: x, y: y)
                band.fillColor = (index % 2 == 0 ? chapter.accent : YumakInk.lavender)
                    .withAlphaComponent(0.30)
                band.strokeColor = .clear
                band.zPosition = 2
                node.addChild(band)

                for side: CGFloat in [-1, 1] {
                    let cap = SKShapeNode(rectOf: CGSize(width: 2, height: 9), cornerRadius: 1)
                    cap.position = CGPoint(x: x + side * 11, y: y)
                    cap.fillColor = chapter.edge.withAlphaComponent(0.30)
                    cap.strokeColor = .clear
                    cap.zPosition = 2
                    node.addChild(cap)
                }

            case .giantMachine:
                let rivet = SKShapeNode(circleOfRadius: 2.3)
                rivet.position = CGPoint(x: x, y: y)
                rivet.fillColor = YumakInk.paper.withAlphaComponent(0.20)
                rivet.strokeColor = YumakInk.ink.withAlphaComponent(0.20)
                rivet.lineWidth = 0.5
                rivet.zPosition = 2
                node.addChild(rivet)

                let seam = SKShapeNode(rectOf: CGSize(width: 26, height: 1.2), cornerRadius: 0.6)
                seam.position = CGPoint(x: x + 30, y: y)
                seam.fillColor = YumakInk.paper.withAlphaComponent(0.08)
                seam.strokeColor = .clear
                seam.zPosition = 2
                node.addChild(seam)

            case .bigBasket:
                for puffIndex in 0..<2 {
                    let puff = SKShapeNode(ellipseOf: CGSize(
                        width: 22 + CGFloat(puffIndex) * 12,
                        height: 9
                    ))
                    puff.position = CGPoint(
                        x: x + CGFloat(puffIndex) * 7,
                        y: y - 3 - CGFloat(puffIndex) * 2
                    )
                    puff.fillColor = YumakInk.paper.withAlphaComponent(0.14)
                    puff.strokeColor = YumakInk.ink.withAlphaComponent(0.04)
                    puff.lineWidth = 0.5
                    puff.zPosition = 2
                    node.addChild(puff)
                }
            }

            x += step
            index += 1
        }
    }

    // MARK: Objects

    private func addPins(col: Int, row: Int) {
        let node = SKNode()
        node.position = CGPoint(x: CGFloat(col) * cell + cell / 2, y: cellBottom(row: row))
        node.zPosition = 20

        let danger = YumakInk.danger
        let hot = YumakInk.dangerHot
        let deep = YumakInk.dangerDeep
        let ink = YumakInk.ink

        // Pulsing warning halo and striped base share the red-orange danger
        // language with the thorn butterflies and scissors.
        let glow = SKShapeNode(ellipseOf: CGSize(width: 70, height: 30))
        glow.position = CGPoint(x: 0, y: 12)
        glow.fillColor = danger.withAlphaComponent(0.16)
        glow.strokeColor = hot.withAlphaComponent(0.36)
        glow.lineWidth = 1.2
        glow.zPosition = -2
        node.addChild(glow)
        glow.run(.repeatForever(.sequence([
            .group([.fadeAlpha(to: 0.45, duration: 0.95), .scale(to: 1.05, duration: 0.95)]),
            .group([.fadeAlpha(to: 1.0, duration: 0.95), .scale(to: 0.96, duration: 0.95)])
        ])))

        let base = SKShapeNode(rectOf: CGSize(width: 54, height: 15), cornerRadius: 7)
        base.position = CGPoint(x: 0, y: 7)
        base.fillColor = deep
        base.strokeColor = danger
        base.lineWidth = 1.6
        base.zPosition = 0
        node.addChild(base)

        for index in -2...2 {
            let stripe = SKShapeNode(rectOf: CGSize(width: 4.2, height: 11), cornerRadius: 1.2)
            stripe.position = CGPoint(x: CGFloat(index) * 10, y: 0)
            stripe.zRotation = -0.55
            stripe.fillColor = hot.withAlphaComponent(0.86)
            stripe.strokeColor = .clear
            stripe.zPosition = 0.2
            base.addChild(stripe)
        }

        for index in 0..<3 {
            let x = CGFloat(index - 1) * 15
            let spikePath = CGMutablePath()
            spikePath.move(to: CGPoint(x: x - 4.4, y: 4))
            spikePath.addLine(to: CGPoint(x: x + 4.4, y: 4))
            spikePath.addLine(to: CGPoint(x: x + 1.5, y: 29))
            spikePath.addLine(to: CGPoint(x: x, y: 35))
            spikePath.addLine(to: CGPoint(x: x - 1.5, y: 29))
            spikePath.closeSubpath()
            let spike = SKShapeNode(path: spikePath)
            spike.fillColor = danger
            spike.strokeColor = deep
            spike.lineWidth = 1.5
            spike.lineJoin = .round
            spike.zPosition = 1
            node.addChild(spike)

            let shine = SKShapeNode(rectOf: CGSize(width: 1.7, height: 21), cornerRadius: 0.85)
            shine.position = CGPoint(x: x - 0.9, y: 18)
            shine.fillColor = hot.withAlphaComponent(0.92)
            shine.strokeColor = .clear
            shine.zPosition = 1.2
            node.addChild(shine)

            let tip = SKShapeNode(circleOfRadius: 2.4)
            tip.position = CGPoint(x: x, y: 34)
            tip.fillColor = hot
            tip.strokeColor = ink.withAlphaComponent(0.55)
            tip.lineWidth = 0.8
            tip.zPosition = 1.4
            node.addChild(tip)
        }

        let body = SKPhysicsBody(rectangleOf: CGSize(width: 38, height: 26), center: CGPoint(x: 0, y: 17))
        body.isDynamic = false
        body.categoryBitMask = Category.hazard
        body.collisionBitMask = 0
        body.contactTestBitMask = Category.ball
        node.physicsBody = body

        worldLayer.addChild(node)
    }


    private func addScissorHazard(col: Int, row: Int) {
        let node = SKNode()
        node.position = CGPoint(x: CGFloat(col) * cell + cell / 2, y: cellBottom(row: row))
        node.zPosition = 21

        let danger = YumakInk.danger
        let hot = YumakInk.dangerHot
        let deep = YumakInk.dangerDeep

        let base = SKShapeNode(rectOf: CGSize(width: 48, height: 13), cornerRadius: 6.5)
        base.position = CGPoint(x: 0, y: 5)
        base.fillColor = YumakInk.woodDark.withAlphaComponent(0.92)
        base.strokeColor = danger.withAlphaComponent(0.82)
        base.lineWidth = 1.4
        node.addChild(base)

        for index in -2...2 {
            let stripe = SKShapeNode(rectOf: CGSize(width: 3.8, height: 9), cornerRadius: 1)
            stripe.position = CGPoint(x: CGFloat(index) * 9, y: 0)
            stripe.zRotation = -0.55
            stripe.fillColor = hot.withAlphaComponent(0.72)
            stripe.strokeColor = .clear
            stripe.zPosition = 0.2
            base.addChild(stripe)
        }

        let glow = SKShapeNode(circleOfRadius: 31)
        glow.position = CGPoint(x: 0, y: 30)
        glow.fillColor = danger.withAlphaComponent(0.17)
        glow.strokeColor = hot.withAlphaComponent(0.38)
        glow.lineWidth = 1.3
        glow.zPosition = -2
        node.addChild(glow)
        glow.run(.repeatForever(.sequence([
            .group([.fadeAlpha(to: 0.45, duration: 0.9), .scale(to: 1.05, duration: 0.9)]),
            .group([.fadeAlpha(to: 1.0, duration: 0.9), .scale(to: 0.96, duration: 0.9)])
        ])))

        let rotor = SKNode()
        rotor.position = CGPoint(x: 0, y: 28)
        node.addChild(rotor)

        // Two rotating warning arcs make the spinning blades read as a hazard
        // even before the player is close enough to see the red handles.
        for index in 0..<2 {
            let start = CGFloat(index) * .pi + 0.35
            let arcPath = CGMutablePath()
            arcPath.addArc(
                center: .zero,
                radius: 32,
                startAngle: start,
                endAngle: start + 1.05,
                clockwise: false
            )
            let arc = SKShapeNode(path: arcPath)
            arc.strokeColor = hot.withAlphaComponent(0.62)
            arc.lineWidth = 2.2
            arc.lineCap = .round
            arc.fillColor = .clear
            arc.zPosition = -1.4
            rotor.addChild(arc)
        }

        let steel = UIColor(red: 0.88, green: 0.92, blue: 0.93, alpha: 1)
        let outline = deep
        let handle = danger

        for side: CGFloat in [-1, 1] {
            // Each rigid half carries one pointed blade above the pivot and one
            // finger loop below it. Tilting the two halves in opposite
            // directions makes them cross at the screw like real open scissors.
            let half = SKNode()
            half.zRotation = side * -0.26
            rotor.addChild(half)

            let bladePath = CGMutablePath()
            bladePath.move(to: CGPoint(x: -3.4, y: 1.5))
            bladePath.addLine(to: CGPoint(x: 3.4, y: 1.5))
            bladePath.addLine(to: CGPoint(x: 2.2, y: 15.5))
            bladePath.addLine(to: CGPoint(x: 0.0, y: 27.5))
            bladePath.addLine(to: CGPoint(x: -2.2, y: 15.5))
            bladePath.closeSubpath()
            let blade = SKShapeNode(path: bladePath)
            blade.fillColor = steel
            blade.strokeColor = outline
            blade.lineWidth = 1.8
            blade.lineJoin = .round
            blade.zPosition = 1
            half.addChild(blade)

            let edgePath = CGMutablePath()
            edgePath.move(to: CGPoint(x: -1.3, y: 5.5))
            edgePath.addLine(to: CGPoint(x: 0.0, y: 23.0))
            let edge = SKShapeNode(path: edgePath)
            edge.strokeColor = hot
            edge.lineWidth = 1.8
            edge.lineCap = .round
            edge.fillColor = .clear
            edge.zPosition = 1.2
            half.addChild(edge)

            let tipGlow = SKShapeNode(circleOfRadius: 3.4)
            tipGlow.position = CGPoint(x: 0, y: 26.8)
            tipGlow.fillColor = hot.withAlphaComponent(0.48)
            tipGlow.strokeColor = .clear
            tipGlow.zPosition = 0.8
            half.addChild(tipGlow)

            let tip = SKShapeNode(circleOfRadius: 1.7)
            tip.position = CGPoint(x: 0, y: 26.8)
            tip.fillColor = hot
            tip.strokeColor = deep
            tip.lineWidth = 0.6
            tip.zPosition = 1.4
            half.addChild(tip)

            let shankPath = CGMutablePath()
            shankPath.move(to: CGPoint(x: 0, y: -2.5))
            shankPath.addLine(to: CGPoint(x: 0, y: -13.5))
            let shankInk = SKShapeNode(path: shankPath)
            shankInk.strokeColor = deep
            shankInk.lineWidth = 6.4
            shankInk.lineCap = .round
            shankInk.fillColor = .clear
            shankInk.zPosition = 0.7
            half.addChild(shankInk)
            let shank = SKShapeNode(path: shankPath)
            shank.strokeColor = handle
            shank.lineWidth = 3.6
            shank.lineCap = .round
            shank.fillColor = .clear
            shank.zPosition = 0.8
            half.addChild(shank)

            let loopInk = SKShapeNode(ellipseOf: CGSize(width: 16, height: 11.5))
            loopInk.position = CGPoint(x: 0, y: -19)
            loopInk.fillColor = .clear
            loopInk.strokeColor = deep
            loopInk.lineWidth = 6.2
            loopInk.zPosition = 0.4
            half.addChild(loopInk)
            let loop = SKShapeNode(ellipseOf: CGSize(width: 16, height: 11.5))
            loop.position = CGPoint(x: 0, y: -19)
            loop.fillColor = .clear
            loop.strokeColor = handle
            loop.lineWidth = 3.4
            loop.zPosition = 0.5
            half.addChild(loop)
        }

        let pivot = SKShapeNode(circleOfRadius: 4.6)
        pivot.fillColor = hot
        pivot.strokeColor = deep
        pivot.lineWidth = 1.3
        pivot.zPosition = 3
        rotor.addChild(pivot)

        let screw = SKShapeNode(circleOfRadius: 1.4)
        screw.fillColor = deep
        screw.strokeColor = .clear
        screw.zPosition = 3.1
        rotor.addChild(screw)

        rotor.run(.repeatForever(.rotate(byAngle: .pi * 2, duration: 4.2)))

        let body = SKPhysicsBody(circleOfRadius: 18, center: CGPoint(x: 0, y: 28))
        body.isDynamic = false
        body.categoryBitMask = Category.hazard
        body.collisionBitMask = 0
        body.contactTestBitMask = Category.ball
        node.physicsBody = body

        worldLayer.addChild(node)
    }


    /// Compact version of the two-loop yarn bow used by collectibles. Shared
    /// by the HUD counter so the icon always matches what Yumak actually picks
    /// up in the level.
    private func makeYarnSkeinMark(scale: CGFloat) -> SKNode {
        let node = SKNode()
        let first = YumakInk.mint
        let second = YumakInk.lavender

        for side: CGFloat in [-1, 1] {
            let loopPath = CGMutablePath()
            loopPath.move(to: .zero)
            loopPath.addCurve(
                to: CGPoint(x: side * 21 * scale, y: 5 * scale),
                control1: CGPoint(x: side * 6 * scale, y: 17 * scale),
                control2: CGPoint(x: side * 21 * scale, y: 19 * scale)
            )
            loopPath.addCurve(
                to: .zero,
                control1: CGPoint(x: side * 22 * scale, y: -11 * scale),
                control2: CGPoint(x: side * 7 * scale, y: -13 * scale)
            )
            loopPath.closeSubpath()

            let loop = SKShapeNode(path: loopPath)
            loop.fillColor = (side < 0 ? first : second).withAlphaComponent(0.96)
            loop.strokeColor = YumakInk.ink.withAlphaComponent(0.55)
            loop.lineWidth = max(0.9, 1.7 * scale)
            node.addChild(loop)

            let threadPath = CGMutablePath()
            threadPath.move(to: CGPoint(x: side * 3 * scale, y: 1 * scale))
            threadPath.addCurve(
                to: CGPoint(x: side * 17 * scale, y: 4 * scale),
                control1: CGPoint(x: side * 8 * scale, y: 12 * scale),
                control2: CGPoint(x: side * 17 * scale, y: 12 * scale)
            )
            let thread = SKShapeNode(path: threadPath)
            thread.strokeColor = YumakInk.paper.withAlphaComponent(0.62)
            thread.lineWidth = max(0.7, 1.3 * scale)
            thread.lineCap = .round
            thread.fillColor = .clear
            node.addChild(thread)
        }

        let knot = SKShapeNode(circleOfRadius: max(1.8, 5 * scale))
        knot.fillColor = YumakInk.gold
        knot.strokeColor = YumakInk.ink.withAlphaComponent(0.40)
        knot.lineWidth = max(0.5, 0.9 * scale)
        knot.zPosition = 1
        node.addChild(knot)

        for index in -1...1 {
            let wrap = SKShapeNode(
                rectOf: CGSize(width: 14 * scale, height: max(0.55, 1.4 * scale)),
                cornerRadius: max(0.3, 0.7 * scale)
            )
            wrap.position = CGPoint(x: 0, y: CGFloat(index) * 3 * scale)
            wrap.zRotation = 0.42
            wrap.fillColor = YumakInk.ink.withAlphaComponent(0.36)
            wrap.strokeColor = .clear
            wrap.zPosition = 1.1
            node.addChild(wrap)
        }

        let tailPath = CGMutablePath()
        tailPath.move(to: CGPoint(x: 2 * scale, y: -4 * scale))
        tailPath.addCurve(
            to: CGPoint(x: 15 * scale, y: -17 * scale),
            control1: CGPoint(x: 10 * scale, y: -7 * scale),
            control2: CGPoint(x: 18 * scale, y: -10 * scale)
        )
        tailPath.addQuadCurve(
            to: CGPoint(x: 9 * scale, y: -25 * scale),
            control: CGPoint(x: 6 * scale, y: -21 * scale)
        )
        let tail = SKShapeNode(path: tailPath)
        tail.strokeColor = first.withAlphaComponent(0.95)
        tail.lineWidth = max(0.9, 2.2 * scale)
        tail.lineCap = .round
        tail.fillColor = .clear
        tail.zPosition = 0.8
        node.addChild(tail)

        let tailTip = SKShapeNode(circleOfRadius: max(0.9, 2.2 * scale))
        tailTip.position = CGPoint(x: 9 * scale, y: -25 * scale)
        tailTip.fillColor = YumakInk.gold
        tailTip.strokeColor = YumakInk.ink.withAlphaComponent(0.24)
        tailTip.lineWidth = max(0.3, 0.55 * scale)
        tailTip.zPosition = 0.9
        node.addChild(tailTip)

        return node
    }

    private func addYarn(col: Int, row: Int) {
        let tint = yarnTints[yarnIndex % yarnTints.count]
        let secondTint = yarnTints[(yarnIndex + 1) % yarnTints.count]
        let position = cellCenter(col: col, row: row)
        yarnIndex += 1

        let node = SKNode()
        node.position = position
        node.name = "yarn"
        node.zPosition = 30

        let glow = SKShapeNode(ellipseOf: CGSize(width: 52, height: 40))
        glow.fillColor = tint.withAlphaComponent(0.13)
        glow.strokeColor = .clear
        glow.zPosition = -2
        node.addChild(glow)
        glow.run(.repeatForever(.sequence([
            .group([.scale(to: 1.08, duration: 1.0), .fadeAlpha(to: 0.55, duration: 1.0)]),
            .group([.scale(to: 0.96, duration: 1.0), .fadeAlpha(to: 1.0, duration: 1.0)])
        ])))

        // A two-loop yarn bow/skein instead of another round ball.
        let bow = SKNode()
        bow.zPosition = 0.4
        node.addChild(bow)

        for side: CGFloat in [-1, 1] {
            let loopPath = CGMutablePath()
            loopPath.move(to: CGPoint(x: 0, y: 0))
            loopPath.addCurve(
                to: CGPoint(x: side * 21, y: 5),
                control1: CGPoint(x: side * 6, y: 17),
                control2: CGPoint(x: side * 21, y: 19)
            )
            loopPath.addCurve(
                to: CGPoint(x: 0, y: 0),
                control1: CGPoint(x: side * 22, y: -11),
                control2: CGPoint(x: side * 7, y: -13)
            )
            loopPath.closeSubpath()

            let loop = SKShapeNode(path: loopPath)
            loop.fillColor = (side < 0 ? tint : secondTint).withAlphaComponent(0.92)
            loop.strokeColor = YumakInk.ink.withAlphaComponent(0.52)
            loop.lineWidth = 1.6
            bow.addChild(loop)

            let threadPath = CGMutablePath()
            threadPath.move(to: CGPoint(x: side * 3, y: 1))
            threadPath.addCurve(
                to: CGPoint(x: side * 17, y: 4),
                control1: CGPoint(x: side * 8, y: 12),
                control2: CGPoint(x: side * 17, y: 12)
            )
            let thread = SKShapeNode(path: threadPath)
            thread.strokeColor = YumakInk.paper.withAlphaComponent(0.52)
            thread.lineWidth = 1.3
            thread.lineCap = .round
            thread.fillColor = .clear
            thread.zPosition = 0.2
            bow.addChild(thread)
        }

        let knot = SKShapeNode(circleOfRadius: 5)
        knot.fillColor = YumakInk.gold
        knot.strokeColor = YumakInk.ink.withAlphaComponent(0.32)
        knot.lineWidth = 1.0
        knot.zPosition = 1.2
        bow.addChild(knot)

        for index in -1...1 {
            let wrap = SKShapeNode(rectOf: CGSize(width: 14, height: 1.4), cornerRadius: 0.7)
            wrap.position = CGPoint(x: 0, y: CGFloat(index) * 3)
            wrap.zRotation = 0.42
            wrap.fillColor = YumakInk.ink.withAlphaComponent(0.30)
            wrap.strokeColor = .clear
            wrap.zPosition = 1.3
            bow.addChild(wrap)
        }

        let tailPath = CGMutablePath()
        tailPath.move(to: CGPoint(x: 2, y: -4))
        tailPath.addCurve(
            to: CGPoint(x: 15, y: -17),
            control1: CGPoint(x: 10, y: -7),
            control2: CGPoint(x: 18, y: -10)
        )
        tailPath.addQuadCurve(
            to: CGPoint(x: 9, y: -25),
            control: CGPoint(x: 6, y: -21)
        )
        let tail = SKShapeNode(path: tailPath)
        tail.strokeColor = tint.withAlphaComponent(0.92)
        tail.lineWidth = 2.2
        tail.lineCap = .round
        tail.fillColor = .clear
        tail.zPosition = 1
        bow.addChild(tail)

        let tailTip = SKShapeNode(circleOfRadius: 2.4)
        tailTip.position = CGPoint(x: 9, y: -25)
        tailTip.fillColor = YumakInk.gold
        tailTip.strokeColor = YumakInk.ink.withAlphaComponent(0.24)
        tailTip.lineWidth = 0.6
        tailTip.zPosition = 1.1
        bow.addChild(tailTip)

        let sparkle = SKShapeNode(path: starPath(radius: 3.4))
        sparkle.position = CGPoint(x: 13, y: 15)
        sparkle.fillColor = YumakInk.paper.withAlphaComponent(0.92)
        sparkle.strokeColor = .clear
        sparkle.zPosition = 1.5
        node.addChild(sparkle)
        sparkle.run(.repeatForever(.sequence([
            .group([.scale(to: 0.55, duration: 0.6), .fadeAlpha(to: 0.25, duration: 0.6)]),
            .group([.scale(to: 1.0, duration: 0.6), .fadeAlpha(to: 1.0, duration: 0.6)])
        ])))

        bow.run(.repeatForever(.sequence([
            .rotate(toAngle: 0.06, duration: 1.2),
            .rotate(toAngle: -0.06, duration: 1.2)
        ])))

        let body = SKPhysicsBody(circleOfRadius: 20)
        body.isDynamic = false
        body.categoryBitMask = Category.yarn
        body.collisionBitMask = 0
        body.contactTestBitMask = Category.ball
        node.physicsBody = body

        node.run(.repeatForever(.sequence([
            .moveBy(x: 0, y: 4.5, duration: 0.9),
            .moveBy(x: 0, y: -4.5, duration: 0.9)
        ])))

        worldLayer.addChild(node)
    }

    private func addSpring(col: Int, row: Int) {
        let node = SKNode()
        node.position = CGPoint(x: CGFloat(col) * cell + cell / 2, y: cellBottom(row: row))
        node.zPosition = 18

        let base = SKShapeNode(rectOf: CGSize(width: 42, height: 7), cornerRadius: 3)
        base.position = CGPoint(x: 0, y: 3.5)
        base.fillColor = YumakInk.woodDark
        base.strokeColor = .clear
        node.addChild(base)

        let coil = CGMutablePath()
        coil.move(to: CGPoint(x: -14, y: 8))
        for index in 0..<4 {
            let y = 9 + CGFloat(index) * 4
            coil.addLine(to: CGPoint(x: index % 2 == 0 ? 14 : -14, y: y))
        }
        let coilNode = SKShapeNode(path: coil)
        coilNode.strokeColor = UIColor(red: 0.66, green: 0.73, blue: 0.72, alpha: 1)
        coilNode.lineWidth = 2
        coilNode.lineCap = .round
        coilNode.fillColor = .clear
        node.addChild(coilNode)

        let pad = SKShapeNode(rectOf: CGSize(width: 42, height: 9), cornerRadius: 4)
        pad.name = "spring-pad"
        pad.position = CGPoint(x: 0, y: 27)
        pad.fillColor = chapter.accent
        pad.strokeColor = YumakInk.ink
        pad.lineWidth = 2
        node.addChild(pad)

        let body = SKPhysicsBody(rectangleOf: CGSize(width: 44, height: 28), center: CGPoint(x: 0, y: 14))
        body.isDynamic = false
        body.categoryBitMask = Category.spring
        // Springs are sensors: Yumak rolls over the pad without snagging, and
        // the bounce always launches him cleanly toward the next plateau.
        body.collisionBitMask = 0
        body.contactTestBitMask = Category.ball
        node.physicsBody = body

        worldLayer.addChild(node)
    }

    /// One canonical butterfly for every level: same silhouette, palette and
    /// size whether it is still tangled in yarn or flying free.
    private func makeButterflyNode(wrapped: Bool) -> SKNode {
        let node = SKNode()
        let ink = YumakInk.ink
        let paper = YumakInk.paper

        if wrapped {
            // Dangerous garden butterfly: saturated crimson/orange wings, sharp
            // silhouettes, dark outline and warning chevrons. Deliberately far
            // from every pastel Yumak colour and from the gold/mint yarn pickups.
            let danger = YumakInk.danger
            let hot = YumakInk.dangerHot
            let deep = YumakInk.dangerDeep
            let light = YumakInk.dangerLight

            let glow = SKShapeNode(ellipseOf: CGSize(width: 78, height: 60))
            glow.position = CGPoint(x: 0, y: 2)
            glow.fillColor = danger.withAlphaComponent(0.16)
            glow.strokeColor = hot.withAlphaComponent(0.34)
            glow.lineWidth = 1.2
            glow.zPosition = -5
            node.addChild(glow)
            glow.run(.repeatForever(.sequence([
                .group([.fadeAlpha(to: 0.42, duration: 1.1), .scale(to: 1.06, duration: 1.1)]),
                .group([.fadeAlpha(to: 1.0, duration: 1.1), .scale(to: 0.96, duration: 1.1)])
            ])))

            let threadPath = CGMutablePath()
            threadPath.move(to: CGPoint(x: 10, y: -18))
            threadPath.addQuadCurve(
                to: CGPoint(x: 20, y: -37),
                control: CGPoint(x: 26, y: -25)
            )
            let looseThread = SKShapeNode(path: threadPath)
            looseThread.strokeColor = hot.withAlphaComponent(0.88)
            looseThread.lineWidth = 2.0
            looseThread.lineCap = .round
            looseThread.fillColor = .clear
            looseThread.zPosition = -1
            looseThread.run(.repeatForever(.sequence([
                .rotate(byAngle: 0.10, duration: 1.4),
                .rotate(byAngle: -0.10, duration: 1.4)
            ])))
            node.addChild(looseThread)

            let bodyNode = SKNode()
            bodyNode.name = "enemy-body"
            node.addChild(bodyNode)
            bodyNode.run(.repeatForever(.sequence([
                .rotate(toAngle: 0.055, duration: 1.0),
                .rotate(toAngle: -0.055, duration: 1.0)
            ])))

            let shadow = SKShapeNode(ellipseOf: CGSize(width: 46, height: 10))
            shadow.position = CGPoint(x: 0, y: -27)
            shadow.fillColor = ink.withAlphaComponent(0.20)
            shadow.strokeColor = .clear
            shadow.zPosition = -3
            bodyNode.addChild(shadow)

            for side: CGFloat in [-1, 1] {
                let upperPath = CGMutablePath()
                upperPath.move(to: CGPoint(x: side * 3, y: 9))
                upperPath.addLine(to: CGPoint(x: side * 16, y: 29))
                upperPath.addLine(to: CGPoint(x: side * 32, y: 21))
                upperPath.addLine(to: CGPoint(x: side * 29, y: 7))
                upperPath.addLine(to: CGPoint(x: side * 16, y: 1))
                upperPath.closeSubpath()
                let upper = SKShapeNode(path: upperPath)
                upper.fillColor = danger
                upper.strokeColor = deep
                upper.lineWidth = 2.0
                upper.lineJoin = .round
                upper.zPosition = -2
                bodyNode.addChild(upper)

                let upperPatch = SKShapeNode(ellipseOf: CGSize(width: 13, height: 9))
                upperPatch.position = CGPoint(x: side * 20, y: 14)
                upperPatch.zRotation = side * 0.42
                upperPatch.fillColor = hot.withAlphaComponent(0.92)
                upperPatch.strokeColor = .clear
                upperPatch.zPosition = -1.7
                upper.addChild(upperPatch)

                let chevron = CGMutablePath()
                chevron.move(to: CGPoint(x: side * 13, y: 17))
                chevron.addLine(to: CGPoint(x: side * 19, y: 21))
                chevron.addLine(to: CGPoint(x: side * 14, y: 25))
                let mark = SKShapeNode(path: chevron)
                mark.strokeColor = paper.withAlphaComponent(0.94)
                mark.lineWidth = 2.0
                mark.lineCap = .round
                mark.lineJoin = .round
                mark.fillColor = .clear
                mark.zPosition = 0.3
                upper.addChild(mark)

                let lowerPath = CGMutablePath()
                lowerPath.move(to: CGPoint(x: side * 3, y: -2))
                lowerPath.addLine(to: CGPoint(x: side * 23, y: -5))
                lowerPath.addLine(to: CGPoint(x: side * 27, y: -18))
                lowerPath.addLine(to: CGPoint(x: side * 13, y: -23))
                lowerPath.addLine(to: CGPoint(x: side * 4, y: -13))
                lowerPath.closeSubpath()
                let lower = SKShapeNode(path: lowerPath)
                lower.fillColor = deep
                lower.strokeColor = hot
                lower.lineWidth = 1.6
                lower.lineJoin = .round
                lower.zPosition = -2.1
                bodyNode.addChild(lower)

                let lowerGlow = SKShapeNode(ellipseOf: CGSize(width: 10, height: 6))
                lowerGlow.position = CGPoint(x: side * 15, y: -13)
                lowerGlow.zRotation = side * 0.5
                lowerGlow.fillColor = hot.withAlphaComponent(0.74)
                lowerGlow.strokeColor = .clear
                lowerGlow.zPosition = 0.2
                lower.addChild(lowerGlow)

                upper.run(.repeatForever(.sequence([
                    .scaleY(to: 0.70, duration: 0.24),
                    .scaleY(to: 1.0, duration: 0.24)
                ])))
            }

            let body = SKShapeNode(ellipseOf: CGSize(width: 19, height: 31))
            body.fillColor = ink
            body.strokeColor = hot.withAlphaComponent(0.72)
            body.lineWidth = 1.4
            body.zPosition = 0.2
            bodyNode.addChild(body)

            for offset in [CGFloat(-7), CGFloat(0), CGFloat(7)] {
                let band = SKShapeNode(rectOf: CGSize(width: 13, height: 2.4), cornerRadius: 1.2)
                band.position = CGPoint(x: 0, y: offset)
                band.fillColor = (offset == 0 ? hot : danger).withAlphaComponent(0.86)
                band.strokeColor = .clear
                band.zPosition = 0.35
                body.addChild(band)
            }

            let head = SKShapeNode(circleOfRadius: 8.4)
            head.position = CGPoint(x: 0, y: 17)
            head.fillColor = danger
            head.strokeColor = deep
            head.lineWidth = 1.4
            head.zPosition = 0.5
            bodyNode.addChild(head)

            for side: CGFloat in [-1, 1] {
                let eye = SKShapeNode(circleOfRadius: 2.4)
                eye.position = CGPoint(x: side * 3.1, y: 17.5)
                eye.fillColor = paper
                eye.strokeColor = deep
                eye.lineWidth = 0.7
                eye.zPosition = 0.7
                bodyNode.addChild(eye)

                let pupil = SKShapeNode(circleOfRadius: 1.15)
                pupil.position = CGPoint(x: side * 3.1 + side * 0.4, y: 17.1)
                pupil.fillColor = ink
                pupil.strokeColor = .clear
                pupil.zPosition = 0.8
                bodyNode.addChild(pupil)

                let browPath = CGMutablePath()
                browPath.move(to: CGPoint(x: side * 1.1, y: 21.5))
                browPath.addLine(to: CGPoint(x: side * 5.4, y: 19.9))
                let brow = SKShapeNode(path: browPath)
                brow.strokeColor = ink
                brow.lineWidth = 1.3
                brow.lineCap = .round
                brow.fillColor = .clear
                brow.zPosition = 0.9
                bodyNode.addChild(brow)

                let antennaPath = CGMutablePath()
                antennaPath.move(to: CGPoint(x: side * 3.4, y: 23.5))
                antennaPath.addQuadCurve(
                    to: CGPoint(x: side * 11, y: 34),
                    control: CGPoint(x: side * 11, y: 27)
                )
                let antenna = SKShapeNode(path: antennaPath)
                antenna.strokeColor = hot
                antenna.lineWidth = 1.5
                antenna.lineCap = .round
                antenna.fillColor = .clear
                antenna.zPosition = 1
                bodyNode.addChild(antenna)

                let tipPath = CGMutablePath()
                tipPath.move(to: CGPoint(x: side * 11, y: 37))
                tipPath.addLine(to: CGPoint(x: side * 8.4, y: 32.4))
                tipPath.addLine(to: CGPoint(x: side * 13.6, y: 32.4))
                tipPath.closeSubpath()
                let tip = SKShapeNode(path: tipPath)
                tip.fillColor = hot
                tip.strokeColor = deep
                tip.lineWidth = 0.8
                tip.zPosition = 1.1
                bodyNode.addChild(tip)
            }

            let loopColors = [hot, danger, light]
            for index in 0..<3 {
                let path = CGMutablePath()
                let yStart = 12 - CGFloat(index) * 10
                path.move(to: CGPoint(x: -25, y: yStart))
                path.addQuadCurve(
                    to: CGPoint(x: 24, y: yStart - 4),
                    control: CGPoint(x: 0, y: yStart + 14)
                )
                let loop = SKShapeNode(path: path)
                loop.strokeColor = loopColors[index].withAlphaComponent(0.95)
                loop.lineWidth = 2.4
                loop.lineCap = .round
                loop.fillColor = .clear
                loop.zPosition = 2
                bodyNode.addChild(loop)
            }

            let knot = SKShapeNode(circleOfRadius: 3.8)
            knot.position = CGPoint(x: 22, y: -2)
            knot.fillColor = deep
            knot.strokeColor = hot
            knot.lineWidth = 1.3
            knot.zPosition = 2.2
            bodyNode.addChild(knot)

            let warning = SKShapeNode(path: starPath(radius: 4.0))
            warning.position = CGPoint(x: 21, y: 25)
            warning.fillColor = hot
            warning.strokeColor = deep
            warning.lineWidth = 0.8
            warning.zPosition = 2.4
            bodyNode.addChild(warning)
            warning.run(.repeatForever(.sequence([
                .fadeAlpha(to: 0.35, duration: 0.65),
                .fadeAlpha(to: 1.0, duration: 0.65)
            ])))

            return node
        }

        // Freed butterfly: gentle pastel mint/paper wings once the danger shell
        // has been unwrapped by a stomp. It is purely a celebration effect.
        let pearl = UIColor(red: 0.98, green: 0.95, blue: 0.89, alpha: 1)
        let mint = UIColor(red: 0.70, green: 0.87, blue: 0.81, alpha: 1)
        let lavender = YumakInk.lavender
        let gold = YumakInk.gold

        let bodyNode = SKNode()
        bodyNode.name = "butterfly-body"
        node.addChild(bodyNode)
        bodyNode.run(.repeatForever(.sequence([
            .rotate(toAngle: 0.05, duration: 1.05),
            .rotate(toAngle: -0.05, duration: 1.05)
        ])))

        let shadow = SKShapeNode(ellipseOf: CGSize(width: 42, height: 9))
        shadow.position = CGPoint(x: 0, y: -25)
        shadow.fillColor = ink.withAlphaComponent(0.13)
        shadow.strokeColor = .clear
        shadow.zPosition = -3
        bodyNode.addChild(shadow)

        for side: CGFloat in [-1, 1] {
            let upper = SKShapeNode(ellipseOf: CGSize(width: 24, height: 31))
            upper.position = CGPoint(x: side * 14, y: 7)
            upper.zRotation = side * 0.34
            upper.fillColor = (side < 0 ? lavender : mint).withAlphaComponent(0.84)
            upper.strokeColor = paper.withAlphaComponent(0.66)
            upper.lineWidth = 1.1
            upper.zPosition = -2
            bodyNode.addChild(upper)

            let spot = SKShapeNode(circleOfRadius: 3.0)
            spot.position = CGPoint(x: 0, y: 2)
            spot.fillColor = paper.withAlphaComponent(0.62)
            spot.strokeColor = .clear
            spot.zPosition = 0.2
            upper.addChild(spot)

            let lower = SKShapeNode(ellipseOf: CGSize(width: 16, height: 19))
            lower.position = CGPoint(x: side * 11, y: -8)
            lower.zRotation = side * 0.52
            lower.fillColor = (side < 0 ? mint : lavender).withAlphaComponent(0.72)
            lower.strokeColor = paper.withAlphaComponent(0.42)
            lower.lineWidth = 0.8
            lower.zPosition = -2.1
            bodyNode.addChild(lower)

            upper.run(.repeatForever(.sequence([
                .scaleY(to: 0.70, duration: 0.28),
                .scaleY(to: 1.0, duration: 0.28)
            ])))
        }

        let body = SKShapeNode(ellipseOf: CGSize(width: 18, height: 30))
        body.fillColor = pearl
        body.strokeColor = ink.withAlphaComponent(0.26)
        body.lineWidth = 1.3
        body.zPosition = 0.2
        bodyNode.addChild(body)

        let head = SKShapeNode(circleOfRadius: 8)
        head.position = CGPoint(x: 0, y: 16)
        head.fillColor = gold.withAlphaComponent(0.94)
        head.strokeColor = ink.withAlphaComponent(0.24)
        head.lineWidth = 1.0
        head.zPosition = 0.5
        bodyNode.addChild(head)

        for side: CGFloat in [-1, 1] {
            let eye = SKShapeNode(circleOfRadius: 1.7)
            eye.position = CGPoint(x: side * 2.8, y: 17)
            eye.fillColor = ink
            eye.strokeColor = .clear
            eye.zPosition = 0.7
            bodyNode.addChild(eye)

            let antennaPath = CGMutablePath()
            antennaPath.move(to: CGPoint(x: side * 3, y: 22))
            antennaPath.addQuadCurve(
                to: CGPoint(x: side * 10, y: 32),
                control: CGPoint(x: side * 10, y: 25)
            )
            let antenna = SKShapeNode(path: antennaPath)
            antenna.strokeColor = gold.withAlphaComponent(0.86)
            antenna.lineWidth = 1.1
            antenna.lineCap = .round
            antenna.fillColor = .clear
            antenna.zPosition = 1
            bodyNode.addChild(antenna)

            let tip = SKShapeNode(circleOfRadius: 1.8)
            tip.position = CGPoint(x: side * 10, y: 32)
            tip.fillColor = pearl
            tip.strokeColor = gold.withAlphaComponent(0.50)
            tip.lineWidth = 0.5
            tip.zPosition = 1.1
            bodyNode.addChild(tip)
        }

        return node
    }


    private func addEnemy(col: Int, row: Int) {
        let x = CGFloat(col) * cell + cell / 2
        let y = cellBottom(row: row) + 26
        let node = makeButterflyNode(wrapped: true)
        node.position = CGPoint(x: x, y: y)
        node.name = "enemy"
        node.zPosition = 32

        let physics = SKPhysicsBody(rectangleOf: CGSize(width: 40, height: 40), center: .zero)
        physics.isDynamic = false
        physics.categoryBitMask = Category.enemy
        physics.collisionBitMask = 0
        physics.contactTestBitMask = Category.ball
        node.physicsBody = physics

        enemies.append(EnemyState(
            node: node,
            homeX: x,
            baseY: y,
            direction: -1,
            phase: CGFloat(enemies.count) * 1.7,
            dead: false
        ))
        worldLayer.addChild(node)
    }

    private func addAnchor(col: Int, row: Int, moving: Bool = false) {
        let node = SKNode()
        node.position = cellCenter(col: col, row: row)
        node.name = moving ? "swing-anchor-moving" : "swing-anchor"
        node.zPosition = 34
        let basePosition = node.position

        let glow = SKShapeNode(circleOfRadius: 27)
        glow.fillColor = YumakInk.gold.withAlphaComponent(0.10)
        glow.strokeColor = .clear
        glow.zPosition = -2
        node.addChild(glow)
        glow.run(.repeatForever(.sequence([
            .fadeAlpha(to: 0.55, duration: 1.1),
            .fadeAlpha(to: 1.0, duration: 1.1)
        ])))

        let range = SKShapeNode(circleOfRadius: 31)
        range.name = "swing-anchor-range"
        range.fillColor = .clear
        range.strokeColor = YumakInk.gold.withAlphaComponent(0.72)
        range.lineWidth = 1.4
        range.alpha = 0
        range.zPosition = -1
        node.addChild(range)

        let ring = SKShapeNode(circleOfRadius: 14)
        ring.fillColor = YumakInk.ink.withAlphaComponent(0.24)
        ring.strokeColor = YumakInk.gold
        ring.lineWidth = 2.4
        node.addChild(ring)

        let inner = SKShapeNode(circleOfRadius: 8)
        inner.fillColor = .clear
        inner.strokeColor = YumakInk.paleMint.withAlphaComponent(0.85)
        inner.lineWidth = 1.2
        node.addChild(inner)

        let knot = SKShapeNode(circleOfRadius: 3.2)
        knot.fillColor = YumakInk.paper
        knot.strokeColor = YumakInk.gold
        knot.lineWidth = 0.8
        node.addChild(knot)

        worldLayer.addChild(node)
        swingAnchors.append(node)

        if moving {
            node.run(.repeatForever(.sequence([
                .move(to: CGPoint(x: basePosition.x, y: basePosition.y + 26), duration: 1.4),
                .move(to: basePosition, duration: 1.4)
            ])))
        }
    }

    private func addCheckpoint(col: Int, row: Int) {
        let node = SKNode()
        node.position = CGPoint(x: CGFloat(col) * cell + cell / 2, y: cellBottom(row: row))
        node.name = "checkpoint"
        node.zPosition = 24

        let beam = SKShapeNode(rectOf: CGSize(width: 36, height: 140), cornerRadius: 18)
        beam.name = "checkpoint-beam"
        beam.position = CGPoint(x: 0, y: 70)
        beam.fillColor = chapter.accent.withAlphaComponent(0.06)
        beam.strokeColor = .clear
        beam.zPosition = -3
        node.addChild(beam)
        beam.run(.repeatForever(.sequence([
            .fadeAlpha(to: 0.55, duration: 1.3),
            .fadeAlpha(to: 1.0, duration: 1.3)
        ])))

        let groundGlow = SKShapeNode(ellipseOf: CGSize(width: 50, height: 14))
        groundGlow.name = "checkpoint-ground"
        groundGlow.position = CGPoint(x: 0, y: 4)
        groundGlow.fillColor = chapter.accent.withAlphaComponent(0.12)
        groundGlow.strokeColor = .clear
        groundGlow.zPosition = -2
        node.addChild(groundGlow)

        let ring = SKShapeNode(circleOfRadius: 21)
        ring.name = "checkpoint-ring"
        ring.position = CGPoint(x: 0, y: 3)
        ring.fillColor = .clear
        ring.strokeColor = chapter.accent.withAlphaComponent(0.70)
        ring.lineWidth = 2
        ring.zPosition = -1
        node.addChild(ring)
        ring.run(.repeatForever(.sequence([
            .group([.scale(to: 1.28, duration: 0.9), .fadeAlpha(to: 0.18, duration: 0.9)]),
            .group([.scale(to: 0.9, duration: 0.7), .fadeAlpha(to: 0.75, duration: 0.7)])
        ])))

        let shadow = SKShapeNode(ellipseOf: CGSize(width: 32, height: 7))
        shadow.position = CGPoint(x: 0, y: 1)
        shadow.fillColor = YumakInk.ink.withAlphaComponent(0.16)
        shadow.strokeColor = .clear
        node.addChild(shadow)

        let base = SKShapeNode(rectOf: CGSize(width: 34, height: 7), cornerRadius: 3.5)
        base.position = CGPoint(x: 0, y: 7)
        base.fillColor = YumakInk.wood.withAlphaComponent(0.62)
        base.strokeColor = YumakInk.woodDark.withAlphaComponent(0.24)
        base.lineWidth = 0.8
        node.addChild(base)

        let pole = SKShapeNode(rectOf: CGSize(width: 3.5, height: 96), cornerRadius: 1.8)
        pole.position = CGPoint(x: 0, y: 54)
        pole.fillColor = YumakInk.wood.withAlphaComponent(0.72)
        pole.strokeColor = YumakInk.woodDark.withAlphaComponent(0.22)
        pole.lineWidth = 0.6
        pole.zPosition = 1
        node.addChild(pole)

        let finial = SKShapeNode(circleOfRadius: 3)
        finial.position = CGPoint(x: 0, y: 104)
        finial.fillColor = YumakInk.gold
        finial.strokeColor = YumakInk.woodDark.withAlphaComponent(0.30)
        finial.lineWidth = 0.7
        finial.zPosition = 2
        node.addChild(finial)

        let flagNode = SKNode()
        flagNode.name = "checkpoint-flag"
        flagNode.position = CGPoint(x: 2, y: 88)
        flagNode.zPosition = 2
        node.addChild(flagNode)

        let flagPath = CGMutablePath()
        flagPath.move(to: CGPoint(x: 0, y: 11))
        flagPath.addQuadCurve(to: CGPoint(x: 44, y: 9), control: CGPoint(x: 22, y: 14))
        flagPath.addLine(to: CGPoint(x: 37, y: 0))
        flagPath.addLine(to: CGPoint(x: 44, y: -9))
        flagPath.addQuadCurve(to: CGPoint(x: 0, y: -11), control: CGPoint(x: 22, y: -14))
        flagPath.closeSubpath()
        let flagShape = SKShapeNode(path: flagPath)
        flagShape.name = "checkpoint-flag-shape"
        flagShape.fillColor = YumakInk.lavender
        flagShape.strokeColor = YumakInk.gold.withAlphaComponent(0.62)
        flagShape.lineWidth = 1.2
        flagNode.addChild(flagShape)

        let badge = SKShapeNode(rectOf: CGSize(width: 20, height: 20), cornerRadius: 5.5)
        badge.name = "checkpoint-logo-badge"
        badge.position = CGPoint(x: 18, y: 0)
        badge.fillColor = YumakInk.paper
        badge.strokeColor = YumakInk.gold.withAlphaComponent(0.85)
        badge.lineWidth = 1
        badge.zPosition = 1
        flagNode.addChild(badge)

        let logoNode = SKCropNode()
        logoNode.name = "checkpoint-logo"
        logoNode.position = badge.position
        logoNode.zPosition = 2
        let logoMask = SKShapeNode(rectOf: CGSize(width: 17, height: 17), cornerRadius: 4.2)
        logoMask.fillColor = .white
        logoNode.maskNode = logoMask
        let logo = SKSpriteNode(imageNamed: "BrandMark")
        logo.size = CGSize(width: 17, height: 17)
        logoNode.addChild(logo)
        flagNode.addChild(logoNode)

        flagNode.run(.repeatForever(.sequence([
            .group([
                .scaleX(to: 1.04, duration: 1.2),
                .rotate(toAngle: 0.04, duration: 1.2)
            ]),
            .group([
                .scaleX(to: 0.97, duration: 1.2),
                .rotate(toAngle: -0.03, duration: 1.2)
            ])
        ])))

        let star = SKShapeNode(path: starPath(radius: 5.5))
        star.name = "checkpoint-star"
        star.position = CGPoint(x: 0, y: 114)
        star.fillColor = YumakInk.gold.withAlphaComponent(0.9)
        star.strokeColor = .clear
        star.zPosition = 3
        node.addChild(star)
        star.run(.repeatForever(.sequence([
            .scale(to: 1.18, duration: 0.9),
            .scale(to: 0.92, duration: 0.9)
        ])))

        let body = SKPhysicsBody(rectangleOf: CGSize(width: 30, height: 66), center: CGPoint(x: 0, y: 33))
        body.isDynamic = false
        body.categoryBitMask = Category.checkpoint
        body.collisionBitMask = 0
        body.contactTestBitMask = Category.ball
        node.physicsBody = body

        checkpointNodes.append(node)
        worldLayer.addChild(node)
    }

    private func addAutoCheckpointIfNeeded(grid: [[Character]], width: Int) {
        let forbidden: Set<Character> = ["^", "e", "S", "G", "P", "f", "*", "o", "m", "h", "j", "x"]
        var specialCols: [Int] = []
        var goalColumn: Int?
        for row in 0..<worldRows {
            for col in 0..<width where grid[row][col] == "P" || grid[row][col] == "G" {
                specialCols.append(col)
                if grid[row][col] == "G" {
                    goalColumn = col
                }
            }
        }

        let lastCheckpointColumn = max(8, width - 5)
        let target = max(6, min(Int(CGFloat(width) * 0.55), lastCheckpointColumn))
        var best: (col: Int, row: Int, distance: Int)?

        for col in 1..<(width - 1) {
            guard col >= 4, col <= lastCheckpointColumn else { continue }
            // Never place the flag after the basket; the level ends before it
            // and the player would see an unreachable checkpoint there.
            if let goalColumn = goalColumn, col >= goalColumn - 4 { continue }
            var groundRow: Int?
            for row in stride(from: worldRows - 1, through: 1, by: -1) {
                if grid[row][col] == "#", grid[row - 1][col] == "." {
                    groundRow = row
                    break
                }
            }
            guard let ground = groundRow, ground >= 7, ground - 2 >= 0 else { continue }
            let flagRow = ground - 1
            guard flagRow >= 3 else { continue }
            guard grid[flagRow][col] == "." else { continue }
            guard grid[flagRow - 1][col] == "." else { continue }

            var safe = true
            for c in max(0, col - 1)...min(width - 1, col + 1) {
                for r in max(0, flagRow - 1)...min(worldRows - 1, ground) {
                    if forbidden.contains(grid[r][c]) {
                        safe = false
                        break
                    }
                }
                if !safe { break }
            }
            guard safe else { continue }
            guard !specialCols.contains(where: { abs($0 - col) < 4 }) else { continue }

            let distance = abs(col - target)
            if best == nil || distance < best!.distance {
                best = (col: col, row: flagRow, distance: distance)
            }
        }

        if let best = best {
            addCheckpoint(col: best.col, row: best.row)
        }
    }

    private func addHiddenButton(col: Int, row: Int) {
        let node = SKNode()
        node.position = cellCenter(col: col, row: row)
        node.name = "secret"
        node.zPosition = 31

        let glow = SKShapeNode(circleOfRadius: 22)
        glow.fillColor = YumakInk.gold.withAlphaComponent(0.14)
        glow.strokeColor = .clear
        glow.zPosition = -1
        node.addChild(glow)
        glow.run(.repeatForever(.sequence([
            .scale(to: 1.12, duration: 0.8),
            .scale(to: 0.92, duration: 0.8)
        ])))

        let tint = [YumakInk.rose, YumakInk.lavender, YumakInk.gold, YumakInk.mint][visualLevelIndex % 4]

        for side: CGFloat in [-1, 1] {
            let loop = SKShapeNode(ellipseOf: CGSize(width: 13, height: 25))
            loop.position = CGPoint(x: side * 4.5, y: 0)
            loop.zRotation = side * 0.52
            loop.fillColor = tint.withAlphaComponent(0.72)
            loop.strokeColor = YumakInk.ink.withAlphaComponent(0.18)
            loop.lineWidth = 1.2
            node.addChild(loop)
        }

        let tie = SKShapeNode(rectOf: CGSize(width: 7, height: 15), cornerRadius: 3)
        tie.fillColor = YumakInk.paper.withAlphaComponent(0.88)
        tie.strokeColor = YumakInk.ink.withAlphaComponent(0.16)
        tie.lineWidth = 0.8
        node.addChild(tie)

        let loosePath = CGMutablePath()
        loosePath.move(to: CGPoint(x: 4, y: 8))
        loosePath.addQuadCurve(
            to: CGPoint(x: 15, y: 12),
            control: CGPoint(x: 12, y: 4)
        )
        let loose = SKShapeNode(path: loosePath)
        loose.strokeColor = tint
        loose.lineWidth = 1.4
        loose.lineCap = .round
        loose.fillColor = .clear
        node.addChild(loose)

        let sparkle = SKShapeNode(path: starPath(radius: 3.2))
        sparkle.position = CGPoint(x: 0, y: 18)
        sparkle.fillColor = YumakInk.paper.withAlphaComponent(0.9)
        sparkle.strokeColor = .clear
        node.addChild(sparkle)

        let body = SKPhysicsBody(circleOfRadius: 16)
        body.isDynamic = false
        body.categoryBitMask = Category.button
        body.collisionBitMask = 0
        body.contactTestBitMask = Category.ball
        node.physicsBody = body

        node.run(.repeatForever(.sequence([
            .moveBy(x: 0, y: 4, duration: 1.1),
            .moveBy(x: 0, y: -4, duration: 1.1)
        ])))
        worldLayer.addChild(node)
    }

    private func addGoal(col: Int, row: Int) {
        let x = CGFloat(col) * cell + cell / 2
        let y = cellBottom(row: row)
        let node = SKNode()
        node.position = CGPoint(x: x, y: y)
        node.name = "goal"
        node.zPosition = 28

        if isFinalLevel {
            finishCenter = CGPoint(x: x, y: y + 92)
            let glow = SKShapeNode(circleOfRadius: 104)
            glow.position = CGPoint(x: 0, y: 108)
            glow.fillColor = YumakInk.gold.withAlphaComponent(0.12)
            glow.strokeColor = .clear
            node.addChild(glow)
            glow.run(.repeatForever(.sequence([
                .fadeAlpha(to: 0.45, duration: 0.9),
                .fadeAlpha(to: 0.8, duration: 0.9)
            ])))

            let art = SKNode()
            art.name = "goal-art"
            node.addChild(art)
            art.run(.repeatForever(.sequence([
                .moveBy(x: 0, y: 3, duration: 0.9),
                .moveBy(x: 0, y: -3, duration: 0.9)
            ])))

            let cat = mirmirGoalNode()
            art.addChild(cat)

            let plaque = SKShapeNode(rectOf: CGSize(width: 148, height: 30), cornerRadius: 15)
            plaque.position = CGPoint(x: 0, y: 248)
            plaque.fillColor = YumakInk.gold.withAlphaComponent(0.94)
            plaque.strokeColor = YumakInk.ink.withAlphaComponent(0.30)
            plaque.lineWidth = 1.2
            art.addChild(plaque)

            let plaqueLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            plaqueLabel.text = "ATKI TAMAM"
            plaqueLabel.fontSize = 10
            plaqueLabel.fontColor = YumakInk.ink
            plaqueLabel.verticalAlignmentMode = .center
            plaqueLabel.position = CGPoint(x: 0, y: 1)
            plaque.addChild(plaqueLabel)

            for index in 0..<5 {
                let sparkle = SKShapeNode(path: starPath(radius: CGFloat(4 + index % 2)))
                sparkle.position = CGPoint(
                    x: CGFloat(index % 2 == 0 ? -1 : 1) * CGFloat(76 + index * 5),
                    y: CGFloat(74 + index * 34)
                )
                sparkle.fillColor = YumakInk.gold.withAlphaComponent(0.7)
                sparkle.strokeColor = .clear
                art.addChild(sparkle)
                sparkle.run(.repeatForever(.sequence([
                    .wait(forDuration: Double(index) * 0.22),
                    .fadeAlpha(to: 0.18, duration: 0.7),
                    .fadeAlpha(to: 0.92, duration: 0.7)
                ])))
            }

            let body = SKPhysicsBody(circleOfRadius: 64, center: CGPoint(x: 0, y: 92))
            body.isDynamic = false
            body.categoryBitMask = Category.goal
            body.collisionBitMask = 0
            body.contactTestBitMask = Category.ball
            node.physicsBody = body
        } else {
            finishCenter = CGPoint(x: x, y: y + 44)

            let portal = SKShapeNode(circleOfRadius: 62)
            portal.position = CGPoint(x: 0, y: 70)
            portal.fillColor = levelTint.withAlphaComponent(0.10)
            portal.strokeColor = YumakInk.gold.withAlphaComponent(0.30)
            portal.lineWidth = 2
            portal.zPosition = -3
            node.addChild(portal)

            let portalRing = SKShapeNode(circleOfRadius: 76)
            portalRing.position = portal.position
            portalRing.fillColor = .clear
            portalRing.strokeColor = YumakInk.paper.withAlphaComponent(0.16)
            portalRing.lineWidth = 1.2
            portalRing.zPosition = -3
            node.addChild(portalRing)

            let beamPath = CGMutablePath()
            beamPath.move(to: CGPoint(x: -36, y: 52))
            beamPath.addLine(to: CGPoint(x: 36, y: 52))
            beamPath.addLine(to: CGPoint(x: 58, y: 132))
            beamPath.addLine(to: CGPoint(x: -58, y: 132))
            beamPath.closeSubpath()
            let beam = SKShapeNode(path: beamPath)
            beam.fillColor = YumakInk.gold.withAlphaComponent(0.055)
            beam.strokeColor = .clear
            beam.zPosition = -2
            node.addChild(beam)

            let glow = SKShapeNode(circleOfRadius: 84)
            glow.position = CGPoint(x: 0, y: 56)
            glow.fillColor = levelTint.withAlphaComponent(0.16)
            glow.strokeColor = .clear
            glow.zPosition = -2
            node.addChild(glow)
            glow.run(.repeatForever(.sequence([
                .group([.scale(to: 1.08, duration: 1.4), .fadeAlpha(to: 0.55, duration: 1.4)]),
                .group([.scale(to: 0.94, duration: 1.4), .fadeAlpha(to: 1.0, duration: 1.4)])
            ])))

            let shadow = SKShapeNode(ellipseOf: CGSize(width: 118, height: 18))
            shadow.position = CGPoint(x: 0, y: 4)
            shadow.fillColor = YumakInk.ink.withAlphaComponent(0.16)
            shadow.strokeColor = .clear
            node.addChild(shadow)

            let handlePath = CGMutablePath()
            handlePath.move(to: CGPoint(x: -42, y: 48))
            handlePath.addQuadCurve(
                to: CGPoint(x: 42, y: 48),
                control: CGPoint(x: 0, y: 116)
            )
            let handle = SKShapeNode(path: handlePath)
            handle.strokeColor = YumakInk.wood.withAlphaComponent(0.62)
            handle.lineWidth = 5
            handle.lineCap = .round
            handle.fillColor = .clear
            handle.zPosition = -1
            node.addChild(handle)

            let handleRibbon = SKShapeNode(path: handlePath)
            handleRibbon.strokeColor = YumakInk.lavender.withAlphaComponent(0.78)
            handleRibbon.lineWidth = 1.5
            handleRibbon.lineCap = .round
            handleRibbon.fillColor = .clear
            handleRibbon.zPosition = 0.2
            node.addChild(handleRibbon)

            let banner = SKShapeNode(rectOf: CGSize(width: 112, height: 24), cornerRadius: 12)
            banner.position = CGPoint(x: 0, y: 140)
            banner.fillColor = YumakInk.ink.withAlphaComponent(0.86)
            banner.strokeColor = YumakInk.gold.withAlphaComponent(0.66)
            banner.lineWidth = 1
            banner.zPosition = 1.5
            node.addChild(banner)

            let bannerLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            bannerLabel.text = "BİTİŞ"
            bannerLabel.fontSize = 8.4
            bannerLabel.fontColor = YumakInk.gold
            bannerLabel.verticalAlignmentMode = .center
            bannerLabel.position = CGPoint(x: 0, y: 0)
            banner.addChild(bannerLabel)

            for side: CGFloat in [-1, 1] {
                let bow = SKNode()
                bow.position = CGPoint(x: side * 52, y: 34)
                bow.zPosition = 5
                for petalSide: CGFloat in [-1, 1] {
                    let petal = SKShapeNode(ellipseOf: CGSize(width: 13, height: 8))
                    petal.position = CGPoint(x: petalSide * 5, y: 2)
                    petal.zRotation = petalSide * 0.5
                    petal.fillColor = YumakInk.rose.withAlphaComponent(0.82)
                    petal.strokeColor = YumakInk.ink.withAlphaComponent(0.16)
                    petal.lineWidth = 0.6
                    bow.addChild(petal)
                }
                let knot = SKShapeNode(circleOfRadius: 2.4)
                knot.fillColor = YumakInk.gold
                knot.strokeColor = YumakInk.ink.withAlphaComponent(0.20)
                knot.lineWidth = 0.5
                bow.addChild(knot)
                node.addChild(bow)
            }

            let bodyPath = CGMutablePath()
            bodyPath.move(to: CGPoint(x: -54, y: 46))
            bodyPath.addLine(to: CGPoint(x: -38, y: -4))
            bodyPath.addQuadCurve(
                to: CGPoint(x: 38, y: -4),
                control: CGPoint(x: 0, y: -30)
            )
            bodyPath.addLine(to: CGPoint(x: 54, y: 46))
            bodyPath.closeSubpath()

            let basketBody = SKShapeNode(path: bodyPath)
            basketBody.fillColor = UIColor(red: 0.78, green: 0.59, blue: 0.34, alpha: 1)
            basketBody.strokeColor = YumakInk.woodDark.withAlphaComponent(0.70)
            basketBody.lineWidth = 2.4
            basketBody.zPosition = 0
            node.addChild(basketBody)

            let weave = SKCropNode()
            let mask = SKShapeNode(path: bodyPath)
            mask.fillColor = .white
            weave.maskNode = mask
            weave.zPosition = 0.5
            for yLine in [4, 16, 28, 40] {
                let path = CGMutablePath()
                path.move(to: CGPoint(x: -54, y: CGFloat(yLine)))
                path.addQuadCurve(
                    to: CGPoint(x: 54, y: CGFloat(yLine)),
                    control: CGPoint(x: 0, y: CGFloat(yLine) - 7)
                )
                let line = SKShapeNode(path: path)
                line.strokeColor = YumakInk.woodDark.withAlphaComponent(0.18)
                line.lineWidth = 1.6
                line.fillColor = .clear
                weave.addChild(line)
            }
            for xLine in stride(from: -40, through: 40, by: 16) {
                let path = CGMutablePath()
                path.move(to: CGPoint(x: CGFloat(xLine), y: -6))
                path.addLine(to: CGPoint(x: CGFloat(xLine) + 16, y: 46))
                let line = SKShapeNode(path: path)
                line.strokeColor = YumakInk.paper.withAlphaComponent(0.18)
                line.lineWidth = 1.4
                line.fillColor = .clear
                weave.addChild(line)
            }
            node.addChild(weave)

            let rim = SKShapeNode(ellipseOf: CGSize(width: 118, height: 26))
            rim.position = CGPoint(x: 0, y: 48)
            rim.fillColor = YumakInk.wood.withAlphaComponent(0.94)
            rim.strokeColor = YumakInk.gold.withAlphaComponent(0.62)
            rim.lineWidth = 2.6
            rim.zPosition = 1
            node.addChild(rim)

            let opening = SKShapeNode(ellipseOf: CGSize(width: 92, height: 17))
            opening.position = CGPoint(x: 0, y: 49)
            opening.fillColor = UIColor(red: 0.055, green: 0.16, blue: 0.18, alpha: 1)
            opening.strokeColor = YumakInk.paper.withAlphaComponent(0.20)
            opening.lineWidth = 1
            opening.zPosition = 2
            node.addChild(opening)

            let nest = SKShapeNode(ellipseOf: CGSize(width: 76, height: 12))
            nest.position = CGPoint(x: 0, y: 49)
            nest.fillColor = YumakInk.lavender.withAlphaComponent(0.34)
            nest.strokeColor = .clear
            nest.zPosition = 3
            node.addChild(nest)
            nest.run(.repeatForever(.sequence([
                .fadeAlpha(to: 0.55, duration: 1.1),
                .fadeAlpha(to: 1.0, duration: 1.1)
            ])))

            for index in 0..<3 {
                let x = -28 + CGFloat(index) * 28
                let threadPath = CGMutablePath()
                threadPath.move(to: CGPoint(x: x, y: 50))
                threadPath.addQuadCurve(
                    to: CGPoint(x: x + 18, y: 38),
                    control: CGPoint(x: x + 10, y: 56)
                )
                let thread = SKShapeNode(path: threadPath)
                thread.strokeColor = (index % 2 == 0 ? YumakInk.lavender : YumakInk.rose)
                    .withAlphaComponent(0.74)
                thread.lineWidth = 1.8
                thread.lineCap = .round
                thread.fillColor = .clear
                thread.zPosition = 4
                node.addChild(thread)
            }

            let charm = SKShapeNode(circleOfRadius: 4.5)
            charm.position = CGPoint(x: 53, y: 35)
            charm.fillColor = YumakInk.gold
            charm.strokeColor = YumakInk.woodDark.withAlphaComponent(0.34)
            charm.lineWidth = 0.9
            charm.zPosition = 5
            node.addChild(charm)

            for dy: CGFloat in [0, -9, -18] {
                let tassel = SKShapeNode(rectOf: CGSize(width: 1.8, height: 11), cornerRadius: 0.9)
                tassel.position = CGPoint(x: 53 + dy * 0.12, y: 27 + dy)
                tassel.fillColor = YumakInk.lavender.withAlphaComponent(0.80)
                tassel.strokeColor = .clear
                tassel.zPosition = 5
                node.addChild(tassel)
            }

            let lipPath = CGMutablePath()
            lipPath.move(to: CGPoint(x: -58, y: 48))
            lipPath.addQuadCurve(
                to: CGPoint(x: 58, y: 48),
                control: CGPoint(x: 0, y: 33)
            )
            let frontLip = SKShapeNode(path: lipPath)
            frontLip.strokeColor = YumakInk.wood.withAlphaComponent(0.98)
            frontLip.lineWidth = 9
            frontLip.lineCap = .round
            frontLip.fillColor = .clear
            // This is relative to the goal node (z 28). Keep the lip in
            // front of the woven basket but behind Yumak, so the ball never
            // vanishes under the basket edge on the final approach.
            frontLip.zPosition = 4.5
            node.addChild(frontLip)

            let lipHighlight = SKShapeNode(path: lipPath)
            lipHighlight.strokeColor = YumakInk.gold.withAlphaComponent(0.46)
            lipHighlight.lineWidth = 1.8
            lipHighlight.lineCap = .round
            lipHighlight.fillColor = .clear
            lipHighlight.zPosition = 4.6
            node.addChild(lipHighlight)

            for index in 0..<4 {
                let sparkle = SKShapeNode(path: starPath(radius: CGFloat(3 + index % 2)))
                let angle = CGFloat(index) * CGFloat.pi / 2 + 0.55
                sparkle.position = CGPoint(
                    x: cos(angle) * 60,
                    y: 54 + sin(angle) * 54
                )
                sparkle.fillColor = (index % 2 == 0 ? YumakInk.gold : YumakInk.lavender)
                    .withAlphaComponent(0.82)
                sparkle.strokeColor = .clear
                sparkle.zPosition = 6
                node.addChild(sparkle)
                sparkle.run(.repeatForever(.sequence([
                    .wait(forDuration: Double(index) * 0.28),
                    .fadeAlpha(to: 0.20, duration: 0.8),
                    .fadeAlpha(to: 0.90, duration: 0.8)
                ])))
            }

            let orbit = SKNode()
            orbit.position = CGPoint(x: 0, y: 58)
            orbit.zPosition = 6
            node.addChild(orbit)
            let orbitColors = [YumakInk.gold, YumakInk.lavender, YumakInk.mint, YumakInk.rose]
            for index in 0..<4 {
                let angle = CGFloat(index) * .pi / 2 + 0.35
                let dot = SKShapeNode(circleOfRadius: 3.4)
                dot.position = CGPoint(x: cos(angle) * 74, y: sin(angle) * 46)
                dot.fillColor = orbitColors[index].withAlphaComponent(0.86)
                dot.strokeColor = YumakInk.paper.withAlphaComponent(0.55)
                dot.lineWidth = 0.7
                orbit.addChild(dot)
            }
            orbit.run(.repeatForever(.rotate(byAngle: .pi * 2, duration: 9.0)))

            let body = SKPhysicsBody(circleOfRadius: 48, center: CGPoint(x: 0, y: 42))
            body.isDynamic = false
            body.categoryBitMask = Category.goal
            body.collisionBitMask = 0
            body.contactTestBitMask = Category.ball
            node.physicsBody = body
        }

        worldLayer.addChild(node)
        goalNode = node
        if isBossLevel {
            node.alpha = 0.28
            node.setScale(0.90)
        }
    }

    private func addBossNode(col: Int, row: Int) {
        guard let kind = bossKind else { return }
        let node = SKNode()
        node.name = "boss"
        node.position = CGPoint(
            x: CGFloat(col) * cell + cell / 2,
            y: cellBottom(row: row) + cell * 0.70
        )
        node.zPosition = 34

        let glow = SKShapeNode(circleOfRadius: 88)
        glow.fillColor = kind.tint.withAlphaComponent(0.16)
        glow.strokeColor = .clear
        glow.zPosition = -2
        node.addChild(glow)
        glow.run(.repeatForever(.sequence([
            .fadeAlpha(to: 0.38, duration: 1.1),
            .fadeAlpha(to: 0.92, duration: 1.1)
        ])))

        let art = SKNode()
        art.name = "boss-art"
        node.addChild(art)

        switch kind {
        case .giantScissors:
            addScissorsBossArt(to: art)
        case .buttonGolem:
            addGolemBossArt(to: art)
        case .spoolBeast:
            addSpoolBossArt(to: art)
        case .sewingRobot:
            addRobotBossArt(to: art)
        }

        art.run(.repeatForever(.sequence([
            .moveBy(x: 0, y: 3, duration: 1.4),
            .moveBy(x: 0, y: -3, duration: 1.4)
        ])))

        let labelY: CGFloat = kind == .buttonGolem ? 162 : 126
        let label = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        label.text = kind.title
        label.fontSize = 8
        label.fontColor = YumakInk.paper.withAlphaComponent(0.78)
        label.position = CGPoint(x: 0, y: labelY)
        label.zPosition = 3
        node.addChild(label)

        // Three status lights stay visible for the whole fight. They turn on
        // one by one, so activating a mechanism never feels like it vanished.
        let pipPlate = SKShapeNode(rectOf: CGSize(width: 86, height: 15), cornerRadius: 7.5)
        pipPlate.position = CGPoint(x: 0, y: labelY - 20)
        pipPlate.fillColor = YumakInk.ink.withAlphaComponent(0.46)
        pipPlate.strokeColor = kind.tint.withAlphaComponent(0.34)
        pipPlate.lineWidth = 1
        pipPlate.zPosition = 5
        node.addChild(pipPlate)

        bossSockets.removeAll()
        for index in 0..<bossMechanismsNeeded {
            let pip = SKShapeNode(rectOf: CGSize(width: 22, height: 5), cornerRadius: 2.5)
            pip.position = CGPoint(x: -24 + CGFloat(index) * 24, y: 0)
            pip.fillColor = YumakInk.white.withAlphaComponent(0.16)
            pip.strokeColor = .clear
            pip.zPosition = 1
            pipPlate.addChild(pip)
            bossSockets.append(pip)
        }

        worldLayer.addChild(node)
        bossNode = node
    }

    private func addBossMechanism(col: Int, row: Int) {
        guard let kind = bossKind else { return }
        let node = SKNode()
        node.name = "boss-mechanism"
        node.position = CGPoint(
            x: CGFloat(col) * cell + cell / 2,
            y: cellBottom(row: row)
        )
        node.zPosition = 30

        let base = SKShapeNode(rectOf: CGSize(width: 46, height: 9), cornerRadius: 4)
        base.position = CGPoint(x: 0, y: 4.5)
        base.fillColor = YumakInk.woodDark
        base.strokeColor = .clear
        node.addChild(base)

        let glow = SKShapeNode(ellipseOf: CGSize(width: 62, height: 38))
        glow.name = "mechanism-glow"
        glow.position = CGPoint(x: 0, y: 26)
        glow.fillColor = kind.tint.withAlphaComponent(0.18)
        glow.strokeColor = .clear
        node.addChild(glow)
        glow.run(.repeatForever(.sequence([
            .fadeAlpha(to: 0.35, duration: 0.8),
            .fadeAlpha(to: 0.95, duration: 0.8)
        ])))

        switch kind {
        case .giantScissors:
            let gear = SKShapeNode(circleOfRadius: 11)
            gear.position = CGPoint(x: 0, y: 27)
            gear.fillColor = kind.tint.withAlphaComponent(0.24)
            gear.strokeColor = kind.tint
            gear.lineWidth = 2
            node.addChild(gear)
        case .buttonGolem:
            let button = SKShapeNode(circleOfRadius: 14)
            button.position = CGPoint(x: 0, y: 28)
            button.fillColor = kind.tint
            button.strokeColor = YumakInk.ink.withAlphaComponent(0.32)
            button.lineWidth = 1.4
            node.addChild(button)
            for hole in 0..<4 {
                let dot = SKShapeNode(circleOfRadius: 2.4)
                dot.position = CGPoint(
                    x: CGFloat(hole % 2 == 0 ? -5 : 5),
                    y: 28 + CGFloat(hole < 2 ? 5 : -5)
                )
                dot.fillColor = YumakInk.ink.withAlphaComponent(0.42)
                dot.strokeColor = .clear
                node.addChild(dot)
            }
        case .spoolBeast:
            let knot = SKShapeNode(circleOfRadius: 13)
            knot.position = CGPoint(x: 0, y: 29)
            knot.strokeColor = YumakInk.paleMint
            knot.lineWidth = 4
            knot.fillColor = .clear
            node.addChild(knot)
            let loop = SKShapeNode(circleOfRadius: 8)
            loop.position = CGPoint(x: 5, y: 34)
            loop.strokeColor = YumakInk.paleMint.withAlphaComponent(0.72)
            loop.lineWidth = 3
            loop.fillColor = .clear
            node.addChild(loop)
        case .sewingRobot:
            let panel = SKShapeNode(rectOf: CGSize(width: 30, height: 22), cornerRadius: 6)
            panel.position = CGPoint(x: 0, y: 28)
            panel.fillColor = kind.tint.withAlphaComponent(0.28)
            panel.strokeColor = kind.tint
            panel.lineWidth = 1.6
            node.addChild(panel)
            let light = SKShapeNode(circleOfRadius: 3.2)
            light.position = CGPoint(x: 0, y: 28)
            light.fillColor = YumakInk.gold
            light.strokeColor = .clear
            node.addChild(light)
        }

        let lever = SKShapeNode()
        lever.name = "boss-mechanism-lever"
        let path = CGMutablePath()
        path.move(to: CGPoint(x: 0, y: 8))
        path.addLine(to: CGPoint(x: 0, y: 34))
        path.addLine(to: CGPoint(x: 18, y: 44))
        lever.path = path
        lever.strokeColor = kind.tint
        lever.lineWidth = 5
        lever.lineCap = .round
        lever.fillColor = .clear
        node.addChild(lever)

        let knob = SKShapeNode(circleOfRadius: 6)
        knob.position = CGPoint(x: 18, y: 44)
        knob.fillColor = kind.tint
        knob.strokeColor = YumakInk.ink.withAlphaComponent(0.32)
        knob.lineWidth = 1
        node.addChild(knob)

        let label = SKLabelNode(fontNamed: "AvenirNext-Bold")
        bossMechanismBuilt += 1
        label.text = "\(bossMechanismBuilt)"
        label.fontSize = 9
        label.fontColor = YumakInk.paper
        label.verticalAlignmentMode = .center
        label.position = CGPoint(x: 0, y: 18)
        label.zPosition = 2
        node.addChild(label)

        let body = SKPhysicsBody(rectangleOf: CGSize(width: 46, height: 48), center: CGPoint(x: 0, y: 26))
        body.isDynamic = false
        body.categoryBitMask = Category.mechanism
        body.collisionBitMask = 0
        body.contactTestBitMask = Category.ball
        node.physicsBody = body

        worldLayer.addChild(node)
    }

    private func addScissorsBossArt(to node: SKNode) {
        let pivot = SKShapeNode(circleOfRadius: 10)
        pivot.fillColor = YumakInk.gold
        pivot.strokeColor = YumakInk.ink.withAlphaComponent(0.48)
        pivot.lineWidth = 2
        pivot.zPosition = 4
        node.addChild(pivot)

        for side: CGFloat in [-1, 1] {
            let blade = SKShapeNode(rectOf: CGSize(width: 102, height: 24), cornerRadius: 12)
            blade.position = CGPoint(x: side * 44, y: side * 22)
            blade.zRotation = side * 0.34
            blade.fillColor = UIColor(red: 0.78, green: 0.84, blue: 0.84, alpha: 1)
            blade.strokeColor = YumakInk.ink.withAlphaComponent(0.42)
            blade.lineWidth = 2
            blade.zPosition = 2
            node.addChild(blade)

            let handle = SKShapeNode(circleOfRadius: 20)
            handle.position = CGPoint(x: side * 78, y: -side * 40)
            handle.fillColor = YumakInk.rose
            handle.strokeColor = YumakInk.ink.withAlphaComponent(0.42)
            handle.lineWidth = 2
            handle.zPosition = 1
            node.addChild(handle)
        }

        let eye = SKShapeNode(circleOfRadius: 6)
        eye.position = CGPoint(x: 0, y: 2)
        eye.fillColor = YumakInk.ink
        eye.strokeColor = .clear
        eye.zPosition = 5
        node.addChild(eye)
    }

    private func addGolemBossArt(to node: SKNode) {
        let plum = UIColor(red: 0.53, green: 0.20, blue: 0.34, alpha: 1)
        let coral = UIColor(red: 0.90, green: 0.40, blue: 0.44, alpha: 1)
        let cream = UIColor(red: 0.97, green: 0.88, blue: 0.68, alpha: 1)

        // A faint woven web behind the creature.
        let web = SKShapeNode()
        let webPath = CGMutablePath()
        for ring in 0..<3 {
            let radius = CGFloat(48 + ring * 28)
            webPath.addEllipse(in: CGRect(x: -radius, y: 45 - radius, width: radius * 2, height: radius * 2))
        }
        for spoke in 0..<8 {
            let angle = CGFloat(spoke) * .pi / 4
            webPath.move(to: CGPoint(x: 0, y: 45))
            webPath.addLine(to: CGPoint(x: cos(angle) * 104, y: 45 + sin(angle) * 104))
        }
        web.path = webPath
        web.strokeColor = YumakInk.paper.withAlphaComponent(0.14)
        web.fillColor = .clear
        web.lineWidth = 1
        web.zPosition = -2
        node.addChild(web)

        // Six thread legs with little button feet.
        for side: CGFloat in [-1, 1] {
            for index in 0..<3 {
                let start = CGPoint(x: side * 30, y: 55 - CGFloat(index) * 21)
                let joint = CGPoint(x: side * 78, y: 62 - CGFloat(index) * 34)
                let end = CGPoint(x: side * 108, y: 18 - CGFloat(index) * 30)
                let path = CGMutablePath()
                path.move(to: start)
                path.addQuadCurve(to: joint, control: CGPoint(x: side * 60, y: start.y + 8))
                path.addQuadCurve(to: end, control: CGPoint(x: side * 106, y: joint.y - 12))
                let leg = SKShapeNode(path: path)
                leg.strokeColor = YumakInk.ink.withAlphaComponent(0.48)
                leg.lineWidth = 8
                leg.lineCap = .round
                leg.fillColor = .clear
                leg.zPosition = 0
                node.addChild(leg)
                let thread = SKShapeNode(path: path)
                thread.strokeColor = index % 2 == 0 ? coral : YumakInk.gold
                thread.lineWidth = 4
                thread.lineCap = .round
                thread.fillColor = .clear
                thread.zPosition = 1
                node.addChild(thread)

                let foot = SKShapeNode(circleOfRadius: 7)
                foot.position = end
                foot.fillColor = plum
                foot.strokeColor = YumakInk.ink.withAlphaComponent(0.42)
                foot.lineWidth = 1.2
                foot.zPosition = 2
                node.addChild(foot)
                let footHole = SKShapeNode(circleOfRadius: 2)
                footHole.position = end
                footHole.fillColor = cream.withAlphaComponent(0.75)
                footHole.strokeColor = .clear
                footHole.zPosition = 3
                node.addChild(footHole)
            }
        }

        // Main button body.
        let body = SKShapeNode(circleOfRadius: 53)
        body.position = CGPoint(x: 0, y: 43)
        body.fillColor = plum
        body.strokeColor = YumakInk.ink.withAlphaComponent(0.55)
        body.lineWidth = 3
        body.zPosition = 4
        node.addChild(body)

        let rim = SKShapeNode(circleOfRadius: 46)
        rim.position = body.position
        rim.fillColor = coral
        rim.strokeColor = YumakInk.gold.withAlphaComponent(0.55)
        rim.lineWidth = 2
        rim.zPosition = 5
        node.addChild(rim)

        for hole in 0..<4 {
            let dot = SKShapeNode(circleOfRadius: 5.5)
            dot.position = CGPoint(
                x: body.position.x + CGFloat(hole % 2 == 0 ? -19 : 19),
                y: body.position.y + CGFloat(hole < 2 ? 17 : -17)
            )
            dot.fillColor = YumakInk.ink.withAlphaComponent(0.62)
            dot.strokeColor = .clear
            dot.zPosition = 6
            node.addChild(dot)
        }
        let crossA = SKShapeNode()
        let crossPathA = CGMutablePath()
        crossPathA.move(to: CGPoint(x: -25, y: body.position.y - 25))
        crossPathA.addLine(to: CGPoint(x: 25, y: body.position.y + 25))
        crossA.path = crossPathA
        crossA.strokeColor = cream.withAlphaComponent(0.55)
        crossA.fillColor = .clear
        crossA.lineWidth = 2
        crossA.zPosition = 6
        node.addChild(crossA)
        let crossB = SKShapeNode()
        let crossPathB = CGMutablePath()
        crossPathB.move(to: CGPoint(x: 25, y: body.position.y - 25))
        crossPathB.addLine(to: CGPoint(x: -25, y: body.position.y + 25))
        crossB.path = crossPathB
        crossB.strokeColor = cream.withAlphaComponent(0.55)
        crossB.fillColor = .clear
        crossB.lineWidth = 2
        crossB.zPosition = 6
        node.addChild(crossB)

        // Button head with pin eyes and needle antennae.
        let head = SKShapeNode(circleOfRadius: 25)
        head.position = CGPoint(x: 0, y: 96)
        head.fillColor = YumakInk.teal
        head.strokeColor = YumakInk.ink.withAlphaComponent(0.52)
        head.lineWidth = 2.2
        head.zPosition = 7
        node.addChild(head)
        let headRim = SKShapeNode(circleOfRadius: 19)
        headRim.position = head.position
        headRim.fillColor = YumakInk.paleMint
        headRim.strokeColor = YumakInk.gold.withAlphaComponent(0.50)
        headRim.lineWidth = 1.5
        headRim.zPosition = 8
        node.addChild(headRim)
        for side: CGFloat in [-1, 1] {
            let eye = SKShapeNode(circleOfRadius: 5.5)
            eye.position = CGPoint(x: side * 9, y: 96)
            eye.fillColor = YumakInk.gold
            eye.strokeColor = YumakInk.ink.withAlphaComponent(0.55)
            eye.lineWidth = 1
            eye.zPosition = 9
            node.addChild(eye)
            let pupil = SKShapeNode(circleOfRadius: 2.2)
            pupil.position = CGPoint(x: side * 9, y: 96)
            pupil.fillColor = YumakInk.ink
            pupil.strokeColor = .clear
            pupil.zPosition = 10
            node.addChild(pupil)

            let antenna = SKShapeNode()
            let antennaPath = CGMutablePath()
            antennaPath.move(to: CGPoint(x: side * 12, y: 117))
            antennaPath.addQuadCurve(
                to: CGPoint(x: side * 28, y: 140),
                control: CGPoint(x: side * 26, y: 122)
            )
            antenna.path = antennaPath
            antenna.strokeColor = YumakInk.gold
            antenna.fillColor = .clear
            antenna.lineWidth = 2.2
            antenna.lineCap = .round
            antenna.zPosition = 7
            node.addChild(antenna)
            let pin = SKShapeNode(circleOfRadius: 4)
            pin.position = CGPoint(x: side * 28, y: 140)
            pin.fillColor = YumakInk.gold
            pin.strokeColor = YumakInk.ink.withAlphaComponent(0.35)
            pin.lineWidth = 0.8
            pin.zPosition = 8
            node.addChild(pin)
        }

        body.run(.repeatForever(.sequence([
            .scale(to: 1.02, duration: 1.2),
            .scale(to: 1.0, duration: 1.2)
        ])))
    }


    private func addSpoolBossArt(to node: SKNode) {
        let body = SKShapeNode(rectOf: CGSize(width: 86, height: 108), cornerRadius: 24)
        body.fillColor = YumakInk.teal.withAlphaComponent(0.92)
        body.strokeColor = YumakInk.ink.withAlphaComponent(0.48)
        body.lineWidth = 2.4
        node.addChild(body)

        for index in 0..<4 {
            let thread = SKShapeNode(rectOf: CGSize(width: 92, height: 5), cornerRadius: 2.5)
            thread.position = CGPoint(x: 0, y: CGFloat(index) * 24 - 36)
            thread.fillColor = YumakInk.paleMint.withAlphaComponent(0.56)
            thread.strokeColor = .clear
            node.addChild(thread)
        }

        for side: CGFloat in [-1, 1] {
            let cap = SKShapeNode(circleOfRadius: 42)
            cap.position = CGPoint(x: side * 50, y: -34)
            cap.fillColor = YumakInk.wood
            cap.strokeColor = YumakInk.ink.withAlphaComponent(0.42)
            cap.lineWidth = 2
            node.addChild(cap)

            let eye = SKShapeNode(circleOfRadius: 5)
            eye.position = CGPoint(x: side * 16, y: 28)
            eye.fillColor = YumakInk.ink
            eye.strokeColor = .clear
            node.addChild(eye)
        }

        let path = CGMutablePath()
        path.move(to: CGPoint(x: -38, y: -58))
        path.addQuadCurve(to: CGPoint(x: -66, y: -96), control: CGPoint(x: -62, y: -64))
        path.move(to: CGPoint(x: 36, y: -58))
        path.addQuadCurve(to: CGPoint(x: 66, y: -96), control: CGPoint(x: 62, y: -64))
        let tentacles = SKShapeNode(path: path)
        tentacles.strokeColor = YumakInk.teal
        tentacles.lineWidth = 8
        tentacles.lineCap = .round
        tentacles.fillColor = .clear
        node.addChild(tentacles)
    }

    private func addRobotBossArt(to node: SKNode) {
        let body = SKShapeNode(rectOf: CGSize(width: 96, height: 92), cornerRadius: 18)
        body.fillColor = UIColor(red: 0.29, green: 0.35, blue: 0.40, alpha: 1)
        body.strokeColor = YumakInk.ink.withAlphaComponent(0.58)
        body.lineWidth = 2.4
        node.addChild(body)

        let screen = SKShapeNode(rectOf: CGSize(width: 48, height: 28), cornerRadius: 8)
        screen.position = CGPoint(x: 0, y: 12)
        screen.fillColor = YumakInk.ink.withAlphaComponent(0.82)
        screen.strokeColor = UIColor(red: 0.91, green: 0.55, blue: 0.26, alpha: 1)
        screen.lineWidth = 1.4
        node.addChild(screen)

        for side: CGFloat in [-1, 1] {
            let eye = SKShapeNode(circleOfRadius: 5)
            eye.position = CGPoint(x: side * 12, y: 14)
            eye.fillColor = UIColor(red: 1.00, green: 0.72, blue: 0.34, alpha: 1)
            eye.strokeColor = .clear
            node.addChild(eye)

            let leg = SKShapeNode(rectOf: CGSize(width: 18, height: 42), cornerRadius: 8)
            leg.position = CGPoint(x: side * 30, y: -56)
            leg.fillColor = UIColor(red: 0.20, green: 0.27, blue: 0.32, alpha: 1)
            leg.strokeColor = YumakInk.ink.withAlphaComponent(0.48)
            leg.lineWidth = 2
            node.addChild(leg)
        }

        let needle = SKShapeNode()
        let needlePath = CGMutablePath()
        needlePath.move(to: CGPoint(x: 0, y: 46))
        needlePath.addLine(to: CGPoint(x: 0, y: 92))
        needle.path = needlePath
        needle.strokeColor = YumakInk.paper
        needle.lineWidth = 3
        needle.lineCap = .round
        needle.fillColor = .clear
        node.addChild(needle)

        let antenna = SKShapeNode(circleOfRadius: 7)
        antenna.position = CGPoint(x: 0, y: 100)
        antenna.fillColor = YumakInk.gold
        antenna.strokeColor = YumakInk.ink.withAlphaComponent(0.35)
        antenna.lineWidth = 1
        node.addChild(antenna)
    }

    private func activateBossMechanism(_ node: SKNode?) {
        guard !bossDefeated, let node = node, node.name == "boss-mechanism" else { return }
        node.name = "boss-mechanism-active"
        node.physicsBody = nil
        bossMechanismsActivated += 1

        if let body = ballNode?.physicsBody {
            body.velocity = CGVector(dx: body.velocity.dx, dy: max(body.velocity.dy, 560))
        }

        // The station stays in the level in a clearly "fixed" state. It used
        // to fade out immediately, which made the activation hard to read.
        if let lever = node.childNode(withName: "boss-mechanism-lever") as? SKShapeNode {
            lever.run(.rotate(toAngle: -0.9, duration: 0.22, shortestUnitArc: true))
            lever.strokeColor = YumakInk.gold
        }
        if let glow = node.childNode(withName: "mechanism-glow") as? SKShapeNode {
            glow.fillColor = YumakInk.gold.withAlphaComponent(0.22)
        }
        node.run(.sequence([
            .group([
                .scale(to: 1.14, duration: 0.12),
                .fadeAlpha(to: 1.0, duration: 0.12)
            ]),
            .scale(to: 1.0, duration: 0.16)
        ]))
        let check = SKShapeNode(path: starPath(radius: 6.5))
        check.fillColor = YumakInk.gold
        check.strokeColor = YumakInk.paper.withAlphaComponent(0.72)
        check.lineWidth = 0.8
        check.position = CGPoint(x: 0, y: 56)
        check.zPosition = 4
        check.alpha = 0
        node.addChild(check)
        check.run(.sequence([
            .fadeIn(withDuration: 0.10),
            .scale(to: 1.30, duration: 0.12),
            .scale(to: 1.0, duration: 0.16)
        ]))

        let socketIndex = bossMechanismsActivated - 1
        if socketIndex >= 0, socketIndex < bossSockets.count {
            let pip = bossSockets[socketIndex]
            pip.fillColor = bossKind?.tint ?? YumakInk.gold
            pip.run(.sequence([
                .scale(to: 1.28, duration: 0.08),
                .scale(to: 1.0, duration: 0.14)
            ]))

            // A small spark flies from the station to the boss status bar, so
            // the connection between "I activated this" and the boss is clear.
            if bossNode != nil {
                let start = node.position
                let end = pip.parent?.convert(pip.position, to: worldLayer)
                    ?? bossNode?.position
                    ?? start
                let path = CGMutablePath()
                path.move(to: start)
                path.addQuadCurve(
                    to: end,
                    control: CGPoint(
                        x: (start.x + end.x) / 2,
                        y: max(start.y, end.y) + 54
                    )
                )
                let token = SKShapeNode(circleOfRadius: 4.5)
                token.fillColor = bossKind?.tint ?? YumakInk.gold
                token.strokeColor = YumakInk.paper.withAlphaComponent(0.88)
                token.lineWidth = 1
                token.zPosition = 72
                token.position = start
                worldLayer.addChild(token)
                token.run(.sequence([
                    .group([
                        .follow(path, asOffset: false, orientToPath: false, duration: 0.55),
                        .scale(to: 0.45, duration: 0.55)
                    ]),
                    .run {
                        pip.run(.sequence([
                            .scale(to: 1.35, duration: 0.08),
                            .scale(to: 1.0, duration: 0.14)
                        ]))
                    },
                    .removeFromParent()
                ]))
            }
        }

        spawnBurst(
            at: node.position,
            colors: [bossKind?.tint ?? YumakInk.gold, YumakInk.paper, YumakInk.gold],
            count: 14,
            power: 150,
            size: 3.2
        )
        lightHaptic(0.7)
        YumakAudio.shared.play("stomp")
        bossNode?.run(.sequence([
            .moveBy(x: 8, y: 0, duration: 0.05),
            .moveBy(x: -16, y: 0, duration: 0.05),
            .moveBy(x: 8, y: 0, duration: 0.05),
            .moveBy(x: 0, y: 18, duration: 0.12),
            .moveBy(x: 0, y: -18, duration: 0.12)
        ]))

        if bossMechanismsActivated >= bossMechanismsNeeded {
            revealBossCore()
        } else {
            showToast("\(bossMechanismsActivated)/3 • mekanizma açıldı")
            updateHUD()
        }
    }

    private func revealBossCore() {
        guard !bossCoreReady, !bossDefeated, let boss = bossNode else { return }
        bossCoreReady = true

        let core = SKNode()
        core.name = "boss-core"
        core.position = CGPoint(x: 0, y: 76)
        core.zPosition = 9
        core.setScale(0.2)

        let glow = SKShapeNode(circleOfRadius: 38)
        glow.fillColor = YumakInk.rose.withAlphaComponent(0.18)
        glow.strokeColor = .clear
        glow.zPosition = -2
        core.addChild(glow)

        let ring = SKShapeNode(circleOfRadius: 24)
        ring.strokeColor = YumakInk.gold
        ring.lineWidth = 2.2
        ring.fillColor = .clear
        core.addChild(ring)

        let disc = SKShapeNode(circleOfRadius: 18)
        disc.fillColor = YumakInk.rose
        disc.strokeColor = YumakInk.paper
        disc.lineWidth = 2
        core.addChild(disc)

        let mark = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        mark.text = "!"
        mark.fontSize = 17
        mark.fontColor = YumakInk.paper
        mark.verticalAlignmentMode = .center
        mark.position = CGPoint(x: 0, y: 1)
        core.addChild(mark)

        let cue = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        cue.text = "ATLA"
        cue.fontSize = 7
        cue.fontColor = YumakInk.gold
        cue.verticalAlignmentMode = .center
        cue.position = CGPoint(x: 0, y: 37)
        core.addChild(cue)

        let body = SKPhysicsBody(circleOfRadius: 26)
        body.isDynamic = false
        body.categoryBitMask = Category.weakPoint
        body.collisionBitMask = 0
        body.contactTestBitMask = Category.ball
        core.physicsBody = body

        boss.addChild(core)
        bossCore = core

        core.run(.sequence([
            .scale(to: 1.14, duration: 0.16),
            .scale(to: 1.0, duration: 0.12)
        ]))
        glow.run(.repeatForever(.sequence([
            .fadeAlpha(to: 0.45, duration: 0.7),
            .fadeAlpha(to: 1.0, duration: 0.7)
        ])))
        ring.run(.repeatForever(.sequence([
            .scale(to: 1.10, duration: 0.65),
            .scale(to: 0.95, duration: 0.65)
        ])))
        cue.run(.repeatForever(.sequence([
            .moveBy(x: 0, y: 4, duration: 0.55),
            .moveBy(x: 0, y: -4, duration: 0.55)
        ])))

        showToast("3/3 • Kırmızı çekirdeğe atla!")
        updateHUD()
    }

    private func updateBossCore() {
        guard bossCoreReady, !bossDefeated, deadTimer <= 0, !goalCaptureActive,
              let boss = bossNode, let core = bossCore, let ball = ballNode else { return }
        if groundContacts > 0 { return }
        let point = boss.convert(core.position, to: worldLayer)
        let dx = ball.position.x - point.x
        let dy = ball.position.y - point.y
        if dx * dx + dy * dy < 50 * 50 {
            hitBossCore(core)
        }
    }

    private func hitBossCore(_ node: SKNode?) {
        guard bossCoreReady, !bossDefeated, deadTimer <= 0, let core = bossCore else { return }
        if groundContacts > 0 {
            showToast("Çekirdeğe zıplayarak dokun")
            return
        }
        bossCoreReady = false
        core.physicsBody = nil
        let point = core.parent?.convert(core.position, to: worldLayer) ?? bossNode?.position ?? .zero
        spawnBurst(
            at: point,
            colors: [YumakInk.gold, YumakInk.rose, YumakInk.paper, YumakInk.mint],
            count: 30,
            power: 250,
            size: 5
        )
        if let body = ballNode?.physicsBody {
            body.velocity = CGVector(dx: body.velocity.dx * 0.4, dy: max(body.velocity.dy, 520))
        }
        lightHaptic(1.0)
        YumakAudio.shared.play("stomp")
        core.run(.sequence([
            .group([
                .scale(to: 1.7, duration: 0.18),
                .fadeOut(withDuration: 0.18)
            ]),
            .removeFromParent()
        ]))
        bossCore = nil
        defeatBoss()
    }

    private func defeatBoss() {
        guard !bossDefeated else { return }
        bossDefeated = true
        bossCoreReady = false
        bossCore?.removeFromParent()
        bossCore = nil
        showToast("\(bossKind?.displayTitle ?? "Dev engel") durdu • sepet açıldı!")
        bossNode?.run(.sequence([
            .group([
                .rotate(toAngle: -0.35, duration: 0.5, shortestUnitArc: true),
                .fadeAlpha(to: 0.28, duration: 0.5),
                .scale(to: 0.86, duration: 0.5)
            ]),
            .wait(forDuration: 0.35),
            .fadeOut(withDuration: 0.4)
        ]))
        spawnBurst(
            at: bossNode?.position ?? .zero,
            colors: [YumakInk.gold, YumakInk.mint, YumakInk.rose, YumakInk.lavender],
            count: 30,
            power: 260,
            size: 5
        )
        successHaptic()
        YumakAudio.shared.play("win")

        if let goal = goalNode {
            goal.run(.group([
                .fadeAlpha(to: 1, duration: 0.6),
                .scale(to: 1.0, duration: 0.6)
            ]))
        }
        updateHUD()
    }

    // MARK: Mırmır illustration

    private func mirmirTexture(seated: Bool, wearsScarf: Bool = false) -> SKTexture? {
        if seated, wearsScarf, let cached = Self.mirmirSeatedScarfTexture { return cached }
        if seated, !wearsScarf, let cached = Self.mirmirSeatedTexture { return cached }
        if !seated, wearsScarf, let cached = Self.mirmirRunningScarfTexture { return cached }
        if !seated, !wearsScarf, let cached = Self.mirmirRunningTexture { return cached }

        if seated {
            if #available(iOS 16.0, *) {
                let content = YumakMirmirCat(size: 560, wearsScarf: wearsScarf)
                    .frame(width: 560, height: 560)
                let renderer = ImageRenderer(content: content)
                renderer.scale = 1
                if let image = renderer.uiImage {
                    let texture = SKTexture(image: image)
                    texture.filteringMode = .linear
                    if wearsScarf {
                        Self.mirmirSeatedScarfTexture = texture
                    } else {
                        Self.mirmirSeatedTexture = texture
                    }
                    return texture
                }
            }
        }

        let size = seated ? CGSize(width: 560, height: 680) : CGSize(width: 720, height: 460)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        let image = renderer.image { context in
            let cg = context.cgContext
            cg.setAllowsAntialiasing(true)
            if seated {
                drawSeatedMirmir(cg, drawsScarf: wearsScarf)
            } else {
                drawRunningMirmir(cg, drawsScarf: wearsScarf)
            }
        }
        let texture = SKTexture(image: image)
        texture.filteringMode = .linear
        if seated {
            if wearsScarf {
                Self.mirmirSeatedScarfTexture = texture
            } else {
                Self.mirmirSeatedTexture = texture
            }
        } else {
            if wearsScarf {
                Self.mirmirRunningScarfTexture = texture
            } else {
                Self.mirmirRunningTexture = texture
            }
        }
        return texture
    }

    private func mirmirSpriteNode(
        seated: Bool,
        includeCushion: Bool,
        celebrating: Bool,
        wearsScarf: Bool = false
    ) -> SKNode? {
        guard let texture = mirmirTexture(seated: seated, wearsScarf: wearsScarf) else { return nil }

        let node = SKNode()
        if includeCushion {
            let cushion = SKShapeNode(ellipseOf: CGSize(width: 224, height: 38))
            cushion.position = CGPoint(x: 0, y: 14)
            cushion.fillColor = YumakInk.lavender.withAlphaComponent(0.42)
            cushion.strokeColor = YumakInk.ink.withAlphaComponent(0.26)
            cushion.lineWidth = 1.4
            node.addChild(cushion)
        }

        let shadow = SKShapeNode(ellipseOf: CGSize(width: 150, height: 20))
        shadow.position = CGPoint(x: 0, y: 17)
        shadow.fillColor = YumakInk.ink.withAlphaComponent(0.16)
        shadow.strokeColor = .clear
        node.addChild(shadow)

        let sprite = SKSpriteNode(texture: texture)
        let height: CGFloat = seated ? 250 : 158
        let aspect = texture.size().width / max(1, texture.size().height)
        sprite.size = CGSize(width: height * aspect, height: height)
        sprite.anchorPoint = CGPoint(x: 0.5, y: 0)
        sprite.position = CGPoint(x: 0, y: seated ? -18 : -24)
        sprite.zPosition = 2
        node.addChild(sprite)

        if seated {
            sprite.run(.repeatForever(.sequence([
                .scaleY(to: 1.012, duration: 1.3),
                .scaleY(to: 1.0, duration: 1.3)
            ])))
        }

        if celebrating {
            let heart = SKLabelNode(fontNamed: "AvenirNext-Bold")
            heart.text = "❤"
            heart.fontSize = 16
            heart.fontColor = YumakInk.rose.withAlphaComponent(0.9)
            heart.position = CGPoint(x: 52, y: 226)
            heart.zPosition = 12
            node.addChild(heart)
            heart.run(.repeatForever(.sequence([
                .moveBy(x: 0, y: 7, duration: 0.85),
                .moveBy(x: 0, y: -7, duration: 0.85)
            ])))
        }

        return node
    }

    private func threadStormNode() -> SKNode {
        let node = SKNode()
        node.name = "thread-storm"

        let glow = SKShapeNode(ellipseOf: CGSize(width: 300, height: 470))
        glow.position = CGPoint(x: -30, y: 0)
        glow.fillColor = YumakInk.lavender.withAlphaComponent(0.09)
        glow.strokeColor = .clear
        glow.zPosition = -3
        node.addChild(glow)

        let curtain = SKShapeNode()
        let curtainPath = CGMutablePath()
        curtainPath.move(to: CGPoint(x: -150, y: -230))
        curtainPath.addCurve(
            to: CGPoint(x: -20, y: 240),
            control1: CGPoint(x: 60, y: -160),
            control2: CGPoint(x: -100, y: 170)
        )
        curtainPath.addLine(to: CGPoint(x: -165, y: 240))
        curtainPath.addLine(to: CGPoint(x: -165, y: -230))
        curtainPath.closeSubpath()
        curtain.path = curtainPath
        curtain.fillColor = UIColor(red: 0.28, green: 0.14, blue: 0.40, alpha: 0.30)
        curtain.strokeColor = .clear
        curtain.zPosition = -2
        node.addChild(curtain)

        let swirl = SKNode()
        for index in 0..<5 {
            let loop = SKShapeNode()
            let path = CGMutablePath()
            let y = CGFloat(-170 + index * 78)
            path.move(to: CGPoint(x: -10, y: y))
            path.addCurve(
                to: CGPoint(x: 50, y: y + 60),
                control1: CGPoint(x: 100, y: y - 20),
                control2: CGPoint(x: 100, y: y + 80)
            )
            loop.path = path
            loop.strokeColor = index % 2 == 0
                ? YumakInk.lavender.withAlphaComponent(0.72)
                : YumakInk.gold.withAlphaComponent(0.38)
            loop.lineWidth = CGFloat(4.0 - Double(index) * 0.4)
            loop.lineCap = .round
            loop.fillColor = .clear
            loop.zPosition = 0
            swirl.addChild(loop)
        }
        swirl.run(.repeatForever(.rotate(byAngle: .pi * 2, duration: 5.5)))
        node.addChild(swirl)

        let tints: [UIColor] = [
            YumakInk.lavender,
            UIColor(red: 0.48, green: 0.26, blue: 0.64, alpha: 1),
            YumakInk.gold,
            YumakInk.paper
        ]
        for index in 0..<20 {
            let y = CGFloat(-190 + index * 19)
            let x = CGFloat(12 + sin(Double(index) * 0.85) * 20)
            let radius = CGFloat(9 + (index % 5) * 3)
            let ball = SKShapeNode(circleOfRadius: radius)
            ball.position = CGPoint(x: x, y: y)
            ball.fillColor = tints[index % tints.count]
            ball.strokeColor = YumakInk.ink.withAlphaComponent(0.50)
            ball.lineWidth = 1.4
            ball.zPosition = 2
            node.addChild(ball)

            let shine = SKShapeNode(circleOfRadius: radius * 0.28)
            shine.position = CGPoint(x: x - radius * 0.30, y: y + radius * 0.30)
            shine.fillColor = YumakInk.white.withAlphaComponent(0.34)
            shine.strokeColor = .clear
            shine.zPosition = 3
            node.addChild(shine)
        }

        for index in 0..<4 {
            let base = CGPoint(x: 12 + CGFloat(index % 2) * 14, y: -130 + CGFloat(index) * 84)
            let tip = CGPoint(x: base.x + 62 + CGFloat(index % 2) * 12, y: base.y + 12)
            let needle = SKShapeNode()
            let path = CGMutablePath()
            path.move(to: base)
            path.addLine(to: tip)
            needle.path = path
            needle.strokeColor = YumakInk.gold
            needle.fillColor = .clear
            needle.lineWidth = 3
            needle.lineCap = .round
            needle.zPosition = 4
            node.addChild(needle)

            let eye = SKShapeNode(circleOfRadius: 3.2)
            eye.position = base
            eye.fillColor = YumakInk.gold
            eye.strokeColor = YumakInk.ink.withAlphaComponent(0.35)
            eye.lineWidth = 0.8
            eye.zPosition = 4
            node.addChild(eye)
        }

        for index in 0..<3 {
            let button = SKShapeNode(circleOfRadius: 13)
            button.position = CGPoint(x: -24 + CGFloat(index % 2) * 10, y: -105 + CGFloat(index) * 100)
            button.fillColor = index % 2 == 0
                ? YumakInk.paper.withAlphaComponent(0.72)
                : YumakInk.lavender.withAlphaComponent(0.72)
            button.strokeColor = YumakInk.ink.withAlphaComponent(0.38)
            button.lineWidth = 1.2
            button.zPosition = 3
            node.addChild(button)
            for hole in 0..<4 {
                let dot = SKShapeNode(circleOfRadius: 2.2)
                dot.position = CGPoint(
                    x: button.position.x + CGFloat(hole % 2 == 0 ? -4 : 4),
                    y: button.position.y + CGFloat(hole < 2 ? 4 : -4)
                )
                dot.fillColor = YumakInk.ink.withAlphaComponent(0.44)
                dot.strokeColor = .clear
                dot.zPosition = 4
                node.addChild(dot)
            }
        }

        node.run(.repeatForever(.sequence([
            .fadeAlpha(to: 0.94, duration: 0.7),
            .fadeAlpha(to: 1.0, duration: 0.7)
        ])))
        return node
    }

    private func drawSeatedMirmir(_ cg: CGContext, drawsScarf: Bool = false) {
        let outline = UIColor(red: 0.22, green: 0.13, blue: 0.09, alpha: 1)
        let cream = UIColor(red: 0.94, green: 0.85, blue: 0.70, alpha: 1)
        let creamLight = UIColor(red: 0.995, green: 0.95, blue: 0.86, alpha: 1)
        let creamShade = UIColor(red: 0.78, green: 0.62, blue: 0.44, alpha: 1)
        let stripe = UIColor(red: 0.62, green: 0.43, blue: 0.27, alpha: 1)
        let pink = UIColor(red: 0.94, green: 0.53, blue: 0.56, alpha: 1)
        let amber = UIColor(red: 0.96, green: 0.67, blue: 0.20, alpha: 1)
        let scarf = UIColor(red: 0.58, green: 0.36, blue: 0.78, alpha: 1)
        let scarfLight = UIColor(red: 0.78, green: 0.62, blue: 0.95, alpha: 1)

        // Tail, drawn behind the body.
        let tail = UIBezierPath()
        tail.move(to: CGPoint(x: 188, y: 568))
        tail.addCurve(
            to: CGPoint(x: 472, y: 570),
            controlPoint1: CGPoint(x: 286, y: 672),
            controlPoint2: CGPoint(x: 442, y: 648)
        )
        mirmirStroke(tail, color: outline, width: 38, cg: cg)
        mirmirStroke(tail, color: creamShade, width: 30, cg: cg)
        mirmirStroke(tail, color: creamLight, width: 10, cg: cg)

        for index in 0..<3 {
            let stripePath = UIBezierPath()
            let x = 330 + CGFloat(index) * 42
            stripePath.move(to: CGPoint(x: x, y: 590 + CGFloat(index) * 5))
            stripePath.addQuadCurve(
                to: CGPoint(x: x + 30, y: 604 + CGFloat(index) * 4),
                controlPoint: CGPoint(x: x + 16, y: 584 + CGFloat(index) * 4)
            )
            mirmirStroke(stripePath, color: stripe.withAlphaComponent(0.50), width: 8, cg: cg)
        }

        // Body with a warm vertical gradient.
        let body = UIBezierPath()
        body.move(to: CGPoint(x: 280, y: 280))
        body.addCurve(
            to: CGPoint(x: 438, y: 438),
            controlPoint1: CGPoint(x: 358, y: 302),
            controlPoint2: CGPoint(x: 422, y: 354)
        )
        body.addCurve(
            to: CGPoint(x: 388, y: 604),
            controlPoint1: CGPoint(x: 452, y: 526),
            controlPoint2: CGPoint(x: 430, y: 586)
        )
        body.addCurve(
            to: CGPoint(x: 172, y: 604),
            controlPoint1: CGPoint(x: 322, y: 628),
            controlPoint2: CGPoint(x: 222, y: 628)
        )
        body.addCurve(
            to: CGPoint(x: 122, y: 438),
            controlPoint1: CGPoint(x: 112, y: 576),
            controlPoint2: CGPoint(x: 104, y: 504)
        )
        body.addCurve(
            to: CGPoint(x: 280, y: 280),
            controlPoint1: CGPoint(x: 144, y: 356),
            controlPoint2: CGPoint(x: 210, y: 302)
        )
        body.close()
        mirmirFill(
            body,
            colors: [creamLight, cream, creamShade],
            start: CGPoint(x: 280, y: 280),
            end: CGPoint(x: 280, y: 610),
            in: cg
        )
        mirmirStroke(body, color: outline, width: 5, cg: cg)

        // Soft cream bib.
        let bib = UIBezierPath()
        bib.move(to: CGPoint(x: 280, y: 338))
        bib.addCurve(
            to: CGPoint(x: 354, y: 505),
            controlPoint1: CGPoint(x: 348, y: 370),
            controlPoint2: CGPoint(x: 376, y: 438)
        )
        bib.addCurve(
            to: CGPoint(x: 280, y: 598),
            controlPoint1: CGPoint(x: 350, y: 572),
            controlPoint2: CGPoint(x: 316, y: 600)
        )
        bib.addCurve(
            to: CGPoint(x: 206, y: 505),
            controlPoint1: CGPoint(x: 244, y: 600),
            controlPoint2: CGPoint(x: 210, y: 572)
        )
        bib.addCurve(
            to: CGPoint(x: 280, y: 338),
            controlPoint1: CGPoint(x: 188, y: 438),
            controlPoint2: CGPoint(x: 212, y: 370)
        )
        bib.close()
        mirmirFill(
            bib,
            colors: [UIColor.white.withAlphaComponent(0.96), creamLight.withAlphaComponent(0.92)],
            start: CGPoint(x: 280, y: 350),
            end: CGPoint(x: 280, y: 600),
            in: cg
        )

        // Body stripes clipped to the silhouette.
        cg.saveGState()
        cg.addPath(body.cgPath)
        cg.clip()
        for index in 0..<4 {
            let side: CGFloat = index % 2 == 0 ? -1 : 1
            let path = UIBezierPath()
            let y = 390 + CGFloat(index) * 44
            path.move(to: CGPoint(x: 280 + side * 88, y: y))
            path.addQuadCurve(
                to: CGPoint(x: 280 + side * 142, y: y + 18),
                controlPoint: CGPoint(x: 280 + side * 120, y: y - 4)
            )
            mirmirStroke(path, color: stripe.withAlphaComponent(0.30), width: 7, cg: cg)
        }
        cg.restoreGState()

        // Ears behind the head.
        for side: CGFloat in [-1, 1] {
            let ear = UIBezierPath()
            ear.move(to: CGPoint(x: 280 + side * 100, y: 176))
            ear.addCurve(
                to: CGPoint(x: 280 + side * 146, y: 58),
                controlPoint1: CGPoint(x: 280 + side * 130, y: 132),
                controlPoint2: CGPoint(x: 280 + side * 146, y: 86)
            )
            ear.addCurve(
                to: CGPoint(x: 280 + side * 38, y: 126),
                controlPoint1: CGPoint(x: 280 + side * 108, y: 86),
                controlPoint2: CGPoint(x: 280 + side * 70, y: 110)
            )
            ear.close()
            mirmirFill(
                ear,
                colors: [creamLight, cream],
                start: CGPoint(x: 280 + side * 90, y: 70),
                end: CGPoint(x: 280 + side * 80, y: 180),
                in: cg
            )
            mirmirStroke(ear, color: outline, width: 4, cg: cg)

            let inner = UIBezierPath()
            inner.move(to: CGPoint(x: 280 + side * 96, y: 156))
            inner.addCurve(
                to: CGPoint(x: 280 + side * 126, y: 88),
                controlPoint1: CGPoint(x: 280 + side * 116, y: 132),
                controlPoint2: CGPoint(x: 280 + side * 126, y: 108)
            )
            inner.addCurve(
                to: CGPoint(x: 280 + side * 62, y: 132),
                controlPoint1: CGPoint(x: 280 + side * 102, y: 104),
                controlPoint2: CGPoint(x: 280 + side * 82, y: 120)
            )
            inner.close()
            mirmirFill(
                inner,
                colors: [pink.withAlphaComponent(0.82), pink.withAlphaComponent(0.40)],
                start: CGPoint(x: 280 + side * 100, y: 90),
                end: CGPoint(x: 280 + side * 90, y: 160),
                in: cg
            )
        }

        // Head.
        let head = UIBezierPath()
        head.move(to: CGPoint(x: 280, y: 82))
        head.addCurve(
            to: CGPoint(x: 424, y: 203),
            controlPoint1: CGPoint(x: 340, y: 82),
            controlPoint2: CGPoint(x: 404, y: 124)
        )
        head.addCurve(
            to: CGPoint(x: 380, y: 298),
            controlPoint1: CGPoint(x: 438, y: 258),
            controlPoint2: CGPoint(x: 412, y: 292)
        )
        head.addCurve(
            to: CGPoint(x: 180, y: 298),
            controlPoint1: CGPoint(x: 330, y: 334),
            controlPoint2: CGPoint(x: 230, y: 334)
        )
        head.addCurve(
            to: CGPoint(x: 136, y: 203),
            controlPoint1: CGPoint(x: 158, y: 292),
            controlPoint2: CGPoint(x: 122, y: 258)
        )
        head.addCurve(
            to: CGPoint(x: 280, y: 82),
            controlPoint1: CGPoint(x: 152, y: 124),
            controlPoint2: CGPoint(x: 220, y: 82)
        )
        head.close()
        mirmirFill(
            head,
            colors: [creamLight, UIColor(red: 0.97, green: 0.89, blue: 0.76, alpha: 1), cream],
            start: CGPoint(x: 280, y: 82),
            end: CGPoint(x: 280, y: 300),
            in: cg
        )
        mirmirStroke(head, color: outline, width: 5, cg: cg)

        // Head stripes.
        cg.saveGState()
        cg.addPath(head.cgPath)
        cg.clip()
        for index in 0..<3 {
            let path = UIBezierPath()
            path.move(to: CGPoint(x: 280 + CGFloat(index - 1) * 26, y: 92))
            path.addQuadCurve(
                to: CGPoint(x: 280 + CGFloat(index - 1) * 42, y: 150),
                controlPoint: CGPoint(x: 280 + CGFloat(index - 1) * 20, y: 125)
            )
            mirmirStroke(path, color: stripe.withAlphaComponent(0.42), width: 7, cg: cg)
        }
        cg.restoreGState()

        // Cheeks and muzzle.
        for side: CGFloat in [-1, 1] {
            let cheek = UIBezierPath(ovalIn: CGRect(x: 280 + side * 96 - 28, y: 262, width: 56, height: 34))
            cg.setFillColor(pink.withAlphaComponent(0.20).cgColor)
            cg.addPath(cheek.cgPath)
            cg.fillPath()
        }

        let muzzle = UIBezierPath(ovalIn: CGRect(x: 194, y: 264, width: 172, height: 76))
        mirmirFill(
            muzzle,
            colors: [UIColor.white.withAlphaComponent(0.98), creamLight],
            start: CGPoint(x: 280, y: 266),
            end: CGPoint(x: 280, y: 340),
            in: cg
        )

        drawMirmirEye(center: CGPoint(x: 216, y: 208), outline: outline, amber: amber, cg: cg)
        drawMirmirEye(center: CGPoint(x: 344, y: 208), outline: outline, amber: amber, cg: cg)

        // Nose and mouth.
        let nose = UIBezierPath()
        nose.move(to: CGPoint(x: 266, y: 274))
        nose.addQuadCurve(to: CGPoint(x: 294, y: 274), controlPoint: CGPoint(x: 280, y: 268))
        nose.addQuadCurve(to: CGPoint(x: 280, y: 288), controlPoint: CGPoint(x: 290, y: 286))
        nose.close()
        cg.setFillColor(pink.cgColor)
        cg.addPath(nose.cgPath)
        cg.fillPath()

        let mouth = UIBezierPath()
        mouth.move(to: CGPoint(x: 280, y: 288))
        mouth.addQuadCurve(to: CGPoint(x: 252, y: 304), controlPoint: CGPoint(x: 266, y: 302))
        mouth.move(to: CGPoint(x: 280, y: 288))
        mouth.addQuadCurve(to: CGPoint(x: 308, y: 304), controlPoint: CGPoint(x: 294, y: 302))
        mirmirStroke(mouth, color: outline.withAlphaComponent(0.60), width: 3, cg: cg)

        // Whiskers.
        for side: CGFloat in [-1, 1] {
            for index in 0..<3 {
                let whisker = UIBezierPath()
                let start = CGPoint(x: 280 + side * 82, y: 274 + CGFloat(index) * 7)
                whisker.move(to: start)
                whisker.addQuadCurve(
                    to: CGPoint(x: 280 + side * (164 + CGFloat(index) * 6), y: 260 + CGFloat(index) * 12),
                    controlPoint: CGPoint(x: 280 + side * 126, y: 258 + CGFloat(index) * 14)
                )
                mirmirStroke(whisker, color: outline.withAlphaComponent(0.30), width: 2.2, cg: cg)
            }
        }

        if drawsScarf {
            // Knitted scarf.
            let scarfBand = UIBezierPath()
            scarfBand.move(to: CGPoint(x: 154, y: 318))
            scarfBand.addCurve(
                to: CGPoint(x: 406, y: 326),
                controlPoint1: CGPoint(x: 224, y: 300),
                controlPoint2: CGPoint(x: 338, y: 302)
            )
            scarfBand.addCurve(
                to: CGPoint(x: 386, y: 372),
                controlPoint1: CGPoint(x: 412, y: 350),
                controlPoint2: CGPoint(x: 396, y: 368)
            )
            scarfBand.addCurve(
                to: CGPoint(x: 174, y: 362),
                controlPoint1: CGPoint(x: 306, y: 396),
                controlPoint2: CGPoint(x: 232, y: 392)
            )
            scarfBand.addCurve(
                to: CGPoint(x: 154, y: 318),
                controlPoint1: CGPoint(x: 158, y: 350),
                controlPoint2: CGPoint(x: 148, y: 336)
            )
            scarfBand.close()
            mirmirFill(
                scarfBand,
                colors: [scarfLight, scarf, UIColor(red: 0.30, green: 0.16, blue: 0.48, alpha: 1)],
                start: CGPoint(x: 280, y: 310),
                end: CGPoint(x: 280, y: 382),
                in: cg
            )
            mirmirStroke(scarfBand, color: outline, width: 4, cg: cg)

            for index in 0..<9 {
                let rib = UIBezierPath()
                let x = 178 + CGFloat(index) * 26
                rib.move(to: CGPoint(x: x, y: 322))
                rib.addQuadCurve(
                    to: CGPoint(x: x + 8, y: 372),
                    controlPoint: CGPoint(x: x - 2, y: 348)
                )
                mirmirStroke(rib, color: UIColor.white.withAlphaComponent(0.16), width: 2, cg: cg)
            }

            let scarfTail = UIBezierPath(roundedRect: CGRect(x: 360, y: 356, width: 58, height: 142), cornerRadius: 24)
            mirmirFill(
                scarfTail,
                colors: [scarfLight, scarf, UIColor(red: 0.30, green: 0.16, blue: 0.48, alpha: 1)],
                start: CGPoint(x: 360, y: 356),
                end: CGPoint(x: 420, y: 500),
                in: cg
            )
            mirmirStroke(scarfTail, color: outline, width: 3.4, cg: cg)
            for index in 0..<4 {
                let fringe = UIBezierPath()
                fringe.move(to: CGPoint(x: 370 + CGFloat(index) * 13, y: 496))
                fringe.addLine(to: CGPoint(x: 368 + CGFloat(index) * 13, y: 524))
                mirmirStroke(fringe, color: scarf, width: 6, cg: cg)
            }
        }

        // Front paws.
        for x: CGFloat in [222, 338] {
            let paw = UIBezierPath(ovalIn: CGRect(x: x - 42, y: 572, width: 84, height: 56))
            mirmirFill(
                paw,
                colors: [creamLight, cream],
                start: CGPoint(x: x, y: 572),
                end: CGPoint(x: x, y: 628),
                in: cg
            )
            mirmirStroke(paw, color: outline, width: 3.5, cg: cg)
            let toe = UIBezierPath()
            toe.move(to: CGPoint(x: x - 12, y: 610))
            toe.addQuadCurve(to: CGPoint(x: x + 12, y: 610), controlPoint: CGPoint(x: x, y: 620))
            mirmirStroke(toe, color: outline.withAlphaComponent(0.32), width: 2.2, cg: cg)
        }

        // Soft fur accents and rim light.
        for index in 0..<18 {
            let angle = CGFloat(index) / 18 * .pi * 2
            let cosAngle = CGFloat(cos(Double(angle)))
            let sinAngle = CGFloat(sin(Double(angle)))
            let start = CGPoint(x: 280 + cosAngle * 132, y: 196 + sinAngle * 104)
            let end = CGPoint(x: start.x + cosAngle * 10, y: start.y + sinAngle * 10)
            let tick = UIBezierPath()
            tick.move(to: start)
            tick.addLine(to: end)
            mirmirStroke(tick, color: UIColor.white.withAlphaComponent(0.18), width: 1.8, cg: cg)
        }

        let rim = UIBezierPath()
        rim.move(to: CGPoint(x: 164, y: 250))
        rim.addQuadCurve(to: CGPoint(x: 188, y: 142), controlPoint: CGPoint(x: 150, y: 192))
        mirmirStroke(rim, color: UIColor.white.withAlphaComponent(0.26), width: 3, cg: cg)
    }

    private func drawRunningMirmir(_ cg: CGContext, drawsScarf: Bool = false) {
        let outline = UIColor(red: 0.22, green: 0.13, blue: 0.09, alpha: 1)
        let cream = UIColor(red: 0.94, green: 0.85, blue: 0.70, alpha: 1)
        let creamLight = UIColor(red: 0.995, green: 0.95, blue: 0.86, alpha: 1)
        let creamShade = UIColor(red: 0.78, green: 0.62, blue: 0.44, alpha: 1)
        let stripe = UIColor(red: 0.62, green: 0.43, blue: 0.27, alpha: 1)
        let pink = UIColor(red: 0.94, green: 0.53, blue: 0.56, alpha: 1)
        let amber = UIColor(red: 0.96, green: 0.67, blue: 0.20, alpha: 1)
        let scarf = UIColor(red: 0.58, green: 0.36, blue: 0.78, alpha: 1)
        let scarfLight = UIColor(red: 0.78, green: 0.62, blue: 0.95, alpha: 1)

        // Motion lines.
        for index in 0..<4 {
            let line = UIBezierPath()
            let y = 240 + CGFloat(index) * 38
            line.move(to: CGPoint(x: 38 + CGFloat(index) * 7, y: y))
            line.addQuadCurve(
                to: CGPoint(x: 136 + CGFloat(index) * 10, y: y - 8),
                controlPoint: CGPoint(x: 84, y: y + 8)
            )
            mirmirStroke(line, color: creamLight.withAlphaComponent(0.36), width: 5, cg: cg)
        }

        // Tail.
        let tail = UIBezierPath()
        tail.move(to: CGPoint(x: 190, y: 306))
        tail.addCurve(
            to: CGPoint(x: 58, y: 208),
            controlPoint1: CGPoint(x: 130, y: 350),
            controlPoint2: CGPoint(x: 62, y: 304)
        )
        mirmirStroke(tail, color: outline, width: 36, cg: cg)
        mirmirStroke(tail, color: creamShade, width: 28, cg: cg)
        mirmirStroke(tail, color: creamLight, width: 8, cg: cg)

        // Hind legs.
        for index in 0..<2 {
            let leg = UIBezierPath()
            let offset = CGFloat(index) * 26
            leg.move(to: CGPoint(x: 212 + offset, y: 326))
            leg.addCurve(
                to: CGPoint(x: 144 + offset, y: 410),
                controlPoint1: CGPoint(x: 188 + offset, y: 372),
                controlPoint2: CGPoint(x: 158 + offset, y: 402)
            )
            mirmirStroke(leg, color: outline, width: 32, cg: cg)
            mirmirStroke(leg, color: index == 0 ? creamShade : cream, width: 24, cg: cg)
            let paw = UIBezierPath(ovalIn: CGRect(x: 126 + offset, y: 398, width: 52, height: 28))
            mirmirFill(paw, colors: [creamLight, creamShade], start: CGPoint(x: 150 + offset, y: 398), end: CGPoint(x: 150 + offset, y: 428), in: cg)
            mirmirStroke(paw, color: outline, width: 2.5, cg: cg)
        }

        // Body.
        let body = UIBezierPath()
        body.move(to: CGPoint(x: 174, y: 248))
        body.addCurve(
            to: CGPoint(x: 462, y: 250),
            controlPoint1: CGPoint(x: 258, y: 214),
            controlPoint2: CGPoint(x: 374, y: 208)
        )
        body.addCurve(
            to: CGPoint(x: 476, y: 336),
            controlPoint1: CGPoint(x: 512, y: 270),
            controlPoint2: CGPoint(x: 510, y: 318)
        )
        body.addCurve(
            to: CGPoint(x: 206, y: 342),
            controlPoint1: CGPoint(x: 390, y: 374),
            controlPoint2: CGPoint(x: 286, y: 376)
        )
        body.addCurve(
            to: CGPoint(x: 174, y: 248),
            controlPoint1: CGPoint(x: 126, y: 300),
            controlPoint2: CGPoint(x: 138, y: 264)
        )
        body.close()
        mirmirFill(
            body,
            colors: [creamLight, cream, creamShade],
            start: CGPoint(x: 300, y: 220),
            end: CGPoint(x: 300, y: 360),
            in: cg
        )
        mirmirStroke(body, color: outline, width: 5, cg: cg)

        // Front legs.
        for index in 0..<2 {
            let leg = UIBezierPath()
            let offset = CGFloat(index) * 32
            leg.move(to: CGPoint(x: 408 + offset, y: 326))
            leg.addCurve(
                to: CGPoint(x: 480 + offset, y: 410),
                controlPoint1: CGPoint(x: 440 + offset, y: 360),
                controlPoint2: CGPoint(x: 462 + offset, y: 402)
            )
            mirmirStroke(leg, color: outline, width: 32, cg: cg)
            mirmirStroke(leg, color: index == 0 ? creamShade : creamLight, width: 24, cg: cg)
            let paw = UIBezierPath(ovalIn: CGRect(x: 462 + offset, y: 398, width: 56, height: 28))
            mirmirFill(paw, colors: [creamLight, cream], start: CGPoint(x: 490 + offset, y: 398), end: CGPoint(x: 490 + offset, y: 428), in: cg)
            mirmirStroke(paw, color: outline, width: 2.5, cg: cg)
        }

        // Body stripes.
        for index in 0..<3 {
            let path = UIBezierPath()
            let x = 250 + CGFloat(index) * 54
            path.move(to: CGPoint(x: x, y: 232))
            path.addQuadCurve(to: CGPoint(x: x + 22, y: 178), controlPoint: CGPoint(x: x + 4, y: 204))
            mirmirStroke(path, color: stripe.withAlphaComponent(0.32), width: 7, cg: cg)
        }

        // Head.
        let headCenter = CGPoint(x: 560, y: 218)
        let head = UIBezierPath()
        head.move(to: CGPoint(x: headCenter.x - 96, y: headCenter.y - 26))
        head.addCurve(
            to: CGPoint(x: headCenter.x + 90, y: headCenter.y - 12),
            controlPoint1: CGPoint(x: headCenter.x - 38, y: headCenter.y - 102),
            controlPoint2: CGPoint(x: headCenter.x + 62, y: headCenter.y - 94)
        )
        head.addCurve(
            to: CGPoint(x: headCenter.x + 66, y: headCenter.y + 96),
            controlPoint1: CGPoint(x: headCenter.x + 118, y: headCenter.y + 42),
            controlPoint2: CGPoint(x: headCenter.x + 100, y: headCenter.y + 94)
        )
        head.addCurve(
            to: CGPoint(x: headCenter.x - 86, y: headCenter.y + 82),
            controlPoint1: CGPoint(x: headCenter.x + 12, y: headCenter.y + 132),
            controlPoint2: CGPoint(x: headCenter.x - 58, y: headCenter.y + 124)
        )
        head.addCurve(
            to: CGPoint(x: headCenter.x - 96, y: headCenter.y - 26),
            controlPoint1: CGPoint(x: headCenter.x - 126, y: headCenter.y + 48),
            controlPoint2: CGPoint(x: headCenter.x - 128, y: headCenter.y - 2)
        )
        head.close()
        mirmirFill(
            head,
            colors: [creamLight, cream, creamShade],
            start: CGPoint(x: headCenter.x, y: headCenter.y - 100),
            end: CGPoint(x: headCenter.x, y: headCenter.y + 130),
            in: cg
        )
        mirmirStroke(head, color: outline, width: 5, cg: cg)

        // Ears tilted back for speed.
        for side: CGFloat in [-1, 1] {
            let ear = UIBezierPath()
            ear.move(to: CGPoint(x: headCenter.x + side * 62, y: headCenter.y - 58))
            ear.addCurve(
                to: CGPoint(x: headCenter.x + side * 128, y: headCenter.y - 116),
                controlPoint1: CGPoint(x: headCenter.x + side * 92, y: headCenter.y - 92),
                controlPoint2: CGPoint(x: headCenter.x + side * 118, y: headCenter.y - 104)
            )
            ear.addCurve(
                to: CGPoint(x: headCenter.x + side * 34, y: headCenter.y - 82),
                controlPoint1: CGPoint(x: headCenter.x + side * 86, y: headCenter.y - 84),
                controlPoint2: CGPoint(x: headCenter.x + side * 56, y: headCenter.y - 88)
            )
            ear.close()
            mirmirFill(ear, colors: [creamLight, cream], start: CGPoint(x: headCenter.x + side * 72, y: headCenter.y - 110), end: CGPoint(x: headCenter.x + side * 72, y: headCenter.y - 50), in: cg)
            mirmirStroke(ear, color: outline, width: 4, cg: cg)
        }

        drawMirmirEye(center: CGPoint(x: headCenter.x + 28, y: headCenter.y - 8), outline: outline, amber: amber, cg: cg)
        drawMirmirEye(center: CGPoint(x: headCenter.x + 92, y: headCenter.y - 8), outline: outline, amber: amber, cg: cg)

        let muzzle = UIBezierPath(ovalIn: CGRect(x: headCenter.x + 24, y: headCenter.y + 38, width: 104, height: 68))
        mirmirFill(muzzle, colors: [UIColor.white.withAlphaComponent(0.96), creamLight], start: CGPoint(x: headCenter.x + 76, y: headCenter.y + 38), end: CGPoint(x: headCenter.x + 76, y: headCenter.y + 108), in: cg)

        let nose = UIBezierPath()
        nose.move(to: CGPoint(x: headCenter.x + 68, y: headCenter.y + 46))
        nose.addQuadCurve(to: CGPoint(x: headCenter.x + 92, y: headCenter.y + 46), controlPoint: CGPoint(x: headCenter.x + 80, y: headCenter.y + 40))
        nose.addQuadCurve(to: CGPoint(x: headCenter.x + 80, y: headCenter.y + 58), controlPoint: CGPoint(x: headCenter.x + 88, y: headCenter.y + 58))
        nose.close()
        cg.setFillColor(pink.cgColor)
        cg.addPath(nose.cgPath)
        cg.fillPath()

        if drawsScarf {
            // Scarf around the neck, with a trailing end.
            let scarfBand = UIBezierPath()
            scarfBand.move(to: CGPoint(x: 456, y: 286))
            scarfBand.addCurve(to: CGPoint(x: 520, y: 292), controlPoint1: CGPoint(x: 476, y: 266), controlPoint2: CGPoint(x: 504, y: 270))
            scarfBand.addCurve(to: CGPoint(x: 512, y: 334), controlPoint1: CGPoint(x: 532, y: 312), controlPoint2: CGPoint(x: 524, y: 332))
            scarfBand.addCurve(to: CGPoint(x: 448, y: 334), controlPoint1: CGPoint(x: 492, y: 352), controlPoint2: CGPoint(x: 464, y: 350))
            scarfBand.addCurve(to: CGPoint(x: 456, y: 286), controlPoint1: CGPoint(x: 442, y: 318), controlPoint2: CGPoint(x: 446, y: 298))
            scarfBand.close()
            mirmirFill(scarfBand, colors: [scarfLight, scarf, UIColor(red: 0.30, green: 0.16, blue: 0.48, alpha: 1)], start: CGPoint(x: 480, y: 280), end: CGPoint(x: 480, y: 340), in: cg)
            mirmirStroke(scarfBand, color: outline, width: 4, cg: cg)

            let scarfTail = UIBezierPath()
            scarfTail.move(to: CGPoint(x: 448, y: 304))
            scarfTail.addCurve(to: CGPoint(x: 332, y: 254), controlPoint1: CGPoint(x: 396, y: 322), controlPoint2: CGPoint(x: 354, y: 300))
            mirmirStroke(scarfTail, color: outline, width: 30, cg: cg)
            mirmirStroke(scarfTail, color: scarf, width: 22, cg: cg)
            mirmirStroke(scarfTail, color: scarfLight.withAlphaComponent(0.55), width: 6, cg: cg)

            for index in 0..<3 {
                let fringe = UIBezierPath()
                fringe.move(to: CGPoint(x: 340 + CGFloat(index) * 10, y: 260 + CGFloat(index) * 5))
                fringe.addLine(to: CGPoint(x: 316 + CGFloat(index) * 12, y: 238 + CGFloat(index) * 7))
                mirmirStroke(fringe, color: scarf, width: 6, cg: cg)
            }
        }

        // Whiskers.
        for side: CGFloat in [-1, 1] {
            for index in 0..<3 {
                let whisker = UIBezierPath()
                let start = CGPoint(x: headCenter.x + 84, y: headCenter.y + 58 + CGFloat(index) * 7)
                whisker.move(to: start)
                whisker.addQuadCurve(
                    to: CGPoint(x: start.x + side * 72, y: start.y + CGFloat(index) * 2),
                    controlPoint: CGPoint(x: start.x + side * 38, y: start.y - 10)
                )
                mirmirStroke(whisker, color: outline.withAlphaComponent(0.30), width: 2.2, cg: cg)
            }
        }
    }

    private func drawMirmirEye(
        center: CGPoint,
        outline: UIColor,
        amber: UIColor,
        cg: CGContext
    ) {
        let eye = UIBezierPath()
        eye.move(to: CGPoint(x: center.x - 38, y: center.y))
        eye.addCurve(
            to: CGPoint(x: center.x + 38, y: center.y),
            controlPoint1: CGPoint(x: center.x - 22, y: center.y - 36),
            controlPoint2: CGPoint(x: center.x + 22, y: center.y - 36)
        )
        eye.addCurve(
            to: CGPoint(x: center.x - 38, y: center.y),
            controlPoint1: CGPoint(x: center.x + 22, y: center.y + 30),
            controlPoint2: CGPoint(x: center.x - 22, y: center.y + 30)
        )
        eye.close()

        cg.saveGState()
        cg.addPath(eye.cgPath)
        cg.clip()
        mirmirFill(
            eye,
            colors: [amber.withAlphaComponent(0.98), UIColor(red: 0.71, green: 0.32, blue: 0.12, alpha: 1)],
            start: CGPoint(x: center.x, y: center.y - 30),
            end: CGPoint(x: center.x, y: center.y + 30),
            in: cg
        )

        let iris = UIBezierPath(ovalIn: CGRect(x: center.x - 22, y: center.y - 28, width: 44, height: 56))
        cg.setFillColor(amber.withAlphaComponent(0.82).cgColor)
        cg.addPath(iris.cgPath)
        cg.fillPath()

        let pupil = UIBezierPath(ovalIn: CGRect(x: center.x - 8, y: center.y - 22, width: 16, height: 44))
        cg.setFillColor(outline.withAlphaComponent(0.92).cgColor)
        cg.addPath(pupil.cgPath)
        cg.fillPath()

        let shine = UIBezierPath(ovalIn: CGRect(x: center.x - 16, y: center.y - 20, width: 12, height: 16))
        cg.setFillColor(UIColor.white.withAlphaComponent(0.86).cgColor)
        cg.addPath(shine.cgPath)
        cg.fillPath()
        let smallShine = UIBezierPath(ovalIn: CGRect(x: center.x + 10, y: center.y + 8, width: 6, height: 8))
        cg.setFillColor(UIColor.white.withAlphaComponent(0.58).cgColor)
        cg.addPath(smallShine.cgPath)
        cg.fillPath()
        cg.restoreGState()

        mirmirStroke(eye, color: outline, width: 3.5, cg: cg)

        let lid = UIBezierPath()
        lid.move(to: CGPoint(x: center.x - 40, y: center.y - 4))
        lid.addQuadCurve(
            to: CGPoint(x: center.x + 40, y: center.y - 4),
            controlPoint: CGPoint(x: center.x, y: center.y - 44)
        )
        mirmirStroke(lid, color: outline.withAlphaComponent(0.72), width: 3, cg: cg)
    }

    private func mirmirFill(
        _ path: UIBezierPath,
        colors: [UIColor],
        start: CGPoint,
        end: CGPoint,
        in cg: CGContext
    ) {
        let locations: [CGFloat] = [0, 1]
        let cgColors = colors.map { $0.cgColor } as CFArray
        guard let gradient = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: cgColors,
            locations: locations
        ) else { return }
        cg.saveGState()
        cg.addPath(path.cgPath)
        cg.clip()
        cg.drawLinearGradient(gradient, start: start, end: end, options: [])
        cg.restoreGState()
    }

    private func mirmirStroke(
        _ path: UIBezierPath,
        color: UIColor,
        width: CGFloat,
        cg: CGContext
    ) {
        cg.saveGState()
        cg.setStrokeColor(color.cgColor)
        cg.setLineWidth(width)
        cg.setLineCap(.round)
        cg.setLineJoin(.round)
        cg.addPath(path.cgPath)
        cg.strokePath()
        cg.restoreGState()
    }

    private func mirmirGoalNode(
        includeCushion: Bool = true,
        celebrating: Bool = true,
        wearsScarf: Bool = false
    ) -> SKNode {
        if let illustrated = mirmirSpriteNode(
            seated: true,
            includeCushion: includeCushion,
            celebrating: celebrating,
            wearsScarf: wearsScarf
        ) {
            illustrated.name = "goal-mirmir"
            return illustrated
        }

        let cat = SKNode()
        cat.name = "goal-mirmir"

        if includeCushion {
            let cushion = SKShapeNode(ellipseOf: CGSize(width: 166, height: 34))
            cushion.position = CGPoint(x: 0, y: 16)
            cushion.fillColor = YumakInk.lavender.withAlphaComponent(0.42)
            cushion.strokeColor = YumakInk.ink.withAlphaComponent(0.26)
            cushion.lineWidth = 1.4
            cat.addChild(cushion)
        }

        let shadow = SKShapeNode(ellipseOf: CGSize(width: 124, height: 20))
        shadow.position = CGPoint(x: 0, y: 22)
        shadow.fillColor = YumakInk.ink.withAlphaComponent(0.16)
        shadow.strokeColor = .clear
        cat.addChild(shadow)

        let tailPath = CGMutablePath()
        tailPath.move(to: CGPoint(x: -18, y: 34))
        tailPath.addQuadCurve(
            to: CGPoint(x: 58, y: 68),
            control: CGPoint(x: 50, y: 22)
        )
        let tail = SKShapeNode(path: tailPath)
        tail.strokeColor = UIColor(red: 0.90, green: 0.79, blue: 0.63, alpha: 1)
        tail.lineWidth = 17
        tail.lineCap = .round
        tail.zPosition = 1
        cat.addChild(tail)

        for index in 0..<3 {
            let stripe = SKShapeNode(rectOf: CGSize(width: 6, height: 16), cornerRadius: 3)
            stripe.position = CGPoint(x: 24 + CGFloat(index) * 11, y: 49 + CGFloat(index) * 5)
            stripe.zRotation = -0.62
            stripe.fillColor = UIColor(red: 0.73, green: 0.55, blue: 0.40, alpha: 0.75)
            stripe.strokeColor = .clear
            stripe.zPosition = 2
            cat.addChild(stripe)
        }

        let body = SKShapeNode(ellipseOf: CGSize(width: 100, height: 114))
        body.position = CGPoint(x: 0, y: 72)
        body.fillColor = UIColor(red: 0.94, green: 0.86, blue: 0.72, alpha: 1)
        body.strokeColor = YumakInk.ink.withAlphaComponent(0.52)
        body.lineWidth = 2.4
        body.zPosition = 3
        cat.addChild(body)

        let chest = SKShapeNode(ellipseOf: CGSize(width: 54, height: 74))
        chest.position = CGPoint(x: 0, y: 67)
        chest.fillColor = YumakInk.paper.withAlphaComponent(0.88)
        chest.strokeColor = .clear
        chest.zPosition = 4
        cat.addChild(chest)

        let head = SKShapeNode(circleOfRadius: 49)
        head.position = CGPoint(x: 0, y: 143)
        head.fillColor = UIColor(red: 0.96, green: 0.89, blue: 0.76, alpha: 1)
        head.strokeColor = YumakInk.ink.withAlphaComponent(0.52)
        head.lineWidth = 2.4
        head.zPosition = 5
        cat.addChild(head)

        for side: CGFloat in [-1, 1] {
            let earPath = CGMutablePath()
            earPath.move(to: CGPoint(x: -22, y: 0))
            earPath.addQuadCurve(to: CGPoint(x: -2, y: 50), control: CGPoint(x: -18, y: 38))
            earPath.addQuadCurve(to: CGPoint(x: 21, y: 0), control: CGPoint(x: 12, y: 26))
            earPath.closeSubpath()

            let ear = SKShapeNode(path: earPath)
            ear.position = CGPoint(x: side * 29, y: 172)
            ear.zRotation = side * 0.10
            ear.fillColor = UIColor(red: 0.94, green: 0.86, blue: 0.72, alpha: 1)
            ear.strokeColor = YumakInk.ink.withAlphaComponent(0.52)
            ear.lineWidth = 2.2
            ear.zPosition = 4
            cat.addChild(ear)

            let innerPath = CGMutablePath()
            innerPath.move(to: CGPoint(x: -11, y: 6))
            innerPath.addQuadCurve(to: CGPoint(x: -2, y: 36), control: CGPoint(x: -10, y: 26))
            innerPath.addQuadCurve(to: CGPoint(x: 10, y: 6), control: CGPoint(x: 6, y: 20))
            innerPath.closeSubpath()

            let inner = SKShapeNode(path: innerPath)
            inner.position = CGPoint(x: side * 29, y: 173)
            inner.zRotation = side * 0.10
            inner.fillColor = YumakInk.rose.withAlphaComponent(0.55)
            inner.strokeColor = .clear
            inner.zPosition = 5
            cat.addChild(inner)
        }

        for index in 0..<3 {
            let stripe = SKShapeNode(rectOf: CGSize(width: 5, height: 18), cornerRadius: 2.5)
            stripe.position = CGPoint(x: CGFloat(index - 1) * 10, y: 179)
            stripe.fillColor = UIColor(red: 0.73, green: 0.55, blue: 0.40, alpha: 0.62)
            stripe.strokeColor = .clear
            stripe.zPosition = 6
            cat.addChild(stripe)
        }

        for side: CGFloat in [-1, 1] {
            let eyePath = CGMutablePath()
            eyePath.move(to: CGPoint(x: -9, y: 0))
            eyePath.addQuadCurve(to: CGPoint(x: 9, y: 0), control: CGPoint(x: 0, y: 7))
            let eye = SKShapeNode(path: eyePath)
            eye.position = CGPoint(x: side * 18, y: 146)
            eye.strokeColor = YumakInk.ink.withAlphaComponent(0.82)
            eye.lineWidth = 3
            eye.lineCap = .round
            eye.fillColor = .clear
            eye.zPosition = 7
            cat.addChild(eye)

            let blush = SKShapeNode(circleOfRadius: 8)
            blush.position = CGPoint(x: side * 33, y: 132)
            blush.fillColor = YumakInk.rose.withAlphaComponent(0.34)
            blush.strokeColor = .clear
            blush.zPosition = 7
            cat.addChild(blush)
        }

        let muzzle = SKShapeNode(ellipseOf: CGSize(width: 44, height: 26))
        muzzle.position = CGPoint(x: 0, y: 126)
        muzzle.fillColor = YumakInk.paper.withAlphaComponent(0.72)
        muzzle.strokeColor = .clear
        muzzle.zPosition = 7
        cat.addChild(muzzle)

        let nosePath = CGMutablePath()
        nosePath.move(to: CGPoint(x: -5, y: 4))
        nosePath.addLine(to: CGPoint(x: 5, y: 4))
        nosePath.addLine(to: CGPoint(x: 0, y: -3))
        nosePath.closeSubpath()
        let nose = SKShapeNode(path: nosePath)
        nose.position = CGPoint(x: 0, y: 130)
        nose.fillColor = YumakInk.rose
        nose.strokeColor = .clear
        nose.zPosition = 8
        cat.addChild(nose)

        let mouthPath = CGMutablePath()
        mouthPath.move(to: CGPoint(x: 0, y: 124))
        mouthPath.addQuadCurve(to: CGPoint(x: -10, y: 119), control: CGPoint(x: -5, y: 116))
        mouthPath.move(to: CGPoint(x: 0, y: 124))
        mouthPath.addQuadCurve(to: CGPoint(x: 10, y: 119), control: CGPoint(x: 5, y: 116))
        let mouth = SKShapeNode(path: mouthPath)
        mouth.strokeColor = YumakInk.ink.withAlphaComponent(0.55)
        mouth.lineWidth = 1.6
        mouth.lineCap = .round
        mouth.fillColor = .clear
        mouth.zPosition = 8
        cat.addChild(mouth)

        for side: CGFloat in [-1, 1] {
            for index in 0..<2 {
                let whisker = SKShapeNode(rectOf: CGSize(width: 24, height: 1.4), cornerRadius: 0.7)
                whisker.position = CGPoint(
                    x: side * (30 + CGFloat(index) * 2),
                    y: 129 - CGFloat(index) * 8
                )
                whisker.zRotation = side * CGFloat(index == 0 ? 0.16 : -0.12)
                whisker.fillColor = YumakInk.ink.withAlphaComponent(0.34)
                whisker.strokeColor = .clear
                whisker.zPosition = 8
                cat.addChild(whisker)
            }
        }

        if wearsScarf {
            let scarf = SKShapeNode(rectOf: CGSize(width: 94, height: 18), cornerRadius: 9)
            scarf.position = CGPoint(x: 0, y: 108)
            scarf.fillColor = YumakInk.scarfPurple
            scarf.strokeColor = YumakInk.ink.withAlphaComponent(0.50)
            scarf.lineWidth = 1.8
            scarf.zPosition = 9
            cat.addChild(scarf)

            let scarfTail = SKShapeNode(rectOf: CGSize(width: 20, height: 52), cornerRadius: 8)
            scarfTail.position = CGPoint(x: 39, y: 84)
            scarfTail.zRotation = -0.18
            scarfTail.fillColor = YumakInk.scarfPurple
            scarfTail.strokeColor = YumakInk.ink.withAlphaComponent(0.50)
            scarfTail.lineWidth = 1.8
            scarfTail.zPosition = 8
            cat.addChild(scarfTail)

            for index in 0..<3 {
                let fringe = SKShapeNode(rectOf: CGSize(width: 2.2, height: 9), cornerRadius: 1.1)
                fringe.position = CGPoint(x: 34 + CGFloat(index) * 6, y: 54 - CGFloat(index % 2) * 2)
                fringe.fillColor = YumakInk.ink.withAlphaComponent(0.55)
                fringe.strokeColor = .clear
                fringe.zPosition = 8
                cat.addChild(fringe)
            }
        }

        for side: CGFloat in [-1, 1] {
            let paw = SKShapeNode(ellipseOf: CGSize(width: 30, height: 15))
            paw.position = CGPoint(x: side * 23, y: 38)
            paw.fillColor = YumakInk.paper.withAlphaComponent(0.92)
            paw.strokeColor = YumakInk.ink.withAlphaComponent(0.28)
            paw.lineWidth = 1.2
            paw.zPosition = 9
            cat.addChild(paw)
        }

        if celebrating {
            let wavingPaw = SKShapeNode(rectOf: CGSize(width: 17, height: 46), cornerRadius: 8)
            wavingPaw.position = CGPoint(x: 52, y: 94)
            wavingPaw.zRotation = 0.52
            wavingPaw.fillColor = UIColor(red: 0.94, green: 0.86, blue: 0.72, alpha: 1)
            wavingPaw.strokeColor = YumakInk.ink.withAlphaComponent(0.48)
            wavingPaw.lineWidth = 1.8
            wavingPaw.zPosition = 10
            cat.addChild(wavingPaw)
            wavingPaw.run(.repeatForever(.sequence([
                .rotate(toAngle: 0.32, duration: 0.45),
                .rotate(toAngle: 0.66, duration: 0.45)
            ])))

            let heart = SKLabelNode(fontNamed: "AvenirNext-Bold")
            heart.text = "❤"
            heart.fontSize = 15
            heart.fontColor = YumakInk.rose.withAlphaComponent(0.85)
            heart.position = CGPoint(x: 32, y: 212)
            heart.zPosition = 11
            cat.addChild(heart)
            heart.run(.repeatForever(.sequence([
                .moveBy(x: 0, y: 6, duration: 0.8),
                .moveBy(x: 0, y: -6, duration: 0.8)
            ])))
        }

        return cat
    }

    private func addMover(spec: YumakMoverSpec, isBridge: Bool = false) {
        let width = CGFloat(spec.width) * cell
        let brightChapter = chapter != .giantMachine
        // Top of the platform sits flush with the floor it serves. This makes
        // boarding and stepping off seamless (no 18 pt lip that could stop a
        // rolling ball at the edge) and makes a vertical lift land exactly at
        // the upper floor height.
        let base = CGPoint(
            x: CGFloat(spec.x) * cell + width / 2,
            y: cellBottom(row: spec.y) - 9
        )
        let end = CGPoint(
            x: base.x + (spec.axis == .horizontal ? spec.distance * cell : 0),
            y: base.y + (spec.axis == .vertical ? spec.distance * cell : 0)
        )

        let guidePath = CGMutablePath()
        guidePath.move(to: base)
        guidePath.addLine(to: end)
        let guide = SKShapeNode(path: guidePath)
        guide.strokeColor = (isBridge
            ? YumakInk.gold
            : (brightChapter ? YumakInk.ink : YumakInk.paper))
            .withAlphaComponent(isBridge ? 0.42 : 0.20)
        guide.lineWidth = isBridge ? 2.8 : 2.4
        guide.fillColor = .clear
        guide.zPosition = 4
        worldLayer.addChild(guide)

        let node = SKShapeNode(rectOf: CGSize(width: width, height: 18), cornerRadius: 7)
        node.position = base
        node.fillColor = isBridge ? YumakInk.wood : chapter.ground
        node.strokeColor = isBridge ? YumakInk.gold : chapter.edge
        node.lineWidth = isBridge ? 2.4 : 2
        node.zPosition = 15

        let top = SKShapeNode(rectOf: CGSize(width: max(6, width - 8), height: 5), cornerRadius: 2)
        top.position = CGPoint(x: 0, y: 5)
        top.fillColor = isBridge ? YumakInk.gold : chapter.groundTop
        top.strokeColor = .clear
        top.zPosition = 1
        node.addChild(top)

        let mood = SKShapeNode(rectOf: CGSize(width: width, height: 18), cornerRadius: 7)
        mood.fillColor = isBridge
            ? YumakInk.lavender.withAlphaComponent(0.12)
            : levelTint.withAlphaComponent(0.045)
        mood.strokeColor = .clear
        mood.zPosition = 2
        node.addChild(mood)

        if isBridge {
            // A stitched centre strip and two tiny lantern posts make the one
            // mandatory ferry platform read as a crafted object, not a random
            // floating plank.
            let stripPath = CGMutablePath()
            var x = -width / 2 + 20
            while x < width / 2 - 18 {
                stripPath.addRect(CGRect(x: x, y: 5.2, width: 12, height: 1.8))
                x += 22
            }
            let strip = SKShapeNode(path: stripPath)
            strip.fillColor = YumakInk.ink.withAlphaComponent(0.34)
            strip.strokeColor = .clear
            strip.zPosition = 1.4
            node.addChild(strip)

            for side: CGFloat in [-1, 1] {
                let post = SKShapeNode(rectOf: CGSize(width: 3, height: 13), cornerRadius: 1.5)
                post.position = CGPoint(x: side * (width / 2 - 10), y: 12)
                post.fillColor = YumakInk.woodDark
                post.strokeColor = YumakInk.gold.withAlphaComponent(0.6)
                post.lineWidth = 0.7
                post.zPosition = 1.5
                node.addChild(post)

                let lampGlow = SKShapeNode(circleOfRadius: 8)
                lampGlow.position = CGPoint(x: side * (width / 2 - 10), y: 20)
                lampGlow.fillColor = YumakInk.gold.withAlphaComponent(0.16)
                lampGlow.strokeColor = .clear
                lampGlow.zPosition = 1.45
                node.addChild(lampGlow)

                let lamp = SKShapeNode(circleOfRadius: 3)
                lamp.position = CGPoint(x: side * (width / 2 - 10), y: 20)
                lamp.fillColor = YumakInk.gold
                lamp.strokeColor = YumakInk.ink.withAlphaComponent(0.35)
                lamp.lineWidth = 0.8
                lamp.zPosition = 1.6
                node.addChild(lamp)
            }
        }

        for side: CGFloat in [-1, 1] {
            let wheel = SKShapeNode(circleOfRadius: 4)
            wheel.position = CGPoint(x: side * (width / 2 - 12), y: -9)
            wheel.fillColor = YumakInk.woodDark
            wheel.strokeColor = .clear
            node.addChild(wheel)
        }

        let body = SKPhysicsBody(rectangleOf: CGSize(width: width, height: 18))
        body.isDynamic = false
        body.categoryBitMask = Category.mover
        body.collisionBitMask = Category.ball
        body.contactTestBitMask = Category.ball
        node.physicsBody = body

        movers.append(MoverState(node: node, spec: spec, base: base, width: width, phase: -CGFloat.pi / 2))
        worldLayer.addChild(node)
    }

    private func addBall(at point: CGPoint) {
        let node = SKNode()
        node.position = point
        node.name = "ball"
        // Keep the player above every gameplay prop and background layer.
        // The HUD lives at z 1000, so the ball still sits under the interface.
        // 950 leaves headroom above any world prop while staying below every
        // HUD chip, card and results overlay.
        node.zPosition = 950

        let visual = SKNode()
        visual.zPosition = 5
        visual.alpha = 1
        node.alpha = 1
        // One visible Yumak: this SpriteKit node. The body is built from simple
        // native shapes and sits above the rest of the world; no SwiftUI copy,
        // hidden clone or extra rings can obscure him.
        node.isHidden = false
        node.addChild(visual)
        visualNode = visual

        // The camera zooms out on phones so the whole play height stays
        // visible. Drawing the classic Yumak artwork 16% larger inside its
        // physics ball keeps him prominent without changing collisions.
        let art = SKNode()
        art.name = "player-art"
        art.zPosition = 0
        art.setScale(1.16)
        art.position = CGPoint(x: 0, y: 3.6)
        visual.addChild(art)

        switch skin.style {
        case .yarn:
            addGlyphBody(in: art, radius: ballRadius)
        case .smooth:
            let body = makeBallBody(in: art, radius: ballRadius)
            addSmoothPattern(to: body)
        case .night:
            let body = makeBallBody(in: art, radius: ballRadius)
            addYarnPattern(to: body)
            addNightPattern(to: body)
        case .cloud:
            addCloudBody(to: art)
        case .button:
            let body = makeBallBody(in: art, radius: ballRadius + 2)
            addButtonPattern(to: body)
        }

        let physics = SKPhysicsBody(circleOfRadius: ballRadius)
        physics.allowsRotation = false
        physics.friction = 0
        physics.restitution = 0
        physics.linearDamping = 0
        physics.mass = 1
        physics.usesPreciseCollisionDetection = true
        physics.categoryBitMask = Category.ball
        physics.collisionBitMask = Category.ground | Category.mover
        physics.contactTestBitMask = Category.ground | Category.mover | Category.yarn | Category.goal |
            Category.hazard | Category.spring | Category.enemy | Category.checkpoint | Category.button |
            Category.mechanism
        node.physicsBody = physics

        let grace = SKShapeNode(circleOfRadius: ballRadius + 7)
        grace.name = "grace-ring"
        grace.strokeColor = YumakInk.gold.withAlphaComponent(0.9)
        grace.lineWidth = 1.6
        grace.fillColor = .clear
        grace.alpha = 0
        grace.zPosition = 12
        node.addChild(grace)
        graceRing = grace

        let rush = SKShapeNode(circleOfRadius: ballRadius + 11)
        rush.name = "rush-ring"
        rush.strokeColor = YumakInk.mint.withAlphaComponent(0.9)
        rush.lineWidth = 1.8
        rush.fillColor = .clear
        rush.alpha = 0
        rush.zPosition = 13
        node.addChild(rush)
        rushGlow = rush

        let gauge = SKNode()
        gauge.name = "rush-gauge"
        gauge.position = CGPoint(x: 0, y: 42)
        gauge.zPosition = 14
        gauge.alpha = 0

        let gaugeLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
        gaugeLabel.text = "Güç"
        gaugeLabel.fontSize = 6.8
        gaugeLabel.fontColor = YumakInk.paper.withAlphaComponent(0.78)
        gaugeLabel.verticalAlignmentMode = .center
        gaugeLabel.position = CGPoint(x: 0, y: 9)
        gauge.addChild(gaugeLabel)
        rushGaugeLabel = gaugeLabel

        let gaugeTrack = SKShapeNode(rectOf: CGSize(width: 36, height: 7), cornerRadius: 3.5)
        gaugeTrack.fillColor = YumakInk.ink.withAlphaComponent(0.58)
        gaugeTrack.strokeColor = YumakInk.paper.withAlphaComponent(0.24)
        gaugeTrack.lineWidth = 0.7
        gauge.addChild(gaugeTrack)

        let segments = max(1, yarnRushStep)
        let segmentWidth = (32 - CGFloat(segments - 1) * 3) / CGFloat(segments)
        for index in 0..<segments {
            let segment = SKShapeNode(
                rectOf: CGSize(width: segmentWidth, height: 3.8),
                cornerRadius: 1.9
            )
            segment.position = CGPoint(
                x: (CGFloat(index) - CGFloat(segments - 1) / 2) * (segmentWidth + 3),
                y: 0
            )
            segment.fillColor = YumakInk.white.withAlphaComponent(0.18)
            segment.strokeColor = .clear
            gauge.addChild(segment)
            rushGaugeSegments.append(segment)
        }

        node.addChild(gauge)
        rushGauge = gauge

        worldLayer.addChild(node)
        ballNode = node

        // A short-lived beacon at the spawn point marks where Yumak starts in
        // every world without adding a permanent ring around the character.
        let brightChapter = chapter != .giantMachine
        let beacon = SKShapeNode(circleOfRadius: ballRadius + 15)
        beacon.strokeColor = (brightChapter ? YumakInk.gold : YumakInk.paper)
            .withAlphaComponent(0.94)
        beacon.lineWidth = 2.8
        beacon.fillColor = (brightChapter ? YumakInk.ink : YumakInk.paper)
            .withAlphaComponent(0.10)
        beacon.zPosition = 4
        node.addChild(beacon)
        beacon.run(.sequence([
            .group([.scale(to: 1.22, duration: 0.5), .fadeAlpha(to: 0.42, duration: 0.5)]),
            .group([.scale(to: 1.0, duration: 0.5), .fadeAlpha(to: 0.95, duration: 0.5)]),
            .wait(forDuration: 0.8),
            .fadeOut(withDuration: 0.6),
            .removeFromParent()
        ]))

        let canopy = SKNode()
        canopy.name = "glide-canopy"
        canopy.zPosition = 8
        canopy.alpha = 0
        canopy.position = CGPoint(x: 0, y: 56)

        // One clean canopy reads faster and matches the single scarf knot
        // better than a striped three-panel parachute.
        let domePath = CGMutablePath()
        domePath.move(to: CGPoint(x: -42, y: -2))
        domePath.addQuadCurve(
            to: CGPoint(x: 42, y: -2),
            control: CGPoint(x: 0, y: 46)
        )
        domePath.closeSubpath()
        let dome = SKShapeNode(path: domePath)
        dome.fillColor = YumakInk.scarfPurple.withAlphaComponent(0.96)
        dome.strokeColor = YumakInk.ink.withAlphaComponent(0.44)
        dome.lineWidth = 1.8
        canopy.addChild(dome)

        let seamPath = CGMutablePath()
        seamPath.move(to: CGPoint(x: 0, y: 38))
        seamPath.addLine(to: CGPoint(x: 0, y: -2))
        let seam = SKShapeNode(path: seamPath)
        seam.strokeColor = YumakInk.gold.withAlphaComponent(0.46)
        seam.lineWidth = 1.2
        seam.lineCap = .round
        seam.fillColor = .clear
        seam.path = seamPath
        canopy.addChild(seam)

        let canopyShine = CGMutablePath()
        canopyShine.move(to: CGPoint(x: -24, y: 6))
        canopyShine.addQuadCurve(
            to: CGPoint(x: 24, y: 6),
            control: CGPoint(x: 0, y: 27)
        )
        let shine = SKShapeNode(path: canopyShine)
        shine.strokeColor = YumakInk.white.withAlphaComponent(0.30)
        shine.lineWidth = 2.4
        shine.lineCap = .round
        shine.fillColor = .clear
        canopy.addChild(shine)

        let trim = SKShapeNode(rectOf: CGSize(width: 82, height: 4), cornerRadius: 2)
        trim.position = CGPoint(x: 0, y: -3)
        trim.fillColor = YumakInk.gold.withAlphaComponent(0.88)
        trim.strokeColor = YumakInk.ink.withAlphaComponent(0.18)
        trim.lineWidth = 0.6
        canopy.addChild(trim)

        for side: CGFloat in [-1, 0, 1] {
            let stringPath = CGMutablePath()
            stringPath.move(to: CGPoint(x: side * 32, y: -4))
            stringPath.addLine(to: CGPoint(x: side * 10, y: -28))
            let string = SKShapeNode(path: stringPath)
            string.strokeColor = YumakInk.paper.withAlphaComponent(0.76)
            string.lineWidth = 1.4
            string.lineCap = .round
            string.fillColor = .clear
            canopy.addChild(string)
        }

        node.addChild(canopy)
        glideCanopy = canopy

        if spec.glide {
            let cue = SKNode()
            cue.name = "glide-cue"
            cue.position = CGPoint(x: 0, y: 70)
            cue.zPosition = 9
            cue.alpha = 0

            let cuePath = CGMutablePath()
            cuePath.move(to: CGPoint(x: -16, y: 0))
            cuePath.addQuadCurve(
                to: CGPoint(x: 16, y: 0),
                control: CGPoint(x: 0, y: 18)
            )
            cuePath.closeSubpath()
            let miniCanopy = SKShapeNode(path: cuePath)
            miniCanopy.fillColor = YumakInk.scarfPurple.withAlphaComponent(0.74)
            miniCanopy.strokeColor = YumakInk.gold.withAlphaComponent(0.82)
            miniCanopy.lineWidth = 1.2
            cue.addChild(miniCanopy)

            let pill = SKShapeNode(rectOf: CGSize(width: 42, height: 13), cornerRadius: 6.5)
            pill.position = CGPoint(x: 0, y: -7)
            pill.fillColor = YumakInk.ink.withAlphaComponent(0.72)
            pill.strokeColor = YumakInk.gold.withAlphaComponent(0.52)
            pill.lineWidth = 0.8
            cue.addChild(pill)

            let label = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            label.text = "ZIPLA"
            label.fontSize = 6.8
            label.fontColor = YumakInk.gold
            label.verticalAlignmentMode = .center
            label.position = CGPoint(x: 0, y: -7)
            cue.addChild(label)

            node.addChild(cue)
            glideCue = cue
        }

        if dreamModifier == .magnet {
            let aura = SKShapeNode(circleOfRadius: 48)
            aura.name = "magnet-aura"
            aura.fillColor = YumakInk.lavender.withAlphaComponent(0.055)
            aura.strokeColor = YumakInk.lavender.withAlphaComponent(0.20)
            aura.lineWidth = 1.4
            aura.zPosition = -1
            aura.run(.repeatForever(.sequence([
                .scale(to: 1.08, duration: 1.0),
                .scale(to: 1.0, duration: 1.0)
            ])))
            node.addChild(aura)
        }

        if crowns > 0 {
            let crownAura = SKNode()
            crownAura.name = "crown-aura"
            crownAura.zPosition = 4
            let starCount = min(5, max(1, crowns))

            let ring = SKShapeNode(circleOfRadius: ballRadius + 13)
            ring.strokeColor = YumakInk.gold.withAlphaComponent(0.22)
            ring.lineWidth = 1
            ring.fillColor = .clear
            ring.zPosition = 3
            node.addChild(ring)

            for index in 0..<starCount {
                let star = SKShapeNode(path: starPath(radius: 3.4 + CGFloat(index % 2) * 0.8))
                star.fillColor = YumakInk.gold
                star.strokeColor = YumakInk.ink.withAlphaComponent(0.18)
                star.lineWidth = 0.6
                let angle = CGFloat(index) * 2 * CGFloat.pi / CGFloat(starCount)
                star.position = CGPoint(
                    x: cos(angle) * (ballRadius + 15),
                    y: sin(angle) * (ballRadius + 15)
                )
                star.run(.repeatForever(.sequence([
                    .scale(to: 1.22, duration: 0.65),
                    .scale(to: 0.84, duration: 0.65)
                ])))
                crownAura.addChild(star)
            }

            crownAura.run(.repeatForever(.rotate(byAngle: .pi * 2, duration: 6.5)))
            node.addChild(crownAura)
        }

        let shadow = SKShapeNode(ellipseOf: CGSize(
            width: ballRadius * (brightChapter ? 1.80 : 1.55),
            height: ballRadius * (brightChapter ? 0.42 : 0.36)
        ))
        shadow.fillColor = YumakInk.ink.withAlphaComponent(brightChapter ? 0.36 : 0.26)
        shadow.strokeColor = .clear
        shadow.zPosition = 57
        shadow.alpha = 0
        worldLayer.addChild(shadow)
        ballShadow = shadow

        let outline = SKShapeNode()
        outline.strokeColor = skin.ink.withAlphaComponent(0.65)
        outline.lineWidth = 5
        outline.lineCap = .round
        outline.fillColor = .clear
        outline.zPosition = 44
        worldLayer.addChild(outline)
        tailOutline = outline

        let inner = SKShapeNode()
        inner.strokeColor = skin.thread
        inner.lineWidth = 2.6
        inner.lineCap = .round
        inner.fillColor = .clear
        inner.zPosition = 45
        worldLayer.addChild(inner)
        tailInner = inner
    }

    private func addGlyphBody(in visual: SKNode, radius: CGFloat) {
        // The classic Yumak artwork used everywhere in the menus: deep yarn
        // base, the detailed YarnGlyph texture tinted with the skin highlight,
        // one crisp ink outline and a soft highlight. No extra rings or discs.
        let body = SKNode()
        body.name = "player-body"
        body.zPosition = 0
        visual.addChild(body)
        bodyNode = body

        let base = SKShapeNode(circleOfRadius: radius)
        base.name = "player-ball"
        base.fillColor = skin.deep
        base.strokeColor = skin.ink
        base.lineWidth = 2.4
        base.zPosition = 1
        body.addChild(base)

        let glyph = SKSpriteNode(imageNamed: "YarnGlyph")
        glyph.name = "player-glyph"
        glyph.size = CGSize(width: radius * 2.06, height: radius * 2.06)
        glyph.color = skin.light
        glyph.colorBlendFactor = 1
        glyph.zPosition = 2
        body.addChild(glyph)

        let highlight = SKShapeNode(ellipseOf: CGSize(width: radius * 0.74, height: radius * 0.30))
        highlight.position = CGPoint(x: -radius * 0.30, y: radius * 0.48)
        highlight.fillColor = YumakInk.white.withAlphaComponent(0.20)
        highlight.strokeColor = .clear
        highlight.zPosition = 3
        body.addChild(highlight)

        let loosePath = CGMutablePath()
        loosePath.move(to: CGPoint(x: radius * 0.42, y: -radius * 0.82))
        loosePath.addQuadCurve(
            to: CGPoint(x: radius * 0.96, y: -radius * 0.72),
            control: CGPoint(x: radius * 0.76, y: -radius * 0.98)
        )
        let loose = SKShapeNode(path: loosePath)
        loose.strokeColor = YumakInk.lavender.withAlphaComponent(0.92)
        loose.lineWidth = 2.1
        loose.lineCap = .round
        loose.fillColor = .clear
        loose.zPosition = 3
        body.addChild(loose)

        let sparkle = SKShapeNode(path: starPath(radius: radius * 0.09))
        sparkle.position = CGPoint(x: -radius * 0.27, y: radius * 0.25)
        sparkle.fillColor = YumakInk.white.withAlphaComponent(0.54)
        sparkle.strokeColor = .clear
        sparkle.zPosition = 3
        body.addChild(sparkle)

        // Same crisp ink contour as the menu Yumak mark. The glyph used to
        // cover the base circle's stroke, leaving only a hairline rim that
        // vanished on pale garden skies. This single attached outline keeps the
        // classic look readable without adding any detached rings or halos.
        let contour = SKShapeNode(circleOfRadius: radius)
        contour.name = "player-contour"
        contour.fillColor = .clear
        contour.strokeColor = skin.ink
        contour.lineWidth = 2.0
        contour.zPosition = 4
        body.addChild(contour)
    }

    private func makeBallBody(in visual: SKNode, radius: CGFloat) -> SKNode {
        let body = SKNode()
        body.zPosition = 0
        visual.addChild(body)
        bodyNode = body

        let base = SKShapeNode(circleOfRadius: radius)
        base.fillColor = skin.primary
        base.strokeColor = skin.ink
        base.lineWidth = 2.4
        body.addChild(base)

        let glow = SKShapeNode(circleOfRadius: radius * 0.92)
        glow.fillColor = skin.light.withAlphaComponent(0.16)
        glow.strokeColor = .clear
        glow.position = CGPoint(x: -radius * 0.10, y: radius * 0.12)
        body.addChild(glow)

        let highlight = SKShapeNode(ellipseOf: CGSize(width: radius * 1.15, height: radius * 0.55))
        highlight.position = CGPoint(x: -radius * 0.30, y: radius * 0.42)
        highlight.fillColor = skin.light.withAlphaComponent(0.30)
        highlight.strokeColor = .clear
        body.addChild(highlight)

        let rimPath = CGMutablePath()
        rimPath.addArc(center: .zero, radius: radius - 3, startAngle: 1.52, endAngle: 2.90, clockwise: false)
        let rim = SKShapeNode(path: rimPath)
        rim.strokeColor = skin.thread.withAlphaComponent(0.32)
        rim.lineWidth = 2
        rim.lineCap = .round
        rim.fillColor = .clear
        body.addChild(rim)

        let shadePath = CGMutablePath()
        shadePath.addArc(center: .zero, radius: radius - 4, startAngle: 3.50, endAngle: 5.20, clockwise: false)
        let shade = SKShapeNode(path: shadePath)
        shade.strokeColor = skin.deep.withAlphaComponent(0.20)
        shade.lineWidth = 3
        shade.lineCap = .round
        shade.fillColor = .clear
        body.addChild(shade)

        let sparkle = SKShapeNode(path: starPath(radius: radius * 0.11))
        sparkle.position = CGPoint(x: -radius * 0.34, y: radius * 0.43)
        sparkle.fillColor = YumakInk.white.withAlphaComponent(0.55)
        sparkle.strokeColor = .clear
        body.addChild(sparkle)

        return body
    }

    private func addYarnPattern(to body: SKNode) {
        let scale = ballRadius / 22
        let crop = SKCropNode()
        let mask = SKShapeNode(circleOfRadius: ballRadius - 1.5)
        mask.fillColor = .white
        crop.maskNode = mask
        let strands = SKNode()

        for index in -2...2 {
            let path = CGMutablePath()
            path.addArc(
                center: CGPoint(x: 0, y: CGFloat(index) * 9 * scale),
                radius: 27 * scale,
                startAngle: 0.22,
                endAngle: 2.92,
                clockwise: false
            )
            let strand = SKShapeNode(path: path)
            strand.strokeColor = skin.thread.withAlphaComponent(0.78)
            strand.lineWidth = 4.4 * scale
            strand.lineCap = .round
            strand.fillColor = .clear
            strands.addChild(strand)
        }

        for index in -2...2 {
            let path = CGMutablePath()
            path.addArc(
                center: CGPoint(x: 0, y: CGFloat(index) * 9 * scale + 5 * scale),
                radius: 27 * scale,
                startAngle: 3.35,
                endAngle: 5.95,
                clockwise: false
            )
            let strand = SKShapeNode(path: path)
            strand.strokeColor = skin.deep.withAlphaComponent(0.42)
            strand.lineWidth = 2.4 * scale
            strand.lineCap = .round
            strand.fillColor = .clear
            strands.addChild(strand)
        }

        // A small wound spiral in the middle makes the ball read as yarn
        // rather than a plain circle, especially while it is rolling.
        let spiral = CGMutablePath()
        spiral.addArc(
            center: CGPoint(x: -2 * scale, y: 1 * scale),
            radius: 7 * scale,
            startAngle: 0.15,
            endAngle: 4.6,
            clockwise: false
        )
        spiral.addArc(
            center: CGPoint(x: -2 * scale, y: 1 * scale),
            radius: 3 * scale,
            startAngle: 4.6,
            endAngle: 0.9,
            clockwise: true
        )
        let spiralNode = SKShapeNode(path: spiral)
        spiralNode.strokeColor = skin.thread.withAlphaComponent(0.55)
        spiralNode.lineWidth = 1.8 * scale
        spiralNode.lineCap = .round
        spiralNode.fillColor = .clear
        strands.addChild(spiralNode)

        crop.addChild(strands)
        body.addChild(crop)

        let loose = CGMutablePath()
        loose.move(to: CGPoint(x: ballRadius * 0.30, y: -ballRadius * 0.88))
        loose.addQuadCurve(
            to: CGPoint(x: ballRadius * 0.92, y: -ballRadius * 0.98),
            control: CGPoint(x: ballRadius * 0.70, y: -ballRadius * 0.78)
        )
        let looseNode = SKShapeNode(path: loose)
        looseNode.strokeColor = skin.thread.withAlphaComponent(0.85)
        looseNode.lineWidth = 2.2 * scale
        looseNode.lineCap = .round
        looseNode.fillColor = .clear
        body.addChild(looseNode)
    }

    private func addSmoothPattern(to body: SKNode) {
        let stripePath = CGMutablePath()
        stripePath.move(to: CGPoint(x: -24, y: -1))
        stripePath.addQuadCurve(to: CGPoint(x: 24, y: -1), control: CGPoint(x: 0, y: -20))
        let stripe = SKShapeNode(path: stripePath)
        stripe.strokeColor = skin.thread.withAlphaComponent(0.85)
        stripe.lineWidth = 3.6
        stripe.lineCap = .round
        stripe.fillColor = .clear
        body.addChild(stripe)

        let gleam = SKShapeNode(ellipseOf: CGSize(width: 7, height: 5))
        gleam.position = CGPoint(x: 10, y: 10)
        gleam.fillColor = YumakInk.white.withAlphaComponent(0.72)
        gleam.strokeColor = .clear
        body.addChild(gleam)
    }

    private func addNightPattern(to body: SKNode) {
        let stars: [(CGFloat, CGFloat, CGFloat)] = [
            (-14, 11, 4.6),
            (12, 15, 3.2),
            (-7, -12, 2.7),
            (15, -7, 2.2),
            (-17, -5, 2.0),
            (2, 4, 2.4)
        ]
        for (x, y, radius) in stars {
            let star = SKShapeNode(path: starPath(radius: radius))
            star.position = CGPoint(x: x, y: y)
            star.fillColor = skin.thread
            star.strokeColor = .clear
            body.addChild(star)
        }

        let moon = SKShapeNode(circleOfRadius: 7)
        moon.position = CGPoint(x: 12, y: 8)
        moon.fillColor = skin.thread
        moon.strokeColor = .clear
        body.addChild(moon)

        let cut = SKShapeNode(circleOfRadius: 6)
        cut.position = CGPoint(x: 15, y: 10)
        cut.fillColor = skin.primary
        cut.strokeColor = .clear
        body.addChild(cut)
    }

    private func addCloudBody(to visual: SKNode) {
        let body = SKNode()
        body.zPosition = 0.5
        visual.addChild(body)
        bodyNode = body

        // A firm dark silhouette keeps the pale cloud skin readable on the
        // bright basket/garden skies.
        let silhouette = SKShapeNode(circleOfRadius: 25)
        silhouette.fillColor = skin.deep.withAlphaComponent(0.40)
        silhouette.strokeColor = skin.ink.withAlphaComponent(0.78)
        silhouette.lineWidth = 2.8
        silhouette.zPosition = -0.5
        body.addChild(silhouette)

        let base = SKShapeNode(ellipseOf: CGSize(width: 40, height: 34))
        base.fillColor = skin.primary
        base.strokeColor = skin.ink.withAlphaComponent(0.78)
        base.lineWidth = 2.6
        base.zPosition = 0
        body.addChild(base)

        let puffs: [(CGFloat, CGFloat, CGFloat, Bool)] = [
            (-12, 5, 11, false),
            (11, 7, 10, true),
            (-5, -10, 12, false),
            (10, -8, 9, true),
            (0, 11, 12, false)
        ]
        for (x, y, radius, light) in puffs {
            let puff = SKShapeNode(circleOfRadius: radius)
            puff.position = CGPoint(x: x, y: y)
            puff.fillColor = light ? skin.light : skin.primary
            puff.strokeColor = skin.ink.withAlphaComponent(0.50)
            puff.lineWidth = 1.6
            puff.zPosition = 0.2
            body.addChild(puff)
        }

        let swirlPath = CGMutablePath()
        swirlPath.move(to: CGPoint(x: -15, y: -2))
        swirlPath.addQuadCurve(to: CGPoint(x: 15, y: 2), control: CGPoint(x: 0, y: 14))
        let swirl = SKShapeNode(path: swirlPath)
        swirl.strokeColor = skin.thread.withAlphaComponent(0.58)
        swirl.lineWidth = 2.2
        swirl.lineCap = .round
        swirl.fillColor = .clear
        swirl.zPosition = 0.4
        body.addChild(swirl)

        let sparkle = SKShapeNode(path: starPath(radius: 2.5))
        sparkle.position = CGPoint(x: -12, y: 12)
        sparkle.fillColor = YumakInk.white.withAlphaComponent(0.72)
        sparkle.strokeColor = .clear
        sparkle.zPosition = 0.5
        body.addChild(sparkle)
    }

    private func addButtonPattern(to body: SKNode) {
        let ring = SKShapeNode(circleOfRadius: 18)
        ring.strokeColor = skin.deep
        ring.lineWidth = 3
        ring.fillColor = .clear
        body.addChild(ring)

        for sideX: CGFloat in [-1, 1] {
            for sideY: CGFloat in [-1, 1] {
                let hole = SKShapeNode(circleOfRadius: 2.8)
                hole.position = CGPoint(x: sideX * 7, y: sideY * 7)
                hole.fillColor = skin.deep
                hole.strokeColor = .clear
                body.addChild(hole)
            }
        }

        for side: CGFloat in [-1, 1] {
            let path = CGMutablePath()
            path.move(to: CGPoint(x: -10, y: side * 10))
            path.addLine(to: CGPoint(x: 10, y: -side * 10))
            let stitch = SKShapeNode(path: path)
            stitch.strokeColor = skin.thread
            stitch.lineWidth = 2.2
            stitch.lineCap = .round
            stitch.fillColor = .clear
            body.addChild(stitch)
        }
    }

    private func heartPath(radius r: CGFloat) -> CGPath {
        // Classic symmetrical heart built from six mirrored cubic curves:
        // a soft bottom point, two full round lobes and a clean centre notch.
        let path = CGMutablePath()
        path.move(to: CGPoint(x: 0, y: -r * 0.94))
        path.addCurve(
            to: CGPoint(x: -r, y: r * 0.39),
            control1: CGPoint(x: -r * 0.65, y: -r * 0.44),
            control2: CGPoint(x: -r, y: 0)
        )
        path.addCurve(
            to: CGPoint(x: -r * 0.435, y: r * 0.935),
            control1: CGPoint(x: -r, y: r * 0.76),
            control2: CGPoint(x: -r * 0.72, y: r * 0.935)
        )
        path.addCurve(
            to: CGPoint(x: 0, y: r * 0.65),
            control1: CGPoint(x: -r * 0.22, y: r * 0.935),
            control2: CGPoint(x: -r * 0.06, y: r * 0.80)
        )
        path.addCurve(
            to: CGPoint(x: r * 0.435, y: r * 0.935),
            control1: CGPoint(x: r * 0.06, y: r * 0.80),
            control2: CGPoint(x: r * 0.22, y: r * 0.935)
        )
        path.addCurve(
            to: CGPoint(x: r, y: r * 0.39),
            control1: CGPoint(x: r * 0.72, y: r * 0.935),
            control2: CGPoint(x: r, y: r * 0.76)
        )
        path.addCurve(
            to: CGPoint(x: 0, y: -r * 0.94),
            control1: CGPoint(x: r, y: 0),
            control2: CGPoint(x: r * 0.65, y: -r * 0.44)
        )
        path.closeSubpath()
        return path
    }

    private func starPath(radius: CGFloat) -> CGPath {
        let path = CGMutablePath()
        let points = 4
        for index in 0..<(points * 2) {
            let angle = CGFloat(index) * .pi / CGFloat(points) - .pi / 2
            let r = index % 2 == 0 ? radius : radius * 0.36
            let point = CGPoint(
                x: CGFloat(cos(Double(angle))) * r,
                y: CGFloat(sin(Double(angle))) * r
            )
            if index == 0 {
                path.move(to: point)
            } else {
                path.addLine(to: point)
            }
        }
        path.closeSubpath()
        return path
    }

    // MARK: Runtime

    override func update(_ currentTime: TimeInterval) {
        guard ballNode != nil else { return }
        if lastUpdate == 0 { lastUpdate = currentTime }
        let dt = CGFloat(min(0.033, max(0, currentTime - lastUpdate)))
        lastUpdate = currentTime
        guard dt > 0 else { return }

        tailPhase += dt

        if didComplete || didFail || finaleStarted {
            ballNode.physicsBody?.velocity = .zero
        } else {
            elapsed += Double(dt)
            updateMovers(dt)
            updateEnemies(dt)
            updateChase(dt)
            updateBall(dt)
            updateRushEffects(dt)
            updateBossCore()
            checkGoalCapture()
            if dreamModifier == .magnet {
                collectMagnetYarn()
            }
            updateTutorial()
        }

        updateTail()
        updateBallShadow()
        updateCamera(immediate: false, dt: dt)
        updateShake(dt: dt)

        // Last-line visibility guarantee: during live play Yumak is never
        // hidden, never fully transparent, and never allowed to leave the
        // viewport. This protects against any state or camera edge case.
        if !didFail, !didComplete, !goalCaptureActive, !finaleStarted, deadTimer <= 0 {
            ballNode.isHidden = false
            ballNode.alpha = 1
            if visualNode.alpha < 0.05 {
                visualNode.alpha = 1
            }
            ensureBallVisible()
        }

        if deadTimer > 0 {
            let previous = deadTimer
            deadTimer = max(0, deadTimer - dt)
            if previous > 0, deadTimer == 0 {
                if lives > 0 {
                    respawnFromDeath()
                } else {
                    showFailCard()
                }
            }
        }

        invulnerableTimer = max(0, invulnerableTimer - dt)
        springCooldown = max(0, springCooldown - dt)

        if let grace = graceRing {
            if invulnerableTimer > 0, deadTimer <= 0, !didComplete, !didFail {
                grace.alpha = 0.28 + 0.28 * CGFloat(sin(Double(elapsed) * 13.0))
            } else {
                grace.alpha = 0
            }
        }

        let wasRushing = yarnRushTimer > 0
        yarnRushTimer = max(0, yarnRushTimer - dt)
        if wasRushing, yarnRushTimer == 0 {
            rushTrailTimer = 0
            updateHUD()
        }
        comboTimer = max(0, comboTimer - dt)
        if comboTimer == 0 {
            comboCount = 0
        }

        timerRefresh = max(0, timerRefresh - dt)
        if timerRefresh == 0 {
            timerRefresh = 0.2
            updateTimerHUD()
        }

        if let rush = rushGlow {
            if yarnRushTimer > 0, deadTimer <= 0, !didComplete, !didFail {
                rush.alpha = 0.52 + 0.24 * CGFloat(sin(Double(elapsed) * 17.0))
            } else {
                rush.alpha = 0
            }
        }

        if pendingComplete {
            completionDelay -= dt
            if completionDelay <= 0 {
                pendingComplete = false
                let result = YumakRunResult(
                    level: levelIndex,
                    yarn: collectedYarn,
                    yarnTotal: totalYarn,
                    falls: falls,
                    seconds: elapsed,
                    foundButton: foundButton,
                    enemiesDefeated: enemiesDefeated,
                    enemyTotal: enemies.count,
                    chaseCleared: spec.chase && !chaseWasCaught,
                    usedSwing: didSwing,
                    usedGlide: didGlide,
                    maxCombo: maxCombo,
                    bestRushChain: bestRushChain
                )
                onComplete?(result)
            }
        }
    }

    private func updateRushEffects(_ dt: CGFloat) {
        guard yarnRushTimer > 0, deadTimer <= 0, !didComplete, !didFail else {
            rushGlow?.setScale(1)
            rushGauge?.setScale(1)
            return
        }

        let pulse = 1 + CGFloat(sin(Double(elapsed) * 12.0)) * 0.06
        rushGlow?.setScale(pulse)
        rushGauge?.setScale(pulse)

        rushTrailTimer = max(0, rushTrailTimer - dt)
        if rushTrailTimer == 0,
           let body = ballNode.physicsBody,
           abs(body.velocity.dx) > 80 {
            rushTrailTimer = 0.055
            spawnRushTrail(direction: body.velocity.dx)
        }
    }

    private func spawnRushTrail(direction: CGFloat) {
        guard let ball = ballNode else { return }
        let backward: CGFloat = direction >= 0 ? -1 : 1
        for index in 0..<2 {
            let streak = SKShapeNode(
                rectOf: CGSize(width: CGFloat.random(in: 13...24), height: 2.3),
                cornerRadius: 1.1
            )
            streak.position = CGPoint(
                x: ball.position.x + backward * CGFloat.random(in: 16...30),
                y: ball.position.y + CGFloat.random(in: -12...12)
            )
            streak.fillColor = (index == 0 ? YumakInk.mint : YumakInk.gold)
                .withAlphaComponent(index == 0 ? 0.50 : 0.38)
            streak.strokeColor = .clear
            streak.zPosition = 54
            worldLayer.addChild(streak)
            streak.run(.sequence([
                .group([
                    .moveBy(x: backward * 48, y: -5, duration: 0.24),
                    .fadeOut(withDuration: 0.24)
                ]),
                .removeFromParent()
            ]))
        }
    }

    private func updateBall(_ dt: CGFloat) {
        guard deadTimer <= 0, !didFail, !didComplete, !goalCaptureActive, !finaleStarted, let body = ballNode.physicsBody else { return }

        if !didShowBridgeHint, bridgeHintX > 0,
           ballNode.position.x > bridgeHintX - 290,
           ballNode.position.x < bridgeHintX - 30 {
            didShowBridgeHint = true
            let vertical = spec.movers.first?.axis == .vertical
            showToast(vertical ? "Asansöre bin • bekle • yukarı çık" : "Platforma bin • dur • karşıya geç")
        }

        updateSwingAvailability()
        if swingAnchor != nil {
            updateSwing(dt)
            finishBallUpdate(dt, body: body)
            return
        }
        swingCooldown = max(0, swingCooldown - dt)

        let direction = min(1, max(-1, heldDirections.values.reduce(0, +)))
        let grounded = body.velocity.dy <= 30 && (probeGround() || groundContacts > 0)
        if grounded {
            airJumpUsed = false
            glideRequested = false
        }

        let gliding = spec.glide
            && !grounded
            && glideRequested
            && body.velocity.dy < 40
            && deadTimer <= 0
        if gliding {
            body.velocity.dy = max(body.velocity.dy, -80)
            glideTime += dt
            if glideTime >= 0.6 {
                didGlide = true
            }
            if !wasGliding {
                lightHaptic(0.42)
                YumakAudio.shared.play("knit")
                wasGliding = true
                glideCanopy?.removeAllActions()
                glideCanopy?.alpha = 1
                glideCanopy?.setScale(0.72)
                glideCanopy?.run(.sequence([
                    .scale(to: 1.0, duration: 0.16),
                    .scale(to: 1.04, duration: 0.10),
                    .scale(to: 1.0, duration: 0.12)
                ]))
                if !glideTipShown {
                    glideTipShown = true
                    showToast("Paraşüt açıldı • iniş yavaşladı")
                }
            }
            glideCanopy?.alpha = 1
            glideCanopy?.zRotation = CGFloat(sin(Double(elapsed) * 3.4)) * 0.05
        } else {
            glideTime = 0
            wasGliding = false
            glideCanopy?.alpha = 0
            glideCue?.alpha = 0
            glideCanopy?.zRotation = 0
            glideCanopy?.setScale(1)
        }

        let canGlideNow = spec.glide
            && !grounded
            && !gliding
            && !glideRequested
            && body.velocity.dy < 120
            && deadTimer <= 0
        glideCue?.alpha = canGlideNow ? 0.94 : 0
        if canGlideNow {
            let pulse = 1 + CGFloat(sin(Double(elapsed) * 4.6)) * 0.045
            glideCue?.setScale(pulse)
        }

        let speedCap = maxSpeed * (yarnRushTimer > 0 ? 1.30 : 1)
        let target = direction * speedCap
        let acceleration = (grounded ? 3000 : 1900) * dt

        if direction != 0 {
            body.velocity.dx = approach(body.velocity.dx, target, acceleration)
        } else if grounded {
            body.velocity.dx = approach(body.velocity.dx, 0, 2800 * dt)
        }
        body.velocity.dx = min(speedCap, max(-speedCap, body.velocity.dx))

        coyote = grounded ? 0.15 : max(0, coyote - dt)
        jumpBuffer = max(0, jumpBuffer - dt)
        jumpAssist = max(0, jumpAssist - dt)
        if jumpAssist > 0 {
            body.isResting = false
            if body.velocity.dy < activeJumpSpeed * 0.7 {
                body.velocity.dy = activeJumpSpeed
            }
        }

        let canDoubleJump = dreamModifier == .doubleJump && !grounded && !airJumpUsed
        if jumpBuffer > 0, (coyote > 0 || canDoubleJump), deadTimer <= 0, body.velocity.dy <= 30 {
            if coyote <= 0, canDoubleJump {
                airJumpUsed = true
                spawnDust(at: ballNode.position, count: 5)
                lightHaptic(0.45)
            }
            performJump()
        }

        finishBallUpdate(dt, body: body)
    }

    private func finishBallUpdate(_ dt: CGFloat, body: SKPhysicsBody) {
        let grounded = body.velocity.dy <= 30 && (probeGround() || groundContacts > 0)
        if grounded {
            airJumpUsed = false
        }

        trailTimer = max(0, trailTimer - dt)
        if grounded, abs(body.velocity.dx) > 80, trailTimer <= 0 {
            trailTimer = 0.075
            spawnTrailStitch()
        }

        let ease = min(1, dt * 11)
        squashX += (1 - squashX) * ease
        squashY += (1 - squashY) * ease
        visualNode.xScale = squashX
        visualNode.yScale = squashY
        bodyNode?.zRotation -= body.velocity.dx * dt / ballRadius

        previousBallVelocityY = body.velocity.dy

        if ballNode.position.y < -120
            || ballNode.position.x < -70
            || ballNode.position.x > worldWidth + 70 {
            die()
        }

        activatePassedCheckpoints()
    }

    private func approach(_ value: CGFloat, _ target: CGFloat, _ step: CGFloat) -> CGFloat {
        if value < target {
            return min(target, value + step)
        }
        return max(target, value - step)
    }

    private func nearestSwingAnchor() -> SKNode? {
        guard swingCooldown <= 0, let ball = ballNode else { return nil }
        var best: (node: SKNode, distance: CGFloat)?
        for anchor in swingAnchors {
            let dx = anchor.position.x - ball.position.x
            let dy = anchor.position.y - ball.position.y
            guard dy > 18 else { continue }
            let distance = dx * dx + dy * dy
            guard distance <= 300 * 300 else { continue }
            if best == nil || distance < best!.distance {
                best = (anchor, distance)
            }
        }
        return best?.node
    }

    private func updateSwingAvailability() {
        guard ballNode != nil, deadTimer <= 0, !didFail, !didComplete else {
            setSwingBadge(nil)
            return
        }

        if swingAnchor != nil {
            setSwingBadge("BIRAK")
            return
        }

        guard let body = ballNode.physicsBody else { return }
        let grounded = body.velocity.dy <= 30 && (probeGround() || groundContacts > 0)
        guard !grounded else {
            setSwingBadge(nil)
            if let candidate = swingCandidate {
                candidate.childNode(withName: "swing-anchor-range")?.alpha = 0
                swingCandidate = nil
            }
            return
        }

        let candidate = nearestSwingAnchor()
        if candidate !== swingCandidate {
            swingCandidate?.childNode(withName: "swing-anchor-range")?.alpha = 0
            candidate?.childNode(withName: "swing-anchor-range")?.alpha = 1
            swingCandidate = candidate
        }
        setSwingBadge(candidate == nil ? nil : "İP")
        if candidate != nil, !didShowSwingHint {
            didShowSwingHint = true
            showToast("Havada ZIPLA'ya tekrar bas • İp")
        }
    }

    private func setSwingBadge(_ text: String?) {
        guard let badge = swingBadge, let label = swingBadgeLabel else { return }
        if let text = text {
            label.text = text
            badge.alpha = 1
            badge.fillColor = text == "BIRAK"
                ? YumakInk.mint
                : YumakInk.gold
        } else {
            badge.alpha = 0
        }
    }

    private func beginSwing(_ anchor: SKNode) {
        guard swingAnchor == nil, let body = ballNode.physicsBody else { return }
        let dx = ballNode.position.x - anchor.position.x
        let dy = ballNode.position.y - anchor.position.y
        let distance = sqrt(dx * dx + dy * dy)
        guard distance > 36, distance <= 310 else { return }

        swingAnchor = anchor
        swingRopeLength = max(90, distance)
        didSwing = true
        glideCanopy?.alpha = 0
        glideCue?.alpha = 0
        body.isResting = false
        jumpBuffer = 0
        jumpAssist = 0
        coyote = 0
        groundContacts = 0
        swingCandidate?.childNode(withName: "swing-anchor-range")?.alpha = 0
        swingCandidate = nil
        setSwingBadge("BIRAK")

        let line = SKShapeNode()
        line.strokeColor = YumakInk.gold.withAlphaComponent(0.88)
        line.lineWidth = 2
        line.lineCap = .round
        line.fillColor = .clear
        line.zPosition = 46
        worldLayer.addChild(line)
        swingLine = line

        lightHaptic(0.8)
        YumakAudio.shared.play("knit")
        showToast("İpe tutundun • bırakmak için ZIPLA")
    }

    private func releaseSwing() {
        guard let anchor = swingAnchor, let body = ballNode.physicsBody else {
            clearSwing()
            return
        }

        let dx = ballNode.position.x - anchor.position.x
        let dy = ballNode.position.y - anchor.position.y
        let distance = max(1, sqrt(dx * dx + dy * dy))
        let normalX = dx / distance
        let normalY = dy / distance
        let tangentX = -normalY
        let tangentY = normalX
        let motion = tangentX * body.velocity.dx + tangentY * body.velocity.dy
        let sign: CGFloat = motion >= 0 ? 1 : -1
        let boost: CGFloat = 330

        body.isResting = false
        body.velocity.dx += tangentX * boost * sign
        body.velocity.dy += tangentY * boost * sign + 55
        body.velocity.dx = min(560, max(-560, body.velocity.dx))
        body.velocity.dy = min(920, body.velocity.dy)

        clearSwing()
        swingCooldown = 0.12
        jumpAssist = 0
        lightHaptic(0.65)
        YumakAudio.shared.play("spring")
    }

    private func updateSwing(_ dt: CGFloat) {
        guard let anchor = swingAnchor, let body = ballNode.physicsBody else { return }

        var dx = ballNode.position.x - anchor.position.x
        var dy = ballNode.position.y - anchor.position.y
        var distance = sqrt(dx * dx + dy * dy)
        guard distance > 0.01 else { return }

        if distance > swingRopeLength {
            let normalX = dx / distance
            let normalY = dy / distance
            let radial = body.velocity.dx * normalX + body.velocity.dy * normalY
            if radial > 0 {
                body.velocity.dx -= normalX * radial
                body.velocity.dy -= normalY * radial
            }
            ballNode.position = CGPoint(
                x: anchor.position.x + normalX * swingRopeLength,
                y: anchor.position.y + normalY * swingRopeLength
            )
            dx = ballNode.position.x - anchor.position.x
            dy = ballNode.position.y - anchor.position.y
            distance = swingRopeLength
        }

        let direction = min(1, max(-1, heldDirections.values.reduce(0, +)))
        if direction != 0 {
            let normalX = dx / distance
            let normalY = dy / distance
            let tangentX = -normalY
            let tangentY = normalX
            body.velocity.dx += tangentX * direction * 980 * dt
            body.velocity.dy += tangentY * direction * 980 * dt
        }
        body.velocity.dx = min(560, max(-560, body.velocity.dx))

        let path = CGMutablePath()
        path.move(to: anchor.position)
        path.addLine(to: ballNode.position)
        swingLine?.path = path
    }

    private func clearSwing() {
        swingAnchor = nil
        swingRopeLength = 0
        glideCanopy?.alpha = 0
        glideCue?.alpha = 0
        swingLine?.removeFromParent()
        swingLine = nil
        swingCandidate?.childNode(withName: "swing-anchor-range")?.alpha = 0
        swingCandidate = nil
        setSwingBadge(nil)
    }

    private func performJump() {
        guard !didComplete, let body = ballNode?.physicsBody else { return }
        body.isResting = false
        // Set the velocity directly. An impulse is scaled by SpriteKit's
        // physics units and was not enough to overcome the old gravity.
        body.velocity = CGVector(
            dx: body.velocity.dx,
            dy: activeJumpSpeed + (yarnRushTimer > 0 ? 65 : 0)
        )
        jumpBuffer = 0
        jumpAssist = 0.10
        coyote = 0
        groundContacts = 0
        squashX = 0.82
        squashY = 1.16
        lightHaptic(0.55)
        YumakAudio.shared.play("jump")
        spawnDust(
            at: CGPoint(x: ballNode.position.x, y: ballNode.position.y - ballRadius),
            count: 4
        )
    }

    private func spawnTrailStitch() {
        guard let body = ballNode?.physicsBody else { return }
        let stitch = SKShapeNode(rectOf: CGSize(width: 9, height: 2.4), cornerRadius: 1.2)
        let behind: CGFloat = body.velocity.dx >= 0 ? -1 : 1
        stitch.position = CGPoint(
            x: ballNode.position.x + behind * (ballRadius * 0.7),
            y: ballNode.position.y - ballRadius + 2
        )
        stitch.zRotation = behind * 0.18
        stitch.fillColor = skin.thread.withAlphaComponent(0.55)
        stitch.strokeColor = .clear
        stitch.zPosition = 5
        stitch.run(.sequence([
            .wait(forDuration: 0.15),
            .fadeOut(withDuration: 0.9),
            .removeFromParent()
        ]))
        worldLayer.addChild(stitch)
    }

    private func probeGround() -> Bool {
        guard ballNode != nil else { return false }
        if let body = ballNode.physicsBody, body.velocity.dy > 30 {
            return false
        }

        var found = false
        let start = CGPoint(x: ballNode.position.x, y: ballNode.position.y - ballRadius + 1)
        let end = CGPoint(x: start.x, y: start.y - 9)
        physicsWorld.enumerateBodies(alongRayStart: start, end: end) { body, _, _, stop in
            let mask = body.categoryBitMask
            if mask == Category.ground || mask == Category.mover {
                found = true
                stop.pointee = ObjCBool(true)
            }
        }
        return found
    }

    private func updateMovers(_ dt: CGFloat) {
        for index in movers.indices {
            var state = movers[index]
            state.phase += dt * state.spec.speed / 100
            let amount = (CGFloat(sin(Double(state.phase))) + 1) / 2

            let newPosition: CGPoint
            switch state.spec.axis {
            case .horizontal:
                newPosition = CGPoint(
                    x: state.base.x + state.spec.distance * cell * amount,
                    y: state.base.y
                )
            case .vertical:
                newPosition = CGPoint(
                    x: state.base.x,
                    y: state.base.y + state.spec.distance * cell * amount
                )
            }

            let delta = CGPoint(
                x: newPosition.x - state.node.position.x,
                y: newPosition.y - state.node.position.y
            )

            if isRiding(state) {
                ballNode.position.x += delta.x
                ballNode.position.y += delta.y
            }

            state.node.position = newPosition
            movers[index] = state
        }
    }

    private func isRiding(_ state: MoverState) -> Bool {
        guard let body = ballNode.physicsBody else { return false }
        let horizontal = abs(ballNode.position.x - state.node.position.x)
        let top = state.node.position.y + 9
        let bottom = ballNode.position.y - ballRadius
        return horizontal < state.width / 2 + 8
            && abs(bottom - top) < 11
            && body.velocity.dy <= 25
    }

    private func updateEnemies(_ dt: CGFloat) {
        for index in enemies.indices {
            var enemy = enemies[index]
            guard !enemy.dead else { continue }
            enemy.phase += dt
            enemy.node.position.x += enemy.direction * 28 * dt
            if abs(enemy.node.position.x - enemy.homeX) > 46 {
                enemy.direction *= -1
            }
            enemy.node.position.y = enemy.baseY + CGFloat(sin(Double(enemy.phase * 4.2))) * 4.2
            enemy.node.zRotation = CGFloat(sin(Double(enemy.phase * 3.2))) * 0.05
            enemies[index] = enemy
        }
    }

    private func updateTail() {
        guard ballNode != nil else { return }
        guard deadTimer <= 0, !didFail, !didComplete, !goalCaptureActive else {
            tailOutline?.path = nil
            tailInner?.path = nil
            return
        }
        let velocityX = ballNode.physicsBody?.velocity.dx ?? 0
        let out: CGFloat = velocityX >= 0 ? -1 : 1
        let reach = 34 + min(28, abs(velocityX) * 0.06)
        let start = CGPoint(
            x: ballNode.position.x + out * ballRadius * 0.55,
            y: ballNode.position.y - ballRadius * 0.55
        )
        let end = CGPoint(
            x: ballNode.position.x + out * reach,
            y: ballNode.position.y - ballRadius * 0.85 + CGFloat(sin(Double(tailPhase * 7))) * 4
        )
        let control1 = CGPoint(x: start.x + out * 8, y: start.y - 9)
        let control2 = CGPoint(x: end.x + out * 6, y: end.y + 3)
        let path = CGMutablePath()
        path.move(to: start)
        path.addCurve(to: end, control1: control1, control2: control2)
        tailOutline?.path = path
        tailInner?.path = path
    }

    private func updateBallShadow() {
        guard let shadow = ballShadow, ballNode != nil else { return }
        guard deadTimer <= 0, !didFail, !didComplete, !goalCaptureActive else {
            shadow.alpha = 0
            return
        }

        var bestPoint: CGPoint?
        var bestDistance = CGFloat.greatestFiniteMagnitude
        let start = CGPoint(x: ballNode.position.x, y: ballNode.position.y - ballRadius)
        let end = CGPoint(x: start.x, y: start.y - 220)

        physicsWorld.enumerateBodies(alongRayStart: start, end: end) { body, point, _, _ in
            let mask = body.categoryBitMask
            if mask == Category.ground || mask == Category.mover {
                let distance = start.y - point.y
                if distance >= 0, distance < bestDistance {
                    bestDistance = distance
                    bestPoint = point
                }
            }
        }

        guard let hit = bestPoint else {
            shadow.alpha = 0
            return
        }

        let height = max(0, ballNode.position.y - ballRadius - hit.y)
        let scale = max(0.45, 1 - height / 240)
        shadow.position = CGPoint(x: hit.x, y: hit.y + 3)
        shadow.xScale = scale
        shadow.yScale = max(0.5, scale * 0.9)
        shadow.alpha = max(0.05, 0.22 * scale)
    }

    /// Fixed vertical framing for the whole game. On phones the camera zooms
    /// out (scale > 1) so the full 520 pt play height — ground, H4 routes and
    /// their jumps — always fits. Tall screens stay at 1:1 and show more sky.
    /// The camera never pans vertically, so the ground never disappears while
    /// climbing a lift or riding a spring.
    private var gameplayCameraZoom: CGFloat {
        let height = max(1, size.height)
        return max(1.0, 520.0 / height)
    }

    private func gameplayCameraCenterY(zoom: CGFloat) -> CGFloat {
        let visibleHeight = max(1, size.height) * zoom
        let bottom = max(0, 35 - max(0, visibleHeight - 520) * 0.5)
        return bottom + visibleHeight / 2
    }

    private func updateCamera(immediate: Bool, dt: CGFloat = 1.0 / 60.0) {
        guard ballNode != nil else { return }
        let zoom = gameplayCameraZoom
        let halfWidth = size.width * zoom / 2
        let velocityX = ballNode.physicsBody?.velocity.dx ?? 0
        let rushing = yarnRushTimer > 0
        let lookAhead = min(
            rushing ? 72 : 55,
            max(rushing ? -60 : -45, velocityX * (rushing ? 0.16 : 0.12))
        )

        var targetX = ballNode.position.x + lookAhead
        // Near the basket, bias the camera forward so the finish reads before
        // Yumak physically reaches it.
        if let finish = finishCenter {
            let remaining = finish.x - ballNode.position.x
            if remaining > 0, remaining < 520 {
                targetX += min(64, max(0, (520 - remaining) * 0.14))
            }
        }
        // Leave a small piece of the backdrop visible to the left of the start
        // so Yumak's spawn is framed beside the arrow pads, never underneath
        // them. Without this inset the left pad sits directly on top of Yumak
        // at the beginning of every run.
        let minX = max(0, halfWidth - backdropLeftOverscan)
        let maxX = max(minX, worldWidth - halfWidth)
        targetX = min(max(targetX, minX), maxX)

        // Ground framing stays fixed, but the camera gently lifts when Yumak
        // climbs or jumps above the normal 520 pt frame (high routes, springs,
        // daily double jumps). The old hard-locked vertical camera let Yumak
        // leave the top of the screen on those jumps, making him look lost.
        let visibleHeight = max(1, size.height) * zoom
        let baseY = gameplayCameraCenterY(zoom: zoom)
        let velocityY = ballNode.physicsBody?.velocity.dy ?? 0
        let verticalLead = max(0, min(60, velocityY * 0.10))
        let headroom: CGFloat = 72
        let neededY = ballNode.position.y + verticalLead + headroom - visibleHeight / 2
        let targetY = max(baseY, neededY)

        if abs(cameraNode.xScale - zoom) > 0.001 || abs(cameraNode.yScale - zoom) > 0.001 {
            cameraNode.setScale(zoom)
        }
        if immediate {
            cameraNode.position = CGPoint(x: targetX, y: targetY)
        } else {
            let xBlend = CGFloat(1 - exp(-7.2 * Double(dt)))
            cameraNode.position.x += (targetX - cameraNode.position.x) * xBlend
            let rising = targetY > cameraNode.position.y
            let yBlend = CGFloat(1 - exp(-(rising ? 14.0 : 5.5) * Double(dt)))
            cameraNode.position.y += (targetY - cameraNode.position.y) * yBlend
        }

        farParallax?.position.x = cameraNode.position.x * 0.78
        midParallax?.position.x = cameraNode.position.x * 0.45
        // The HUD lives at scene level and cancels the camera's inverse scale
        // and translation: scaling by `zoom` keeps every label and control at
        // its exact screen size, and its centered local coordinates stay valid
        // for touch hit-testing.
        hudLayer.position = cameraNode.position
        if abs(hudLayer.xScale - zoom) > 0.001 || abs(hudLayer.yScale - zoom) > 0.001 {
            hudLayer.setScale(zoom)
        }
    }

    private func updateShake(dt: CGFloat) {
        screenShake = max(0, screenShake - dt * 26)
        guard screenShake > 0.05 else {
            worldLayer.position = .zero
            return
        }
        let phase = CGFloat(elapsed) * 84
        worldLayer.position = CGPoint(
            x: CGFloat(sin(Double(phase))) * screenShake,
            y: CGFloat(cos(Double(phase * 0.73))) * screenShake * 0.65
        )
    }

    // MARK: HUD

    private func vignetteTexture() -> SKTexture {
        let textureSize = CGSize(width: 512, height: 512)
        let renderer = UIGraphicsImageRenderer(size: textureSize)
        let image = renderer.image { context in
            let colors = [
                UIColor.clear.cgColor,
                UIColor.clear.cgColor,
                YumakInk.ink.withAlphaComponent(0.22).cgColor
            ] as CFArray
            let locations: [CGFloat] = [0, 0.52, 1]
            guard let gradient = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: colors,
                locations: locations
            ) else { return }
            let center = CGPoint(x: textureSize.width / 2, y: textureSize.height / 2)
            context.cgContext.drawRadialGradient(
                gradient,
                startCenter: center,
                startRadius: 40,
                endCenter: center,
                endRadius: textureSize.width * 0.72,
                options: []
            )
        }
        return SKTexture(image: image)
    }

    private func setupHUD() {
        hudLayer.removeAllChildren()
        controls.removeAll()

        // No full-screen vignette layer here: even a translucent overlay is a
        // risk to Yumak's readability on bright levels. The backdrops already
        // provide depth, so gameplay stays completely unobstructed.

        let accentTint: UIColor = isDailyMode
            ? YumakInk.gold
            : (extraMode == .chill
                ? YumakInk.mint
                : (extraMode == .speed
                    ? YumakInk.gold
                    : (isTrialLevel
                        ? YumakInk.lavender
                        : (spec.boss != nil ? YumakInk.gold : chapter.accent))))

        let title = SKShapeNode(
            rectOf: CGSize(width: hudTitleWidth, height: hudChipHeight),
            cornerRadius: hudChipHeight / 2
        )
        title.fillColor = YumakInk.ink.withAlphaComponent(0.56)
        title.strokeColor = accentTint.withAlphaComponent(0.46)
        title.lineWidth = 1.1
        title.zPosition = 1
        let titleSheen = SKShapeNode(
            rectOf: CGSize(width: hudTitleWidth - 24, height: 1.1),
            cornerRadius: 0.55
        )
        titleSheen.position = CGPoint(x: 0, y: hudChipHeight / 2 - 7)
        titleSheen.fillColor = YumakInk.white.withAlphaComponent(0.13)
        titleSheen.strokeColor = .clear
        title.addChild(titleSheen)

        let titleText = SKLabelNode(fontNamed: "AvenirNext-Bold")
        titleText.fontSize = 12.0
        titleText.fontColor = YumakInk.white
        titleText.horizontalAlignmentMode = .left
        titleText.verticalAlignmentMode = .center
        titleText.position = CGPoint(x: -hudTitleWidth / 2 + 11, y: 0)
        title.addChild(titleText)
        titleLabel = titleText

        hudLayer.addChild(title)
        titleChip = title

        // Lives sit in a dedicated hero pill at the top centre. The hearts are
        // layered shapes (soft glow + glossy fill + shine) so they read as a
        // crafted focal point instead of a plain status box.
        let livesBar = SKShapeNode(
            rectOf: CGSize(width: hudLivesWidth, height: hudChipHeight),
            cornerRadius: hudChipHeight / 2
        )
        livesBar.fillColor = YumakInk.ink.withAlphaComponent(0.58)
        livesBar.strokeColor = YumakInk.rose.withAlphaComponent(0.42)
        livesBar.lineWidth = 1.1
        livesBar.zPosition = 1
        let livesSheen = SKShapeNode(
            rectOf: CGSize(width: hudLivesWidth - 26, height: 1.1),
            cornerRadius: 0.55
        )
        livesSheen.position = CGPoint(x: 0, y: hudChipHeight / 2 - 7)
        livesSheen.fillColor = YumakInk.white.withAlphaComponent(0.14)
        livesSheen.strokeColor = .clear
        livesBar.addChild(livesSheen)
        let livesGlow = SKShapeNode(
            rectOf: CGSize(width: hudLivesWidth - 6, height: hudChipHeight - 6),
            cornerRadius: (hudChipHeight - 6) / 2
        )
        livesGlow.fillColor = YumakInk.rose.withAlphaComponent(0.10)
        livesGlow.strokeColor = .clear
        livesGlow.zPosition = 0.5
        livesBar.addChild(livesGlow)

        for index in 0..<3 {
            let heartRadius: CGFloat = 10.8
            let heart = SKShapeNode(path: heartPath(radius: heartRadius))
            heart.position = CGPoint(x: -31 + CGFloat(index) * 31, y: 0)
            heart.fillColor = YumakInk.rose
            heart.strokeColor = YumakInk.white.withAlphaComponent(0.94)
            heart.lineWidth = 1.6
            heart.lineJoin = .round
            heart.zPosition = 2

            let glow = SKShapeNode(path: heartPath(radius: heartRadius))
            glow.name = "heart-glow"
            glow.fillColor = YumakInk.rose.withAlphaComponent(0.34)
            glow.strokeColor = .clear
            glow.setScale(1.12)
            glow.zPosition = -1
            glow.alpha = 0.75
            heart.addChild(glow)

            let shine = SKShapeNode(ellipseOf: CGSize(width: 4.4, height: 2.5))
            shine.name = "heart-shine"
            shine.position = CGPoint(x: -4.0, y: 3.6)
            shine.zRotation = -0.48
            shine.fillColor = YumakInk.white.withAlphaComponent(0.76)
            shine.strokeColor = .clear
            shine.zPosition = 1
            shine.alpha = 0.9
            heart.addChild(shine)

            livesBar.addChild(heart)
            heartDots.append(heart)
        }

        hudLayer.addChild(livesBar)
        livesChip = livesBar

        let yarn = SKShapeNode(
            rectOf: CGSize(width: hudYarnWidth, height: hudChipHeight),
            cornerRadius: hudChipHeight / 2
        )
        yarn.fillColor = YumakInk.ink.withAlphaComponent(0.56)
        yarn.strokeColor = YumakInk.white.withAlphaComponent(0.18)
        yarn.lineWidth = 1
        yarn.zPosition = 1
        let yarnSheen = SKShapeNode(
            rectOf: CGSize(width: hudYarnWidth - 24, height: 1.1),
            cornerRadius: 0.55
        )
        yarnSheen.position = CGPoint(x: 0, y: hudChipHeight / 2 - 7)
        yarnSheen.fillColor = YumakInk.white.withAlphaComponent(0.13)
        yarnSheen.strokeColor = .clear
        yarn.addChild(yarnSheen)

        // The HUD icon is the same two-loop yarn skein the player collects in
        // every level, not a round ball.
        let miniYarn = makeYarnSkeinMark(scale: 0.52)
        miniYarn.position = CGPoint(x: -30, y: 0)
        yarn.addChild(miniYarn)

        let yarnTitle = SKLabelNode(fontNamed: "AvenirNext-Bold")
        yarnTitle.text = "Yün"
        yarnTitle.fontSize = 6.6
        yarnTitle.fontColor = YumakInk.white.withAlphaComponent(0.62)
        yarnTitle.horizontalAlignmentMode = .left
        yarnTitle.verticalAlignmentMode = .center
        yarnTitle.position = CGPoint(x: -14, y: 8)
        yarn.addChild(yarnTitle)
        yarnTitleLabel = yarnTitle

        let yarnText = SKLabelNode(fontNamed: "AvenirNext-Bold")
        yarnText.fontSize = 11.6
        yarnText.fontColor = YumakInk.white
        yarnText.horizontalAlignmentMode = .left
        yarnText.verticalAlignmentMode = .center
        yarnText.position = CGPoint(x: -14, y: -6)
        yarn.addChild(yarnText)
        yarnLabel = yarnText

        let ipTag = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        ipTag.text = "İP"
        ipTag.fontSize = 5.6
        ipTag.fontColor = YumakInk.paper.withAlphaComponent(0.58)
        ipTag.horizontalAlignmentMode = .left
        ipTag.verticalAlignmentMode = .center
        ipTag.position = CGPoint(x: 22, y: 8)
        yarn.addChild(ipTag)

        for index in 0..<yarnRushStep {
            let dot = SKShapeNode(circleOfRadius: 2.6)
            dot.position = CGPoint(x: 24 + CGFloat(index) * 9, y: -6)
            dot.fillColor = YumakInk.white.withAlphaComponent(0.18)
            dot.strokeColor = YumakInk.ink.withAlphaComponent(0.24)
            dot.lineWidth = 0.5
            yarn.addChild(dot)
            yarnChargeDots.append(dot)
        }

        hudLayer.addChild(yarn)
        yarnChip = yarn

        let timer = SKShapeNode(
            rectOf: CGSize(width: hudTimerWidth, height: hudChipHeight),
            cornerRadius: hudChipHeight / 2
        )
        timer.fillColor = YumakInk.ink.withAlphaComponent(0.56)
        timer.strokeColor = YumakInk.white.withAlphaComponent(0.18)
        timer.lineWidth = 1
        timer.zPosition = 1
        let timerSheen = SKShapeNode(
            rectOf: CGSize(width: hudTimerWidth - 20, height: 1.1),
            cornerRadius: 0.55
        )
        timerSheen.position = CGPoint(x: 0, y: hudChipHeight / 2 - 7)
        timerSheen.fillColor = YumakInk.white.withAlphaComponent(0.13)
        timerSheen.strokeColor = .clear
        timer.addChild(timerSheen)

        let clock = SKShapeNode(circleOfRadius: 6.4)
        clock.position = CGPoint(x: -18.5, y: 0)
        clock.fillColor = .clear
        clock.strokeColor = YumakInk.paper.withAlphaComponent(0.72)
        clock.lineWidth = 1.1
        timer.addChild(clock)

        let clockPath = CGMutablePath()
        clockPath.move(to: CGPoint(x: -18.5, y: 0))
        clockPath.addLine(to: CGPoint(x: -18.5, y: 3.2))
        clockPath.move(to: CGPoint(x: -18.5, y: 0))
        clockPath.addLine(to: CGPoint(x: -16.2, y: -1.4))
        let hands = SKShapeNode(path: clockPath)
        hands.strokeColor = YumakInk.paper.withAlphaComponent(0.86)
        hands.lineWidth = 0.95
        hands.lineCap = .round
        hands.fillColor = .clear
        timer.addChild(hands)

        let timerText = SKLabelNode(fontNamed: "AvenirNext-Bold")
        timerText.text = "0:00"
        timerText.fontSize = 11.4
        timerText.fontColor = YumakInk.white
        timerText.horizontalAlignmentMode = .left
        timerText.verticalAlignmentMode = .center
        timerText.position = CGPoint(x: -7.5, y: 0)
        timer.addChild(timerText)
        timerLabel = timerText

        hudLayer.addChild(timer)
        timerChip = timer

        let hint = SKShapeNode(rectOf: CGSize(width: 320, height: 28), cornerRadius: 14)
        hint.fillColor = YumakInk.white.withAlphaComponent(0.78)
        hint.strokeColor = YumakInk.teal.withAlphaComponent(0.12)
        hint.lineWidth = 1
        hint.zPosition = 1
        let hintText = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
        hintText.fontSize = 10.5
        hintText.fontColor = YumakInk.ink.withAlphaComponent(0.78)
        hintText.verticalAlignmentMode = .center
        hint.addChild(hintText)
        hintLabel = hintText
        hudLayer.addChild(hint)
        hintChip = hint

        let toast = SKShapeNode(rectOf: CGSize(width: 236, height: 28), cornerRadius: 14)
        toast.fillColor = YumakInk.ink.withAlphaComponent(0.72)
        toast.strokeColor = YumakInk.white.withAlphaComponent(0.16)
        toast.lineWidth = 1
        toast.zPosition = 2
        toast.alpha = 0
        let toastText = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
        toastText.fontSize = 10.5
        toastText.fontColor = YumakInk.white
        toastText.verticalAlignmentMode = .center
        toast.addChild(toastText)
        toastLabel = toastText
        hudLayer.addChild(toast)
        toastChip = toast

        let skip = SKShapeNode(rectOf: CGSize(width: 64, height: 28), cornerRadius: 14)
        skip.name = "control.skipTutorial"
        skip.fillColor = YumakInk.ink.withAlphaComponent(0.22)
        skip.strokeColor = YumakInk.white.withAlphaComponent(0.35)
        skip.lineWidth = 1
        skip.zPosition = 2
        skip.alpha = 0
        let skipLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
        skipLabel.text = "Atla"
        skipLabel.fontSize = 10
        skipLabel.fontColor = YumakInk.white
        skipLabel.verticalAlignmentMode = .center
        skip.addChild(skipLabel)
        controls["control.skipTutorial"] = skip
        hudLayer.addChild(skip)
        tutorialSkip = skip
    }

    private func updateTimerHUD() {
        let text: String
        if isChillMode {
            text = "Sakin"
        } else {
            text = missionTimeText(elapsed)
        }
        if timerLabel?.text != text {
            timerLabel?.text = text
        }
    }

    private func missionTimeText(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds))
        return String(format: "%d:%02d", total / 60, total % 60)
    }

    private func makeHUDButton(name: String, glyph: String) {
        let node = SKShapeNode(circleOfRadius: 18)
        node.name = name
        node.fillColor = YumakInk.ink.withAlphaComponent(0.62)
        node.strokeColor = YumakInk.paper.withAlphaComponent(0.82)
        node.lineWidth = 1.4
        node.zPosition = 80

        let shadow = SKShapeNode(circleOfRadius: 21)
        shadow.fillColor = YumakInk.ink.withAlphaComponent(0.18)
        shadow.strokeColor = .clear
        shadow.zPosition = -1
        node.addChild(shadow)

        let label = SKLabelNode(fontNamed: "AvenirNext-Bold")
        label.text = glyph
        label.fontSize = 13
        label.fontColor = YumakInk.paper
        label.verticalAlignmentMode = .center
        node.addChild(label)
        controls[name] = node
        hudLayer.addChild(node)
    }

    private func makePad(name: String, glyph: String, tint: UIColor, isJump: Bool) {
        let node = SKShapeNode(circleOfRadius: 42)
        node.name = name
        node.zPosition = 80
        node.fillColor = isJump
            ? tint.withAlphaComponent(0.94)
            : YumakInk.ink.withAlphaComponent(0.66)
        node.strokeColor = isJump
            ? YumakInk.paper.withAlphaComponent(0.92)
            : YumakInk.paper.withAlphaComponent(0.78)
        node.lineWidth = isJump ? 2.6 : 2.0

        let shadow = SKShapeNode(circleOfRadius: 46)
        shadow.fillColor = YumakInk.ink.withAlphaComponent(0.24)
        shadow.strokeColor = .clear
        shadow.zPosition = -2
        node.addChild(shadow)

        let ring = SKShapeNode(circleOfRadius: 34)
        ring.fillColor = .clear
        ring.strokeColor = isJump
            ? YumakInk.ink.withAlphaComponent(0.34)
            : YumakInk.gold.withAlphaComponent(0.52)
        ring.lineWidth = 1.2
        ring.zPosition = 0.5
        node.addChild(ring)

        let label = SKLabelNode(fontNamed: "AvenirNext-Bold")
        label.text = glyph
        label.fontSize = isJump ? 32 : 38
        label.fontColor = isJump ? YumakInk.ink : YumakInk.paper
        label.verticalAlignmentMode = .center
        label.position = CGPoint(x: 0, y: isJump ? 2 : 1)
        label.zPosition = 1
        node.addChild(label)

        if isJump {
            let small = SKLabelNode(fontNamed: "AvenirNext-Bold")
            small.text = "ZIPLA"
            small.fontSize = 7.6
            small.fontColor = YumakInk.ink.withAlphaComponent(0.70)
            small.verticalAlignmentMode = .center
            small.position = CGPoint(x: 0, y: -24)
            small.zPosition = 1
            node.addChild(small)
        }

        controls[name] = node
        hudLayer.addChild(node)
    }

    private func layoutHUD() {
        let viewSize = view?.bounds.size ?? .zero
        let width = max(1, size.width > 1 ? size.width : viewSize.width)
        let height = max(1, size.height > 1 ? size.height : viewSize.height)
        let topY = height / 2 - 52 - safeInsets.top

        // One crisp top shelf with generous breathing room: level name left,
        // hearts dead-centre, compact yarn + timer beside a 52 pt pause button
        // on the same centreline. Very narrow screens gently shrink the side
        // chips so nothing ever crowds the hearts.
        let narrowShelf = width < 620
        let titleScale: CGFloat = narrowShelf ? 0.88 : 1
        let statScale: CGFloat = narrowShelf ? 0.84 : 1
        let titleWidth = hudTitleWidth * titleScale
        let yarnWidth = hudYarnWidth * statScale
        let timerWidth = hudTimerWidth * statScale
        let statGap = hudChipGap * statScale

        let titleLeft = -width / 2 + (narrowShelf ? 12 : 16) + safeInsets.left
        titleChip?.setScale(titleScale)
        titleChip?.position = CGPoint(x: titleLeft + titleWidth / 2, y: topY)
        livesChip?.position = CGPoint(x: 0, y: topY)

        let pauseLeftEdge = width / 2 - (12 + 52) - safeInsets.right
        let statsRightEdge = pauseLeftEdge - (narrowShelf ? 8 : 12)
        let statsWidth = yarnWidth + statGap + timerWidth
        let preferredStatsLeft = statsRightEdge - statsWidth
        let statsLeft = min(
            max(preferredStatsLeft, hudLivesWidth / 2 + 8),
            pauseLeftEdge - 4 - statsWidth
        )
        yarnChip?.setScale(statScale)
        yarnChip?.position = CGPoint(
            x: statsLeft + yarnWidth / 2,
            y: topY
        )
        timerChip?.setScale(statScale)
        timerChip?.position = CGPoint(
            x: statsLeft + yarnWidth + statGap + timerWidth / 2,
            y: topY
        )
        controls["control.exit"]?.position = CGPoint(x: width / 2 - 22 - safeInsets.right, y: topY)
        controls["control.restart"]?.position = CGPoint(x: width / 2 - 65 - safeInsets.right, y: topY)
        controls["control.pause"]?.position = CGPoint(x: width / 2 - 108 - safeInsets.right, y: topY)
        hintChip?.position = CGPoint(x: 0, y: topY - 42)
        toastChip?.position = CGPoint(
            x: width < 620 ? -width / 2 + 16 + safeInsets.left + 118 : 0,
            y: topY - 74
        )
        chaseChip?.position = CGPoint(x: 0, y: -height / 2 + 25 + safeInsets.bottom * 0.5)
        // Keep the skip chip clear of the SwiftUI pause button and top shelf.
        tutorialSkip?.position = CGPoint(
            x: width / 2 - 52 - safeInsets.right,
            y: topY - 74
        )

        let bottomY = -height / 2 + 56 + min(28, safeInsets.bottom * 0.5)
        let leftInset: CGFloat = 88
        let rightInset: CGFloat = 192
        if leftHanded {
            controls["control.left"]?.position = CGPoint(x: width / 2 - rightInset - safeInsets.right, y: bottomY)
            controls["control.right"]?.position = CGPoint(x: width / 2 - leftInset - safeInsets.right, y: bottomY)
            controls["control.jump"]?.position = CGPoint(x: -width / 2 + leftInset + safeInsets.left, y: bottomY)
        } else {
            controls["control.left"]?.position = CGPoint(x: -width / 2 + leftInset + safeInsets.left, y: bottomY)
            controls["control.right"]?.position = CGPoint(x: -width / 2 + rightInset + safeInsets.left, y: bottomY)
            controls["control.jump"]?.position = CGPoint(x: width / 2 - leftInset - safeInsets.right, y: bottomY)
        }
        for name in ["control.left", "control.right", "control.jump"] {
            controls[name]?.setScale(padScale)
            controls[name]?.alpha = 1
            controls[name]?.isHidden = false
        }
        for name in ["control.exit", "control.restart", "control.pause"] {
            controls[name]?.alpha = 1
            controls[name]?.isHidden = false
        }
        hudLayer.isHidden = false
        hudLayer.alpha = 1
    }

    private func scheduleHUDReflow() {
        for delay in [0.03, 0.25] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                guard let self = self else { return }
                self.safeInsets = self.view?.window?.safeAreaInsets ?? self.view?.safeAreaInsets ?? .zero
                self.layoutHUD()
            }
        }
    }

    private func updateHUD() {
        let titleText: String
        if isDailyMode {
            titleText = "Günün Oyunu • \(spec.name)"
        } else if let extra = extraMode {
            titleText = "\(extra.title) • \(spec.name)"
        } else {
            titleText = (isTrialLevel ? "✦  " : "") + String(format: "%02d", levelIndex + 1) + "  " + spec.name
        }
        titleLabel?.text = titleText
        // Long level names scale down instead of clipping inside the compact
        // title chip, leaving room for the centred hearts and right-hand stats.
        if titleText.count > 31 {
            titleLabel?.fontSize = 8.8
        } else if titleText.count > 26 {
            titleLabel?.fontSize = 9.6
        } else if titleText.count > 22 {
            titleLabel?.fontSize = 10.6
        } else if titleText.count > 17 {
            titleLabel?.fontSize = 11.4
        } else {
            titleLabel?.fontSize = 12.0
        }
        yarnLabel?.text = "\(collectedYarn)/\(totalYarn)"
        yarnLabel?.fontColor = collectedYarn >= totalYarn ? YumakInk.gold : YumakInk.white

        let rushing = yarnRushTimer > 0
        yarnTitleLabel?.text = rushing ? "İp Gücü" : "Yün"
        yarnTitleLabel?.fontColor = rushing
            ? YumakInk.mint
            : YumakInk.white.withAlphaComponent(0.60)
        yarnChip?.strokeColor = rushing
            ? YumakInk.mint.withAlphaComponent(0.72)
            : YumakInk.white.withAlphaComponent(0.15)

        let yarnCharge = yarnRushTimer > 0 ? yarnRushStep : collectedYarn % yarnRushStep
        for (index, dot) in yarnChargeDots.enumerated() {
            dot.fillColor = index < yarnCharge
                ? (rushing ? YumakInk.gold : YumakInk.mint)
                : YumakInk.white.withAlphaComponent(0.18)
            dot.alpha = index < yarnCharge ? 1 : 0.72
        }

        let gaugeVisible = rushing || yarnCharge > 0
        rushGauge?.alpha = gaugeVisible ? 1 : 0
        for (index, segment) in rushGaugeSegments.enumerated() {
            let lit = index < yarnCharge
            segment.fillColor = lit
                ? (rushing ? YumakInk.gold : YumakInk.mint)
                : YumakInk.white.withAlphaComponent(0.18)
        }
        rushGaugeLabel?.text = rushing ? "İp Gücü" : "Güç \(yarnCharge)/\(yarnRushStep)"
        rushGaugeLabel?.fontColor = rushing
            ? YumakInk.gold
            : YumakInk.paper.withAlphaComponent(0.78)

        let filled = max(0, min(lives, heartDots.count))
        for (index, dot) in heartDots.enumerated() {
            let alive = index < filled
            dot.fillColor = alive
                ? YumakInk.rose
                : YumakInk.ink.withAlphaComponent(0.34)
            dot.strokeColor = alive
                ? YumakInk.white.withAlphaComponent(0.90)
                : YumakInk.white.withAlphaComponent(0.38)
            dot.alpha = 1.0
            dot.childNode(withName: "heart-glow")?.alpha = alive ? 0.78 : 0
            dot.childNode(withName: "heart-shine")?.alpha = alive ? 0.90 : 0.20
        }

        updateTimerHUD()
    }

    // MARK: İp fırtınası chase

    private func setupChase() {
        guard spec.chase else { return }

        let danger = SKShapeNode(rectOf: CGSize(width: size.width + 24, height: size.height + 24))
        danger.position = .zero
        danger.fillColor = .clear
        danger.strokeColor = YumakInk.rose
        danger.lineWidth = 11
        danger.zPosition = 4
        danger.alpha = 0
        hudLayer.addChild(danger)
        chaseDanger = danger

        let chip = SKShapeNode(rectOf: CGSize(width: 186, height: 28), cornerRadius: 14)
        chip.fillColor = YumakInk.ink.withAlphaComponent(0.64)
        chip.strokeColor = YumakInk.lavender.withAlphaComponent(0.55)
        chip.lineWidth = 1
        chip.zPosition = 5
        chip.alpha = 0

        let label = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        label.text = "İP FIRTINASI"
        label.fontSize = 7.5
        label.fontColor = YumakInk.paper
        label.horizontalAlignmentMode = .left
        label.verticalAlignmentMode = .center
        label.position = CGPoint(x: -78, y: 0)
        chip.addChild(label)

        let track = SKShapeNode(rectOf: CGSize(width: 86, height: 6), cornerRadius: 3)
        track.position = CGPoint(x: 29, y: 0)
        track.fillColor = YumakInk.white.withAlphaComponent(0.16)
        track.strokeColor = .clear
        chip.addChild(track)

        let fill = SKShapeNode(rectOf: CGSize(width: 86, height: 6), cornerRadius: 3)
        fill.position = track.position
        fill.fillColor = YumakInk.lavender
        fill.strokeColor = .clear
        fill.xScale = 1
        chip.addChild(fill)
        chaseMeterFill = fill

        hudLayer.addChild(chip)
        chaseChip = chip

        let storm = threadStormNode()
        storm.setScale(0.72)
        storm.position = CGPoint(x: spawnPoint.x - 360, y: spawnPoint.y - ballRadius + 1)
        storm.zPosition = 26

        let tag = SKNode()
        tag.name = "storm-tag"
        tag.zPosition = 6
        tag.position = CGPoint(x: 0, y: 205)
        let tagBg = SKShapeNode(rectOf: CGSize(width: 116, height: 24), cornerRadius: 12)
        tagBg.fillColor = YumakInk.ink.withAlphaComponent(0.76)
        tagBg.strokeColor = YumakInk.lavender.withAlphaComponent(0.72)
        tagBg.lineWidth = 1.2
        tag.addChild(tagBg)
        let tagLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        tagLabel.text = "İP FIRTINASI"
        tagLabel.fontSize = 11.5
        tagLabel.fontColor = YumakInk.paper
        tagLabel.horizontalAlignmentMode = .center
        tagLabel.verticalAlignmentMode = .center
        tag.addChild(tagLabel)
        let tagPointer = SKShapeNode()
        let pointerPath = CGMutablePath()
        pointerPath.move(to: CGPoint(x: -6, y: -12))
        pointerPath.addLine(to: CGPoint(x: 6, y: -12))
        pointerPath.addLine(to: CGPoint(x: 0, y: -21))
        pointerPath.closeSubpath()
        tagPointer.path = pointerPath
        tagPointer.fillColor = YumakInk.lavender.withAlphaComponent(0.72)
        tagPointer.strokeColor = .clear
        tag.addChild(tagPointer)
        tag.run(.repeatForever(.sequence([
            .moveBy(x: 0, y: 4, duration: 0.65),
            .moveBy(x: 0, y: -4, duration: 0.65)
        ])))
        storm.addChild(tag)

        worldLayer.addChild(storm)
        chaseNode = storm

        chaseActive = false
        chaseStarted = true
        chaseStartDelay = 2.0
        chasePulseTimer = 0
        chasePhase = 0
        chaseSurgeTimer = 6.3
        chaseWasCaught = false
    }

    private func updateChase(_ dt: CGFloat) {
        guard let storm = chaseNode, let ball = ballNode else { return }
        guard !didComplete, !didFail, !finaleStarted, deadTimer <= 0 else { return }

        if !chaseActive {
            chaseStartDelay = max(0, chaseStartDelay - dt)
            storm.position.y = ball.position.y - ballRadius + 1
            if chaseStartDelay == 0 {
                chaseActive = true
                chaseChip?.alpha = 1
                showToast("Fırtına soldan geliyor! Sağa koş!")
                lightHaptic(0.7)
                YumakAudio.shared.play("knit")
            }
            return
        }

        chasePhase += dt
        chaseSurgeTimer = max(0, chaseSurgeTimer - dt)
        if chaseSurgeTimer == 0 {
            chaseSurgeTimer = 7.0
            spawnStormSurge(at: storm.position)
            screenShake = max(screenShake, 3.4)
            lightHaptic(0.5)
            YumakAudio.shared.play("knit")
        }
        var gap = ball.position.x - storm.position.x
        if gap > 850 {
            storm.position.x = ball.position.x - 620
            gap = 620
        } else if gap < -30 {
            storm.position.x = max(0, ball.position.x - 150)
            gap = ball.position.x - storm.position.x
        }

        let playerSpeed = abs(ball.physicsBody?.velocity.dx ?? 0)
        let pressure = max(0, 360 - playerSpeed)
        let surge: CGFloat = chaseSurgeTimer > 6.35 ? 1.65 : 1.0
        let chaseSpeed = (225 + pressure * 0.82) * surge
        if gap > 54 {
            storm.position.x += min(gap - 44, chaseSpeed * dt)
        }

        let targetY = ball.position.y - ballRadius + 1
        storm.position.y += (targetY - storm.position.y) * min(1, dt * 7.5)
        storm.zRotation = sin(chasePhase * 3.0) * 0.012
        storm.yScale = 0.72 + sin(chasePhase * 2.4) * 0.012

        let danger = min(1, max(0, (380 - gap) / 310))
        chaseDanger?.alpha = danger * 0.88
        chaseMeterFill?.xScale = max(0.04, 1 - danger)
        chaseChip?.alpha = 1

        chasePulseTimer = max(0, chasePulseTimer - dt)
        if danger > 0.55, chasePulseTimer == 0 {
            chasePulseTimer = 0.52
            lightHaptic(0.38)
            screenShake = max(screenShake, 1.2 + danger * 2.2)
        }

        if gap < 44, deadTimer <= 0, invulnerableTimer <= 0 {
            chaseWasCaught = true
            die()
        }
    }

    private func spawnStormSurge(at position: CGPoint) {
        let ring = SKShapeNode(circleOfRadius: 44)
        ring.position = position
        ring.fillColor = .clear
        ring.strokeColor = YumakInk.lavender.withAlphaComponent(0.75)
        ring.lineWidth = 4
        ring.zPosition = 25
        ring.run(.sequence([
            .group([
                .scale(to: 2.9, duration: 0.52),
                .fadeOut(withDuration: 0.55)
            ]),
            .removeFromParent()
        ]))
        worldLayer.addChild(ring)

        let tints = [YumakInk.lavender, YumakInk.gold, YumakInk.paper]
        for index in 0..<7 {
            let fleck = SKShapeNode(circleOfRadius: CGFloat(3 + index % 3))
            fleck.position = position
            fleck.fillColor = tints[index % tints.count].withAlphaComponent(0.9)
            fleck.strokeColor = YumakInk.ink.withAlphaComponent(0.35)
            fleck.lineWidth = 0.8
            fleck.zPosition = 25
            let angle = CGFloat(index) * .pi * 2 / 7
            fleck.run(.sequence([
                .group([
                    .moveBy(x: cos(angle) * 96, y: sin(angle) * 96, duration: 0.45),
                    .fadeOut(withDuration: 0.45)
                ]),
                .removeFromParent()
            ]))
            worldLayer.addChild(fleck)
        }
    }

    private func resetChaseAfterRespawn() {
        guard chaseNode != nil else { return }
        chaseActive = false
        chaseStartDelay = 1.8
        chasePulseTimer = 0
        chaseSurgeTimer = 6.3
        chaseChip?.alpha = 0
        chaseDanger?.alpha = 0
        chaseNode?.position = CGPoint(x: respawnPoint.x - 360, y: respawnPoint.y - ballRadius + 1)
    }

    private func stopChase() {
        chaseActive = false
        chaseNode?.removeFromParent()
        chaseNode = nil
        chaseChip?.alpha = 0
        chaseDanger?.alpha = 0
    }

    // MARK: Finale

    private func beginFinale() {
        guard !finaleStarted, !didComplete, !didFail else { return }
        finaleStarted = true
        clearSwing()
        stopChase()
        ballNode.physicsBody?.velocity = .zero
        ballNode.physicsBody?.isDynamic = false
        updateHUD()

        hintChip?.removeAllActions()
        hintChip?.run(.fadeOut(withDuration: 0.2))

        let panel = SKShapeNode(rectOf: CGSize(width: min(size.width - 36, 440), height: 128), cornerRadius: 28)
        panel.name = "finale-panel"
        panel.position = CGPoint(x: 0, y: 30)
        panel.fillColor = YumakInk.ink.withAlphaComponent(0.84)
        panel.strokeColor = YumakInk.gold.withAlphaComponent(0.62)
        panel.lineWidth = 1.4
        panel.zPosition = 40
        panel.alpha = 0
        panel.setScale(0.94)
        hudLayer.addChild(panel)
        panel.run(.group([.fadeIn(withDuration: 0.28), .scale(to: 1.0, duration: 0.28)]))

        let kicker = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        kicker.text = "SON İLMEK  •  50 BÖLÜM"
        kicker.fontSize = 8
        kicker.fontColor = YumakInk.gold
        kicker.horizontalAlignmentMode = .center
        kicker.verticalAlignmentMode = .center
        kicker.position = CGPoint(x: 0, y: 38)
        panel.addChild(kicker)

        let title = SKLabelNode(fontNamed: "AvenirNext-Bold")
        title.text = "Atkıyı tamamla"
        title.fontSize = 18
        title.fontColor = YumakInk.paper
        title.horizontalAlignmentMode = .center
        title.verticalAlignmentMode = .center
        title.position = CGPoint(x: 0, y: 13)
        panel.addChild(title)

        let body = SKLabelNode(fontNamed: "AvenirNext-Medium")
        body.text = "Beş dünyanın iplikleri hazır. Son ilmeği sen bağla."
        body.fontSize = 8.2
        body.fontColor = YumakInk.paper.withAlphaComponent(0.68)
        body.horizontalAlignmentMode = .center
        body.verticalAlignmentMode = .center
        body.position = CGPoint(x: 0, y: -10)
        panel.addChild(body)

        let button = SKShapeNode(rectOf: CGSize(width: 196, height: 42), cornerRadius: 21)
        button.name = "control.finaleTie"
        button.position = CGPoint(x: 0, y: -62)
        button.fillColor = YumakInk.gold
        button.strokeColor = YumakInk.paper.withAlphaComponent(0.72)
        button.lineWidth = 1.2
        button.zPosition = 42
        let buttonLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        buttonLabel.text = "SON İLMEĞİ BAĞLA"
        buttonLabel.fontSize = 10
        buttonLabel.fontColor = YumakInk.ink
        buttonLabel.verticalAlignmentMode = .center
        button.addChild(buttonLabel)
        hudLayer.addChild(button)
        controls["control.finaleTie"] = button
        finaleButton = button

        spawnBurst(
            at: ballNode.position,
            colors: [YumakInk.gold, YumakInk.rose, YumakInk.mint, YumakInk.paper],
            count: 22,
            power: 210,
            size: 4.5
        )
        lightHaptic(0.8)
        YumakAudio.shared.play("knit")
    }

    private func completeFinale() {
        guard finaleStarted, !didComplete else { return }
        controls.removeValue(forKey: "control.finaleTie")
        finaleButton?.removeFromParent()
        finaleButton = nil
        hudLayer.childNode(withName: "finale-panel")?.removeFromParent()
        didComplete = true
        pendingComplete = true
        completionDelay = 2.4
        hintChip?.alpha = 0
        if let goalArt = worldLayer.childNode(withName: "goal")?.childNode(withName: "goal-art") {
            goalArt.childNode(withName: "goal-mirmir")?.removeFromParent()
            let cat = mirmirGoalNode(includeCushion: true, celebrating: true, wearsScarf: true)
            goalArt.addChild(cat)
        }
        showToast("Atkı iki kalbi bağladı")
        successHaptic()
        YumakAudio.shared.play("win")

        for index in 0..<12 {
            let heart = SKLabelNode(fontNamed: "AvenirNext-Bold")
            heart.text = index % 3 == 0 ? "♥" : "✦"
            heart.fontSize = 11 + CGFloat(index % 3) * 2
            heart.fontColor = index % 2 == 0 ? YumakInk.rose : YumakInk.gold
            heart.position = CGPoint(
                x: ballNode.position.x + CGFloat.random(in: -48...48),
                y: ballNode.position.y + CGFloat.random(in: 18...70)
            )
            heart.zPosition = 75
            worldLayer.addChild(heart)
            heart.run(.sequence([
                .wait(forDuration: Double(index) * 0.05),
                .group([
                    .moveBy(x: CGFloat.random(in: -24...24), y: 74, duration: 1.05),
                    .fadeOut(withDuration: 1.05)
                ]),
                .removeFromParent()
            ]))
        }

        if let center = finishCenter, let goalArt = worldLayer.childNode(withName: "goal")?.childNode(withName: "goal-art") {
            let line = SKShapeNode()
            let path = CGMutablePath()
            path.move(to: ballNode.position)
            path.addCurve(
                to: center,
                control1: CGPoint(x: ballNode.position.x + 28, y: ballNode.position.y + 90),
                control2: CGPoint(x: center.x - 28, y: center.y + 90)
            )
            line.path = path
            line.strokeColor = YumakInk.scarfPurple.withAlphaComponent(0.9)
            line.lineWidth = 5
            line.lineCap = .round
            line.fillColor = .clear
            line.zPosition = 60
            worldLayer.addChild(line)
            line.alpha = 0
            line.run(.sequence([
                .fadeIn(withDuration: 0.4),
                .wait(forDuration: 1.4),
                .fadeOut(withDuration: 0.6),
                .removeFromParent()
            ]))
            goalArt.run(.sequence([
                .scale(to: 1.16, duration: 0.22),
                .scale(to: 1.0, duration: 0.22)
            ]))
        }

        showCompletionChip()
    }

    private func showLevelIntro() {
        let width: CGFloat = 360
        let height: CGFloat = 120
        let variant = visualLevelIndex % 8
        let specialTint: UIColor = isDailyMode
            ? YumakInk.gold
            : (extraMode == .chill
                ? YumakInk.mint
                : (extraMode == .speed
                    ? YumakInk.gold
                    : (spec.boss != nil
                        ? YumakInk.gold
                        : (isTrialLevel ? YumakInk.lavender : (spec.glide ? YumakInk.mint : levelTint)))))
        let card = SKNode()
        // Keep the card above the spawn point so it never hides Yumak while
        // the player reads the level name.
        card.position = CGPoint(x: variant % 2 == 0 ? -20 : 20, y: 58)
        card.zPosition = 70
        card.alpha = 0
        card.setScale(0.94)

        let bg = SKShapeNode(rectOf: CGSize(width: width, height: height), cornerRadius: 26)
        bg.fillColor = YumakInk.ink.withAlphaComponent(isTrialLevel ? 0.84 : 0.78)
        bg.strokeColor = specialTint.withAlphaComponent(0.58)
        bg.lineWidth = 1.6
        card.addChild(bg)

        if isTrialLevel || spec.boss != nil || spec.glide || isDailyMode || extraMode != nil {
            let ribbon = SKShapeNode(rectOf: CGSize(width: width - 26, height: 3), cornerRadius: 1.5)
            ribbon.position = CGPoint(x: 0, y: height / 2 - 8)
            ribbon.fillColor = specialTint.withAlphaComponent(0.82)
            ribbon.strokeColor = .clear
            card.addChild(ribbon)
        }

        let emblem = levelIntroMiniMap(tint: specialTint)
        emblem.position = CGPoint(x: -width / 2 + 28, y: 0)
        card.addChild(emblem)

        let eyebrow = SKLabelNode(fontNamed: "AvenirNext-Bold")
        let trialTag = isTrialLevel ? "  •  Ustalık turu" : ""
        let dailyTag = isDailyMode ? "Günün Oyunu  •  " : ""
        let extraTag = extraMode.map { "\($0.title)  •  " } ?? ""
        let glideTag = spec.glide ? "  •  Paraşüt" : ""
        let levelTag = isDailyMode || extraMode != nil
            ? ""
            : "Bölüm \(String(format: "%02d", levelIndex + 1))  •  "
        eyebrow.text = "\(dailyTag)\(extraTag)\(levelTag)\(chapter.title)\(bossKind == nil ? "" : "  •  Dev engel")\(trialTag)\(glideTag)"
        eyebrow.fontSize = 9.5
        eyebrow.fontColor = specialTint.withAlphaComponent(0.95)
        eyebrow.horizontalAlignmentMode = .left
        eyebrow.verticalAlignmentMode = .center
        eyebrow.position = CGPoint(x: -width / 2 + 48, y: 37)
        card.addChild(eyebrow)

        let title = SKLabelNode(fontNamed: "Georgia-Bold")
        title.text = spec.name
        title.fontSize = spec.name.count > 16 ? 19 : 23
        title.fontColor = YumakInk.paper
        title.horizontalAlignmentMode = .left
        title.verticalAlignmentMode = .center
        title.position = CGPoint(x: -width / 2 + 46, y: 12)
        card.addChild(title)

        let subtitle = SKLabelNode(fontNamed: "AvenirNext-Medium")
        if isDailyMode {
            let dream = dreamModifier
            subtitle.text = "\(dream?.title ?? "Günün hedefi") • \(dream?.detail ?? "Tek kişilik günlük hedef")"
        } else if let extra = extraMode {
            subtitle.text = extra == .chill
                ? "Sakin tur • tuzaklar zararsız, kendi hızında oyna"
                : "Hızlı tur • hedef \(Int(levelSpeedTarget)) sn • zamana karşı bitir"
        } else if isTrialLevel {
            if spec.glide, spec.hasSwing {
                subtitle.text = "Tek kişilik ustalık turu • salıncak + paraşüt"
            } else if spec.glide {
                subtitle.text = "Tek kişilik ustalık turu • havada ZIPLA"
            } else {
                subtitle.text = "Tek kişilik zorlu tur • 3 can • taç kazan"
            }
        } else if let boss = bossKind {
            subtitle.text = boss.subtitle
        } else if levelIndex == 3 {
            subtitle.text = "Dönen makaslara dikkat • zıplayarak geç"
        } else if spec.glide {
            subtitle.text = spec.hasSwing
                ? "\(chapter.tagline) • salıncak + paraşüt • havada ZIPLA"
                : "\(chapter.tagline) • havada ZIPLA'ya bas • paraşüt"
        } else if let dream = dreamModifier {
            subtitle.text = "\(dream.title) • \(dream.detail)"
        } else {
            subtitle.text = "\(chapter.tagline) • \(levelHook)"
        }
        subtitle.fontSize = 9.5
        subtitle.fontColor = YumakInk.paper.withAlphaComponent(0.72)
        subtitle.horizontalAlignmentMode = .left
        subtitle.verticalAlignmentMode = .center
        subtitle.position = CGPoint(x: -width / 2 + 46, y: -11)
        card.addChild(subtitle)

        let objectives: [String]
        if isBossLevel {
            objectives = ["1 • 3 mekanizma", "2 • Tüm yün VEYA 0 düşme", "3 • Tüm yün VE 0 düşme"]
        } else if isFinalLevel {
            objectives = ["1 • Atkıyı tamamla", "2 • Tüm yün VEYA 0 düşme", "3 • Tüm yün VE 0 düşme"]
        } else {
            objectives = ["1 • Sepete ulaş", "2 • Tüm yün VEYA 0 düşme", "3 • Tüm yün VE 0 düşme"]
        }
        let pillWidth: CGFloat = 112
        for (index, text) in objectives.enumerated() {
            let pill = SKShapeNode(rectOf: CGSize(width: pillWidth, height: 20), cornerRadius: 10)
            pill.position = CGPoint(x: CGFloat(index - 1) * (pillWidth + 5), y: -41)
            pill.fillColor = YumakInk.paper.withAlphaComponent(index == 0 ? 0.13 : 0.07)
            pill.strokeColor = (index == 0 ? specialTint : YumakInk.paper)
                .withAlphaComponent(index == 0 ? 0.42 : 0.14)
            pill.lineWidth = 0.8
            card.addChild(pill)

            let label = SKLabelNode(fontNamed: "AvenirNext-Bold")
            label.text = text
            label.fontSize = text.count > 16 ? 8.2 : 9.0
            label.fontColor = index == 0
                ? specialTint.withAlphaComponent(0.95)
                : YumakInk.paper.withAlphaComponent(0.62)
            label.horizontalAlignmentMode = .center
            label.verticalAlignmentMode = .center
            label.position = CGPoint(x: 0, y: 0)
            pill.addChild(label)
        }

        hudLayer.addChild(card)
        card.run(.sequence([
            .group([
                .fadeIn(withDuration: 0.25),
                .scale(to: 1.0, duration: 0.25),
                .move(to: CGPoint(x: 0, y: 58), duration: 0.28)
            ]),
            .wait(forDuration: 1.25),
            .group([.fadeOut(withDuration: 0.35), .moveBy(x: 0, y: 8, duration: 0.35)]),
            .removeFromParent()
        ]))
    }

    private func levelIntroMiniMap(tint: UIColor) -> SKNode {
        let node = SKNode()
        node.zPosition = 2

        let mapWidth: CGFloat = 28
        let mapHeight: CGFloat = 30
        let rows = spec.rows
        let sourceWidth = max(1, rows.map(\.count).max() ?? 1)
        let sourceHeight = max(1, rows.count)
        let cellWidth = mapWidth / CGFloat(sourceWidth)
        let cellHeight = mapHeight / CGFloat(sourceHeight)

        let frame = SKShapeNode(
            rectOf: CGSize(width: mapWidth + 5, height: mapHeight + 5),
            cornerRadius: 6
        )
        frame.fillColor = YumakInk.paper.withAlphaComponent(0.07)
        frame.strokeColor = tint.withAlphaComponent(0.52)
        frame.lineWidth = 0.9
        node.addChild(frame)

        for (rowIndex, row) in rows.enumerated() {
            for (columnIndex, character) in row.enumerated() {
                guard character == "#" || character == "=" else { continue }
                let cell = SKShapeNode(
                    rectOf: CGSize(
                        width: max(0.7, cellWidth - 0.15),
                        height: max(0.7, cellHeight - 0.15)
                    ),
                    cornerRadius: 0.2
                )
                cell.position = CGPoint(
                    x: -mapWidth / 2 + (CGFloat(columnIndex) + 0.5) * cellWidth,
                    y: mapHeight / 2 - (CGFloat(rowIndex) + 0.5) * cellHeight
                )
                cell.fillColor = character == "#"
                    ? tint.withAlphaComponent(0.70)
                    : YumakInk.paper.withAlphaComponent(0.60)
                cell.strokeColor = .clear
                cell.zPosition = 0.5
                node.addChild(cell)
            }
        }

        for (rowIndex, row) in rows.enumerated() {
            for (columnIndex, character) in row.enumerated() {
                guard character == "P" || character == "G" else { continue }
                let dot = SKShapeNode(circleOfRadius: 1.7)
                dot.position = CGPoint(
                    x: -mapWidth / 2 + (CGFloat(columnIndex) + 0.5) * cellWidth,
                    y: mapHeight / 2 - (CGFloat(rowIndex) + 0.5) * cellHeight
                )
                dot.fillColor = character == "P" ? YumakInk.gold : YumakInk.mint
                dot.strokeColor = YumakInk.ink.withAlphaComponent(0.28)
                dot.lineWidth = 0.4
                dot.zPosition = 1
                node.addChild(dot)
            }
        }

        if spec.boss != nil || isTrialLevel {
            let crownPath = CGMutablePath()
            crownPath.move(to: CGPoint(x: 6, y: 7))
            crownPath.addLine(to: CGPoint(x: 6, y: 12))
            crownPath.addLine(to: CGPoint(x: 8.5, y: 9.6))
            crownPath.addLine(to: CGPoint(x: 10, y: 13))
            crownPath.addLine(to: CGPoint(x: 11.5, y: 9.6))
            crownPath.addLine(to: CGPoint(x: 14, y: 12))
            crownPath.addLine(to: CGPoint(x: 14, y: 7))
            crownPath.closeSubpath()
            let crown = SKShapeNode(path: crownPath)
            crown.fillColor = isTrialLevel ? YumakInk.lavender : YumakInk.gold
            crown.strokeColor = YumakInk.ink.withAlphaComponent(0.38)
            crown.lineWidth = 0.7
            crown.zPosition = 2
            node.addChild(crown)
        }

        return node
    }

    private func levelIntroEmblem(variant: Int, tint: UIColor) -> SKNode {
        let node = SKNode()
        node.zPosition = 2

        if spec.boss != nil || isTrialLevel {
            let crownPath = CGMutablePath()
            crownPath.move(to: CGPoint(x: -10, y: -5))
            crownPath.addLine(to: CGPoint(x: -10, y: 5))
            crownPath.addLine(to: CGPoint(x: -4, y: 1))
            crownPath.addLine(to: CGPoint(x: 0, y: 8))
            crownPath.addLine(to: CGPoint(x: 4, y: 1))
            crownPath.addLine(to: CGPoint(x: 10, y: 5))
            crownPath.addLine(to: CGPoint(x: 10, y: -5))
            crownPath.closeSubpath()
            let crown = SKShapeNode(path: crownPath)
            crown.fillColor = isTrialLevel ? YumakInk.lavender : YumakInk.gold
            crown.strokeColor = YumakInk.ink.withAlphaComponent(0.38)
            crown.lineWidth = 1
            node.addChild(crown)
            let dot = SKShapeNode(circleOfRadius: 2.2)
            dot.position = CGPoint(x: 0, y: -1)
            dot.fillColor = YumakInk.paper.withAlphaComponent(0.85)
            dot.strokeColor = .clear
            node.addChild(dot)
            return node
        }

        if spec.glide {
            let canopy = SKShapeNode()
            let path = CGMutablePath()
            path.move(to: CGPoint(x: -10, y: 0))
            path.addCurve(
                to: CGPoint(x: 10, y: 0),
                control1: CGPoint(x: -9, y: 12),
                control2: CGPoint(x: 9, y: 12)
            )
            path.closeSubpath()
            canopy.path = path
            canopy.fillColor = YumakInk.scarfPurple
            canopy.strokeColor = YumakInk.ink.withAlphaComponent(0.32)
            canopy.lineWidth = 0.9
            node.addChild(canopy)
            for side: CGFloat in [-1, 0, 1] {
                let stringPath = CGMutablePath()
                stringPath.move(to: CGPoint(x: side * 7, y: 1))
                stringPath.addLine(to: CGPoint(x: side * 2, y: -10))
                let string = SKShapeNode(path: stringPath)
                string.strokeColor = YumakInk.paper.withAlphaComponent(0.65)
                string.lineWidth = 0.9
                string.fillColor = .clear
                node.addChild(string)
            }
            return node
        }

        if spec.hasSwing {
            let ring = SKShapeNode(circleOfRadius: 8)
            ring.strokeColor = YumakInk.gold
            ring.lineWidth = 2.2
            ring.fillColor = .clear
            node.addChild(ring)
            let line = SKShapeNode(rectOf: CGSize(width: 1.4, height: 9), cornerRadius: 0.7)
            line.position = CGPoint(x: 0, y: -12)
            line.fillColor = YumakInk.paper.withAlphaComponent(0.62)
            line.strokeColor = .clear
            node.addChild(line)
            return node
        }

        switch variant % 8 {
        case 0:
            let ring = SKShapeNode(circleOfRadius: 8)
            ring.strokeColor = tint
            ring.lineWidth = 2.4
            ring.fillColor = .clear
            node.addChild(ring)
            let dot = SKShapeNode(circleOfRadius: 2.4)
            dot.fillColor = tint
            dot.strokeColor = .clear
            node.addChild(dot)
        case 1:
            let button = SKShapeNode(circleOfRadius: 9)
            button.fillColor = tint.withAlphaComponent(0.88)
            button.strokeColor = YumakInk.ink.withAlphaComponent(0.28)
            button.lineWidth = 0.9
            node.addChild(button)
            for hole in 0..<4 {
                let dot = SKShapeNode(circleOfRadius: 1.5)
                dot.position = CGPoint(
                    x: CGFloat(hole % 2 == 0 ? -3.5 : 3.5),
                    y: CGFloat(hole < 2 ? 3.5 : -3.5)
                )
                dot.fillColor = YumakInk.ink.withAlphaComponent(0.58)
                dot.strokeColor = .clear
                node.addChild(dot)
            }
        case 2:
            let spool = SKShapeNode(rectOf: CGSize(width: 8, height: 17), cornerRadius: 2)
            spool.fillColor = tint.withAlphaComponent(0.80)
            spool.strokeColor = YumakInk.ink.withAlphaComponent(0.28)
            spool.lineWidth = 0.8
            node.addChild(spool)
            for side: CGFloat in [-1, 1] {
                let cap = SKShapeNode(ellipseOf: CGSize(width: 13, height: 5))
                cap.position = CGPoint(x: 0, y: side * 9)
                cap.fillColor = tint
                cap.strokeColor = .clear
                node.addChild(cap)
            }
        case 3:
            let gear = SKShapeNode(circleOfRadius: 8)
            gear.strokeColor = tint
            gear.lineWidth = 2.4
            gear.fillColor = .clear
            node.addChild(gear)
            for index in 0..<6 {
                let angle = CGFloat(index) * .pi / 3
                let tooth = SKShapeNode(rectOf: CGSize(width: 3, height: 4), cornerRadius: 1)
                tooth.position = CGPoint(x: cos(angle) * 9.5, y: sin(angle) * 9.5)
                tooth.zRotation = angle
                tooth.fillColor = tint
                tooth.strokeColor = .clear
                node.addChild(tooth)
            }
        case 4:
            let star = SKShapeNode(path: starPath(radius: 9))
            star.fillColor = YumakInk.gold
            star.strokeColor = YumakInk.ink.withAlphaComponent(0.20)
            star.lineWidth = 0.8
            node.addChild(star)
        case 5:
            let balloon = SKShapeNode(ellipseOf: CGSize(width: 12, height: 16))
            balloon.fillColor = tint.withAlphaComponent(0.86)
            balloon.strokeColor = YumakInk.ink.withAlphaComponent(0.24)
            balloon.lineWidth = 0.8
            node.addChild(balloon)
            let stringPath = CGMutablePath()
            stringPath.move(to: CGPoint(x: 0, y: -8))
            stringPath.addQuadCurve(
                to: CGPoint(x: 3, y: -18),
                control: CGPoint(x: 5, y: -13)
            )
            let string = SKShapeNode(path: stringPath)
            string.strokeColor = YumakInk.paper.withAlphaComponent(0.55)
            string.lineWidth = 0.8
            string.fillColor = .clear
            node.addChild(string)
        case 6:
            for index in 0..<3 {
                let puff = SKShapeNode(ellipseOf: CGSize(width: 10 + CGFloat(index % 2) * 4, height: 7))
                puff.position = CGPoint(x: CGFloat(index - 1) * 5, y: CGFloat(index % 2) * 2)
                puff.fillColor = YumakInk.paper.withAlphaComponent(0.55)
                puff.strokeColor = YumakInk.ink.withAlphaComponent(0.14)
                puff.lineWidth = 0.6
                node.addChild(puff)
            }
        default:
            let path = CGMutablePath()
            path.addArc(
                center: .zero,
                radius: 7,
                startAngle: 0.3,
                endAngle: .pi * 1.7,
                clockwise: false
            )
            let swirl = SKShapeNode(path: path)
            swirl.strokeColor = tint
            swirl.lineWidth = 2.4
            swirl.lineCap = .round
            swirl.fillColor = .clear
            node.addChild(swirl)
            let dot = SKShapeNode(circleOfRadius: 2)
            dot.fillColor = YumakInk.gold
            dot.strokeColor = .clear
            dot.position = CGPoint(x: 3, y: 6)
            node.addChild(dot)
        }
        return node
    }

    private func showHint() {
        hintChip?.removeAllActions()
        hintChip?.alpha = 1
        hintLabel?.fontSize = 10.5
        if bossKind != nil {
            hintLabel?.text = bossCoreReady
                ? "Kırmızı çekirdeğe atla"
                : "3 mekanizma • sonra çekirdeğe atla"
            hintChip?.run(.sequence([
                .wait(forDuration: 8.0),
                .fadeOut(withDuration: 0.7)
            ]))
            return
        }
        if !explainedRush, !isDailyMode, extraMode == nil, levelIndex < 5 {
            hintLabel?.text = "2 yün = İp Gücü • hız + zıplama"
            hintChip?.run(.sequence([
                .wait(forDuration: 6.0),
                .fadeOut(withDuration: 0.7)
            ]))
            return
        }
        let hintText: String
        if isDailyMode {
            hintText = "Günün Oyunu • \(dreamModifier?.title ?? "Bugünün hedefi")"
        } else if let extra = extraMode {
            hintText = extra == .chill
                ? "Sakin tur • tuzaklar zararsız"
                : "Hızlı tur • hedef \(Int(levelSpeedTarget)) saniye"
        } else if spec.glide {
            hintText = "Havadayken bir kez ZIPLA • paraşüt inişe kadar açık"
        } else if levelIndex == 3 {
            hintText = "Dönen makaslara dikkat • zıplayarak geç"
        } else if isTrialLevel {
            hintText = "Ustalık turu • tek kişilik • taç kazan"
        } else {
            hintText = "Hedef: \(goalWord)"
        }
        hintLabel?.text = hintText
        hintChip?.run(.sequence([
            .wait(forDuration: 6.0),
            .fadeOut(withDuration: 0.7)
        ]))
    }

    private func startTutorial() {
        tutorial = false
        tutorialActive = true
        tutorialStep = 0
        tutorialSkip?.alpha = 1
        hintChip?.removeAllActions()
        hintChip?.alpha = 1
        hintLabel?.text = "Sağ oku basılı tut"
        hintLabel?.fontSize = 10.5
    }

    private func updateTutorial() {
        guard tutorialActive else { return }

        if tutorialStep == 0 {
            if !heldDirections.isEmpty || abs(ballNode.physicsBody?.velocity.dx ?? 0) > 80 {
                tutorialStep = 1
                hintLabel?.text = "Zıplamak için ↑"
            }
        } else if tutorialStep == 1 {
            if (ballNode.physicsBody?.velocity.dy ?? 0) > 160 {
                tutorialStep = 2
                hintLabel?.text = "Altın yünleri topla • 2 yün = İp Gücü"
            }
        } else if tutorialStep == 2 {
            if collectedYarn > 0 {
                tutorialStep = 3
                hintLabel?.text = "Dokuma sepetine git"
            }
        }
    }

    private func finishTutorial() {
        guard tutorialActive else { return }
        tutorialActive = false
        tutorial = false
        tutorialSkip?.alpha = 0
        hintChip?.removeAllActions()
        hintChip?.run(.sequence([
            .wait(forDuration: 1.0),
            .fadeOut(withDuration: 0.5)
        ]))
        onTutorialDismissed?()
    }

    private func skipTutorial() {
        let wasActive = tutorialActive
        tutorialActive = false
        tutorial = false
        tutorialSkip?.alpha = 0
        hintChip?.removeAllActions()
        hintChip?.run(.fadeOut(withDuration: 0.2))
        if wasActive { onTutorialDismissed?() }
    }

    private func showToast(_ text: String) {
        toastLabel?.text = text
        toastChip?.removeAllActions()
        toastChip?.alpha = 0
        toastChip?.run(.sequence([
            .fadeIn(withDuration: 0.16),
            .wait(forDuration: 1.35),
            .fadeOut(withDuration: 0.25)
        ]))
    }

    private func showRushBanner() {
        guard let ball = ballNode else { return }
        let banner = SKNode()
        banner.position = CGPoint(x: ball.position.x, y: ball.position.y + 74)
        banner.zPosition = 75
        banner.alpha = 0
        banner.setScale(0.82)

        let background = SKShapeNode(rectOf: CGSize(width: 168, height: 42), cornerRadius: 21)
        background.fillColor = YumakInk.ink.withAlphaComponent(0.86)
        background.strokeColor = YumakInk.mint.withAlphaComponent(0.72)
        background.lineWidth = 1.4
        banner.addChild(background)

        let spark = SKShapeNode(path: starPath(radius: 6))
        spark.position = CGPoint(x: -68, y: 0)
        spark.fillColor = YumakInk.gold
        spark.strokeColor = .clear
        banner.addChild(spark)

        let title = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        title.text = "İp Gücü"
        title.fontSize = 15
        title.fontColor = YumakInk.mint
        title.horizontalAlignmentMode = .left
        title.verticalAlignmentMode = .center
        title.position = CGPoint(x: -56, y: 5)
        banner.addChild(title)

        let subtitle = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
        subtitle.text = "Hız + zıplama"
        subtitle.fontSize = 7.5
        subtitle.fontColor = YumakInk.paper.withAlphaComponent(0.72)
        subtitle.horizontalAlignmentMode = .left
        subtitle.verticalAlignmentMode = .center
        subtitle.position = CGPoint(x: -56, y: -9)
        banner.addChild(subtitle)

        worldLayer.addChild(banner)
        banner.run(.sequence([
            .group([
                .fadeIn(withDuration: 0.12),
                .scale(to: 1.04, duration: 0.14)
            ]),
            .scale(to: 1.0, duration: 0.10),
            .wait(forDuration: 0.5),
            .group([
                .moveBy(x: 0, y: 22, duration: 0.42),
                .fadeOut(withDuration: 0.42)
            ]),
            .removeFromParent()
        ]))
    }

    private func spawnRushRing() {
        guard let ball = ballNode else { return }
        let ring = SKShapeNode(circleOfRadius: ballRadius + 10)
        ring.position = ball.position
        ring.strokeColor = YumakInk.mint.withAlphaComponent(0.9)
        ring.lineWidth = 2.4
        ring.fillColor = .clear
        ring.zPosition = 60
        ring.setScale(0.55)
        worldLayer.addChild(ring)
        ring.run(.sequence([
            .group([
                .scale(to: 2.1, duration: 0.45),
                .fadeOut(withDuration: 0.45)
            ]),
            .removeFromParent()
        ]))
    }

    // MARK: Events

    private func collectMagnetYarn() {
        guard dreamModifier == .magnet, let ball = ballNode else { return }
        for node in worldLayer.children {
            guard node.name == "yarn" else { continue }
            let dx = node.position.x - ball.position.x
            let dy = node.position.y - ball.position.y
            if dx * dx + dy * dy < 94 * 94 {
                collectYarn(node)
            }
        }
    }

    private func collectYarn(_ node: SKNode?) {
        guard let node = node, node.name == "yarn" else { return }
        let wasRushing = yarnRushTimer > 0
        if wasRushing {
            rushChain += 1
            bestRushChain = max(bestRushChain, rushChain)
            if rushChain == 3 {
                showToast("İp Ustası • güç zinciri x3")
            }
        } else {
            rushChain = 0
        }
        node.name = "collected"
        node.physicsBody = nil
        node.removeAllActions()
        collectedYarn += 1
        if comboTimer > 0 {
            comboCount += 1
        } else {
            comboCount = 1
        }
        comboTimer = 1.8
        maxCombo = max(maxCombo, comboCount)
        updateHUD()
        lightHaptic(0.65)
        YumakAudio.shared.play("collect")

        if comboCount >= 2 {
            let combo = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            combo.text = "x\(comboCount)"
            combo.fontSize = comboCount >= 5 ? 16 : 13
            combo.fontColor = comboCount >= 5 ? YumakInk.lavender : YumakInk.gold
            combo.position = CGPoint(
                x: ballNode.position.x,
                y: ballNode.position.y + 56
            )
            combo.zPosition = 72
            worldLayer.addChild(combo)
            combo.run(.sequence([
                .group([
                    .moveBy(x: 0, y: 30, duration: 0.55),
                    .scale(to: 1.28, duration: 0.55),
                    .fadeOut(withDuration: 0.55)
                ]),
                .removeFromParent()
            ]))
            if comboCount == 3 || comboCount == 5 || comboCount == 8 {
                lightHaptic(0.78)
            }
            if comboCount == 5 {
                showToast("Kombo x5 • ekstra puan")
            }
        }

        spawnBurst(
            at: node.position,
            colors: [YumakInk.mint, YumakInk.paleMint, YumakInk.gold],
            count: 9,
            power: 150,
            size: 3.5
        )

        let plus = SKLabelNode(fontNamed: "AvenirNext-Bold")
        plus.text = "+1"
        plus.fontSize = 12
        plus.fontColor = YumakInk.gold
        plus.position = CGPoint(x: node.position.x, y: node.position.y + 18)
        plus.zPosition = 70
        worldLayer.addChild(plus)
        plus.run(.sequence([
            .group([.moveBy(x: 0, y: 24, duration: 0.55), .fadeOut(withDuration: 0.55)]),
            .removeFromParent()
        ]))

        node.run(.sequence([
            .group([.scale(to: 1.55, duration: 0.12), .fadeOut(withDuration: 0.18)]),
            .removeFromParent()
        ]))

        if collectedYarn % yarnRushStep == 0 {
            yarnRushTimer = 2.4 + (wasRushing ? 0.5 : 0)
            explainedRush = true
            updateHUD()
            showRushBanner()
            spawnRushRing()
            yarnChip?.removeAllActions()
            yarnChip?.run(.sequence([
                .scale(to: 1.12, duration: 0.10),
                .scale(to: 1.0, duration: 0.16)
            ]))
            rushGauge?.run(.sequence([
                .scale(to: 1.18, duration: 0.10),
                .scale(to: 1.0, duration: 0.16)
            ]))
            mediumHaptic(0.85)
            YumakAudio.shared.play("spring")
            spawnBurst(
                at: ballNode.position,
                colors: [YumakInk.gold, YumakInk.paleMint, YumakInk.lavender],
                count: 18,
                power: 200,
                size: 4
            )
        } else if wasRushing {
            // Collecting more yarn while the boost is active extends the chain.
            yarnRushTimer = min(4.2, yarnRushTimer + 0.45)
        } else if collectedYarn % yarnRushStep == 1, !didShowRushChargeHint {
            didShowRushChargeHint = true
            showToast("1 yün daha → İp Gücü")
            rushGauge?.run(.sequence([
                .scale(to: 1.12, duration: 0.10),
                .scale(to: 1.0, duration: 0.16)
            ]))
        }

        if collectedYarn >= totalYarn {
            showToast("Tüm yünler toplandı")
        }
    }

    private func collectButton(_ node: SKNode?) {
        guard let node = node, node.name == "secret" else { return }
        node.name = "collected"
        node.physicsBody = nil
        node.removeAllActions()
        foundButton = true
        onSecretFound?(levelIndex)
        lightHaptic(0.9)
        YumakAudio.shared.play("collect")
        spawnBurst(
            at: node.position,
            colors: [YumakInk.gold, YumakInk.paper, YumakInk.mint, YumakInk.lavender],
            count: 14,
            power: 170,
            size: 4
        )
        let label = SKLabelNode(fontNamed: "AvenirNext-Bold")
        label.text = "DOKUMA İPİ"
        label.fontSize = 10
        label.fontColor = YumakInk.gold
        label.verticalAlignmentMode = .center
        label.position = CGPoint(x: node.position.x, y: node.position.y + 24)
        label.zPosition = 70
        worldLayer.addChild(label)
        label.run(.sequence([
            .group([.moveBy(x: 0, y: 26, duration: 0.7), .fadeOut(withDuration: 0.7)]),
            .removeFromParent()
        ]))
        node.run(.sequence([
            .group([.scale(to: 1.6, duration: 0.14), .fadeOut(withDuration: 0.2)]),
            .removeFromParent()
        ]))
        showToast("Dokuma ipi bulundu")
    }

    private func bounceSpring(_ node: SKNode?) {
        guard deadTimer <= 0, springCooldown <= 0, let body = ballNode.physicsBody else { return }
        springCooldown = 0.25
        // A single predictable launch: forward (or left if the player is
        // deliberately holding left) so Yumak never bounces in place on the
        // spring and never carries wild sideways momentum.
        let wantsLeft = heldDirections.values.reduce(0, +) < 0
        body.isResting = false
        body.velocity = CGVector(dx: wantsLeft ? -360 : 360, dy: 1080)
        groundContacts = 0
        jumpAssist = 0
        jumpBuffer = 0
        coyote = 0
        squashX = 0.82
        squashY = 1.16
        if let pad = node?.childNode(withName: "spring-pad") {
            pad.run(.sequence([
                .scaleY(to: 0.55, duration: 0.06),
                .scaleY(to: 1.12, duration: 0.10),
                .scaleY(to: 1.0, duration: 0.12)
            ]))
        }
        lightHaptic(0.7)
        YumakAudio.shared.play("spring")
        spawnDust(
            at: CGPoint(x: ballNode.position.x, y: ballNode.position.y - ballRadius),
            count: 6
        )
    }

    private func hitEnemy(_ node: SKNode?) {
        guard deadTimer <= 0, let node = node else { return }
        guard let index = enemies.firstIndex(where: { $0.node === node }), !enemies[index].dead else { return }

        let stomped = previousBallVelocityY < -60 && ballNode.position.y > node.position.y + 10
        if stomped {
            enemies[index].dead = true
            enemiesDefeated += 1
            updateHUD()
            node.physicsBody = nil
            let rescuePoint = node.position
            // The yarn shell unwraps and falls away instead of the creature
            // being squashed. A freed moth rises out of it.
            node.run(.sequence([
                .group([
                    .scale(to: 1.16, duration: 0.08),
                    .rotate(byAngle: 0.10, duration: 0.08)
                ]),
                .group([
                    .scaleX(to: 0.62, duration: 0.26),
                    .scaleY(to: 1.22, duration: 0.26),
                    .fadeOut(withDuration: 0.26),
                    .rotate(byAngle: -0.22, duration: 0.26)
                ]),
                .removeFromParent()
            ]))
            spawnYarnUnravel(at: rescuePoint)
            spawnFreedMoth(at: rescuePoint)
            ballNode.physicsBody?.velocity.dy = 560
            lightHaptic(0.8)
            YumakAudio.shared.play("stomp")
            spawnBurst(
                at: rescuePoint,
                colors: [YumakInk.paper, YumakInk.gold, YumakInk.lavender, YumakInk.mint],
                count: 12,
                power: 165,
                size: 3.5
            )
            if !showedRescueHint {
                showedRescueHint = true
                showToast("Yün çözüldü • kelebek özgür")
            }
        } else {
            die()
        }
    }

    private func spawnYarnUnravel(at point: CGPoint) {
        let colors = [YumakInk.paper, YumakInk.lavender, YumakInk.mint, YumakInk.gold]
        for index in 0..<9 {
            let strand = SKShapeNode(
                rectOf: CGSize(width: CGFloat.random(in: 12...22), height: 2.4),
                cornerRadius: 1.2
            )
            strand.position = CGPoint(
                x: point.x + CGFloat.random(in: -12...12),
                y: point.y + CGFloat.random(in: -8...14)
            )
            strand.zRotation = CGFloat.random(in: -1.2...1.2)
            strand.fillColor = colors[index % colors.count]
            strand.strokeColor = .clear
            strand.zPosition = 61
            worldLayer.addChild(strand)

            let driftX = CGFloat.random(in: -56...56)
            let driftY = CGFloat.random(in: -34...50)
            strand.run(.sequence([
                .group([
                    .moveBy(x: driftX, y: driftY, duration: 0.55),
                    .rotate(byAngle: CGFloat.random(in: -2.4...2.4), duration: 0.55),
                    .fadeOut(withDuration: 0.55)
                ]),
                .removeFromParent()
            ]))
        }
    }

    private func spawnFreedMoth(at point: CGPoint) {
        // A gentle pastel butterfly appears once the red danger shell is
        // unwrapped, making the rescue visually obvious.
        let moth = makeButterflyNode(wrapped: false)
        moth.position = point
        moth.zPosition = 64

        worldLayer.addChild(moth)
        let flyX = CGFloat.random(in: -34...34)
        moth.run(.sequence([
            .moveBy(x: 0, y: 22, duration: 0.18),
            .group([
                .moveBy(x: flyX, y: 150, duration: 1.15),
                .rotate(byAngle: flyX / 120, duration: 1.15),
                .fadeOut(withDuration: 1.15)
            ]),
            .removeFromParent()
        ]))
    }

    private func activatePassedCheckpoints() {
        guard !didComplete, !didFail, deadTimer <= 0, let ball = ballNode else { return }
        for node in checkpointNodes {
            let key = ObjectIdentifier(node)
            guard !activatedCheckpoints.contains(key) else { continue }
            // Crossing the flag's column is enough. The old height window could
            // miss a fast jump and leave the respawn point at the level start.
            if ball.position.x >= node.position.x - 6 {
                activateCheckpoint(node)
            }
        }
    }

    private func activateCheckpoint(_ node: SKNode?) {
        guard deadTimer <= 0, let node = node else { return }
        let key = ObjectIdentifier(node)
        guard !activatedCheckpoints.contains(key) else { return }
        activatedCheckpoints.insert(key)

        let healed = lives < 3
        if healed {
            lives = min(3, lives + 1)
        }
        hasCheckpoint = true
        respawnPoint = CGPoint(x: node.position.x + 14, y: node.position.y + ballRadius + 8)
        invulnerableTimer = max(invulnerableTimer, 0.9)
        updateHUD()
        if let flag = node.childNode(withName: "checkpoint-flag") {
            flag.removeAllActions()
            if let shape = flag.childNode(withName: "checkpoint-flag-shape") as? SKShapeNode {
                shape.fillColor = YumakInk.gold.withAlphaComponent(0.92)
                shape.strokeColor = YumakInk.paper.withAlphaComponent(0.70)
            }
            if let logo = flag.childNode(withName: "checkpoint-logo") {
                logo.removeAllActions()
                logo.run(.sequence([
                    .scale(to: 1.18, duration: 0.12),
                    .scale(to: 1.0, duration: 0.20)
                ]))
            }
            flag.run(.repeatForever(.sequence([
                .group([
                    .scaleX(to: 1.06, duration: 0.8),
                    .rotate(toAngle: 0.05, duration: 0.8)
                ]),
                .group([
                    .scaleX(to: 0.98, duration: 0.8),
                    .rotate(toAngle: -0.04, duration: 0.8)
                ])
            ])))
        }
        if let ring = node.childNode(withName: "checkpoint-ring") as? SKShapeNode {
            ring.removeAllActions()
            ring.strokeColor = YumakInk.gold
            ring.alpha = 0.9
            ring.run(.repeatForever(.sequence([
                .group([.scale(to: 1.30, duration: 0.9), .fadeAlpha(to: 0.20, duration: 0.9)]),
                .group([.scale(to: 0.92, duration: 0.7), .fadeAlpha(to: 0.70, duration: 0.7)])
            ])))
        }
        if let beam = node.childNode(withName: "checkpoint-beam") as? SKShapeNode {
            beam.removeAllActions()
            beam.fillColor = YumakInk.gold.withAlphaComponent(0.16)
            beam.alpha = 1
            beam.run(.repeatForever(.sequence([
                .fadeAlpha(to: 0.7, duration: 1.0),
                .fadeAlpha(to: 1.0, duration: 1.0)
            ])))
        }
        if let ground = node.childNode(withName: "checkpoint-ground") as? SKShapeNode {
            ground.fillColor = YumakInk.gold.withAlphaComponent(0.22)
        }
        if let star = node.childNode(withName: "checkpoint-star") as? SKShapeNode {
            star.fillColor = YumakInk.gold
            star.run(.sequence([
                .scale(to: 1.8, duration: 0.12),
                .scale(to: 1.0, duration: 0.18)
            ]))
        }

        lightHaptic(0.6)
        YumakAudio.shared.play("click")
        showToast(healed ? "Bayrak açıldı • 1 can yenilendi" : "Bayrak açıldı • buradan devam")
        spawnBurst(
            at: CGPoint(x: node.position.x, y: node.position.y + 50),
            colors: [chapter.accent, YumakInk.gold],
            count: 6,
            power: 90,
            size: 3
        )
    }

    private func checkGoalCapture() {
        guard !goalCaptureActive, !didComplete, !didFail, !finaleStarted,
              let goal = goalNode, let ball = ballNode else { return }
        if isBossLevel, !bossDefeated { return }

        let target = finishCenter ?? CGPoint(x: goal.position.x, y: goal.position.y + 44)
        let dx = ball.position.x - target.x
        let dy = ball.position.y - target.y
        if dx >= -50, abs(dy) < 220 {
            captureGoal()
        }
    }

    private func captureGoal() {
        guard !goalCaptureActive, !didComplete, !didFail, !finaleStarted else { return }
        if isBossLevel, !bossDefeated { return }

        goalCaptureActive = true
        invulnerableTimer = 5
        stopChase()
        clearSwing()
        glideCanopy?.alpha = 0
        glideCue?.alpha = 0
        ballNode?.removeAllActions()
        ballNode?.physicsBody?.velocity = .zero
        ballNode?.physicsBody?.isDynamic = false
        yarnRushTimer = 0
        rushGlow?.alpha = 0
        rushGauge?.alpha = 0

        // Land Yumak in the basket mouth and keep the ball visible there.
        // The old capture faded the ball out before the player could read
        // the finish, which made the basket look empty.
        let goalY = goalNode?.position.y
            ?? ((finishCenter?.y ?? ballNode?.position.y ?? 0) - 44)
        let target = CGPoint(x: finishCenter?.x ?? ballNode?.position.x ?? 0, y: goalY + 58)
        let move = SKAction.move(to: target, duration: 0.38)
        move.timingMode = .easeInEaseOut
        let shrink = SKAction.scale(to: 0.48, duration: 0.38)
        let spin = SKAction.rotate(byAngle: .pi * 1.15, duration: 0.38)
        let settle = SKAction.sequence([
            .scale(to: 0.54, duration: 0.10),
            .scale(to: 0.46, duration: 0.14)
        ])
        let finish = SKAction.run { [weak self] in
            self?.finishLevel()
        }
        ballNode?.run(.sequence([
            .group([move, shrink, spin]),
            settle,
            finish
        ]))
        ballShadow?.alpha = 0
        tailOutline?.path = nil
        tailInner?.path = nil
        lightHaptic(0.55)
    }

    private func finishLevel() {
        guard !didComplete, !didFail, !finaleStarted else { return }
        if isBossLevel, !bossDefeated { return }
        if isFinalLevel {
            beginFinale()
            return
        }
        stopChase()
        didComplete = true
        clearSwing()
        glideCanopy?.alpha = 0
        glideCue?.alpha = 0
        finishTutorial()
        pendingComplete = true
        completionDelay = 3.0
        updateHUD()

        ballNode.physicsBody?.velocity = .zero
        ballNode.physicsBody?.isDynamic = false
        visualNode.xScale = 1.10
        visualNode.yScale = 0.92
        successHaptic()
        YumakAudio.shared.play("win")
        hintChip?.removeAllActions()
        hintChip?.run(.fadeOut(withDuration: 0.2))

        spawnBurst(
            at: ballNode.position,
            colors: [YumakInk.mint, YumakInk.gold, YumakInk.lavender, YumakInk.rose, YumakInk.paleMint],
            count: 26,
            power: 240,
            size: 5
        )

        if isFinalLevel {
            for index in 0..<7 {
                let heart = SKLabelNode(fontNamed: "AvenirNext-Bold")
                heart.text = "♥"
                heart.fontSize = 13
                heart.fontColor = index % 2 == 0 ? YumakInk.rose : YumakInk.gold
                heart.position = CGPoint(
                    x: ballNode.position.x + CGFloat.random(in: -55...55),
                    y: ballNode.position.y + 34
                )
                heart.zPosition = 75
                worldLayer.addChild(heart)
                heart.run(.sequence([
                    .wait(forDuration: Double(index) * 0.06),
                    .group([
                        .moveBy(x: CGFloat.random(in: -20...20), y: 58, duration: 0.9),
                        .fadeOut(withDuration: 0.9)
                    ]),
                    .removeFromParent()
                ]))
            }
            showCompletionChip()
        } else if goalCaptureActive {
            // Yumak is already sitting in the basket mouth. A happy little
            // bounce tells the player the finish belongs to the character,
            // not to an empty basket.
            visualNode.run(.sequence([
                .scale(to: 1.16, duration: 0.12),
                .scale(to: 0.94, duration: 0.14),
                .scale(to: 1.0, duration: 0.12)
            ]))
            if let basket = goalNode {
                let center = CGPoint(x: basket.position.x, y: basket.position.y + 48)
                spawnBurst(
                    at: CGPoint(x: center.x, y: center.y + 18),
                    colors: [YumakInk.gold, YumakInk.lavender, YumakInk.mint, YumakInk.rose],
                    count: 18,
                    power: 175,
                    size: 4
                )
            }
            showCompletionChip()
        } else if let center = finishCenter {
            ballNode.run(.sequence([
                .group([
                    .move(to: center, duration: 0.34),
                    .scale(to: 0.14, duration: 0.34),
                    .fadeAlpha(to: 0.0, duration: 0.34)
                ]),
                .run { [weak self] in
                    self?.showCompletionChip()
                }
            ]))
            spawnBurst(
                at: CGPoint(x: center.x, y: center.y + 24),
                colors: [YumakInk.gold, YumakInk.lavender, YumakInk.mint, YumakInk.rose],
                count: 18,
                power: 175,
                size: 4
            )
        } else {
            showCompletionChip()
        }

        if isDailyMode {
            showToast("Günün oyunu tamamlandı")
        } else if let extra = extraMode {
            showToast(extra == .chill ? "Sakin tur tamamlandı" : "Hızlı tur tamamlandı")
        } else if isFinalLevel {
            showToast("Atkı tamamlandı")
        } else if let boss = spec.boss {
            showToast("\(boss.displayTitle) durdu")
        } else if isTrialLevel {
            showToast("Ustalık turu tamam • taç kazanıldı")
        } else if levelIndex % yumakLevelsPerChapter == yumakLevelsPerChapter - 1 {
            showToast("\(chapter.title) bölümü tamam")
        }
    }

    private func showCompletionChip() {
        let titleText: String
        if isDailyMode {
            titleText = "Günün oyunu"
        } else if let extra = extraMode {
            titleText = extra.title
        } else if isFinalLevel {
            titleText = "Atkı tamam"
        } else if let boss = spec.boss {
            titleText = "\(boss.displayTitle) durdu"
        } else if isTrialLevel {
            titleText = "Ustalık turu"
        } else if levelIndex % yumakLevelsPerChapter == yumakLevelsPerChapter - 1 {
            titleText = "\(chapter.displayName) tamam"
        } else {
            titleText = "Bölüm tamam"
        }

        let clean = falls == 0
        let allYarn = collectedYarn >= totalYarn
        let starCount = allYarn && clean ? 3 : (allYarn || clean ? 2 : 1)
        let starStates = [true, starCount >= 2, starCount >= 3]

        let dim = SKShapeNode(rectOf: size)
        dim.position = .zero
        dim.fillColor = YumakInk.ink.withAlphaComponent(0.22)
        dim.strokeColor = .clear
        dim.zPosition = 29
        dim.alpha = 0
        hudLayer.addChild(dim)
        dim.run(.sequence([
            .fadeIn(withDuration: 0.25),
            .wait(forDuration: 2.0),
            .fadeOut(withDuration: 0.35)
        ]))

        let chip = SKShapeNode(rectOf: CGSize(width: 382, height: 92), cornerRadius: 46)
        chip.fillColor = YumakInk.white.withAlphaComponent(0.96)
        chip.strokeColor = YumakInk.gold.withAlphaComponent(0.48)
        chip.lineWidth = 2
        chip.position = CGPoint(x: 0, y: 24)
        chip.zPosition = 30
        chip.alpha = 0
        chip.setScale(0.9)

        let title = SKLabelNode(fontNamed: "Georgia-Bold")
        title.text = titleText
        title.fontSize = 21
        title.fontColor = YumakInk.ink
        title.verticalAlignmentMode = .center
        title.position = CGPoint(x: 0, y: 25)
        chip.addChild(title)

        for index in 0..<3 {
            let star = SKShapeNode(path: starPath(radius: 7))
            star.position = CGPoint(x: -19 + CGFloat(index) * 19, y: 2)
            star.fillColor = starStates[index]
                ? YumakInk.gold
                : YumakInk.ink.withAlphaComponent(0.14)
            star.strokeColor = .clear
            star.setScale(starStates[index] ? 1 : 0.82)
            chip.addChild(star)
        }

        let subtitle = SKLabelNode(fontNamed: "AvenirNext-Medium")
        subtitle.text = isFinalLevel
            ? "Atkı tamam • \(starCount)/3 yıldız"
            : "\(starCount)/3 yıldız • Atkıya bir sıra daha"
        subtitle.fontSize = 9
        subtitle.fontColor = YumakInk.teal.withAlphaComponent(0.72)
        subtitle.verticalAlignmentMode = .center
        subtitle.position = CGPoint(x: 0, y: -24)
        chip.addChild(subtitle)

        hudLayer.addChild(chip)
        chip.run(.sequence([
            .group([.fadeIn(withDuration: 0.24), .scale(to: 1.0, duration: 0.24)]),
            .wait(forDuration: 2.0),
            .fadeOut(withDuration: 0.35)
        ]))
    }

    private func die() {
        guard !didComplete, !didFail, !goalCaptureActive, deadTimer <= 0 else { return }
        clearSwing()
        glideCanopy?.alpha = 0
        glideCue?.alpha = 0
        glideRequested = false
        glideTime = 0
        wasGliding = false
        yarnRushTimer = 0
        comboCount = 0
        comboTimer = 0
        falls += 1
        if !isChillMode {
            lives = max(0, lives - 1)
        }
        deadTimer = 0.62
        invulnerableTimer = 1.8
        screenShake = 8
        updateHUD()

        if lives < heartDots.count {
            let lost = heartDots[lives]
            lost.run(.sequence([
                .scale(to: 1.7, duration: 0.10),
                .scale(to: 0.85, duration: 0.12),
                .scale(to: 1.0, duration: 0.16)
            ]))
        }

        mediumHaptic(0.9)
        YumakAudio.shared.play("hurt")

        let deathAt = CGPoint(
            x: ballNode.position.x,
            y: max(ballNode.position.y, 24)
        )
        spawnBurst(
            at: deathAt,
            colors: [YumakInk.mint, YumakInk.paleMint, YumakInk.rose, YumakInk.paper],
            count: 16,
            power: 190,
            size: 4
        )

        guard let body = ballNode.physicsBody else { return }
        body.velocity = .zero
        body.isDynamic = false
        groundContacts = 0
        jumpBuffer = 0
        coyote = 0
        airJumpUsed = false
        previousBallVelocityY = 0
        squashX = 1.14
        squashY = 0.86
        visualNode.removeAllActions()
        visualNode.run(.group([
            .scale(to: 0.32, duration: 0.20),
            .fadeOut(withDuration: 0.22)
        ]))
        ballShadow?.alpha = 0
        tailOutline?.path = nil
        tailInner?.path = nil
    }

    private func respawnFromDeath() {
        guard let body = ballNode.physicsBody else { return }
        clearSwing()
        swingCooldown = 0
        yarnRushTimer = 0
        comboCount = 0
        comboTimer = 0
        glideRequested = false
        glideTime = 0
        wasGliding = false
        deadTimer = 0
        invulnerableTimer = 1.8
        ballNode.position = respawnPoint
        body.isDynamic = true
        body.isResting = false
        body.velocity = .zero
        body.angularVelocity = 0
        groundContacts = 0
        jumpBuffer = 0
        coyote = 0
        airJumpUsed = false
        previousBallVelocityY = 0
        squashX = 0.76
        squashY = 1.18
        visualNode.removeAllActions()
        visualNode.alpha = 1
        visualNode.setScale(1)
        visualNode.run(.sequence([
            .scale(to: 1.14, duration: 0.10),
            .scale(to: 1.0, duration: 0.18)
        ]))
        resetChaseAfterRespawn()
        updateCamera(immediate: true)
        lightHaptic(0.5)
        YumakAudio.shared.play("knit")
        spawnBurst(
            at: respawnPoint,
            colors: [YumakInk.gold, YumakInk.paper, chapter.accent],
            count: 10,
            power: 130,
            size: 3.2
        )
        if !explainedGrace {
            explainedGrace = true
            showToast("Altın halka = 1.8 sn koruma")
        } else if chaseWasCaught {
            showToast("İp fırtınası yakaladı • \(lives) can")
        } else {
            showToast(hasCheckpoint
                ? "Bayraktan devam • \(lives) can"
                : "Baştan devam • \(lives) can")
        }
    }

    private func showFailCard() {
        guard !didFail else { return }
        didFail = true
        clearSwing()
        yarnRushTimer = 0
        deadTimer = 0
        heldDirections.removeAll()
        jumpTouches.removeAll()
        controlFeedback?.failed = true
        ballNode.physicsBody?.velocity = .zero
        ballNode.physicsBody?.isDynamic = false
        visualNode.alpha = 0
        // The contrast disc and rims live directly under the ball node, not
        // under `visualNode`; hide the whole node so they do not float above
        // the fail card.
        ballNode.isHidden = true
        ballShadow?.alpha = 0
        tailOutline?.path = nil
        tailInner?.path = nil
        mediumHaptic(1)

        let card = SKNode()
        card.zPosition = 220
        card.alpha = 0
        card.setScale(0.94)

        let dim = SKShapeNode(rectOf: size)
        dim.fillColor = YumakInk.ink.withAlphaComponent(0.58)
        dim.strokeColor = .clear
        dim.zPosition = 0
        card.addChild(dim)

        let panel = SKShapeNode(rectOf: CGSize(width: 304, height: 196), cornerRadius: 30)
        panel.fillColor = YumakInk.paper
        panel.strokeColor = YumakInk.rose.withAlphaComponent(0.45)
        panel.lineWidth = 2
        panel.zPosition = 1
        card.addChild(panel)

        let badge = SKShapeNode(circleOfRadius: 22)
        badge.position = CGPoint(x: 0, y: 56)
        badge.fillColor = YumakInk.rose.withAlphaComponent(0.14)
        badge.strokeColor = YumakInk.rose.withAlphaComponent(0.35)
        badge.lineWidth = 1
        panel.addChild(badge)

        let yarn = SKShapeNode(circleOfRadius: 10)
        yarn.fillColor = YumakInk.rose.withAlphaComponent(0.35)
        yarn.strokeColor = YumakInk.rose
        yarn.lineWidth = 1.4
        badge.addChild(yarn)

        let broken = CGMutablePath()
        broken.move(to: CGPoint(x: 7, y: -2))
        broken.addQuadCurve(
            to: CGPoint(x: 19, y: 5),
            control: CGPoint(x: 13, y: 3)
        )
        broken.move(to: CGPoint(x: 13, y: 9))
        broken.addQuadCurve(
            to: CGPoint(x: 20, y: 12),
            control: CGPoint(x: 17, y: 11)
        )
        let brokenThread = SKShapeNode(path: broken)
        brokenThread.strokeColor = YumakInk.rose
        brokenThread.lineWidth = 1.6
        brokenThread.lineCap = .round
        brokenThread.fillColor = .clear
        badge.addChild(brokenThread)

        let title = SKLabelNode(fontNamed: "Georgia-Bold")
        title.text = "İp koptu"
        title.fontSize = 24
        title.fontColor = YumakInk.ink
        title.verticalAlignmentMode = .center
        title.position = CGPoint(x: 0, y: 18)
        panel.addChild(title)

        let subtitle = SKLabelNode(fontNamed: "AvenirNext-Medium")
        subtitle.text = "Canların bitti. Yumak'ı yeniden saralım."
        subtitle.fontSize = 10.5
        subtitle.fontColor = YumakInk.teal.withAlphaComponent(0.72)
        subtitle.verticalAlignmentMode = .center
        subtitle.position = CGPoint(x: 0, y: -10)
        panel.addChild(subtitle)

        let tip = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
        tip.text = "İpucu: bayraklar bir can yeniler."
        tip.fontSize = 8
        tip.fontColor = YumakInk.gold.withAlphaComponent(0.95)
        tip.verticalAlignmentMode = .center
        tip.position = CGPoint(x: 0, y: -33)
        panel.addChild(tip)

        let retry = SKShapeNode(rectOf: CGSize(width: 158, height: 38), cornerRadius: 19)
        retry.name = "control.retry"
        retry.position = CGPoint(x: -52, y: -67)
        retry.fillColor = YumakInk.gold
        retry.strokeColor = YumakInk.woodDark.withAlphaComponent(0.22)
        retry.lineWidth = 1
        let retryLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
        retryLabel.text = "Baştan dene"
        retryLabel.fontSize = 11
        retryLabel.fontColor = YumakInk.ink
        retryLabel.verticalAlignmentMode = .center
        retry.addChild(retryLabel)
        panel.addChild(retry)
        controls["control.retry"] = retry
        retryButton = retry

        let exit = SKShapeNode(rectOf: CGSize(width: 88, height: 38), cornerRadius: 19)
        exit.name = "control.exitFail"
        exit.position = CGPoint(x: 82, y: -67)
        exit.fillColor = YumakInk.ink.withAlphaComponent(0.07)
        exit.strokeColor = YumakInk.ink.withAlphaComponent(0.14)
        exit.lineWidth = 1
        let exitLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
        exitLabel.text = "Çık"
        exitLabel.fontSize = 11
        exitLabel.fontColor = YumakInk.ink.withAlphaComponent(0.72)
        exitLabel.verticalAlignmentMode = .center
        exit.addChild(exitLabel)
        panel.addChild(exit)
        controls["control.exitFail"] = exit
        exitFailButton = exit

        hudLayer.addChild(card)
        card.run(.sequence([
            .group([.fadeIn(withDuration: 0.24), .scale(to: 1.0, duration: 0.24)])
        ]))
    }

    private var hapticsEnabled: Bool {
        UserDefaults.standard.object(forKey: "yumak.haptics") as? Bool ?? true
    }

    private var leftHanded: Bool {
        UserDefaults.standard.object(forKey: "yumak.leftHanded") as? Bool ?? false
    }

    private var padScale: CGFloat {
        1.08
    }

    private func lightHaptic(_ intensity: CGFloat) {
        guard hapticsEnabled else { return }
        hapticLight.impactOccurred(intensity: intensity)
    }

    private func mediumHaptic(_ intensity: CGFloat) {
        guard hapticsEnabled else { return }
        hapticMedium.impactOccurred(intensity: intensity)
    }

    private func successHaptic() {
        guard hapticsEnabled else { return }
        hapticSuccess.notificationOccurred(.success)
    }

    private func restartLevel() {
        lightHaptic(0.4)
        YumakAudio.shared.play("click")
        buildWorld()
    }

    /// Every entry into a level — normal, Ustalık Turu or Günün Oyunu — gets a
    /// completely fresh world and scene configuration, including gravity for
    /// the daily dream modifier. This prevents a stale scene from another mode
    /// ever hiding Yumak or keeping old physics.
    func prepareForPresentation(
        levelIndex: Int,
        skin: YumakSkin,
        crowns: Int,
        tutorial: Bool,
        dreamModifier: YumakDreamModifier?,
        dailyStageIndex: Int? = nil,
        extraMode: YumakExtraMode? = nil
    ) {
        self.levelIndex = levelIndex
        self.skin = skin
        self.crowns = crowns
        self.tutorial = tutorial
        self.dreamModifier = dreamModifier
        self.dailyStageIndex = dailyStageIndex
        self.extraMode = extraMode
        let gravityScale: CGFloat = dreamModifier == .floaty ? 0.82 : 1
        physicsWorld.gravity = CGVector(dx: 0, dy: gravity * gravityScale)
        physicsWorld.contactDelegate = self
        isPaused = false
        safeInsets = view?.window?.safeAreaInsets ?? view?.safeAreaInsets ?? safeInsets
        buildWorld()
    }

    func restartFromMenu() {
        buildWorld()
    }

    func applyPreferences() {
        layoutHUD()
    }

    func focusOnBall() {
        guard ballNode != nil else { return }
        layoutHUD()
        updateCamera(immediate: true)
    }

    private func ensureBallVisible() {
        guard let ball = ballNode, size.width > 2, size.height > 2 else { return }
        if ball.parent !== worldLayer {
            worldLayer.addChild(ball)
        }
        ball.isHidden = false
        ball.alpha = 1
        if visualNode.parent !== ball {
            ball.addChild(visualNode)
        }
        if visualNode.isHidden || visualNode.alpha < 0.99 {
            visualNode.isHidden = false
            visualNode.alpha = 1
        }
        if abs(visualNode.xScale) < 0.5 || abs(visualNode.yScale) < 0.5 {
            visualNode.removeAllActions()
            visualNode.setScale(1)
            visualNode.alpha = 1
        }
        if ball.zPosition < 900 {
            ball.zPosition = 950
        }
        let zoom = cameraNode.xScale > 0.01 ? cameraNode.xScale : gameplayCameraZoom
        let halfW = size.width / 2
        let halfH = size.height / 2
        let worldOffset = worldLayer.position
        let screenX = (ball.position.x + worldOffset.x - cameraNode.position.x) / zoom + halfW
        let screenY = (ball.position.y + worldOffset.y - cameraNode.position.y) / zoom + halfH
        let margin: CGFloat = 44
        if screenX < margin || screenX > size.width - margin
            || screenY < margin || screenY > size.height - margin {
            focusOnBall()
        }
    }

    func clearInputState() {
        heldDirections.removeAll()
        jumpTouches.removeAll()
        syncControlFeedback()
    }

    private func syncControlFeedback() {
        controlFeedback?.left = heldDirections.values.contains(-1)
        controlFeedback?.right = heldDirections.values.contains(1)
        controlFeedback?.jump = !jumpTouches.isEmpty
    }

    // MARK: Input

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        if didFail {
            for touch in touches {
                let point = touch.location(in: hudLayer)
                if let retry = retryButton,
                   let parent = retry.parent,
                   retry.frame.contains(parent.convert(point, from: hudLayer)) {
                    YumakAudio.shared.play("click")
                    restartLevel()
                    return
                }
                if let exit = exitFailButton,
                   let parent = exit.parent,
                   exit.frame.contains(parent.convert(point, from: hudLayer)) {
                    YumakAudio.shared.play("click")
                    onExit?()
                    return
                }
            }
            return
        }
        guard deadTimer <= 0 else { return }

        for touch in touches {
            let point = touch.location(in: hudLayer)
            defer { syncControlFeedback() }

            if let name = controlName(at: point) {
                switch name {
                case "control.left":
                    heldDirections[ObjectIdentifier(touch)] = -1
                    setPressed("control.left", true)
                case "control.right":
                    heldDirections[ObjectIdentifier(touch)] = 1
                    setPressed("control.right", true)
                case "control.jump":
                    beginJump(touch)
                case "control.restart":
                    restartLevel()
                case "control.exit":
                    YumakAudio.shared.play("click")
                    onExit?()
                case "control.retry":
                    restartLevel()
                case "control.exitFail":
                    YumakAudio.shared.play("click")
                    onExit?()
                case "control.skipTutorial":
                    YumakAudio.shared.play("click")
                    skipTutorial()
                case "control.pause":
                    YumakAudio.shared.play("click")
                    onPause?()
                case "control.finaleTie":
                    YumakAudio.shared.play("click")
                    completeFinale()
                default:
                    break
                }
                continue
            }

            // Generous screen zones are a safety net: even if a pad is covered
            // by a decorative node or rendered at an unexpected scale, thumbs
            // on the lower third still move and jump.
            if let zone = fallbackPadName(at: point) {
                if zone == "control.jump" {
                    beginJump(touch)
                } else {
                    heldDirections[ObjectIdentifier(touch)] = zone == "control.left" ? -1 : 1
                    setPressed(zone, true)
                }
                continue
            }

            // The whole lower half on the jump side is a jump target. This keeps
            // the jump responsive even when a thumb lands just beside the pad.
            if let jump = controls["control.jump"] {
                let side: CGFloat = jump.position.x >= 0 ? 1 : -1
                if point.x * side > 0, point.y < 0 {
                    beginJump(touch)
                    continue
                }
            }

            // A slightly missed tap beside the jump pad should still jump.
            if let jump = controls["control.jump"] {
                let dx = point.x - jump.position.x
                let dy = point.y - jump.position.y
                let radius = 54 * padScale
                if dx * dx + dy * dy <= radius * radius {
                    beginJump(touch)
                }
            }
        }
    }

    private func beginJump(_ touch: UITouch) {
        guard deadTimer <= 0, !didFail, !didComplete, !goalCaptureActive, !finaleStarted else { return }
        jumpTouches.insert(ObjectIdentifier(touch))
        syncControlFeedback()
        setPressed("control.jump", true)
        startJumpInput()
    }

    private func startJumpInput() {
        guard deadTimer <= 0, !didFail, !didComplete, !goalCaptureActive, !finaleStarted else { return }
        jumpBuffer = 0.18

        if swingAnchor != nil {
            releaseSwing()
            return
        }

        let vertical = ballNode?.physicsBody?.velocity.dy ?? 0
        let grounded = vertical <= 30 && (probeGround() || groundContacts > 0)
        let canDoubleJump = dreamModifier == .doubleJump && !grounded && !airJumpUsed

        if spec.glide, !grounded, !canDoubleJump {
            if !glideRequested {
                lightHaptic(0.3)
            }
            // One mid-air tap arms the parachute. It opens near the apex and
            // stays open until the ball lands, so the timing is predictable.
            glideRequested = true
            jumpBuffer = 0
            return
        }

        if !grounded, let anchor = nearestSwingAnchor() {
            beginSwing(anchor)
            return
        }

        // Jump immediately only when there is ground under the ball (or we
        // are inside the coyote window) and the ball is not already rising.
        let canJump = vertical <= 30 && (grounded || coyote > 0)
        if canJump, !didComplete, ballNode?.physicsBody != nil {
            performJump()
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard deadTimer <= 0, !didFail, !didComplete else { return }
        for touch in touches {
            let point = touch.location(in: hudLayer)
            guard let zone = fallbackPadName(at: point) else { continue }
            let identifier = ObjectIdentifier(touch)

            if zone == "control.jump" {
                if !jumpTouches.contains(identifier) {
                    beginJump(touch)
                }
                continue
            }

            let direction: CGFloat = zone == "control.left" ? -1 : 1
            let previous = heldDirections[identifier]
            heldDirections[identifier] = direction
            if let previous, previous != direction,
               !heldDirections.values.contains(previous) {
                setPressed(previous < 0 ? "control.left" : "control.right", false)
            }
            setPressed(zone, true)
        }
        syncControlFeedback()
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        releaseTouches(touches)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        releaseTouches(touches)
    }

    private func fallbackPadName(at point: CGPoint) -> String? {
        let viewSize = view?.bounds.size ?? .zero
        let width = max(1, size.width > 1 ? size.width : viewSize.width)
        let height = max(1, size.height > 1 ? size.height : viewSize.height)
        let halfWidth = width / 2
        let halfHeight = height / 2
        guard point.y < -halfHeight * 0.08 else { return nil }

        // Mirror the on-screen SwiftUI pads exactly. Direction is decided by
        // the midpoint between the two arrows; previously the generous 60 pt
        // circle around the LEFT arrow also covered the left half of the RIGHT
        // arrow, so pressing the right arrow often registered as "left".
        let sidePadding: CGFloat = 16
        let jumpSize: CGFloat = 96
        let directionSize: CGFloat = 76
        let gap: CGFloat = 10
        let jumpCenterX = leftHanded
            ? -halfWidth + sidePadding + safeInsets.left + jumpSize / 2
            : halfWidth - sidePadding - safeInsets.right - jumpSize / 2
        let directionsStart = leftHanded
            ? halfWidth - sidePadding - safeInsets.right - (directionSize * 2 + gap)
            : -halfWidth + sidePadding + safeInsets.left
        let leftCenterX = directionsStart + directionSize / 2
        let rightCenterX = directionsStart + directionSize + gap + directionSize / 2
        let jumpCenterY = -halfHeight + 6 + safeInsets.bottom + jumpSize / 2

        func withinJump(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat) -> Bool {
            let dx = point.x - x
            let dy = point.y - y
            return dx * dx + dy * dy <= radius * radius
        }

        if withinJump(jumpCenterX, jumpCenterY, 96) { return "control.jump" }

        let directionMidX = (leftCenterX + rightCenterX) / 2
        if leftHanded {
            // Jump lives on the left; arrows live on the right.
            if point.x < -halfWidth * 0.08 { return "control.jump" }
            return point.x < directionMidX ? "control.left" : "control.right"
        } else {
            // Jump lives on the right; arrows live on the left.
            if point.x > halfWidth * 0.08 { return "control.jump" }
            return point.x < directionMidX ? "control.left" : "control.right"
        }
    }

    private func controlName(at point: CGPoint) -> String? {
        for node in hudLayer.nodes(at: point) {
            var current: SKNode? = node
            while let item = current {
                if item.isHidden || (item.alpha < 0.02 && item.name != nil) {
                    break
                }
                if let name = item.name, controls[name] != nil {
                    return name
                }
                current = item.parent
            }
        }
        return nil
    }

    private func setPressed(_ name: String, _ pressed: Bool) {
        guard let node = controls[name] else { return }
        let padNames = ["control.left", "control.right", "control.jump"]
        let base = padNames.contains(name) ? padScale : 1
        node.setScale((pressed ? 0.94 : 1) * base)
        node.alpha = pressed ? 0.92 : 1
    }

    private func releaseTouches(_ touches: Set<UITouch>) {
        for touch in touches {
            let identifier = ObjectIdentifier(touch)
            if heldDirections.removeValue(forKey: identifier) != nil {
                if !heldDirections.values.contains(-1) {
                    setPressed("control.left", false)
                }
                if !heldDirections.values.contains(1) {
                    setPressed("control.right", false)
                }
            }
            if jumpTouches.remove(identifier) != nil, jumpTouches.isEmpty {
                setPressed("control.jump", false)
            }
        }
        syncControlFeedback()
    }

    // MARK: Contacts

    func didBegin(_ contact: SKPhysicsContact) {
        guard deadTimer <= 0, !didFail else { return }
        let a = contact.bodyA.categoryBitMask
        let b = contact.bodyB.categoryBitMask
        let ball = Category.ball

        let otherMask: UInt32
        let otherNode: SKNode?
        if a == ball {
            otherMask = b
            otherNode = contact.bodyB.node
        } else if b == ball {
            otherMask = a
            otherNode = contact.bodyA.node
        } else {
            return
        }

        if otherMask == Category.ground || otherMask == Category.mover {
            groundContacts += 1
            let impact = abs(ballNode.physicsBody?.velocity.dy ?? 0)
            if deadTimer <= 0, (ballNode.physicsBody?.velocity.dy ?? 0) < -120 {
                screenShake = max(screenShake, min(4.5, impact / 180))
                squashX = 1.13
                squashY = 0.88
                let landingPoint = CGPoint(x: ballNode.position.x, y: ballNode.position.y - ballRadius)
                spawnDust(at: landingPoint, count: min(10, max(4, Int(impact / 90))))
                spawnLandingRing(at: landingPoint, impact: impact)
                lightHaptic(min(0.65, 0.25 + impact / 900))
                YumakAudio.shared.play("land")
            }
        }

        if otherMask == Category.yarn {
            collectYarn(otherNode)
        } else if otherMask == Category.hazard {
            if invulnerableTimer <= 0, !isChillMode {
                die()
            }
        } else if otherMask == Category.spring {
            bounceSpring(otherNode)
        } else if otherMask == Category.enemy {
            if invulnerableTimer <= 0, !isChillMode {
                hitEnemy(otherNode)
            }
        } else if otherMask == Category.checkpoint {
            activateCheckpoint(otherNode)
        } else if otherMask == Category.button {
            collectButton(otherNode)
        } else if otherMask == Category.mechanism {
            activateBossMechanism(otherNode)
        } else if otherMask == Category.weakPoint {
            hitBossCore(otherNode)
        } else if otherMask == Category.goal {
            if isBossLevel && !bossDefeated {
                if bossCoreReady {
                    showToast("Kırmızı çekirdeğe atla!")
                } else {
                    showToast("Önce 3 mekanizmayı etkinleştir")
                }
                return
            }
            captureGoal()
        }
    }

    func didEnd(_ contact: SKPhysicsContact) {
        let a = contact.bodyA.categoryBitMask
        let b = contact.bodyB.categoryBitMask
        let ball = Category.ball

        let otherMask: UInt32
        if a == ball {
            otherMask = b
        } else if b == ball {
            otherMask = a
        } else {
            return
        }

        if otherMask == Category.ground || otherMask == Category.mover {
            groundContacts = max(0, groundContacts - 1)
        }
    }

    // MARK: Particles

    private func spawnBurst(at point: CGPoint, colors: [UIColor], count: Int, power: CGFloat, size: CGFloat) {
        for _ in 0..<count {
            let node = SKShapeNode(rectOf: CGSize(width: size, height: size), cornerRadius: 1)
            node.fillColor = colors.randomElement() ?? YumakInk.mint
            node.strokeColor = .clear
            node.position = point
            node.zPosition = 70

            let velocityX = CGFloat.random(in: -power...power)
            let velocityY = CGFloat.random(in: 40...power)
            let duration: TimeInterval = 0.65

            node.run(.customAction(withDuration: duration) { actionNode, elapsed in
                let time = CGFloat(elapsed)
                actionNode.position = CGPoint(
                    x: point.x + velocityX * time,
                    y: point.y + velocityY * time - 420 * time * time
                )
                actionNode.alpha = max(0, 1 - time / CGFloat(duration))
            })
            node.run(.sequence([.wait(forDuration: duration), .removeFromParent()]))
            worldLayer.addChild(node)
        }
    }

    private func spawnDust(at point: CGPoint, count: Int) {
        for _ in 0..<count {
            let node = SKShapeNode(circleOfRadius: CGFloat.random(in: 2...4))
            node.fillColor = YumakInk.paper.withAlphaComponent(0.6)
            node.strokeColor = .clear
            node.position = point
            node.zPosition = 55

            let velocityX = CGFloat.random(in: -35...35)
            let velocityY = CGFloat.random(in: 10...35)
            let duration: TimeInterval = 0.45

            node.run(.customAction(withDuration: duration) { actionNode, elapsed in
                let time = CGFloat(elapsed)
                actionNode.position = CGPoint(
                    x: point.x + velocityX * time,
                    y: point.y + velocityY * time - 130 * time * time
                )
                actionNode.alpha = max(0, 0.6 - time / CGFloat(duration) * 0.6)
            })
            node.run(.sequence([.wait(forDuration: duration), .removeFromParent()]))
            worldLayer.addChild(node)
        }
    }

    private func spawnLandingRing(at point: CGPoint, impact: CGFloat) {
        let radius = min(46, 18 + impact * 0.025)
        let ring = SKShapeNode(circleOfRadius: radius)
        ring.position = point
        ring.strokeColor = YumakInk.paper.withAlphaComponent(0.58)
        ring.fillColor = .clear
        ring.lineWidth = 2.6
        ring.zPosition = 56
        ring.setScale(0.38)
        ring.run(.sequence([
            .group([
                .scale(to: 1.8, duration: 0.24),
                .fadeOut(withDuration: 0.28)
            ]),
            .removeFromParent()
        ]))
        worldLayer.addChild(ring)
    }

    // MARK: Backdrops

    private func addDust() {
        switch chapter {
        case .sewingRoom, .threadFactory:
            addAtelierAtmosphere()
        case .buttonKingdom, .bigBasket:
            addGardenAtmosphere()
        case .giantMachine:
            addRooftopAtmosphere()
        }
    }

    private func addDreamAtmosphere() {
        let wash = SKShapeNode(rectOf: CGSize(width: worldWidth, height: worldHeight))
        wash.position = CGPoint(x: worldWidth / 2, y: worldHeight / 2)
        wash.fillColor = YumakInk.lavender.withAlphaComponent(0.035)
        wash.strokeColor = .clear
        wash.zPosition = -198.2
        worldLayer.addChild(wash)

        let colors = [YumakInk.lavender, YumakInk.gold, YumakInk.paper]
        for index in 0..<12 {
            let mote = SKShapeNode(circleOfRadius: CGFloat(1.1 + Double(index % 3) * 0.45))
            mote.position = CGPoint(
                x: CGFloat((index * 211 + visualLevelIndex * 79) % max(1, Int(worldWidth))),
                y: CGFloat(160 + (index * 83) % 410)
            )
            mote.fillColor = colors[index % colors.count].withAlphaComponent(0.20)
            mote.strokeColor = .clear
            mote.zPosition = -169
            worldLayer.addChild(mote)

            let duration = 3.8 + Double(index % 4) * 0.6
            mote.run(.repeatForever(.sequence([
                .group([
                    .moveBy(x: 14, y: 18, duration: duration),
                    .fadeAlpha(to: 0.36, duration: duration * 0.5)
                ]),
                .group([
                    .moveBy(x: -14, y: -18, duration: duration),
                    .fadeAlpha(to: 0.16, duration: duration * 0.5)
                ])
            ])))
        }
    }

    private func addAtelierAtmosphere() {
        let colors = [YumakInk.gold, levelTint, YumakInk.mint, YumakInk.lavender]
        for index in 0..<12 {
            let mote = SKShapeNode(circleOfRadius: CGFloat(1.2 + Double(index % 3) * 0.5))
            mote.position = CGPoint(
                x: CGFloat((index * 173 + visualLevelIndex * 53) % max(1, Int(worldWidth))),
                y: CGFloat(150 + (index * 97) % 430)
            )
            mote.fillColor = colors[index % colors.count]
                .withAlphaComponent(index % 2 == 0 ? 0.16 : 0.09)
            mote.strokeColor = .clear
            mote.zPosition = -160
            worldLayer.addChild(mote)

            let duration = 3.2 + Double(index % 4) * 0.7
            mote.run(.repeatForever(.sequence([
                .moveBy(x: 8, y: 13, duration: duration),
                .moveBy(x: -8, y: -13, duration: duration)
            ])))
        }

        for index in 0..<4 {
            let fiber = SKShapeNode(rectOf: CGSize(width: 20, height: 1.2), cornerRadius: 0.6)
            fiber.position = CGPoint(
                x: CGFloat((index * 277 + 140) % max(1, Int(worldWidth))),
                y: CGFloat(220 + (index * 83) % 300)
            )
            fiber.zRotation = CGFloat(index) * 0.7
            fiber.fillColor = backdropAccent.withAlphaComponent(0.18)
            fiber.strokeColor = .clear
            fiber.zPosition = -159
            worldLayer.addChild(fiber)
            fiber.run(.repeatForever(.sequence([
                .rotate(byAngle: 0.3, duration: 4.0 + Double(index)),
                .rotate(byAngle: -0.3, duration: 4.0 + Double(index))
            ])))
        }
    }

    private func addGardenAtmosphere() {
        let petals = [levelTint, YumakInk.rose, YumakInk.lavender, YumakInk.paper]
        for index in 0..<12 {
            let petal = SKShapeNode(ellipseOf: CGSize(width: 6, height: 3.5))
            petal.position = CGPoint(
                x: CGFloat((index * 151 + 60) % max(1, Int(worldWidth))),
                y: CGFloat(180 + (index * 89) % 380)
            )
            petal.zRotation = CGFloat(index) * 0.4
            petal.fillColor = petals[index % petals.count].withAlphaComponent(0.35)
            petal.strokeColor = .clear
            petal.zPosition = -159
            worldLayer.addChild(petal)

            let duration = 5.0 + Double(index % 4)
            petal.run(.repeatForever(.sequence([
                .moveBy(x: 36, y: -22, duration: duration),
                .moveBy(x: -36, y: 22, duration: duration)
            ])))
        }


    }

    private func addRooftopAtmosphere() {
        for index in 0..<12 {
            let firefly = SKShapeNode(circleOfRadius: CGFloat(1.2 + Double(index % 3) * 0.6))
            firefly.position = CGPoint(
                x: CGFloat((index * 167 + 80) % max(1, Int(worldWidth))),
                y: CGFloat(210 + (index * 103) % 360)
            )
            firefly.fillColor = (index % 3 == 0
                ? YumakInk.gold
                : (index % 3 == 1 ? levelTint : YumakInk.white))
                .withAlphaComponent(0.6)
            firefly.strokeColor = .clear
            firefly.zPosition = -159
            worldLayer.addChild(firefly)

            let drift = 3.0 + Double(index % 5)
            firefly.run(.repeatForever(.sequence([
                .group([
                    .moveBy(x: CGFloat(index % 2 == 0 ? 16 : -16), y: 12, duration: drift),
                    .fadeAlpha(to: 0.18, duration: drift)
                ]),
                .group([
                    .moveBy(x: CGFloat(index % 2 == 0 ? -16 : 16), y: -12, duration: drift),
                    .fadeAlpha(to: 0.75, duration: drift)
                ])
            ])))
        }

        let start = CGPoint(x: worldWidth * 0.68, y: 540)
        let streak = SKNode()
        streak.position = start
        streak.zPosition = -158
        streak.alpha = 0

        let dot = SKShapeNode(circleOfRadius: 2)
        dot.fillColor = YumakInk.white
        dot.strokeColor = .clear
        streak.addChild(dot)

        let tail = SKShapeNode(rectOf: CGSize(width: 28, height: 1.4), cornerRadius: 0.7)
        tail.position = CGPoint(x: -15, y: 5)
        tail.zRotation = -0.35
        tail.fillColor = YumakInk.gold.withAlphaComponent(0.55)
        tail.strokeColor = .clear
        streak.addChild(tail)

        worldLayer.addChild(streak)
        streak.run(.repeatForever(.sequence([
            .wait(forDuration: 7.0, withRange: 5.0),
            .move(to: start, duration: 0),
            .fadeAlpha(to: 1, duration: 0),
            .group([
                .moveBy(x: -210, y: -74, duration: 0.8),
                .fadeOut(withDuration: 0.8)
            ]),
            .wait(forDuration: 1.5)
        ])))
    }

    private func verticalGradientTexture(top: UIColor, bottom: UIColor) -> SKTexture {
        let textureSize = CGSize(width: 24, height: 512)
        let renderer = UIGraphicsImageRenderer(size: textureSize)
        let image = renderer.image { context in
            let colors = [top.cgColor, bottom.cgColor] as CFArray
            guard let gradient = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: colors,
                locations: [CGFloat(0), CGFloat(1)]
            ) else { return }
            context.cgContext.drawLinearGradient(
                gradient,
                start: CGPoint(x: 0, y: 0),
                end: CGPoint(x: 0, y: textureSize.height),
                options: []
            )
        }
        return SKTexture(image: image)
    }

    private func addBackdrop() {
        let extendedWidth = worldWidth + backdropLeftOverscan
        let extendedCenterX = (worldWidth - backdropLeftOverscan) / 2
        let base = SKShapeNode(rectOf: CGSize(width: extendedWidth, height: worldHeight))
        base.position = CGPoint(x: extendedCenterX, y: worldHeight / 2)
        base.fillColor = chapter.backdrop
        base.strokeColor = .clear
        base.zPosition = -200
        worldLayer.addChild(base)

        let sky = levelSky
        let upper = SKSpriteNode(texture: verticalGradientTexture(top: sky.top, bottom: sky.bottom))
        upper.size = CGSize(width: extendedWidth, height: worldHeight * 0.56)
        upper.position = CGPoint(x: extendedCenterX, y: worldHeight * 0.72)
        upper.zPosition = -199
        worldLayer.addChild(upper)

        let variant = visualLevelIndex % 6
        let levelVariant = visualLevelIndex % 8
        let variantProgress = CGFloat(variant) / 5.0

        let veil = SKShapeNode(rectOf: CGSize(width: extendedWidth, height: worldHeight * 0.56))
        veil.position = upper.position
        veil.fillColor = levelTint.withAlphaComponent(0.055)
        veil.strokeColor = .clear
        veil.zPosition = -198.5
        worldLayer.addChild(veil)

        let mood = SKShapeNode(rectOf: CGSize(width: extendedWidth, height: worldHeight))
        mood.position = CGPoint(x: extendedCenterX, y: worldHeight / 2)
        mood.fillColor = levelTint.withAlphaComponent(0.060)
        mood.strokeColor = .clear
        mood.zPosition = -198.4
        worldLayer.addChild(mood)

        addModernHorizon()
        addEditorialBackdrop(variant: visualLevelIndex % 6)
        addWovenBackdropTexture()
        addChapterSilhouettes()
        addAtmosphericBands()
        addSkyRibbons()
        addChapterLandmark()
        if chapter == .bigBasket {
            addGardenBasketLandmark()
            addGardenPetals()
        }

        switch chapter {
        case .sewingRoom:
            addAtelierBackdrop(scene: levelScene)
        case .buttonKingdom:
            addGardenBackdrop(scene: levelScene)
        case .threadFactory:
            addAtelierBackdrop(scene: (levelScene + 1) % 4)
        case .giantMachine:
            addRooftopBackdrop(scene: levelScene)
        case .bigBasket:
            addGardenBackdrop(scene: levelScene)
            for index in 0..<5 {
                addBalloonProp(
                    at: CGPoint(
                        x: worldWidth * (0.12 + CGFloat(index) * 0.19),
                        y: 230 + CGFloat(index % 3) * 62
                    ),
                    radius: 22 + CGFloat(index % 2) * 8
                )
            }
            for index in 0..<3 {
                addCloud(
                    at: worldWidth * (0.20 + CGFloat(index) * 0.30),
                    y: 350 + CGFloat(index % 2) * 52
                )
            }
        }

        addGoalStageDressing()
        if chapter != .bigBasket {
            addWorldSignatureProps()
        }
        addLightShafts()
        addForegroundFibers()
        if chapter == .buttonKingdom {
            addFestiveGarlands()
        }
        if spec.glide {
            addGlideAtmosphere()
        }

        let lane = SKShapeNode(
            rectOf: CGSize(width: extendedWidth, height: worldHeight * 0.52),
            cornerRadius: 64
        )
        lane.position = CGPoint(x: extendedCenterX, y: worldHeight * 0.48)
        let laneTint = chapter == .giantMachine ? YumakInk.paper : chapter.backdrop
        lane.fillColor = laneTint.withAlphaComponent(chapter == .giantMachine ? 0.10 : 0.12)
        lane.strokeColor = .clear
        lane.zPosition = -170
        worldLayer.addChild(lane)

        addSignatureBackdrop(variant: levelVariant)
        addLevelMotif(variant: levelVariant)
        addLevelSurprise()
        addPlayStageWash()
        if isDailyMode {
            addDailyStageDecor()
        }

        // Per-level colour wash. These soft orbs give every level its own
        // temperature without replacing the chapter's read.
        let glowA = SKShapeNode(circleOfRadius: 220)
        glowA.position = CGPoint(x: worldWidth * (0.16 + variantProgress * 0.58), y: 390)
        glowA.fillColor = levelTint.withAlphaComponent(0.085)
        glowA.strokeColor = .clear
        glowA.zPosition = -198
        worldLayer.addChild(glowA)

        let glowB = SKShapeNode(circleOfRadius: 150)
        glowB.position = CGPoint(x: worldWidth * (0.78 - variantProgress * 0.52), y: 250)
        glowB.fillColor = chapter.accent.withAlphaComponent(0.055)
        glowB.strokeColor = .clear
        glowB.zPosition = -198
        worldLayer.addChild(glowB)

        addParallaxBackdrop(variant: variant)

        if dreamModifier != nil {
            addDreamAtmosphere()
        }
    }

    private func fadeBandTexture(center: UIColor, edge: UIColor) -> SKTexture {
        let textureSize = CGSize(width: 24, height: 256)
        let renderer = UIGraphicsImageRenderer(size: textureSize)
        let image = renderer.image { context in
            let colors = [
                edge.cgColor,
                center.cgColor,
                center.cgColor,
                edge.cgColor
            ] as CFArray
            let locations: [CGFloat] = [0, 0.30, 0.70, 1]
            guard let gradient = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: colors,
                locations: locations
            ) else { return }
            context.cgContext.drawLinearGradient(
                gradient,
                start: CGPoint(x: 0, y: 0),
                end: CGPoint(x: 0, y: textureSize.height),
                options: []
            )
        }
        return SKTexture(image: image)
    }

    /// Eight rotating families of level-specific sky set pieces. They sit behind
    /// the play lane, never touch collision or readability, and give each level
    /// its own visual surprise on top of the chapter backdrop.
    private func addLevelSurprise() {
        let w = worldWidth
        let palette = [
            YumakInk.gold,
            YumakInk.rose,
            YumakInk.lavender,
            YumakInk.mint,
            YumakInk.scarfPurple,
            YumakInk.paper
        ]
        switch visualLevelIndex % 8 {
        case 0:
            let xs: [CGFloat] = [0.12, 0.36, 0.62, 0.86]
            for (i, frac) in xs.enumerated() {
                addBuntingSwag(
                    at: CGPoint(x: w * frac, y: 392 + CGFloat(i % 2) * 46),
                    width: min(250, w * 0.24),
                    colors: palette,
                    offset: i
                )
            }
        case 1:
            let xs: [CGFloat] = [0.10, 0.34, 0.60, 0.84]
            for (i, frac) in xs.enumerated() {
                addPinwheel(
                    at: CGPoint(x: w * frac, y: 304 + CGFloat(i % 2) * 62),
                    tint: palette[(i + 2) % palette.count],
                    phase: Double(i) * 0.7
                )
            }
        case 2:
            let xs: [CGFloat] = [0.08, 0.28, 0.50, 0.72, 0.91]
            for (i, frac) in xs.enumerated() {
                addStarLantern(
                    at: CGPoint(x: w * frac, y: 376 + CGFloat(i % 3) * 40),
                    color: palette[(i + 1) % palette.count],
                    size: CGFloat(13 + (i % 2) * 4),
                    sway: Double(i) * 0.8
                )
            }
        case 3:
            let xs: [CGFloat] = [0.12, 0.34, 0.60, 0.86]
            for (i, frac) in xs.enumerated() {
                addHangingLeafSpray(
                    at: CGPoint(x: w * frac, y: 308 + CGFloat(i % 2) * 56),
                    tint: palette[(i + 3) % palette.count],
                    size: CGFloat(26 + (i % 2) * 7),
                    sway: Double(i)
                )
            }
        case 4:
            let xs: [CGFloat] = [0.14, 0.50, 0.83]
            for (i, frac) in xs.enumerated() {
                addYarnPlanet(
                    at: CGPoint(x: w * frac, y: 356 + CGFloat(i % 2) * 62),
                    radius: CGFloat(42 + (i % 2) * 15),
                    tint: palette[(i + 2) % palette.count],
                    phase: Double(i)
                )
            }
        case 5:
            let xs: [CGFloat] = [0.10, 0.30, 0.52, 0.76, 0.92]
            for (i, frac) in xs.enumerated() {
                addBuntingSwag(
                    at: CGPoint(x: w * frac, y: 334 + CGFloat(i % 2) * 76),
                    width: min(190, w * 0.19),
                    colors: Array(palette.reversed()),
                    offset: i + 3
                )
            }
        case 6:
            let xs: [CGFloat] = [0.10, 0.44, 0.80]
            for (i, frac) in xs.enumerated() {
                addCloudBank(
                    at: CGPoint(x: w * frac, y: 398 + CGFloat(i % 2) * 42),
                    width: min(240, w * 0.25),
                    tint: palette[(i + 4) % palette.count],
                    phase: Double(i)
                )
            }
        default:
            let xs: [CGFloat] = [0.12, 0.31, 0.52, 0.73, 0.90]
            for (i, frac) in xs.enumerated() {
                addSkyRibbonAccent(
                    at: CGPoint(x: w * frac, y: 358 + CGFloat(i % 3) * 40),
                    tint: palette[(i + 1) % palette.count],
                    width: CGFloat(86 + (i % 3) * 26),
                    phase: Double(i)
                )
            }
        }
    }

    private func addBuntingSwag(
        at point: CGPoint,
        width: CGFloat,
        colors: [UIColor],
        offset: Int
    ) {
        let node = SKNode()
        node.position = point
        node.zPosition = -173
        let half = width / 2
        let low = -width * 0.16
        let threadPath = CGMutablePath()
        threadPath.move(to: CGPoint(x: -half, y: 14))
        threadPath.addQuadCurve(to: CGPoint(x: half, y: 14), control: CGPoint(x: 0, y: low))
        let thread = SKShapeNode(path: threadPath)
        thread.strokeColor = YumakInk.paper.withAlphaComponent(0.26)
        thread.lineWidth = 1.5
        thread.fillColor = .clear
        node.addChild(thread)

        let flagCount = 7
        for index in 0..<flagCount {
            let t = CGFloat(index + 1) / CGFloat(flagCount + 1)
            let x = -half + 2 * half * t
            let y = (1 - t) * (1 - t) * 14 + 2 * (1 - t) * t * low + t * t * 14
            let flagPath = CGMutablePath()
            let fw: CGFloat = 8.5
            flagPath.move(to: CGPoint(x: x - fw, y: y))
            flagPath.addLine(to: CGPoint(x: x + fw, y: y))
            flagPath.addLine(to: CGPoint(x: x, y: y - 15))
            flagPath.closeSubpath()
            let flag = SKShapeNode(path: flagPath)
            flag.fillColor = colors[(index + offset) % colors.count].withAlphaComponent(0.56)
            flag.strokeColor = YumakInk.paper.withAlphaComponent(0.30)
            flag.lineWidth = 0.8
            node.addChild(flag)
        }
        worldLayer.addChild(node)
        let bob = 2.4 + Double(offset % 3) * 0.4
        node.run(.repeatForever(.sequence([
            .moveBy(x: 0, y: 4, duration: bob),
            .moveBy(x: 0, y: -4, duration: bob)
        ])))
    }

    private func addStarLantern(at point: CGPoint, color: UIColor, size: CGFloat, sway: Double) {
        let node = SKNode()
        node.position = point
        node.zPosition = -172

        let stringPath = CGMutablePath()
        stringPath.move(to: CGPoint(x: 0, y: size + 6))
        stringPath.addLine(to: CGPoint(x: 0, y: 150))
        let string = SKShapeNode(path: stringPath)
        string.strokeColor = YumakInk.paper.withAlphaComponent(0.22)
        string.lineWidth = 1.1
        string.fillColor = .clear
        string.zPosition = -1
        node.addChild(string)

        let glow = SKShapeNode(circleOfRadius: size * 1.55)
        glow.fillColor = color.withAlphaComponent(0.12)
        glow.strokeColor = .clear
        glow.zPosition = -0.5
        node.addChild(glow)

        let star = SKShapeNode(path: starPath(radius: size))
        star.fillColor = color.withAlphaComponent(0.72)
        star.strokeColor = YumakInk.paper.withAlphaComponent(0.42)
        star.lineWidth = 1.2
        node.addChild(star)

        let core = SKShapeNode(circleOfRadius: size * 0.22)
        core.fillColor = YumakInk.paper.withAlphaComponent(0.66)
        core.strokeColor = .clear
        node.addChild(core)

        worldLayer.addChild(node)
        let turn = 2.6 + sway * 0.3
        node.run(.repeatForever(.sequence([
            .rotate(byAngle: 0.07, duration: turn),
            .rotate(byAngle: -0.07, duration: turn)
        ])))
        let fade = 1.2 + sway * 0.2
        glow.run(.repeatForever(.sequence([
            .fadeAlpha(to: 0.45, duration: fade),
            .fadeAlpha(to: 0.95, duration: fade)
        ])))
    }

    private func addPinwheel(at point: CGPoint, tint: UIColor, phase: Double) {
        let node = SKNode()
        node.position = point
        node.zPosition = -171

        let poleHeight = max(90, point.y - 150)
        let pole = SKShapeNode(rectOf: CGSize(width: 3, height: poleHeight), cornerRadius: 1.5)
        pole.position = CGPoint(x: 0, y: -poleHeight / 2 - 4)
        pole.fillColor = YumakInk.wood.withAlphaComponent(0.36)
        pole.strokeColor = .clear
        node.addChild(pole)

        let hub = SKNode()
        hub.zPosition = 1
        node.addChild(hub)
        for index in 0..<4 {
            let arm = SKNode()
            arm.zRotation = CGFloat(index) * .pi / 2 + CGFloat(phase) * 0.1
            let petal = SKShapeNode(ellipseOf: CGSize(width: 12.5, height: 25))
            petal.position = CGPoint(x: 0, y: 12)
            petal.fillColor = tint.withAlphaComponent(index % 2 == 0 ? 0.52 : 0.34)
            petal.strokeColor = YumakInk.paper.withAlphaComponent(0.28)
            petal.lineWidth = 0.9
            arm.addChild(petal)
            hub.addChild(arm)
        }
        let pin = SKShapeNode(circleOfRadius: 4.5)
        pin.fillColor = YumakInk.gold.withAlphaComponent(0.78)
        pin.strokeColor = YumakInk.ink.withAlphaComponent(0.28)
        pin.lineWidth = 0.8
        hub.addChild(pin)
        hub.run(.repeatForever(.rotate(byAngle: .pi * 2, duration: 7.5 + phase * 0.5)))
        worldLayer.addChild(node)
    }

    private func addHangingLeafSpray(at point: CGPoint, tint: UIColor, size: CGFloat, sway: Double) {
        let node = SKNode()
        node.position = point
        node.zPosition = -171

        let leafGreen = UIColor(red: 0.36, green: 0.58, blue: 0.38, alpha: 1)

        let stemPath = CGMutablePath()
        stemPath.move(to: CGPoint(x: 0, y: size * 0.9))
        stemPath.addQuadCurve(
            to: CGPoint(x: 5, y: -size * 2.6),
            control: CGPoint(x: -7, y: -size * 1.1)
        )
        let stem = SKShapeNode(path: stemPath)
        stem.strokeColor = leafGreen.withAlphaComponent(0.34)
        stem.lineWidth = 2.6
        stem.lineCap = .round
        stem.fillColor = .clear
        node.addChild(stem)

        for index in 0..<6 {
            let t = CGFloat(index) / 5.0
            let side: CGFloat = index % 2 == 0 ? -1 : 1
            let leafPath = CGMutablePath()
            leafPath.move(to: CGPoint(x: 0, y: 0))
            leafPath.addQuadCurve(
                to: CGPoint(x: side * size * 0.72, y: size * 0.18),
                control: CGPoint(x: side * size * 0.34, y: size * 0.42)
            )
            leafPath.addQuadCurve(
                to: CGPoint(x: 0, y: 0),
                control: CGPoint(x: side * size * 0.30, y: -size * 0.18)
            )
            leafPath.closeSubpath()
            let leaf = SKShapeNode(path: leafPath)
            leaf.position = CGPoint(x: 2, y: size * 0.45 - t * size * 2.75)
            leaf.zRotation = side * (0.28 + t * 0.16)
            leaf.fillColor = (index % 3 == 0 ? tint : leafGreen)
                .withAlphaComponent(index % 3 == 0 ? 0.20 : 0.26)
            leaf.strokeColor = YumakInk.paper.withAlphaComponent(0.12)
            leaf.lineWidth = 0.8
            node.addChild(leaf)
        }

        worldLayer.addChild(node)
        let turn = 2.8 + sway * 0.25
        node.run(.repeatForever(.sequence([
            .rotate(byAngle: 0.045, duration: turn),
            .rotate(byAngle: -0.045, duration: turn)
        ])))
    }


    private func addYarnPlanet(at point: CGPoint, radius: CGFloat, tint: UIColor, phase: Double) {
        let node = SKNode()
        node.position = point
        node.zPosition = -172

        let glow = SKShapeNode(circleOfRadius: radius * 1.5)
        glow.fillColor = tint.withAlphaComponent(0.08)
        glow.strokeColor = .clear
        node.addChild(glow)

        let orbit = SKShapeNode(ellipseOf: CGSize(width: radius * 2.8, height: radius * 0.86))
        orbit.zRotation = -0.24
        orbit.fillColor = .clear
        orbit.strokeColor = YumakInk.paper.withAlphaComponent(0.24)
        orbit.lineWidth = 1.5
        orbit.zPosition = 1
        node.addChild(orbit)

        let planet = SKShapeNode(circleOfRadius: radius)
        planet.fillColor = tint.withAlphaComponent(0.42)
        planet.strokeColor = YumakInk.paper.withAlphaComponent(0.38)
        planet.lineWidth = 1.6
        planet.zPosition = 2
        node.addChild(planet)
        for index in 0..<3 {
            let arc = SKShapeNode(ellipseOf: CGSize(
                width: radius * (1.7 - CGFloat(index) * 0.22),
                height: radius * 0.48
            ))
            arc.position = CGPoint(x: 0, y: radius * (CGFloat(index) - 1) * 0.34)
            arc.zRotation = CGFloat(index - 1) * 0.22
            arc.fillColor = .clear
            arc.strokeColor = YumakInk.paper.withAlphaComponent(0.22)
            arc.lineWidth = 1.8
            arc.zPosition = 3
            planet.addChild(arc)
        }
        let moon = SKShapeNode(circleOfRadius: radius * 0.18)
        moon.position = CGPoint(x: radius * 1.28, y: radius * 0.18)
        moon.fillColor = YumakInk.gold.withAlphaComponent(0.72)
        moon.strokeColor = .clear
        moon.zPosition = 3
        node.addChild(moon)
        worldLayer.addChild(node)
        let bob = 3.2 + phase * 0.4
        node.run(.repeatForever(.sequence([
            .moveBy(x: 0, y: 8, duration: bob),
            .moveBy(x: 0, y: -8, duration: bob)
        ])))
    }

    private func addCloudBank(at point: CGPoint, width: CGFloat, tint: UIColor, phase: Double) {
        let node = SKNode()
        node.position = point
        node.zPosition = -172
        let puffs: [(CGFloat, CGFloat, CGFloat)] = [
            (-0.32, 0.0, 0.24),
            (-0.12, 0.10, 0.30),
            (0.12, 0.06, 0.27),
            (0.33, 0.0, 0.20)
        ]
        for (ax, ay, r) in puffs {
            let puff = SKShapeNode(circleOfRadius: width * r)
            puff.position = CGPoint(x: width * ax, y: width * ay)
            puff.fillColor = YumakInk.paper.withAlphaComponent(0.22)
            puff.strokeColor = tint.withAlphaComponent(0.18)
            puff.lineWidth = 1.2
            node.addChild(puff)
        }
        let star = SKShapeNode(path: starPath(radius: width * 0.06))
        star.position = CGPoint(x: width * 0.26, y: width * 0.18)
        star.fillColor = tint.withAlphaComponent(0.62)
        star.strokeColor = .clear
        node.addChild(star)
        worldLayer.addChild(node)
        let drift = 4.5 + phase * 0.5
        node.run(.repeatForever(.sequence([
            .moveBy(x: 12, y: 3, duration: drift),
            .moveBy(x: -12, y: -3, duration: drift)
        ])))
    }

    private func addSkyRibbonAccent(at point: CGPoint, tint: UIColor, width: CGFloat, phase: Double) {
        let node = SKNode()
        node.position = point
        node.zPosition = -172
        for ring in 0..<3 {
            let rx = width * (0.42 + CGFloat(ring) * 0.16)
            let ry = width * (0.16 + CGFloat(ring) * 0.04)
            let path = CGMutablePath()
            path.move(to: CGPoint(x: -rx, y: 0))
            path.addCurve(
                to: CGPoint(x: rx, y: 0),
                control1: CGPoint(x: -rx * 0.34, y: ry),
                control2: CGPoint(x: rx * 0.34, y: -ry)
            )
            let ribbon = SKShapeNode(path: path)
            ribbon.strokeColor = tint.withAlphaComponent(0.28 - CGFloat(ring) * 0.05)
            ribbon.lineWidth = CGFloat(5 - ring)
            ribbon.lineCap = .round
            ribbon.fillColor = .clear
            ribbon.zRotation = CGFloat(ring) * 0.35 + CGFloat(phase) * 0.12
            ribbon.zPosition = CGFloat(ring)
            node.addChild(ribbon)
        }
        let dot = SKShapeNode(path: starPath(radius: 6))
        dot.position = CGPoint(x: width * 0.36, y: 14)
        dot.fillColor = YumakInk.paper.withAlphaComponent(0.58)
        dot.strokeColor = .clear
        node.addChild(dot)
        worldLayer.addChild(node)
        let sway = 3.6 + phase * 0.3
        node.run(.repeatForever(.sequence([
            .rotate(byAngle: 0.05, duration: sway),
            .rotate(byAngle: -0.05, duration: sway)
        ])))
    }

    /// A golden daily medallion and scattered sparkles near the opening sky so
    /// Günün Oyunu reads as its own mode before the first jump. It sits behind
    /// gameplay and never touches collisions, HUD or Yumak.
    private func addDailyStageDecor() {
        let seal = SKNode()
        seal.position = CGPoint(x: 420, y: 466)
        seal.zPosition = -173.5

        let halo = SKShapeNode(circleOfRadius: 76)
        halo.fillColor = YumakInk.gold.withAlphaComponent(0.08)
        halo.strokeColor = YumakInk.gold.withAlphaComponent(0.22)
        halo.lineWidth = 1.6
        seal.addChild(halo)

        let ring = SKShapeNode(circleOfRadius: 56)
        ring.fillColor = .clear
        ring.strokeColor = YumakInk.paper.withAlphaComponent(0.34)
        ring.lineWidth = 1.3
        seal.addChild(ring)

        let star = SKShapeNode(path: starPath(radius: 24))
        star.fillColor = YumakInk.gold.withAlphaComponent(0.66)
        star.strokeColor = YumakInk.paper.withAlphaComponent(0.48)
        star.lineWidth = 1.4
        seal.addChild(star)

        let core = SKShapeNode(circleOfRadius: 6)
        core.fillColor = YumakInk.paper.withAlphaComponent(0.76)
        core.strokeColor = .clear
        seal.addChild(core)
        worldLayer.addChild(seal)
        seal.run(.repeatForever(.sequence([
            .rotate(byAngle: 0.08, duration: 2.8),
            .rotate(byAngle: -0.08, duration: 2.8)
        ])))

        let tints = [YumakInk.gold, YumakInk.lavender, YumakInk.mint, YumakInk.paper]
        for index in 0..<10 {
            let spark = SKShapeNode(path: starPath(radius: CGFloat(2.6 + index % 3)))
            spark.position = CGPoint(
                x: 120 + CGFloat((index * 67) % 520),
                y: 360 + CGFloat((index * 43) % 190)
            )
            spark.fillColor = tints[index % tints.count].withAlphaComponent(0.46)
            spark.strokeColor = .clear
            spark.zPosition = -172.8
            worldLayer.addChild(spark)
            let sway = 1.8 + Double(index % 4) * 0.35
            spark.run(.repeatForever(.sequence([
                .fadeAlpha(to: 0.16, duration: sway),
                .fadeAlpha(to: 0.72, duration: sway)
            ])))
        }
    }

    /// Calms the busiest middle band behind gameplay so platforms, hazards and
    /// Yumak read immediately, while keeping the chapter backdrop visible above
    /// and below. The stitched floor line also gives every level a crisp stage
    /// edge that matches the atelier identity.
    private func addPlayStageWash() {
        let w = worldWidth
        let extendedWidth = w + backdropLeftOverscan
        let extendedCenterX = (w - backdropLeftOverscan) / 2
        let center: UIColor
        if chapter == .giantMachine {
            center = YumakInk.ink.withAlphaComponent(0.40)
        } else {
            center = YumakInk.paper.withAlphaComponent(isTrialLevel ? 0.34 : 0.27)
        }
        let wash = SKSpriteNode(
            texture: fadeBandTexture(center: center, edge: center.withAlphaComponent(0))
        )
        wash.size = CGSize(width: extendedWidth, height: 360)
        wash.position = CGPoint(x: extendedCenterX, y: 248)
        wash.zPosition = -178.5
        worldLayer.addChild(wash)

        let accent = isTrialLevel ? YumakInk.lavender : chapter.accent
        let horizon = CGMutablePath()
        horizon.move(to: CGPoint(x: -backdropLeftOverscan + 26, y: 410))
        horizon.addLine(to: CGPoint(x: w - 26, y: 410))
        let horizonLine = SKShapeNode(path: horizon)
        horizonLine.strokeColor = accent.withAlphaComponent(0.14)
        horizonLine.lineWidth = 1.1
        horizonLine.lineCap = .round
        horizonLine.fillColor = .clear
        horizonLine.zPosition = -169.6
        worldLayer.addChild(horizonLine)

        let stitchPath = CGMutablePath()
        var x: CGFloat = -backdropLeftOverscan + 21
        while x < w - 44 {
            stitchPath.addRect(CGRect(x: x - 7, y: 120.2, width: 14, height: 1.8))
            x += 27
        }
        let stitches = SKShapeNode(path: stitchPath)
        stitches.fillColor = accent.withAlphaComponent(isTrialLevel ? 0.42 : 0.32)
        stitches.strokeColor = .clear
        stitches.zPosition = -169.4
        worldLayer.addChild(stitches)
    }

    /// A very faint diagonal weave over the whole stage. It ties every level
    /// to the yarn world and gives large empty areas a crafted texture instead
    /// of a flat colour wash.
    private func addWovenBackdropTexture() {
        let w = worldWidth
        let h = worldHeight
        let ink = chapter == .giantMachine ? YumakInk.paper : YumakInk.ink

        let weavePath = CGMutablePath()
        let spacing: CGFloat = 96
        var x = -h
        while x < w + h {
            weavePath.move(to: CGPoint(x: x, y: 0))
            weavePath.addLine(to: CGPoint(x: x + h, y: h))
            x += spacing
        }
        var reverse = -h
        while reverse < w + h {
            weavePath.move(to: CGPoint(x: reverse, y: h))
            weavePath.addLine(to: CGPoint(x: reverse + h, y: 0))
            reverse += spacing * 1.9
        }
        let weave = SKShapeNode(path: weavePath)
        weave.strokeColor = ink.withAlphaComponent(chapter == .giantMachine ? 0.022 : 0.026)
        weave.lineWidth = 2
        weave.fillColor = .clear
        weave.zPosition = -192.6
        worldLayer.addChild(weave)

        for index in 0..<7 {
            let dash = SKShapeNode(
                rectOf: CGSize(width: CGFloat(48 + (index * 19) % 68), height: 1.2),
                cornerRadius: 0.6
            )
            dash.position = CGPoint(
                x: w * (0.08 + CGFloat((index * 37) % 80) / 100),
                y: h * (0.16 + CGFloat(index) * 0.105)
            )
            dash.zRotation = CGFloat(index % 2 == 0 ? 0.03 : -0.045)
            dash.fillColor = ink.withAlphaComponent(0.04)
            dash.strokeColor = .clear
            dash.zPosition = -192.5
            worldLayer.addChild(dash)
        }
    }

    /// Soft horizon bands plus small overhead chapter details. These sit behind
    /// the play lane, so they add depth without hiding platforms or hazards.
    private func addAtmosphericBands() {
        let w = worldWidth
        let h = worldHeight
        let paper = YumakInk.paper
        let variant = visualLevelIndex % 6

        for index in 0..<3 {
            let band = SKShapeNode(
                rectOf: CGSize(width: w * (0.48 + CGFloat(index) * 0.16), height: 24 + CGFloat(index) * 7),
                cornerRadius: 20
            )
            band.position = CGPoint(
                x: w * (0.18 + CGFloat((index + variant) % 5) * 0.16),
                y: h * (0.42 + CGFloat(index) * 0.085)
            )
            band.fillColor = (index == 1 ? levelTint : paper)
                .withAlphaComponent(chapter == .giantMachine ? 0.04 : 0.07)
            band.strokeColor = .clear
            band.zPosition = -191.4
            worldLayer.addChild(band)
            let duration = 7.0 + Double(index) * 1.6
            band.run(.repeatForever(.sequence([
                .moveBy(x: 14, y: 4, duration: duration),
                .moveBy(x: -14, y: -4, duration: duration)
            ])))
        }

        switch chapter {
        case .sewingRoom, .threadFactory:
            for index in 0..<5 {
                let x = w * (0.08 + CGFloat(index) * 0.21)
                let threadPath = CGMutablePath()
                threadPath.move(to: CGPoint(x: x, y: h + 8))
                threadPath.addLine(to: CGPoint(x: x + 12, y: h - 74))
                let thread = SKShapeNode(path: threadPath)
                thread.strokeColor = paper.withAlphaComponent(0.17)
                thread.lineWidth = 1
                thread.fillColor = .clear
                thread.zPosition = -191
                worldLayer.addChild(thread)

                let bobbin = SKShapeNode(rectOf: CGSize(width: 8, height: 16), cornerRadius: 3)
                bobbin.position = CGPoint(x: x + 12, y: h - 82)
                bobbin.fillColor = backdropAccent.withAlphaComponent(0.26)
                bobbin.strokeColor = paper.withAlphaComponent(0.19)
                bobbin.lineWidth = 0.9
                bobbin.zPosition = -190.8
                worldLayer.addChild(bobbin)
            }
        case .buttonKingdom, .bigBasket:
            for index in 0..<2 {
                let meadow = SKShapeNode(
                    rectOf: CGSize(width: w * (0.54 + CGFloat(index) * 0.18), height: 74),
                    cornerRadius: 37
                )
                meadow.position = CGPoint(
                    x: w * (0.24 + CGFloat(index) * 0.40),
                    y: 172 + CGFloat(index) * 34
                )
                meadow.fillColor = chapter.groundTop.withAlphaComponent(0.055)
                meadow.strokeColor = .clear
                meadow.zPosition = -191.3
                worldLayer.addChild(meadow)
            }
        case .giantMachine:
            let pipe = SKShapeNode(rectOf: CGSize(width: w * 0.92, height: 13), cornerRadius: 6.5)
            pipe.position = CGPoint(x: w / 2, y: h * 0.72)
            pipe.fillColor = YumakInk.ink.withAlphaComponent(0.24)
            pipe.strokeColor = paper.withAlphaComponent(0.05)
            pipe.lineWidth = 1
            pipe.zPosition = -191.2
            worldLayer.addChild(pipe)

            for index in 0..<13 {
                let rivet = SKShapeNode(circleOfRadius: 2.2)
                rivet.position = CGPoint(x: 40 + CGFloat(index) * (w - 80) / 12, y: h * 0.72)
                rivet.fillColor = paper.withAlphaComponent(0.12)
                rivet.strokeColor = .clear
                rivet.zPosition = -191.1
                worldLayer.addChild(rivet)
            }

            for index in 0..<4 {
                let steam = SKShapeNode(ellipseOf: CGSize(width: 54, height: 26))
                steam.position = CGPoint(
                    x: w * (0.18 + CGFloat(index) * 0.22),
                    y: h * (0.55 + CGFloat(index % 2) * 0.09)
                )
                steam.fillColor = paper.withAlphaComponent(0.05)
                steam.strokeColor = .clear
                steam.zPosition = -190.9
                worldLayer.addChild(steam)
                let drift = 6.0 + Double(index)
                steam.run(.repeatForever(.sequence([
                    .group([
                        .moveBy(x: 26, y: 16, duration: drift),
                        .fadeAlpha(to: 0.015, duration: drift)
                    ]),
                    .group([
                        .moveBy(x: -26, y: -16, duration: drift),
                        .fadeAlpha(to: 1.0, duration: drift)
                    ])
                ])))
            }
        }
    }

    /// A warm stage arch around the finishing basket. It makes the last beat
    /// of every level read as a destination instead of another patch of sky.
    private func addGoalStageDressing() {
        let x = backdropGoalX > 0 ? backdropGoalX : worldWidth - 180
        let baseY: CGFloat = 150
        let gold = YumakInk.gold
        let accent = chapter.accent
        let paper = YumakInk.paper

        let beam = SKShapeNode(rectOf: CGSize(width: 92, height: 330), cornerRadius: 46)
        beam.position = CGPoint(x: x, y: baseY + 250)
        beam.fillColor = gold.withAlphaComponent(chapter == .giantMachine ? 0.035 : 0.055)
        beam.strokeColor = .clear
        beam.zPosition = -178.2
        worldLayer.addChild(beam)

        let halo = SKShapeNode(circleOfRadius: 148)
        halo.position = CGPoint(x: x, y: baseY + 38)
        halo.fillColor = gold.withAlphaComponent(chapter == .giantMachine ? 0.06 : 0.09)
        halo.strokeColor = .clear
        halo.zPosition = -178
        worldLayer.addChild(halo)
        halo.run(.repeatForever(.sequence([
            .fadeAlpha(to: 0.62, duration: 2.2),
            .fadeAlpha(to: 1.0, duration: 2.2)
        ])))

        let arch = SKShapeNode(rectOf: CGSize(width: 250, height: 330), cornerRadius: 125)
        arch.position = CGPoint(x: x, y: baseY + 10)
        arch.fillColor = .clear
        arch.strokeColor = gold.withAlphaComponent(0.24)
        arch.lineWidth = 6
        arch.zPosition = -177.5
        worldLayer.addChild(arch)

        let inner = SKShapeNode(rectOf: CGSize(width: 222, height: 302), cornerRadius: 111)
        inner.position = arch.position
        inner.fillColor = paper.withAlphaComponent(0.035)
        inner.strokeColor = paper.withAlphaComponent(0.15)
        inner.lineWidth = 1.2
        inner.zPosition = -177.6
        worldLayer.addChild(inner)

        for index in 0..<5 {
            let stripe = SKShapeNode(
                rectOf: CGSize(width: 12, height: 92 + CGFloat(index % 2) * 26),
                cornerRadius: 6
            )
            stripe.position = CGPoint(
                x: x - 88 + CGFloat(index) * 44,
                y: baseY + 122 - CGFloat(index % 2) * 14
            )
            stripe.fillColor = (index % 2 == 0 ? gold : accent).withAlphaComponent(0.075)
            stripe.strokeColor = .clear
            stripe.zPosition = -177.3
            worldLayer.addChild(stripe)
        }

        for index in 0..<7 {
            let pennantPath = CGMutablePath()
            pennantPath.move(to: CGPoint(x: -8, y: 0))
            pennantPath.addLine(to: CGPoint(x: 8, y: 0))
            pennantPath.addLine(to: CGPoint(x: 0, y: -18))
            pennantPath.closeSubpath()
            let pennant = SKShapeNode(path: pennantPath)
            pennant.position = CGPoint(
                x: x - 72 + CGFloat(index) * 24,
                y: baseY + 160
            )
            pennant.fillColor = (index % 2 == 0 ? gold : accent).withAlphaComponent(0.22)
            pennant.strokeColor = .clear
            pennant.zPosition = -177.2
            worldLayer.addChild(pennant)
        }

        let pool = SKShapeNode(ellipseOf: CGSize(width: 360, height: 54))
        pool.position = CGPoint(x: x, y: 72)
        pool.fillColor = gold.withAlphaComponent(0.065)
        pool.strokeColor = .clear
        pool.zPosition = -177.4
        worldLayer.addChild(pool)

        for index in 0..<8 {
            let sparkle = SKShapeNode(path: starPath(radius: CGFloat(2.2 + Double(index % 3) * 0.8)))
            sparkle.position = CGPoint(
                x: x + CGFloat((index * 37) % 190) - 95,
                y: baseY + 40 + CGFloat((index * 29) % 150)
            )
            sparkle.fillColor = (index % 2 == 0 ? gold : paper).withAlphaComponent(0.22)
            sparkle.strokeColor = .clear
            sparkle.zPosition = -177.1
            worldLayer.addChild(sparkle)
            let duration = 1.6 + Double(index % 4) * 0.5
            sparkle.run(.repeatForever(.sequence([
                .fadeAlpha(to: 0.05, duration: duration),
                .fadeAlpha(to: 1.0, duration: duration)
            ])))
        }

        // Quiet gold chevrons on the floor pull the eye toward the basket
        // during the long final run, so the destination never feels lost.
        for index in 0..<4 {
            let chevronPath = CGMutablePath()
            chevronPath.move(to: CGPoint(x: -7, y: 5))
            chevronPath.addLine(to: CGPoint(x: 0, y: -2))
            chevronPath.addLine(to: CGPoint(x: 7, y: 5))
            let chevron = SKShapeNode(path: chevronPath)
            chevron.position = CGPoint(
                x: x - 245 + CGFloat(index) * 58,
                y: 126
            )
            chevron.strokeColor = gold.withAlphaComponent(0.28 + CGFloat(index) * 0.05)
            chevron.lineWidth = 2.4
            chevron.lineCap = .round
            chevron.lineJoin = .round
            chevron.fillColor = .clear
            // Sits on the floor, under Yumak but over the terrain.
            chevron.zPosition = 16
            worldLayer.addChild(chevron)
        }
    }

    private func addMechanicSigns() {
        let title: String
        let subtitle: String
        let tint: UIColor

        if spec.glide {
            title = "PARAŞÜT"
            subtitle = "Havada ZIPLA"
            tint = YumakInk.scarfPurple
        } else if spec.hasSwing {
            title = "SALINCAK"
            subtitle = "Havada ZIPLA"
            tint = YumakInk.gold
        } else if visualLevelIndex == 1 {
            title = "İĞNELER"
            subtitle = "Çarpma • üstünden zıpla"
            tint = YumakInk.dangerLight
        } else if visualLevelIndex == 3 {
            title = "MAKAS"
            subtitle = "Çarpma • zıplayarak geç"
            tint = YumakInk.dangerLight
        } else if visualLevelIndex == 4 {
            title = "YAY"
            subtitle = "Üstüne bas • yukarı fırla"
            tint = YumakInk.mint
        } else if visualLevelIndex == 5 {
            title = "DİKENLİ KELEBEK"
            subtitle = "Çarpma • üstünden zıpla"
            tint = YumakInk.dangerLight
        } else if isDailyMode {
            title = "GÜNÜN OYUNU"
            subtitle = "Bugüne özel bölüm"
            tint = YumakInk.gold
        } else if isTrialLevel {
            title = "USTALIK TURU"
            subtitle = "Tek kişilik • taç kazan"
            tint = YumakInk.lavender
        } else if spec.boss != nil {
            return
        } else if spec.movers.contains(where: { $0.axis == .vertical }) {
            title = "ASANSÖR"
            subtitle = "Üstüne bin • bekle • çık"
            tint = YumakInk.gold
        } else if !spec.movers.isEmpty {
            title = "HAREKETLİ"
            subtitle = "Bin • dur • karşıya geç"
            tint = YumakInk.gold
        } else {
            return
        }

        let node = SKNode()
        let signSide: CGFloat = spawnPoint.x > worldWidth - 180 ? -1 : 1
        node.position = CGPoint(x: spawnPoint.x + signSide * 88, y: spawnPoint.y - ballRadius)
        node.zPosition = -150

        let post = SKShapeNode(rectOf: CGSize(width: 4, height: 52), cornerRadius: 2)
        post.position = CGPoint(x: 0, y: 26)
        post.fillColor = YumakInk.woodDark
        post.strokeColor = YumakInk.ink.withAlphaComponent(0.24)
        post.lineWidth = 1
        node.addChild(post)

        let board = SKShapeNode(rectOf: CGSize(width: 100, height: 35), cornerRadius: 9)
        board.position = CGPoint(x: 0, y: 62)
        board.fillColor = YumakInk.ink.withAlphaComponent(0.84)
        board.strokeColor = tint.withAlphaComponent(0.78)
        board.lineWidth = 1.3
        node.addChild(board)

        let stripe = SKShapeNode(rectOf: CGSize(width: 4, height: 25), cornerRadius: 2)
        stripe.position = CGPoint(x: -44, y: 0)
        stripe.fillColor = tint
        stripe.strokeColor = .clear
        board.addChild(stripe)

        let titleLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        titleLabel.text = title
        titleLabel.fontSize = 8.4
        titleLabel.fontColor = tint
        titleLabel.horizontalAlignmentMode = .left
        titleLabel.verticalAlignmentMode = .center
        titleLabel.position = CGPoint(x: -35, y: 6)
        board.addChild(titleLabel)

        let subtitleLabel = SKLabelNode(fontNamed: "AvenirNext-Medium")
        subtitleLabel.text = subtitle
        subtitleLabel.fontSize = 6.2
        subtitleLabel.fontColor = YumakInk.paper.withAlphaComponent(0.66)
        subtitleLabel.horizontalAlignmentMode = .left
        subtitleLabel.verticalAlignmentMode = .center
        subtitleLabel.position = CGPoint(x: -35, y: -7)
        board.addChild(subtitleLabel)

        board.run(.repeatForever(.sequence([
            .rotate(toAngle: 0.025, duration: 1.6),
            .rotate(toAngle: -0.025, duration: 1.6)
        ])))

        worldLayer.addChild(node)
    }

    private func addWorldSignatureProps() {
        switch chapter {
        case .sewingRoom:
            break
        case .buttonKingdom:
            for index in 0..<4 {
                addButtonProp(
                    at: CGPoint(
                        x: worldWidth * (0.14 + CGFloat(index) * 0.24),
                        y: 205 + CGFloat(index % 2) * 110
                    ),
                    radius: 34 + CGFloat(index % 2) * 12
                )
            }
        case .threadFactory:
            addYarnSpool(at: CGPoint(x: worldWidth * 0.18, y: 220))
            addYarnSpool(at: CGPoint(x: worldWidth * 0.62, y: 250))
            addYarnSpool(at: CGPoint(x: worldWidth * 0.86, y: 215))
        case .giantMachine:
            addGearProp(at: CGPoint(x: worldWidth * 0.18, y: 245), radius: 66)
            addGearProp(at: CGPoint(x: worldWidth * 0.52, y: 300), radius: 44)
            addGearProp(at: CGPoint(x: worldWidth * 0.84, y: 230), radius: 78)
        case .bigBasket:
            for index in 0..<5 {
                addBalloonProp(
                    at: CGPoint(
                        x: worldWidth * (0.12 + CGFloat(index) * 0.19),
                        y: 260 + CGFloat(index % 3) * 70
                    ),
                    radius: 26 + CGFloat(index % 2) * 10
                )
            }
        }
    }

    private func addButtonProp(at point: CGPoint, radius: CGFloat) {
        let node = SKNode()
        node.position = point
        node.zPosition = -172

        let button = SKShapeNode(circleOfRadius: radius)
        button.fillColor = chapter.accent.withAlphaComponent(0.22)
        button.strokeColor = chapter.edge.withAlphaComponent(0.22)
        button.lineWidth = 2
        node.addChild(button)

        let inner = SKShapeNode(circleOfRadius: radius * 0.62)
        inner.strokeColor = YumakInk.paper.withAlphaComponent(0.20)
        inner.lineWidth = 1.4
        inner.fillColor = .clear
        node.addChild(inner)

        for index in 0..<4 {
            let hole = SKShapeNode(circleOfRadius: max(2, radius * 0.09))
            hole.position = CGPoint(
                x: CGFloat(index % 2 == 0 ? -1 : 1) * radius * 0.27,
                y: CGFloat(index < 2 ? 1 : -1) * radius * 0.27
            )
            hole.fillColor = chapter.edge.withAlphaComponent(0.28)
            hole.strokeColor = .clear
            node.addChild(hole)
        }
        worldLayer.addChild(node)
    }

    private func addGearProp(at point: CGPoint, radius: CGFloat) {
        let node = SKNode()
        node.position = point
        node.zPosition = -172

        let ring = SKShapeNode(circleOfRadius: radius)
        ring.fillColor = chapter.accent.withAlphaComponent(0.10)
        ring.strokeColor = chapter.accent.withAlphaComponent(0.28)
        ring.lineWidth = 5
        node.addChild(ring)

        let inner = SKShapeNode(circleOfRadius: radius * 0.34)
        inner.fillColor = chapter.backdrop.withAlphaComponent(0.38)
        inner.strokeColor = chapter.accent.withAlphaComponent(0.22)
        inner.lineWidth = 3
        node.addChild(inner)

        for index in 0..<12 {
            let angle = Double(index) * Double.pi / 6
            let tooth = SKShapeNode(rectOf: CGSize(width: radius * 0.17, height: radius * 0.30), cornerRadius: 3)
            tooth.position = CGPoint(
                x: CGFloat(cos(angle)) * radius * 1.04,
                y: CGFloat(sin(angle)) * radius * 1.04
            )
            tooth.zRotation = CGFloat(angle)
            tooth.fillColor = chapter.accent.withAlphaComponent(0.18)
            tooth.strokeColor = .clear
            node.addChild(tooth)
        }
        worldLayer.addChild(node)
    }

    private func addBalloonProp(at point: CGPoint, radius: CGFloat) {
        let node = SKNode()
        node.position = point
        node.zPosition = -172

        let balloon = SKShapeNode(circleOfRadius: radius)
        balloon.fillColor = levelTint.withAlphaComponent(0.34)
        balloon.strokeColor = YumakInk.paper.withAlphaComponent(0.44)
        balloon.lineWidth = 1.5
        node.addChild(balloon)

        let inner = SKShapeNode(circleOfRadius: radius * 0.78)
        inner.position = CGPoint(x: 0, y: radius * 0.06)
        inner.fillColor = backdropAccent.withAlphaComponent(0.18)
        inner.strokeColor = .clear
        node.addChild(inner)

        let shine = SKShapeNode(ellipseOf: CGSize(width: radius * 0.40, height: radius * 0.62))
        shine.position = CGPoint(x: -radius * 0.30, y: radius * 0.26)
        shine.zRotation = -0.42
        shine.fillColor = YumakInk.paper.withAlphaComponent(0.38)
        shine.strokeColor = .clear
        node.addChild(shine)

        let rim = SKShapeNode(circleOfRadius: radius + 3)
        rim.fillColor = .clear
        rim.strokeColor = YumakInk.gold.withAlphaComponent(0.24)
        rim.lineWidth = 1
        node.addChild(rim)

        let basket = SKShapeNode(rectOf: CGSize(width: 13, height: 9), cornerRadius: 3)
        basket.position = CGPoint(x: 0, y: -radius - 13)
        basket.fillColor = YumakInk.gold.withAlphaComponent(0.82)
        basket.strokeColor = YumakInk.ink.withAlphaComponent(0.24)
        basket.lineWidth = 0.8
        node.addChild(basket)

        for side: CGFloat in [-1, 1] {
            let string = SKShapeNode()
            let path = CGMutablePath()
            path.move(to: CGPoint(x: side * radius * 0.28, y: -radius * 0.86))
            path.addLine(to: CGPoint(x: side * 4, y: -radius - 8))
            string.path = path
            string.strokeColor = YumakInk.ink.withAlphaComponent(0.20)
            string.lineWidth = 0.9
            string.fillColor = .clear
            node.addChild(string)
        }

        worldLayer.addChild(node)
    }

    private func addParallaxBackdrop(variant: Int) {
        let span = worldWidth + 1800

        let far = SKNode()
        far.zPosition = -198
        worldLayer.addChild(far)
        farParallax = far

        let mid = SKNode()
        mid.zPosition = -196
        worldLayer.addChild(mid)
        midParallax = mid

        for index in 0..<7 {
            let radius = CGFloat(70 + (index * 47 + variant * 23) % 130)
            let orb = SKShapeNode(circleOfRadius: radius)
            orb.position = CGPoint(
                x: -900 + CGFloat(index) * span / 9,
                y: CGFloat(250 + (index * 97 + variant * 41) % 260)
            )
            let alpha: CGFloat = chapter == .giantMachine ? 0.085 : 0.055
            orb.fillColor = (index % 2 == 0 ? levelTint : backdropAccent)
                .withAlphaComponent(alpha)
            orb.strokeColor = .clear
            far.addChild(orb)

            let duration = 4.0 + Double(index % 3)
            orb.run(.repeatForever(.sequence([
                .moveBy(x: 0, y: 10, duration: duration),
                .moveBy(x: 0, y: -10, duration: duration)
            ])))
        }

        for index in 0..<4 {
            let arch = SKShapeNode(rectOf: CGSize(width: 190, height: 280), cornerRadius: 95)
            arch.position = CGPoint(x: -700 + CGFloat(index) * span / 5, y: 320)
            arch.fillColor = chapter.groundTop.withAlphaComponent(0.07)
            arch.strokeColor = .clear
            mid.addChild(arch)
        }
    }

    private func addSignatureBackdrop(variant: Int) {
        switch chapter {
        case .sewingRoom, .threadFactory:
            switch variant {
            case 0:
                addYarnSpool(at: CGPoint(x: worldWidth * 0.22, y: 235))
            case 1:
                addEmbroideryHoop(at: CGPoint(x: worldWidth * 0.76, y: 390))
            case 2:
                addLanternCluster(at: CGPoint(x: worldWidth * 0.52, y: 390))
            case 3:
                addYarnSpool(at: CGPoint(x: worldWidth * 0.24, y: 240))
                addLanternCluster(at: CGPoint(x: worldWidth * 0.74, y: 390))
            case 4:
                addEmbroideryHoop(at: CGPoint(x: worldWidth * 0.22, y: 340))
                addYarnSpool(at: CGPoint(x: worldWidth * 0.72, y: 235))
            default:
                addLanternCluster(at: CGPoint(x: worldWidth * 0.20, y: 360))
                addEmbroideryHoop(at: CGPoint(x: worldWidth * 0.76, y: 320))
            }
        case .buttonKingdom, .bigBasket:
            switch variant {
            case 0:
                addGreenhouseArch(at: CGPoint(x: worldWidth * 0.30, y: 250))
            case 1:
                addPergola(at: CGPoint(x: worldWidth * 0.68, y: 250))
            case 2:
                addGiantFlowers(at: CGPoint(x: worldWidth * 0.24, y: 190))
            case 3:
                addPergola(at: CGPoint(x: worldWidth * 0.66, y: 250))
                addGiantFlowers(at: CGPoint(x: worldWidth * 0.24, y: 190))
            case 4:
                addGreenhouseArch(at: CGPoint(x: worldWidth * 0.70, y: 250))
                addGiantFlowers(at: CGPoint(x: worldWidth * 0.22, y: 190))
            default:
                addPergola(at: CGPoint(x: worldWidth * 0.26, y: 250))
                addGreenhouseArch(at: CGPoint(x: worldWidth * 0.74, y: 250))
            }
        case .giantMachine:
            switch variant {
            case 0:
                addWaterTower(at: CGPoint(x: worldWidth * 0.26, y: 235))
            case 1:
                addKite(at: CGPoint(x: worldWidth * 0.70, y: 440))
            case 2:
                addLanternCluster(at: CGPoint(x: worldWidth * 0.44, y: 410))
            case 3:
                addWaterTower(at: CGPoint(x: worldWidth * 0.24, y: 235))
                addLanternCluster(at: CGPoint(x: worldWidth * 0.76, y: 400))
            case 4:
                addKite(at: CGPoint(x: worldWidth * 0.72, y: 440))
                addLanternCluster(at: CGPoint(x: worldWidth * 0.26, y: 390))
            default:
                addWaterTower(at: CGPoint(x: worldWidth * 0.28, y: 235))
                addKite(at: CGPoint(x: worldWidth * 0.74, y: 440))
            }
        }
    }

    private func addYarnSpool(at point: CGPoint) {
        let node = SKNode()
        node.position = point
        node.zPosition = -174

        let body = SKShapeNode(rectOf: CGSize(width: 82, height: 104), cornerRadius: 28)
        body.fillColor = backdropAccent.withAlphaComponent(0.36)
        body.strokeColor = YumakInk.ink.withAlphaComponent(0.16)
        body.lineWidth = 1.2
        node.addChild(body)

        for index in 0..<6 {
            let thread = SKShapeNode(rectOf: CGSize(width: 64, height: 3), cornerRadius: 1.5)
            thread.position = CGPoint(x: 0, y: -40 + CGFloat(index) * 16)
            thread.zRotation = -0.16
            thread.fillColor = YumakInk.paper.withAlphaComponent(0.32)
            thread.strokeColor = .clear
            node.addChild(thread)
        }

        for side: CGFloat in [-1, 1] {
            let disc = SKShapeNode(rectOf: CGSize(width: 102, height: 18), cornerRadius: 8)
            disc.position = CGPoint(x: 0, y: side * 56)
            disc.fillColor = YumakInk.gold.withAlphaComponent(0.48)
            disc.strokeColor = YumakInk.ink.withAlphaComponent(0.18)
            disc.lineWidth = 1
            node.addChild(disc)
        }

        let axle = SKShapeNode(circleOfRadius: 13)
        axle.fillColor = YumakInk.gold.withAlphaComponent(0.66)
        axle.strokeColor = YumakInk.ink.withAlphaComponent(0.22)
        axle.lineWidth = 1.2
        node.addChild(axle)

        let hole = SKShapeNode(circleOfRadius: 5)
        hole.fillColor = YumakInk.ink.withAlphaComponent(0.24)
        hole.strokeColor = .clear
        node.addChild(hole)

        let loose = CGMutablePath()
        loose.move(to: CGPoint(x: 38, y: -46))
        loose.addQuadCurve(
            to: CGPoint(x: 68, y: -24),
            control: CGPoint(x: 58, y: -48)
        )
        let threadEnd = SKShapeNode(path: loose)
        threadEnd.strokeColor = backdropAccent.withAlphaComponent(0.7)
        threadEnd.lineWidth = 2
        threadEnd.lineCap = .round
        threadEnd.fillColor = .clear
        node.addChild(threadEnd)

        worldLayer.addChild(node)
    }

    private func addEmbroideryHoop(at point: CGPoint) {
        let node = SKNode()
        node.position = point
        node.zPosition = -175

        let hanger = SKShapeNode(rectOf: CGSize(width: 1.5, height: 130))
        hanger.position = CGPoint(x: 0, y: 118)
        hanger.fillColor = YumakInk.ink.withAlphaComponent(0.12)
        hanger.strokeColor = .clear
        node.addChild(hanger)

        let outer = SKShapeNode(circleOfRadius: 52)
        outer.fillColor = .clear
        outer.strokeColor = YumakInk.gold.withAlphaComponent(0.58)
        outer.lineWidth = 5
        node.addChild(outer)

        let fabric = SKShapeNode(circleOfRadius: 44)
        fabric.fillColor = YumakInk.paper.withAlphaComponent(0.34)
        fabric.strokeColor = .clear
        node.addChild(fabric)

        let inner = SKShapeNode(circleOfRadius: 46)
        inner.fillColor = .clear
        inner.strokeColor = backdropAccent.withAlphaComponent(0.5)
        inner.lineWidth = 2
        node.addChild(inner)

        let stitches: [(CGFloat, CGFloat)] = [(-16, 12), (12, 18), (-4, -14), (18, -6)]
        for (x, y) in stitches {
            let path = CGMutablePath()
            path.move(to: CGPoint(x: x - 4, y: y - 4))
            path.addLine(to: CGPoint(x: x + 4, y: y + 4))
            path.move(to: CGPoint(x: x - 4, y: y + 4))
            path.addLine(to: CGPoint(x: x + 4, y: y - 4))
            let stitch = SKShapeNode(path: path)
            stitch.strokeColor = backdropAccent.withAlphaComponent(0.65)
            stitch.lineWidth = 1.4
            stitch.lineCap = .round
            stitch.fillColor = .clear
            node.addChild(stitch)
        }

        node.run(.repeatForever(.sequence([
            .rotate(toAngle: 0.025, duration: 3.4),
            .rotate(toAngle: -0.025, duration: 3.4)
        ])))

        worldLayer.addChild(node)
    }

    private func addLanternCluster(at point: CGPoint) {
        let node = SKNode()
        node.position = point
        node.zPosition = -173

        let spots: [(CGFloat, CGFloat, CGFloat, UIColor)] = [
            (-38, 2, 12, YumakInk.gold),
            (0, 26, 16, backdropAccent),
            (40, -4, 10, YumakInk.rose)
        ]

        for (index, spot) in spots.enumerated() {
            let (x, y, radius, color) = spot
            let string = SKShapeNode(rectOf: CGSize(width: 1, height: 95))
            string.position = CGPoint(x: x, y: y + radius + 47)
            string.fillColor = YumakInk.ink.withAlphaComponent(0.12)
            string.strokeColor = .clear
            node.addChild(string)

            let glow = SKShapeNode(circleOfRadius: radius * 1.9)
            glow.position = CGPoint(x: x, y: y)
            glow.fillColor = color.withAlphaComponent(0.07)
            glow.strokeColor = .clear
            node.addChild(glow)

            let lantern = SKShapeNode(circleOfRadius: radius)
            lantern.position = CGPoint(x: x, y: y)
            lantern.fillColor = color.withAlphaComponent(0.55)
            lantern.strokeColor = YumakInk.paper.withAlphaComponent(0.35)
            lantern.lineWidth = 1.2
            node.addChild(lantern)

            let cap = SKShapeNode(rectOf: CGSize(width: radius * 0.8, height: 3), cornerRadius: 1.5)
            cap.position = CGPoint(x: x, y: y + radius - 1)
            cap.fillColor = YumakInk.teal.withAlphaComponent(0.45)
            cap.strokeColor = .clear
            node.addChild(cap)

            lantern.run(.repeatForever(.sequence([
                .moveBy(x: 0, y: 4, duration: 2.2 + Double(index) * 0.35),
                .moveBy(x: 0, y: -4, duration: 2.2 + Double(index) * 0.35)
            ])))
        }

        worldLayer.addChild(node)
    }

    private func addGreenhouseArch(at point: CGPoint) {
        let node = SKNode()
        node.position = point
        node.zPosition = -176

        let arch = SKShapeNode(rectOf: CGSize(width: 220, height: 270), cornerRadius: 110)
        arch.fillColor = YumakInk.paleMint.withAlphaComponent(0.10)
        arch.strokeColor = backdropAccent.withAlphaComponent(0.28)
        arch.lineWidth = 2
        node.addChild(arch)

        let inner = SKShapeNode(rectOf: CGSize(width: 198, height: 248), cornerRadius: 99)
        inner.fillColor = .clear
        inner.strokeColor = YumakInk.white.withAlphaComponent(0.18)
        inner.lineWidth = 1.2
        node.addChild(inner)

        for x: CGFloat in [-58, 0, 58] {
            let mullion = SKShapeNode(rectOf: CGSize(width: 2, height: 248))
            mullion.position = CGPoint(x: x, y: 0)
            mullion.fillColor = YumakInk.ink.withAlphaComponent(0.09)
            mullion.strokeColor = .clear
            node.addChild(mullion)
        }

        let cross = SKShapeNode(rectOf: CGSize(width: 198, height: 2))
        cross.position = CGPoint(x: 0, y: 22)
        cross.fillColor = YumakInk.ink.withAlphaComponent(0.09)
        cross.strokeColor = .clear
        node.addChild(cross)

        for (x, size) in [(-CGFloat(76), CGFloat(20)), (CGFloat(74), CGFloat(26))] {
            let leaf = SKShapeNode(ellipseOf: CGSize(width: size, height: size * 1.5))
            leaf.position = CGPoint(x: x, y: -124)
            leaf.zRotation = x < 0 ? -0.35 : 0.35
            leaf.fillColor = UIColor(red: 0.36, green: 0.58, blue: 0.38, alpha: 0.42)
            leaf.strokeColor = .clear
            node.addChild(leaf)
        }

        worldLayer.addChild(node)
    }

    private func addPergola(at point: CGPoint) {
        let node = SKNode()
        node.position = point
        node.zPosition = -176

        for side: CGFloat in [-1, 1] {
            let post = SKShapeNode(rectOf: CGSize(width: 10, height: 155), cornerRadius: 3)
            post.position = CGPoint(x: side * 74, y: 0)
            post.fillColor = YumakInk.teal.withAlphaComponent(0.48)
            post.strokeColor = .clear
            node.addChild(post)
        }

        let beam = SKShapeNode(rectOf: CGSize(width: 190, height: 12), cornerRadius: 4)
        beam.position = CGPoint(x: 0, y: 78)
        beam.fillColor = YumakInk.teal.withAlphaComponent(0.58)
        beam.strokeColor = .clear
        node.addChild(beam)

        for index in 0..<4 {
            let x = -66 + CGFloat(index) * 44
            let vine = CGMutablePath()
            vine.move(to: CGPoint(x: x, y: 76))
            vine.addQuadCurve(
                to: CGPoint(x: x + 12, y: 16),
                control: CGPoint(x: x - 10, y: 46)
            )
            let strand = SKShapeNode(path: vine)
            strand.strokeColor = UIColor(red: 0.36, green: 0.58, blue: 0.38, alpha: 0.42)
            strand.lineWidth = 1.8
            strand.fillColor = .clear
            strand.lineCap = .round
            node.addChild(strand)

            for leafY: CGFloat in [52, 32] {
                let leaf = SKShapeNode(ellipseOf: CGSize(width: 7, height: 11))
                leaf.position = CGPoint(x: x + (leafY > 40 ? -4 : 9), y: leafY)
                leaf.zRotation = leafY > 40 ? -0.5 : 0.4
                leaf.fillColor = UIColor(red: 0.36, green: 0.58, blue: 0.38, alpha: 0.45)
                leaf.strokeColor = .clear
                node.addChild(leaf)
            }
        }

        worldLayer.addChild(node)
    }

    private func addGiantFlowers(at point: CGPoint) {
        // Giant background foliage: layered leaf fans and curling tendrils in
        // muted greens instead of bright flower heads with collectible-looking
        // centres.
        let node = SKNode()
        node.position = point
        node.zPosition = -174

        let leafGreen = UIColor(red: 0.36, green: 0.58, blue: 0.38, alpha: 1)

        for index in 0..<3 {
            let x = CGFloat(index - 1) * 58
            let height = CGFloat(118 + (index % 2) * 46)

            let stemPath = CGMutablePath()
            stemPath.move(to: CGPoint(x: x, y: 0))
            stemPath.addQuadCurve(
                to: CGPoint(x: x + (index % 2 == 0 ? 14 : -14), y: height),
                control: CGPoint(x: x + (index % 2 == 0 ? -12 : 12), y: height * 0.52)
            )
            let stem = SKShapeNode(path: stemPath)
            stem.strokeColor = leafGreen.withAlphaComponent(0.34)
            stem.lineWidth = 3.2
            stem.lineCap = .round
            stem.fillColor = .clear
            node.addChild(stem)

            for leafIndex in 0..<4 {
                let t = 0.28 + CGFloat(leafIndex) * 0.19
                let side: CGFloat = leafIndex % 2 == 0 ? -1 : 1
                let leafPath = CGMutablePath()
                leafPath.move(to: CGPoint(x: x, y: height * t))
                leafPath.addQuadCurve(
                    to: CGPoint(x: x + side * (42 + CGFloat(leafIndex % 2) * 10), y: height * t + 28),
                    control: CGPoint(x: x + side * 25, y: height * t + 36)
                )
                leafPath.addQuadCurve(
                    to: CGPoint(x: x, y: height * t),
                    control: CGPoint(x: x + side * 18, y: height * t - 2)
                )
                leafPath.closeSubpath()
                let leaf = SKShapeNode(path: leafPath)
                leaf.fillColor = (leafIndex == 1 ? backdropAccent : leafGreen)
                    .withAlphaComponent(leafIndex == 1 ? 0.18 : 0.26)
                leaf.strokeColor = YumakInk.paper.withAlphaComponent(0.10)
                leaf.lineWidth = 0.9
                node.addChild(leaf)
            }

            let curlPath = CGMutablePath()
            curlPath.move(to: CGPoint(x: x + (index % 2 == 0 ? 14 : -14), y: height))
            curlPath.addQuadCurve(
                to: CGPoint(x: x + (index % 2 == 0 ? 36 : -36), y: height + 22),
                control: CGPoint(x: x + (index % 2 == 0 ? 28 : -28), y: height + 4)
            )
            let curl = SKShapeNode(path: curlPath)
            curl.strokeColor = leafGreen.withAlphaComponent(0.28)
            curl.lineWidth = 2
            curl.lineCap = .round
            curl.fillColor = .clear
            node.addChild(curl)
        }

        worldLayer.addChild(node)
    }


    private func addWaterTower(at point: CGPoint) {
        let node = SKNode()
        node.position = point
        node.zPosition = -174

        for side: CGFloat in [-1, 1] {
            let leg = SKShapeNode(rectOf: CGSize(width: 8, height: 96), cornerRadius: 2)
            leg.position = CGPoint(x: side * 34, y: -52)
            leg.zRotation = side * 0.12
            leg.fillColor = YumakInk.ink.withAlphaComponent(0.42)
            leg.strokeColor = .clear
            node.addChild(leg)
        }

        let tank = SKShapeNode(rectOf: CGSize(width: 98, height: 72), cornerRadius: 14)
        tank.position = CGPoint(x: 0, y: 36)
        tank.fillColor = YumakInk.teal.withAlphaComponent(0.42)
        tank.strokeColor = YumakInk.ink.withAlphaComponent(0.18)
        tank.lineWidth = 1.4
        node.addChild(tank)

        for y: CGFloat in [20, 52] {
            let band = SKShapeNode(rectOf: CGSize(width: 98, height: 4))
            band.position = CGPoint(x: 0, y: y)
            band.fillColor = YumakInk.paper.withAlphaComponent(0.18)
            band.strokeColor = .clear
            node.addChild(band)
        }

        let roofPath = CGMutablePath()
        roofPath.move(to: CGPoint(x: -56, y: 72))
        roofPath.addLine(to: CGPoint(x: 0, y: 108))
        roofPath.addLine(to: CGPoint(x: 56, y: 72))
        roofPath.closeSubpath()
        let roof = SKShapeNode(path: roofPath)
        roof.fillColor = YumakInk.ink.withAlphaComponent(0.55)
        roof.strokeColor = .clear
        node.addChild(roof)

        let ladder = SKShapeNode(rectOf: CGSize(width: 2, height: 92))
        ladder.position = CGPoint(x: 58, y: -36)
        ladder.fillColor = YumakInk.ink.withAlphaComponent(0.30)
        ladder.strokeColor = .clear
        node.addChild(ladder)

        worldLayer.addChild(node)
    }

    private func addKite(at point: CGPoint) {
        let node = SKNode()
        node.position = point
        node.zPosition = -173

        let line = SKShapeNode(rectOf: CGSize(width: 1.2, height: 190))
        line.position = CGPoint(x: 0, y: 152)
        line.fillColor = YumakInk.ink.withAlphaComponent(0.16)
        line.strokeColor = .clear
        node.addChild(line)

        let diamond = CGMutablePath()
        diamond.move(to: CGPoint(x: 0, y: 70))
        diamond.addLine(to: CGPoint(x: 44, y: 20))
        diamond.addLine(to: CGPoint(x: 0, y: -34))
        diamond.addLine(to: CGPoint(x: -44, y: 20))
        diamond.closeSubpath()
        let kite = SKShapeNode(path: diamond)
        kite.fillColor = backdropAccent.withAlphaComponent(0.38)
        kite.strokeColor = YumakInk.ink.withAlphaComponent(0.22)
        kite.lineWidth = 1.5
        node.addChild(kite)

        let spine = SKShapeNode(rectOf: CGSize(width: 1.5, height: 104))
        spine.fillColor = YumakInk.ink.withAlphaComponent(0.28)
        spine.strokeColor = .clear
        node.addChild(spine)

        let cross = SKShapeNode(rectOf: CGSize(width: 88, height: 1.5))
        cross.position = CGPoint(x: 0, y: 20)
        cross.fillColor = YumakInk.ink.withAlphaComponent(0.28)
        cross.strokeColor = .clear
        node.addChild(cross)

        let tailPath = CGMutablePath()
        tailPath.move(to: CGPoint(x: 0, y: -34))
        tailPath.addQuadCurve(
            to: CGPoint(x: 34, y: -118),
            control: CGPoint(x: -18, y: -78)
        )
        let tail = SKShapeNode(path: tailPath)
        tail.strokeColor = backdropAccent.withAlphaComponent(0.55)
        tail.lineWidth = 1.6
        tail.fillColor = .clear
        tail.lineCap = .round
        node.addChild(tail)

        let bowX: [CGFloat] = [4, 16, 27]
        let bowY: [CGFloat] = [-54, -82, -108]
        for index in 0..<3 {
            let bow = SKShapeNode(circleOfRadius: 3)
            bow.position = CGPoint(x: bowX[index], y: bowY[index])
            bow.fillColor = YumakInk.rose.withAlphaComponent(0.55)
            bow.strokeColor = .clear
            node.addChild(bow)
        }

        node.run(.repeatForever(.sequence([
            .rotate(toAngle: 0.05, duration: 2.8),
            .rotate(toAngle: -0.05, duration: 2.8)
        ])))

        worldLayer.addChild(node)
    }

    private func addAtelierBackdrop(scene: Int) {
        switch scene {
        case 1: addAtelierLoom()
        case 2: addAtelierLibrary()
        case 3: addAtelierAttic()
        default: addAtelierWindowWall()
        }
    }

    private func addGlideAtmosphere() {
        let tints: [UIColor] = [
            YumakInk.mint,
            YumakInk.paper,
            YumakInk.lavender
        ]
        for index in 0..<8 {
            let x = worldWidth * (0.06 + CGFloat(index) * 0.13)
            let y = CGFloat(170 + (index % 4) * 74)
            let path = CGMutablePath()
            path.move(to: CGPoint(x: x, y: y))
            path.addCurve(
                to: CGPoint(x: x + 54, y: y + 96),
                control1: CGPoint(x: x - 26, y: y + 36),
                control2: CGPoint(x: x + 60, y: y + 56)
            )
            let streak = SKShapeNode(path: path)
            streak.strokeColor = tints[index % tints.count].withAlphaComponent(0.16)
            streak.lineWidth = 1.6
            streak.lineCap = .round
            streak.fillColor = .clear
            streak.zPosition = -160
            worldLayer.addChild(streak)
        }

        for index in 0..<3 {
            let x = worldWidth * (0.24 + CGFloat(index) * 0.30)
            let y = CGFloat(300 + (index % 2) * 100)
            let canopy = SKShapeNode()
            let path = CGMutablePath()
            path.move(to: CGPoint(x: -22, y: 0))
            path.addCurve(
                to: CGPoint(x: 22, y: 0),
                control1: CGPoint(x: -20, y: 24),
                control2: CGPoint(x: 20, y: 24)
            )
            path.closeSubpath()
            canopy.path = path
            canopy.position = CGPoint(x: x, y: y)
            canopy.fillColor = YumakInk.scarfPurple.withAlphaComponent(0.12)
            canopy.strokeColor = YumakInk.lavender.withAlphaComponent(0.18)
            canopy.lineWidth = 1
            canopy.zPosition = -159
            worldLayer.addChild(canopy)
            canopy.run(.repeatForever(.sequence([
                .moveBy(x: 0, y: 8, duration: 2.2 + Double(index) * 0.3),
                .moveBy(x: 0, y: -8, duration: 2.2 + Double(index) * 0.3)
            ])))
        }

        for index in 0..<5 {
            let cloud = SKNode()
            cloud.position = CGPoint(
                x: worldWidth * (0.10 + CGFloat(index) * 0.20),
                y: 330 + CGFloat(index % 3) * 58
            )
            cloud.zPosition = -158
            for puff in 0..<3 {
                let oval = SKShapeNode(ellipseOf: CGSize(
                    width: 58 + CGFloat(puff) * 18,
                    height: 22 + CGFloat(puff % 2) * 8
                ))
                oval.position = CGPoint(x: CGFloat(puff - 1) * 25, y: CGFloat(puff % 2) * 5)
                oval.fillColor = (index % 2 == 0 ? YumakInk.paper : YumakInk.lavender)
                    .withAlphaComponent(0.10)
                oval.strokeColor = .clear
                cloud.addChild(oval)
            }
            worldLayer.addChild(cloud)
            cloud.run(.repeatForever(.sequence([
                .moveBy(x: 12, y: 4, duration: 4.5 + Double(index) * 0.4),
                .moveBy(x: -12, y: -4, duration: 4.5 + Double(index) * 0.4)
            ])))
        }

        for index in 0..<3 {
            let x = worldWidth * (0.28 + CGFloat(index) * 0.22)
            let column = SKShapeNode(rectOf: CGSize(width: 2, height: 260), cornerRadius: 1)
            column.position = CGPoint(x: x, y: 285)
            column.fillColor = YumakInk.mint.withAlphaComponent(0.10)
            column.strokeColor = .clear
            column.zPosition = -156
            worldLayer.addChild(column)

            for chevronIndex in 0..<4 {
                let chevron = SKShapeNode()
                let path = CGMutablePath()
                path.move(to: CGPoint(x: -7, y: -4))
                path.addLine(to: CGPoint(x: 0, y: 4))
                path.addLine(to: CGPoint(x: 7, y: -4))
                chevron.path = path
                chevron.strokeColor = YumakInk.mint.withAlphaComponent(0.34)
                chevron.lineWidth = 1.6
                chevron.lineCap = .round
                chevron.fillColor = .clear
                chevron.position = CGPoint(
                    x: x,
                    y: 170 + CGFloat(chevronIndex) * 58
                )
                chevron.zPosition = -155
                worldLayer.addChild(chevron)
                chevron.run(.repeatForever(.sequence([
                    .wait(forDuration: Double(chevronIndex) * 0.22),
                    .group([
                        .moveBy(x: 0, y: 44, duration: 1.9),
                        .fadeAlpha(to: 0.05, duration: 1.9)
                    ]),
                    .run {
                        chevron.position.y -= 44
                        chevron.alpha = 1
                    }
                ])))
            }
        }
    }

    private func addEditorialBackdrop(variant: Int) {
        let w = worldWidth
        let h = worldHeight
        let extendedWidth = w + backdropLeftOverscan
        let extendedCenterX = (w - backdropLeftOverscan) / 2
        let tint = levelTint
        let accent = chapter.accent
        let paper = YumakInk.paper
        let ink = YumakInk.ink
        let gold = YumakInk.gold

        // Restrained, oversized shapes give each level a poster-like
        // composition without competing with the playable lane.
        let topBand = SKShapeNode(rectOf: CGSize(width: extendedWidth, height: 54))
        topBand.position = CGPoint(x: extendedCenterX, y: h * 0.55)
        topBand.fillColor = accent.withAlphaComponent(0.045)
        topBand.strokeColor = .clear
        topBand.zPosition = -193
        worldLayer.addChild(topBand)

        let bottomBand = SKShapeNode(rectOf: CGSize(width: extendedWidth, height: 86))
        bottomBand.position = CGPoint(x: extendedCenterX, y: 43)
        bottomBand.fillColor = tint.withAlphaComponent(0.05)
        bottomBand.strokeColor = .clear
        bottomBand.zPosition = -193
        worldLayer.addChild(bottomBand)

        switch variant % 6 {
        case 0:
            let disc = SKShapeNode(circleOfRadius: 150)
            disc.position = CGPoint(x: w * 0.22, y: h * 0.64)
            disc.fillColor = tint.withAlphaComponent(0.10)
            disc.strokeColor = .clear
            disc.zPosition = -193
            worldLayer.addChild(disc)

            let ring = SKShapeNode(circleOfRadius: 210)
            ring.position = disc.position
            ring.fillColor = .clear
            ring.strokeColor = paper.withAlphaComponent(0.11)
            ring.lineWidth = 16
            ring.zPosition = -193
            worldLayer.addChild(ring)

            let bead = SKShapeNode(circleOfRadius: 7)
            bead.position = CGPoint(x: disc.position.x + 210, y: disc.position.y)
            bead.fillColor = gold.withAlphaComponent(0.55)
            bead.strokeColor = .clear
            bead.zPosition = -192.8
            worldLayer.addChild(bead)

        case 1:
            let arch = SKShapeNode(
                rectOf: CGSize(width: w * 0.32, height: h * 0.70),
                cornerRadius: 220
            )
            arch.position = CGPoint(x: w * 0.72, y: h * 0.48)
            arch.fillColor = accent.withAlphaComponent(0.055)
            arch.strokeColor = paper.withAlphaComponent(0.12)
            arch.lineWidth = 8
            arch.zPosition = -193
            worldLayer.addChild(arch)

            let inner = SKShapeNode(
                rectOf: CGSize(width: w * 0.32 - 26, height: h * 0.70 - 26),
                cornerRadius: 208
            )
            inner.position = arch.position
            inner.fillColor = .clear
            inner.strokeColor = tint.withAlphaComponent(0.12)
            inner.lineWidth = 2
            inner.zPosition = -192.9
            worldLayer.addChild(inner)

        case 2:
            for index in 0..<3 {
                let bar = SKShapeNode(
                    rectOf: CGSize(width: w * 0.055, height: h * 0.58),
                    cornerRadius: 26
                )
                bar.position = CGPoint(
                    x: w * (0.17 + CGFloat(index) * 0.07),
                    y: h * 0.52
                )
                bar.fillColor = (index % 2 == 0 ? tint : accent)
                    .withAlphaComponent(index == 1 ? 0.085 : 0.055)
                bar.strokeColor = .clear
                bar.zPosition = -193
                worldLayer.addChild(bar)
            }

        case 3:
            for index in 0..<3 {
                let path = CGMutablePath()
                let y = h * (0.24 + CGFloat(index) * 0.17)
                path.move(to: CGPoint(x: -20, y: y))
                path.addCurve(
                    to: CGPoint(x: w + 20, y: y + h * 0.05),
                    control1: CGPoint(x: w * 0.32, y: y + h * 0.11),
                    control2: CGPoint(x: w * 0.68, y: y - h * 0.09)
                )
                let ribbon = SKShapeNode(path: path)
                ribbon.strokeColor = (index == 1 ? accent : tint)
                    .withAlphaComponent(0.075)
                ribbon.lineWidth = index == 1 ? 26 : 14
                ribbon.lineCap = .round
                ribbon.fillColor = .clear
                ribbon.zPosition = -193
                worldLayer.addChild(ribbon)
            }

        case 4:
            for row in 0..<4 {
                for column in 0..<9 {
                    let dot = SKShapeNode(circleOfRadius: 3)
                    dot.position = CGPoint(
                        x: 70 + CGFloat(column) * 86,
                        y: h * 0.56 + CGFloat(row) * 48
                    )
                    dot.fillColor = (column + row) % 3 == 0
                        ? gold.withAlphaComponent(0.10)
                        : accent.withAlphaComponent(0.07)
                    dot.strokeColor = .clear
                    dot.zPosition = -193
                    worldLayer.addChild(dot)
                }
            }

        default:
            let center = CGPoint(x: w * 0.82, y: h * 0.26)
            for index in 0..<4 {
                let ring = SKShapeNode(circleOfRadius: 92 + CGFloat(index) * 58)
                ring.position = center
                ring.fillColor = .clear
                ring.strokeColor = (index % 2 == 0 ? tint : paper)
                    .withAlphaComponent(0.075)
                ring.lineWidth = 2
                ring.zPosition = -193
                worldLayer.addChild(ring)
            }

            let disc = SKShapeNode(circleOfRadius: 54)
            disc.position = center
            disc.fillColor = gold.withAlphaComponent(0.10)
            disc.strokeColor = gold.withAlphaComponent(0.16)
            disc.lineWidth = 1.4
            disc.zPosition = -192.9
            worldLayer.addChild(disc)
        }

        // A barely-there vertical grid ties the compositions together.
        for index in 1..<5 {
            let line = SKShapeNode(rectOf: CGSize(width: 1, height: h * 0.66))
            line.position = CGPoint(x: w * CGFloat(index) / 5, y: h * 0.46)
            line.fillColor = ink.withAlphaComponent(0.035)
            line.strokeColor = .clear
            line.zPosition = -193
            worldLayer.addChild(line)
        }

        // Oversized level number as an editorial watermark near the start.
        let number = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        number.text = isDailyMode ? "GÜN" : String(format: "%02d", levelIndex + 1)
        number.fontSize = 190
        number.fontColor = paper.withAlphaComponent(0.045)
        number.horizontalAlignmentMode = .right
        number.verticalAlignmentMode = .center
        number.position = CGPoint(x: w * 0.14, y: h * 0.45)
        number.zPosition = -192.7
        worldLayer.addChild(number)
    }

    private func addModernHorizon() {
        let w = worldWidth
        let h = worldHeight
        let accent = chapter.accent

        let arch = SKShapeNode(
            rectOf: CGSize(width: w * 0.52, height: h * 0.64),
            cornerRadius: 130
        )
        arch.position = CGPoint(x: w * 0.50, y: h * 0.46)
        arch.fillColor = (chapter == .giantMachine ? YumakInk.paper : accent)
            .withAlphaComponent(0.045)
        arch.strokeColor = accent.withAlphaComponent(0.10)
        arch.lineWidth = 2
        arch.zPosition = -194
        worldLayer.addChild(arch)

        let orb = SKShapeNode(circleOfRadius: h * 0.18)
        orb.position = CGPoint(x: w * 0.78, y: h * 0.78)
        orb.fillColor = (chapter == .giantMachine ? YumakInk.paper : YumakInk.gold)
            .withAlphaComponent(0.10)
        orb.strokeColor = accent.withAlphaComponent(0.10)
        orb.lineWidth = 1.4
        orb.zPosition = -194
        worldLayer.addChild(orb)

        for index in 0..<2 {
            let ring = SKShapeNode(circleOfRadius: h * (0.22 + CGFloat(index) * 0.045))
            ring.position = orb.position
            ring.fillColor = .clear
            ring.strokeColor = (index == 0 ? accent : YumakInk.paper)
                .withAlphaComponent(0.08)
            ring.lineWidth = 1
            ring.zPosition = -195
            worldLayer.addChild(ring)
        }

        let ribbonColors: [UIColor] = [
            accent,
            YumakInk.lavender,
            YumakInk.gold
        ]
        for index in 0..<3 {
            let path = CGMutablePath()
            let y = h * (0.24 + CGFloat(index) * 0.17)
            path.move(to: CGPoint(x: -backdropLeftOverscan - 30, y: y))
            path.addLine(to: CGPoint(x: -30, y: y))
            path.addCurve(
                to: CGPoint(x: w + 30, y: y + h * 0.06),
                control1: CGPoint(x: w * 0.30, y: y + h * 0.12),
                control2: CGPoint(x: w * 0.68, y: y - h * 0.10)
            )
            let ribbon = SKShapeNode(path: path)
            ribbon.strokeColor = ribbonColors[index].withAlphaComponent(0.065)
            ribbon.lineWidth = 2.2
            ribbon.lineCap = .round
            ribbon.fillColor = .clear
            ribbon.zPosition = -195
            worldLayer.addChild(ribbon)
        }
    }

    private func addChapterSilhouettes() {
        switch chapter {
        case .sewingRoom:
            for index in 0..<4 {
                let x = worldWidth * (0.12 + CGFloat(index) * 0.24)
                addSpoolSilhouette(
                    at: CGPoint(x: x, y: 380 + CGFloat(index % 2) * 90),
                    scale: 1.15 + CGFloat(index % 2) * 0.25
                )
            }
            for index in 0..<3 {
                let x = worldWidth * (0.20 + CGFloat(index) * 0.30)
                addCloudSilhouette(
                    at: CGPoint(x: x, y: worldHeight * 0.82),
                    scale: 1.0 + CGFloat(index % 2) * 0.3
                )
            }
        case .buttonKingdom:
            for index in 0..<4 {
                let x = worldWidth * (0.12 + CGFloat(index) * 0.24)
                addButtonFlower(
                    at: CGPoint(x: x, y: 330 + CGFloat(index % 2) * 80),
                    scale: 0.95 + CGFloat(index % 3) * 0.18
                )
            }
            for index in 0..<3 {
                addCloudSilhouette(
                    at: CGPoint(x: worldWidth * (0.16 + CGFloat(index) * 0.30), y: worldHeight * 0.84),
                    scale: 1.1 + CGFloat(index % 2) * 0.35
                )
            }
        case .threadFactory:
            for index in 0..<5 {
                let x = worldWidth * (0.08 + CGFloat(index) * 0.20)
                addSpoolSilhouette(
                    at: CGPoint(x: x, y: 380 + CGFloat(index % 2) * 100),
                    scale: 1.25 + CGFloat(index % 3) * 0.18
                )
            }
        case .giantMachine:
            for index in 0..<4 {
                let x = worldWidth * (0.12 + CGFloat(index) * 0.24)
                addGearSilhouette(
                    at: CGPoint(x: x, y: 360 + CGFloat(index % 2) * 100),
                    radius: 66 + CGFloat(index % 2) * 26
                )
            }
            for index in 0..<9 {
                let star = SKShapeNode(path: starPath(radius: CGFloat(1.2 + Double(index % 3) * 0.8)))
                star.position = CGPoint(
                    x: worldWidth * (0.06 + CGFloat(index) * 0.105),
                    y: worldHeight * (0.72 + CGFloat(index % 4) * 0.06)
                )
                star.fillColor = (index % 2 == 0 ? YumakInk.gold : YumakInk.paper)
                    .withAlphaComponent(0.16)
                star.strokeColor = .clear
                star.zPosition = -190
                worldLayer.addChild(star)
            }
        case .bigBasket:
            for index in 0..<5 {
                let x = worldWidth * (0.10 + CGFloat(index) * 0.19)
                addBalloonSilhouette(
                    at: CGPoint(x: x, y: 390 + CGFloat(index % 3) * 70),
                    scale: 0.9 + CGFloat(index % 3) * 0.22
                )
            }
            for index in 0..<3 {
                addCloudSilhouette(
                    at: CGPoint(x: worldWidth * (0.14 + CGFloat(index) * 0.34), y: worldHeight * 0.83),
                    scale: 1.2 + CGFloat(index % 2) * 0.3
                )
            }
        }
    }

    private func addSpoolSilhouette(at point: CGPoint, scale: CGFloat) {
        let node = SKNode()
        node.position = point
        node.zPosition = -190
        let width = 74 * scale
        let height = 112 * scale
        let body = SKShapeNode(rectOf: CGSize(width: width, height: height), cornerRadius: 14 * scale)
        body.fillColor = chapter.accent.withAlphaComponent(0.075)
        body.strokeColor = chapter.accent.withAlphaComponent(0.16)
        body.lineWidth = 1.2
        node.addChild(body)
        for index in 0..<4 {
            let thread = SKShapeNode(rectOf: CGSize(width: width * 0.86, height: 5 * scale), cornerRadius: 2)
            thread.position = CGPoint(x: 0, y: -height * 0.28 + CGFloat(index) * height * 0.19)
            thread.fillColor = YumakInk.paper.withAlphaComponent(0.16)
            thread.strokeColor = .clear
            node.addChild(thread)
        }
        for side: CGFloat in [-1, 1] {
            let cap = SKShapeNode(ellipseOf: CGSize(width: width * 1.15, height: 22 * scale))
            cap.position = CGPoint(x: 0, y: side * height * 0.5)
            cap.fillColor = chapter.accent.withAlphaComponent(0.10)
            cap.strokeColor = chapter.edge.withAlphaComponent(0.10)
            cap.lineWidth = 1
            node.addChild(cap)
        }
        worldLayer.addChild(node)
    }

    private func addButtonFlower(at point: CGPoint, scale: CGFloat) {
        // Background botanical fan only: large muted leaf silhouettes instead
        // of a bright flower head, so it can never be mistaken for a pickup.
        let node = SKNode()
        node.position = point
        node.zPosition = -190

        let leafGreen = UIColor(red: 0.36, green: 0.58, blue: 0.38, alpha: 1)
        let stemPath = CGMutablePath()
        stemPath.move(to: .zero)
        stemPath.addQuadCurve(
            to: CGPoint(x: 10 * scale, y: -170 * scale),
            control: CGPoint(x: -18 * scale, y: -90 * scale)
        )
        let stem = SKShapeNode(path: stemPath)
        stem.strokeColor = leafGreen.withAlphaComponent(0.16)
        stem.lineWidth = 5 * scale
        stem.lineCap = .round
        stem.fillColor = .clear
        node.addChild(stem)

        for index in 0..<6 {
            let side: CGFloat = index % 2 == 0 ? -1 : 1
            let lift = CGFloat(index) * 14 * scale
            let leafPath = CGMutablePath()
            leafPath.move(to: CGPoint(x: 0, y: 10 * scale - lift * 0.35))
            leafPath.addQuadCurve(
                to: CGPoint(x: side * 74 * scale, y: 44 * scale - lift * 0.25),
                control: CGPoint(x: side * 38 * scale, y: 66 * scale - lift * 0.25)
            )
            leafPath.addQuadCurve(
                to: CGPoint(x: 0, y: 10 * scale - lift * 0.35),
                control: CGPoint(x: side * 28 * scale, y: -4 * scale - lift * 0.35)
            )
            leafPath.closeSubpath()
            let leaf = SKShapeNode(path: leafPath)
            leaf.zRotation = side * (0.18 + CGFloat(index % 3) * 0.12)
            leaf.fillColor = (index % 2 == 0 ? chapter.accent : leafGreen)
                .withAlphaComponent(index % 2 == 0 ? 0.09 : 0.12)
            leaf.strokeColor = chapter.accent.withAlphaComponent(0.12)
            leaf.lineWidth = 1.0
            node.addChild(leaf)
        }
        worldLayer.addChild(node)
    }


    private func addGearSilhouette(at point: CGPoint, radius: CGFloat) {
        let node = SKNode()
        node.position = point
        node.zPosition = -190
        let gear = SKShapeNode(circleOfRadius: radius)
        gear.fillColor = chapter.accent.withAlphaComponent(0.055)
        gear.strokeColor = chapter.accent.withAlphaComponent(0.14)
        gear.lineWidth = 8
        node.addChild(gear)
        let inner = SKShapeNode(circleOfRadius: radius * 0.44)
        inner.fillColor = .clear
        inner.strokeColor = chapter.accent.withAlphaComponent(0.12)
        inner.lineWidth = 6
        node.addChild(inner)
        for index in 0..<8 {
            let angle = CGFloat(index) * .pi / 4
            let tooth = SKShapeNode(rectOf: CGSize(width: radius * 0.20, height: radius * 0.24), cornerRadius: 3)
            tooth.position = CGPoint(x: cos(angle) * radius * 1.02, y: sin(angle) * radius * 1.02)
            tooth.zRotation = angle
            tooth.fillColor = chapter.accent.withAlphaComponent(0.10)
            tooth.strokeColor = .clear
            node.addChild(tooth)
        }
        worldLayer.addChild(node)
    }

    private func addBalloonSilhouette(at point: CGPoint, scale: CGFloat) {
        let node = SKNode()
        node.position = point
        node.zPosition = -190
        let balloon = SKShapeNode(ellipseOf: CGSize(width: 52 * scale, height: 68 * scale))
        balloon.fillColor = chapter.accent.withAlphaComponent(0.12)
        balloon.strokeColor = chapter.accent.withAlphaComponent(0.16)
        balloon.lineWidth = 1.2
        node.addChild(balloon)
        let knotPath = CGMutablePath()
        knotPath.move(to: CGPoint(x: -5 * scale, y: -34 * scale))
        knotPath.addLine(to: CGPoint(x: 5 * scale, y: -34 * scale))
        knotPath.addLine(to: CGPoint(x: 0, y: -42 * scale))
        knotPath.closeSubpath()
        let knot = SKShapeNode(path: knotPath)
        knot.fillColor = chapter.accent.withAlphaComponent(0.12)
        knot.strokeColor = .clear
        node.addChild(knot)
        let string = SKShapeNode()
        let stringPath = CGMutablePath()
        stringPath.move(to: CGPoint(x: 0, y: -42 * scale))
        stringPath.addQuadCurve(
            to: CGPoint(x: 3 * scale, y: -112 * scale),
            control: CGPoint(x: 10 * scale, y: -76 * scale)
        )
        string.path = stringPath
        string.strokeColor = YumakInk.ink.withAlphaComponent(0.14)
        string.lineWidth = 1
        string.fillColor = .clear
        node.addChild(string)
        worldLayer.addChild(node)
    }

    private func addCloudSilhouette(at point: CGPoint, scale: CGFloat) {
        let node = SKNode()
        node.position = point
        node.zPosition = -191
        for index in 0..<4 {
            let puff = SKShapeNode(ellipseOf: CGSize(width: (70 + CGFloat(index % 2) * 30) * scale, height: 34 * scale))
            puff.position = CGPoint(x: CGFloat(index - 1) * 42 * scale, y: CGFloat(index % 2) * 12 * scale)
            puff.fillColor = YumakInk.paper.withAlphaComponent(0.13)
            puff.strokeColor = .clear
            node.addChild(puff)
        }
        worldLayer.addChild(node)
    }

    private func addLevelMotif(variant: Int) {
        let accent = chapter.accent
        switch variant % 8 {
        case 0:
            let ring = SKShapeNode(circleOfRadius: 88)
            ring.position = CGPoint(x: worldWidth * 0.18, y: worldHeight * 0.56)
            ring.fillColor = .clear
            ring.strokeColor = YumakInk.gold.withAlphaComponent(0.13)
            ring.lineWidth = 10
            ring.zPosition = -189
            worldLayer.addChild(ring)

            let inner = SKShapeNode(circleOfRadius: 58)
            inner.position = ring.position
            inner.fillColor = .clear
            inner.strokeColor = accent.withAlphaComponent(0.10)
            inner.lineWidth = 2
            inner.zPosition = -189
            worldLayer.addChild(inner)
        case 1:
            addButtonFlower(
                at: CGPoint(x: worldWidth * 0.82, y: worldHeight * 0.56),
                scale: 1.45
            )
        case 2:
            addSpoolSilhouette(
                at: CGPoint(x: worldWidth * 0.16, y: worldHeight * 0.62),
                scale: 1.8
            )
        case 3:
            addGearSilhouette(
                at: CGPoint(x: worldWidth * 0.84, y: worldHeight * 0.55),
                radius: 92
            )
        case 4:
            let needlePath = CGMutablePath()
            needlePath.move(to: CGPoint(x: worldWidth * 0.70, y: worldHeight * 0.42))
            needlePath.addLine(to: CGPoint(x: worldWidth * 0.90, y: worldHeight * 0.60))
            let needle = SKShapeNode(path: needlePath)
            needle.strokeColor = YumakInk.gold.withAlphaComponent(0.16)
            needle.lineWidth = 5
            needle.lineCap = .round
            needle.fillColor = .clear
            needle.zPosition = -189
            worldLayer.addChild(needle)

            for index in 0..<7 {
                let star = SKShapeNode(path: starPath(radius: CGFloat(3 + index % 3)))
                star.position = CGPoint(
                    x: worldWidth * (0.66 + CGFloat(index % 4) * 0.055),
                    y: worldHeight * (0.68 + CGFloat(index / 4) * 0.07)
                )
                star.fillColor = (index % 2 == 0 ? YumakInk.gold : YumakInk.paper)
                    .withAlphaComponent(0.16)
                star.strokeColor = .clear
                star.zPosition = -189
                worldLayer.addChild(star)
            }
        case 5:
            addBalloonSilhouette(
                at: CGPoint(x: worldWidth * 0.20, y: worldHeight * 0.64),
                scale: 2.0
            )
        case 6:
            addCloudSilhouette(
                at: CGPoint(x: worldWidth * 0.74, y: worldHeight * 0.74),
                scale: 2.2
            )
        default:
            for index in 0..<3 {
                let path = CGMutablePath()
                let x = worldWidth * (0.18 + CGFloat(index) * 0.08)
                let y = worldHeight * (0.48 + CGFloat(index) * 0.06)
                path.move(to: CGPoint(x: x, y: y))
                path.addCurve(
                    to: CGPoint(x: x + 86, y: y + 42),
                    control1: CGPoint(x: x + 30, y: y - 46),
                    control2: CGPoint(x: x + 74, y: y + 82)
                )
                let swirl = SKShapeNode(path: path)
                swirl.strokeColor = (index % 2 == 0 ? accent : YumakInk.lavender)
                    .withAlphaComponent(0.13)
                swirl.lineWidth = 3
                swirl.lineCap = .round
                swirl.fillColor = .clear
                swirl.zPosition = -189
                worldLayer.addChild(swirl)
            }
        }
    }

    private func addFestiveGarlands() {
        let colors: [UIColor] = [
            chapter.accent,
            YumakInk.gold,
            YumakInk.lavender,
            YumakInk.mint,
            YumakInk.rose
        ]

        for line in 0..<2 {
            let baseY = worldHeight * (line == 0 ? 0.64 : 0.79)
            let amplitude: CGFloat = line == 0 ? 16 : 22
            let phase = CGFloat(line) * 1.25
            let path = CGMutablePath()
            let startY = baseY + CGFloat(sin(Double(phase))) * amplitude
            path.move(to: CGPoint(x: -30, y: startY))
            var previous = CGPoint(x: -30, y: startY)
            var x: CGFloat = 210
            while x < worldWidth + 30 {
                let y = baseY + CGFloat(sin(Double(x) * 0.006 + Double(phase))) * amplitude
                path.addQuadCurve(
                    to: CGPoint(x: x, y: y),
                    control: CGPoint(
                        x: previous.x + 105,
                        y: previous.y + (line == 0 ? 15 : -15)
                    )
                )
                previous = CGPoint(x: x, y: y)
                x += 210
            }

            let string = SKShapeNode(path: path)
            string.strokeColor = YumakInk.paper.withAlphaComponent(0.15)
            string.lineWidth = 1.4
            string.lineCap = .round
            string.fillColor = .clear
            string.zPosition = -181
            worldLayer.addChild(string)

            var flagX: CGFloat = 64
            var flagIndex = 0
            while flagX < worldWidth {
                let y = baseY + CGFloat(sin(Double(flagX) * 0.006 + Double(phase))) * amplitude
                let flagPath = CGMutablePath()
                flagPath.move(to: CGPoint(x: -6, y: 0))
                flagPath.addLine(to: CGPoint(x: 6, y: 0))
                flagPath.addLine(to: CGPoint(x: 0, y: -14))
                flagPath.closeSubpath()
                let flag = SKShapeNode(path: flagPath)
                flag.position = CGPoint(x: flagX, y: y - 1)
                flag.fillColor = colors[(flagIndex + line) % colors.count]
                    .withAlphaComponent(0.46)
                flag.strokeColor = YumakInk.ink.withAlphaComponent(0.18)
                flag.lineWidth = 0.7
                flag.zPosition = -180
                worldLayer.addChild(flag)

                if flagIndex % 3 == 1 {
                    let bead = SKShapeNode(circleOfRadius: 2.8)
                    bead.position = CGPoint(x: flagX, y: y - 20)
                    bead.fillColor = colors[(flagIndex + line + 2) % colors.count]
                        .withAlphaComponent(0.58)
                    bead.strokeColor = YumakInk.ink.withAlphaComponent(0.20)
                    bead.lineWidth = 0.6
                    bead.zPosition = -180
                    worldLayer.addChild(bead)
                }

                flagX += 108
                flagIndex += 1
            }
        }
    }

    private func addLightShafts() {
        let colors = [YumakInk.paper, levelTint, chapter.accent]
        for index in 0..<3 {
            let x = worldWidth * (0.16 + CGFloat(index) * 0.29)
            let path = CGMutablePath()
            path.move(to: CGPoint(x: x - 62, y: 116))
            path.addLine(to: CGPoint(x: x + 52, y: 116))
            path.addLine(to: CGPoint(x: x + 218, y: 520))
            path.addLine(to: CGPoint(x: x + 78, y: 520))
            path.closeSubpath()

            let shaft = SKShapeNode(path: path)
            shaft.fillColor = colors[index % colors.count].withAlphaComponent(0.035)
            shaft.strokeColor = .clear
            shaft.zPosition = -197
            worldLayer.addChild(shaft)
            shaft.run(.repeatForever(.sequence([
                .wait(forDuration: Double(index) * 0.7),
                .fadeAlpha(to: 0.45, duration: 2.2),
                .fadeAlpha(to: 1.0, duration: 2.2)
            ])))
        }
    }

    private func addForegroundFibers() {
        let fibers = [YumakInk.lavender, YumakInk.paper, YumakInk.gold]
        for index in 0..<9 {
            let fiber = SKShapeNode(
                rectOf: CGSize(width: CGFloat(8 + index % 4) * 1.4, height: 1.3),
                cornerRadius: 0.65
            )
            fiber.position = CGPoint(
                x: CGFloat(index) * worldWidth / 9 + 40,
                y: CGFloat(300 + (index * 47) % 110)
            )
            fiber.zRotation = CGFloat(index) * 0.83
            fiber.fillColor = fibers[index % fibers.count].withAlphaComponent(0.12)
            fiber.strokeColor = .clear
            // Ambient mid-ground accent, never a foreground layer over gameplay.
            fiber.zPosition = -168
            worldLayer.addChild(fiber)
            fiber.run(.repeatForever(.sequence([
                .moveBy(x: 26, y: 12, duration: 5.0 + Double(index % 3)),
                .moveBy(x: -26, y: -12, duration: 5.0 + Double(index % 3))
            ])))
        }
    }

    private func addSoftHalo(at point: CGPoint, radius: CGFloat, color: UIColor, alpha: CGFloat, z: CGFloat) {
        let halo = SKShapeNode(circleOfRadius: radius)
        halo.position = point
        halo.fillColor = color.withAlphaComponent(alpha)
        halo.strokeColor = .clear
        halo.zPosition = z
        worldLayer.addChild(halo)
    }

    private func addHangingBulb(at point: CGPoint, color: UIColor) {
        let cord = SKShapeNode(rectOf: CGSize(width: 1.3, height: 74))
        cord.position = CGPoint(x: point.x, y: point.y + 37)
        cord.fillColor = YumakInk.ink.withAlphaComponent(0.14)
        cord.strokeColor = .clear
        cord.zPosition = -183
        worldLayer.addChild(cord)

        addSoftHalo(at: point, radius: 26, color: color, alpha: 0.10, z: -182.5)

        let bulb = SKShapeNode(circleOfRadius: 5.5)
        bulb.position = point
        bulb.fillColor = color
        bulb.strokeColor = YumakInk.ink.withAlphaComponent(0.18)
        bulb.lineWidth = 0.8
        bulb.zPosition = -182
        worldLayer.addChild(bulb)

        let cap = SKShapeNode(rectOf: CGSize(width: 7, height: 4), cornerRadius: 2)
        cap.position = CGPoint(x: point.x, y: point.y + 7)
        cap.fillColor = YumakInk.teal.withAlphaComponent(0.55)
        cap.strokeColor = .clear
        cap.zPosition = -182
        worldLayer.addChild(cap)
    }

    private func addAtelierLoom() {
        let cx = worldWidth * 0.5
        addSoftHalo(at: CGPoint(x: cx, y: 290), radius: 330, color: levelTint, alpha: 0.08, z: -190)

        for side: CGFloat in [-1, 1] {
            let post = SKShapeNode(rectOf: CGSize(width: 26, height: 430), cornerRadius: 8)
            post.position = CGPoint(x: cx + side * 225, y: 265)
            post.fillColor = YumakInk.teal.withAlphaComponent(0.30)
            post.strokeColor = .clear
            post.zPosition = -187
            worldLayer.addChild(post)
        }

        let beam = SKShapeNode(rectOf: CGSize(width: 486, height: 28), cornerRadius: 10)
        beam.position = CGPoint(x: cx, y: 468)
        beam.fillColor = YumakInk.teal.withAlphaComponent(0.38)
        beam.strokeColor = .clear
        beam.zPosition = -186
        worldLayer.addChild(beam)

        let cloth = SKShapeNode(rectOf: CGSize(width: 390, height: 260), cornerRadius: 12)
        cloth.position = CGPoint(x: cx, y: 326)
        cloth.fillColor = YumakInk.paper.withAlphaComponent(0.08)
        cloth.strokeColor = YumakInk.teal.withAlphaComponent(0.20)
        cloth.lineWidth = 2
        cloth.zPosition = -186
        worldLayer.addChild(cloth)

        let bands = [YumakInk.lavender, YumakInk.rose, YumakInk.gold, YumakInk.mint]
        for index in 0..<6 {
            let band = SKShapeNode(rectOf: CGSize(width: 362, height: 22), cornerRadius: 6)
            band.position = CGPoint(x: cx, y: 432 - CGFloat(index) * 40)
            band.fillColor = bands[index % bands.count].withAlphaComponent(0.20)
            band.strokeColor = .clear
            band.zPosition = -185.5
            worldLayer.addChild(band)
        }

        for index in 0...15 {
            let warp = SKShapeNode(rectOf: CGSize(width: 1.1, height: 250))
            warp.position = CGPoint(x: cx - 180 + CGFloat(index) * 24, y: 328)
            warp.fillColor = YumakInk.paper.withAlphaComponent(0.07)
            warp.strokeColor = .clear
            warp.zPosition = -185
            worldLayer.addChild(warp)
        }

        let heddle = SKShapeNode(rectOf: CGSize(width: 408, height: 8), cornerRadius: 3)
        heddle.position = CGPoint(x: cx, y: 236)
        heddle.fillColor = YumakInk.teal.withAlphaComponent(0.34)
        heddle.strokeColor = .clear
        heddle.zPosition = -185
        worldLayer.addChild(heddle)

        let rugX = worldWidth * 0.15
        for index in 0..<4 {
            let ring = SKShapeNode(ellipseOf: CGSize(
                width: 230 - CGFloat(index) * 42,
                height: 250 - CGFloat(index) * 42
            ))
            ring.position = CGPoint(x: rugX, y: 305)
            ring.fillColor = .clear
            ring.strokeColor = bands[index % bands.count].withAlphaComponent(0.18)
            ring.lineWidth = 5
            ring.zPosition = -187
            worldLayer.addChild(ring)
        }

        for index in 0..<3 {
            let spool = SKShapeNode(rectOf: CGSize(width: 24, height: 58), cornerRadius: 10)
            spool.position = CGPoint(
                x: worldWidth * 0.83 + CGFloat(index) * 38,
                y: 360 - CGFloat(index) * 18
            )
            spool.fillColor = bands[index % bands.count].withAlphaComponent(0.24)
            spool.strokeColor = YumakInk.teal.withAlphaComponent(0.18)
            spool.lineWidth = 1
            spool.zPosition = -184
            worldLayer.addChild(spool)
        }

        for x in [worldWidth * 0.24, worldWidth * 0.76] {
            addHangingBulb(at: CGPoint(x: x, y: 414), color: YumakInk.gold)
        }
    }

    private func addAtelierLibrary() {
        let colors = [YumakInk.mint, YumakInk.lavender, YumakInk.gold, YumakInk.rose]
        var unitX: CGFloat = 150
        var unit = 0
        while unitX < worldWidth {
            let frame = SKShapeNode(rectOf: CGSize(width: 308, height: 330), cornerRadius: 18)
            frame.position = CGPoint(x: unitX, y: 310)
            frame.fillColor = YumakInk.paper.withAlphaComponent(0.05)
            frame.strokeColor = YumakInk.teal.withAlphaComponent(0.22)
            frame.lineWidth = 2
            frame.zPosition = -187
            worldLayer.addChild(frame)

            for row in 0..<3 {
                let shelfY = 205 + CGFloat(row) * 100
                let board = SKShapeNode(rectOf: CGSize(width: 282, height: 8), cornerRadius: 3)
                board.position = CGPoint(x: unitX, y: shelfY - 22)
                board.fillColor = YumakInk.teal.withAlphaComponent(0.30)
                board.strokeColor = .clear
                board.zPosition = -186
                worldLayer.addChild(board)

                for column in 0..<5 {
                    let spoolX = unitX - 112 + CGFloat(column) * 56
                    let spool = SKShapeNode(rectOf: CGSize(width: 18, height: 48), cornerRadius: 8)
                    spool.position = CGPoint(x: spoolX, y: shelfY + 2)
                    spool.fillColor = colors[(row + column + unit) % colors.count]
                        .withAlphaComponent(0.30)
                    spool.strokeColor = YumakInk.paper.withAlphaComponent(0.10)
                    spool.lineWidth = 0.8
                    spool.zPosition = -185
                    worldLayer.addChild(spool)

                    for lineIndex in 0..<3 {
                        let thread = SKShapeNode(rectOf: CGSize(width: 13, height: 1.2))
                        thread.position = CGPoint(x: spoolX, y: shelfY - 8 + CGFloat(lineIndex) * 8)
                        thread.fillColor = YumakInk.paper.withAlphaComponent(0.16)
                        thread.strokeColor = .clear
                        thread.zPosition = -184.5
                        worldLayer.addChild(thread)
                    }
                }
            }

            if unit % 2 == 0 {
                let ladder = SKShapeNode(rectOf: CGSize(width: 14, height: 300), cornerRadius: 7)
                ladder.position = CGPoint(x: unitX + 190, y: 280)
                ladder.zRotation = -0.16
                ladder.fillColor = YumakInk.teal.withAlphaComponent(0.20)
                ladder.strokeColor = .clear
                ladder.zPosition = -186
                worldLayer.addChild(ladder)
                for rung in 0..<5 {
                    let r = SKShapeNode(rectOf: CGSize(width: 36, height: 5), cornerRadius: 2)
                    r.position = CGPoint(x: unitX + 190, y: 170 + CGFloat(rung) * 52)
                    r.zRotation = -0.16
                    r.fillColor = YumakInk.teal.withAlphaComponent(0.22)
                    r.strokeColor = .clear
                    r.zPosition = -185
                    worldLayer.addChild(r)
                }
            }

            unitX += 386
            unit += 1
        }

        for x in [worldWidth * 0.30, worldWidth * 0.70] {
            addHangingBulb(at: CGPoint(x: x, y: 430), color: YumakInk.gold)
        }
    }

    private func addAtelierAttic() {
        let cx = worldWidth * 0.5
        addSoftHalo(at: CGPoint(x: cx, y: 350), radius: 290, color: levelTint, alpha: 0.09, z: -190)

        for side: CGFloat in [-1, 1] {
            let rafter = SKShapeNode(rectOf: CGSize(width: 24, height: 620), cornerRadius: 10)
            rafter.position = CGPoint(x: cx + side * 300, y: 300)
            rafter.zRotation = side * 0.44
            rafter.fillColor = YumakInk.teal.withAlphaComponent(0.20)
            rafter.strokeColor = .clear
            rafter.zPosition = -189
            worldLayer.addChild(rafter)
        }

        let outer = SKShapeNode(circleOfRadius: 160)
        outer.position = CGPoint(x: cx, y: 340)
        outer.fillColor = .clear
        outer.strokeColor = YumakInk.teal.withAlphaComponent(0.34)
        outer.lineWidth = 20
        outer.zPosition = -188
        worldLayer.addChild(outer)

        let smallX = worldWidth * 0.16
        let smallOuter = SKShapeNode(circleOfRadius: 92)
        smallOuter.position = CGPoint(x: smallX, y: 300)
        smallOuter.fillColor = .clear
        smallOuter.strokeColor = YumakInk.teal.withAlphaComponent(0.28)
        smallOuter.lineWidth = 12
        smallOuter.zPosition = -188
        worldLayer.addChild(smallOuter)
        let smallGlass = SKShapeNode(circleOfRadius: 80)
        smallGlass.position = CGPoint(x: smallX, y: 300)
        smallGlass.fillColor = levelSky.top.withAlphaComponent(0.46)
        smallGlass.strokeColor = .clear
        smallGlass.zPosition = -187.6
        worldLayer.addChild(smallGlass)
        let smallMoon = SKShapeNode(circleOfRadius: 24)
        smallMoon.position = CGPoint(x: smallX + 18, y: 312)
        smallMoon.fillColor = YumakInk.gold.withAlphaComponent(0.62)
        smallMoon.strokeColor = .clear
        smallMoon.zPosition = -187.2
        worldLayer.addChild(smallMoon)

        let glass = SKShapeNode(circleOfRadius: 142)
        glass.position = CGPoint(x: cx, y: 340)
        glass.fillColor = levelSky.top.withAlphaComponent(0.52)
        glass.strokeColor = .clear
        glass.zPosition = -187.5
        worldLayer.addChild(glass)

        let moon = SKShapeNode(circleOfRadius: 44)
        moon.position = CGPoint(x: cx + 44, y: 366)
        moon.fillColor = YumakInk.gold.withAlphaComponent(0.68)
        moon.strokeColor = .clear
        moon.zPosition = -187
        worldLayer.addChild(moon)
        addSoftHalo(at: CGPoint(x: cx + 44, y: 366), radius: 68, color: YumakInk.gold, alpha: 0.10, z: -187.2)

        for index in 0..<12 {
            let star = SKShapeNode(circleOfRadius: 1.4 + CGFloat(index % 2) * 0.5)
            star.position = CGPoint(
                x: cx - 112 + CGFloat((index * 67) % 220),
                y: 300 + CGFloat((index * 43) % 100)
            )
            star.fillColor = YumakInk.paper.withAlphaComponent(0.55)
            star.strokeColor = .clear
            star.zPosition = -187
            worldLayer.addChild(star)
        }

        for x in [cx - 62, cx + 62] {
            let bar = SKShapeNode(rectOf: CGSize(width: 6, height: 284), cornerRadius: 3)
            bar.position = CGPoint(x: x, y: 340)
            bar.fillColor = YumakInk.teal.withAlphaComponent(0.30)
            bar.strokeColor = .clear
            bar.zPosition = -186
            worldLayer.addChild(bar)
        }
        for y in [CGFloat(340 - 62), CGFloat(340 + 62)] {
            let bar = SKShapeNode(rectOf: CGSize(width: 284, height: 6), cornerRadius: 3)
            bar.position = CGPoint(x: cx, y: y)
            bar.fillColor = YumakInk.teal.withAlphaComponent(0.30)
            bar.strokeColor = .clear
            bar.zPosition = -186
            worldLayer.addChild(bar)
        }

        for x in [worldWidth * 0.18, worldWidth * 0.82] {
            addHangingBulb(at: CGPoint(x: x, y: 390), color: YumakInk.gold)
        }

        for index in 0..<4 {
            let crate = SKShapeNode(rectOf: CGSize(width: 56, height: 42), cornerRadius: 4)
            crate.position = CGPoint(
                x: worldWidth * 0.10 + CGFloat(index) * 74,
                y: 160 + CGFloat(index % 2) * 42
            )
            crate.fillColor = YumakInk.teal.withAlphaComponent(0.15)
            crate.strokeColor = YumakInk.teal.withAlphaComponent(0.20)
            crate.lineWidth = 2
            crate.zPosition = -187
            worldLayer.addChild(crate)
        }
    }

    private func addGardenGreenhouse() {
        let colors = [YumakInk.mint, YumakInk.lavender, YumakInk.gold, YumakInk.rose]
        for fraction in [0.16, 0.50, 0.84] {
            let cx = worldWidth * CGFloat(fraction)
            addSoftHalo(at: CGPoint(x: cx, y: 290), radius: 240, color: YumakInk.mint, alpha: 0.07, z: -190)

            let arch = SKShapeNode(rectOf: CGSize(width: 360, height: 320), cornerRadius: 180)
            arch.position = CGPoint(x: cx, y: 292)
            arch.fillColor = YumakInk.mint.withAlphaComponent(0.07)
            arch.strokeColor = YumakInk.paper.withAlphaComponent(0.22)
            arch.lineWidth = 6
            arch.zPosition = -188
            worldLayer.addChild(arch)

            for dx in [CGFloat(-110), CGFloat(0), CGFloat(110)] {
                let mullion = SKShapeNode(rectOf: CGSize(width: 4, height: 300), cornerRadius: 2)
                mullion.position = CGPoint(x: cx + dx, y: 290)
                mullion.fillColor = YumakInk.paper.withAlphaComponent(0.12)
                mullion.strokeColor = .clear
                mullion.zPosition = -187.5
                worldLayer.addChild(mullion)
            }
            for dy in [CGFloat(210), CGFloat(300), CGFloat(390)] {
                let mullion = SKShapeNode(rectOf: CGSize(width: 340, height: 4), cornerRadius: 2)
                mullion.position = CGPoint(x: cx, y: dy)
                mullion.fillColor = YumakInk.paper.withAlphaComponent(0.12)
                mullion.strokeColor = .clear
                mullion.zPosition = -187.5
                worldLayer.addChild(mullion)
            }

            let pot = SKShapeNode(rectOf: CGSize(width: 30, height: 24), cornerRadius: 6)
            pot.position = CGPoint(x: cx, y: 432)
            pot.fillColor = YumakInk.teal.withAlphaComponent(0.28)
            pot.strokeColor = .clear
            pot.zPosition = -186
            worldLayer.addChild(pot)
            for index in 0..<3 {
                let vine = CGMutablePath()
                vine.move(to: CGPoint(x: cx, y: 424))
                vine.addQuadCurve(
                    to: CGPoint(x: cx - 16 + CGFloat(index) * 16, y: 380),
                    control: CGPoint(x: cx - 20 + CGFloat(index) * 20, y: 402)
                )
                let stem = SKShapeNode(path: vine)
                stem.strokeColor = colors[index % colors.count].withAlphaComponent(0.35)
                stem.lineWidth = 2
                stem.fillColor = .clear
                stem.zPosition = -185.5
                worldLayer.addChild(stem)
            }
        }

        for index in 0..<14 {
            let leaf = SKShapeNode(ellipseOf: CGSize(width: 42, height: 22))
            leaf.position = CGPoint(
                x: CGFloat(index) * worldWidth / 14 + 20,
                y: 142 + CGFloat(index % 3) * 12
            )
            leaf.zRotation = CGFloat(index % 2 == 0 ? -0.35 : 0.35)
            leaf.fillColor = UIColor(red: 0.36, green: 0.58, blue: 0.38, alpha: 0.22)
            leaf.strokeColor = .clear
            leaf.zPosition = -186
            worldLayer.addChild(leaf)
        }
    }

    private func addGardenPergola() {
        for index in 0..<2 {
            let beam = SKShapeNode(rectOf: CGSize(width: worldWidth + 40, height: 18), cornerRadius: 5)
            beam.position = CGPoint(x: worldWidth / 2, y: 398 - CGFloat(index) * 62)
            beam.fillColor = YumakInk.teal.withAlphaComponent(0.27)
            beam.strokeColor = .clear
            beam.zPosition = -188
            worldLayer.addChild(beam)
        }

        var postX: CGFloat = 90
        while postX < worldWidth {
            let post = SKShapeNode(rectOf: CGSize(width: 16, height: 420), cornerRadius: 6)
            post.position = CGPoint(x: postX, y: 250)
            post.fillColor = YumakInk.teal.withAlphaComponent(0.24)
            post.strokeColor = .clear
            post.zPosition = -189
            worldLayer.addChild(post)
            postX += 430
        }

        let vine = CGMutablePath()
        vine.move(to: CGPoint(x: -20, y: 398))
        var x: CGFloat = 0
        while x < worldWidth {
            vine.addQuadCurve(
                to: CGPoint(x: x + 180, y: 398),
                control: CGPoint(x: x + 90, y: 360)
            )
            x += 180
        }
        let vineNode = SKShapeNode(path: vine)
        vineNode.strokeColor = UIColor(red: 0.38, green: 0.58, blue: 0.38, alpha: 0.36)
        vineNode.lineWidth = 3
        vineNode.fillColor = .clear
        vineNode.zPosition = -187
        worldLayer.addChild(vineNode)

        var leafX: CGFloat = 120
        while leafX < worldWidth {
            let stem = CGMutablePath()
            stem.move(to: CGPoint(x: leafX, y: 392))
            stem.addQuadCurve(
                to: CGPoint(x: leafX + 8, y: 352),
                control: CGPoint(x: leafX - 8, y: 372)
            )
            let stemNode = SKShapeNode(path: stem)
            stemNode.strokeColor = UIColor(red: 0.38, green: 0.58, blue: 0.38, alpha: 0.34)
            stemNode.lineWidth = 2
            stemNode.fillColor = .clear
            stemNode.zPosition = -186
            worldLayer.addChild(stemNode)

            for side: CGFloat in [-1, 1] {
                let leaf = SKShapeNode(ellipseOf: CGSize(width: 16, height: 7))
                leaf.position = CGPoint(x: leafX + 8 + side * 7, y: 352 + (side > 0 ? 4 : -2))
                leaf.zRotation = side * 0.55
                leaf.fillColor = UIColor(red: 0.38, green: 0.58, blue: 0.38, alpha: 0.30)
                leaf.strokeColor = .clear
                leaf.zPosition = -185.5
                worldLayer.addChild(leaf)
            }

            leafX += 230
        }

        for index in 0..<12 {
            let bed = SKShapeNode(ellipseOf: CGSize(width: 74, height: 30))
            bed.position = CGPoint(
                x: CGFloat(index) * worldWidth / 12 + 26,
                y: 146
            )
            bed.fillColor = UIColor(red: 0.37, green: 0.58, blue: 0.38, alpha: 0.22)
            bed.strokeColor = .clear
            bed.zPosition = -186
            worldLayer.addChild(bed)
        }
    }

    private func addGardenPond() {
        let moonX = worldWidth * 0.24
        addSoftHalo(at: CGPoint(x: moonX, y: 360), radius: 90, color: YumakInk.gold, alpha: 0.10, z: -190)
        let moon = SKShapeNode(circleOfRadius: 42)
        moon.position = CGPoint(x: moonX, y: 360)
        moon.fillColor = YumakInk.gold.withAlphaComponent(0.52)
        moon.strokeColor = .clear
        moon.zPosition = -189
        worldLayer.addChild(moon)

        let pond = SKShapeNode(ellipseOf: CGSize(width: 780, height: 170))
        pond.position = CGPoint(x: worldWidth * 0.32, y: 148)
        pond.fillColor = UIColor(red: 0.30, green: 0.64, blue: 0.62, alpha: 0.20)
        pond.strokeColor = YumakInk.paper.withAlphaComponent(0.12)
        pond.lineWidth = 1.5
        pond.zPosition = -188
        worldLayer.addChild(pond)

        for index in 0..<4 {
            let ripple = SKShapeNode(ellipseOf: CGSize(
                width: 220 + CGFloat(index) * 130,
                height: 42 + CGFloat(index) * 22
            ))
            ripple.position = CGPoint(x: worldWidth * 0.32, y: 146)
            ripple.fillColor = .clear
            ripple.strokeColor = YumakInk.paper.withAlphaComponent(0.10)
            ripple.lineWidth = 1.2
            ripple.zPosition = -187.5
            worldLayer.addChild(ripple)
        }

        for index in 0..<16 {
            let reedX = worldWidth * 0.32 - 360 + CGFloat(index) * 48
            let reedPath = CGMutablePath()
            reedPath.move(to: CGPoint(x: reedX, y: 138))
            reedPath.addQuadCurve(
                to: CGPoint(x: reedX + 4, y: 196 + CGFloat(index % 3) * 12),
                control: CGPoint(x: reedX - 7, y: 168)
            )
            let reed = SKShapeNode(path: reedPath)
            reed.strokeColor = UIColor(red: 0.38, green: 0.58, blue: 0.38, alpha: 0.32)
            reed.lineWidth = 2
            reed.fillColor = .clear
            reed.zPosition = -186
            worldLayer.addChild(reed)
        }

        for index in 0..<7 {
            let pad = SKShapeNode(ellipseOf: CGSize(width: 42, height: 13))
            pad.position = CGPoint(
                x: worldWidth * 0.32 - 230 + CGFloat(index) * 76,
                y: 160 + CGFloat(index % 2) * 8
            )
            pad.fillColor = UIColor(red: 0.36, green: 0.60, blue: 0.40, alpha: 0.30)
            pad.strokeColor = .clear
            pad.zPosition = -186
            worldLayer.addChild(pad)
            if index % 2 == 0 {
                let blossom = SKShapeNode(circleOfRadius: 5)
                blossom.position = CGPoint(x: pad.position.x + 10, y: pad.position.y + 5)
                blossom.fillColor = YumakInk.rose.withAlphaComponent(0.45)
                blossom.strokeColor = .clear
                blossom.zPosition = -185.5
                worldLayer.addChild(blossom)
            }
        }

        for index in 0..<12 {
            let fly = SKShapeNode(circleOfRadius: 1.4)
            fly.position = CGPoint(
                x: worldWidth * 0.32 - 280 + CGFloat(index) * 50,
                y: 210 + CGFloat((index * 37) % 100)
            )
            fly.fillColor = YumakInk.gold.withAlphaComponent(0.52)
            fly.strokeColor = .clear
            fly.zPosition = -184
            worldLayer.addChild(fly)
        }
    }

    private func addRooftopLanterns() {
        for index in 0..<2 {
            let wire = CGMutablePath()
            let y = 350 - CGFloat(index) * 58
            wire.move(to: CGPoint(x: -20, y: y))
            var x: CGFloat = 0
            while x < worldWidth {
                wire.addQuadCurve(
                    to: CGPoint(x: x + 150, y: y),
                    control: CGPoint(x: x + 75, y: y - 18)
                )
                x += 150
            }
            let wireNode = SKShapeNode(path: wire)
            wireNode.strokeColor = YumakInk.gold.withAlphaComponent(0.22)
            wireNode.lineWidth = 1.2
            wireNode.fillColor = .clear
            wireNode.zPosition = -187
            worldLayer.addChild(wireNode)
        }

        let colors = [YumakInk.gold, YumakInk.rose, YumakInk.lavender]
        var lanternX: CGFloat = 90
        var index = 0
        while lanternX < worldWidth {
            let y = 344 - CGFloat(index % 2) * 58
            let radius: CGFloat = 13 + CGFloat(index % 3) * 3
            addSoftHalo(
                at: CGPoint(x: lanternX, y: y),
                radius: radius * 2.4,
                color: colors[index % colors.count],
                alpha: 0.10,
                z: -186
            )
            let lantern = SKShapeNode(circleOfRadius: radius)
            lantern.position = CGPoint(x: lanternX, y: y)
            lantern.fillColor = colors[index % colors.count].withAlphaComponent(0.48)
            lantern.strokeColor = YumakInk.paper.withAlphaComponent(0.18)
            lantern.lineWidth = 1
            lantern.zPosition = -185.5
            worldLayer.addChild(lantern)

            let cap = SKShapeNode(rectOf: CGSize(width: radius * 0.8, height: 3), cornerRadius: 1.5)
            cap.position = CGPoint(x: lanternX, y: y + radius + 2)
            cap.fillColor = YumakInk.teal.withAlphaComponent(0.45)
            cap.strokeColor = .clear
            cap.zPosition = -185.4
            worldLayer.addChild(cap)

            lanternX += 84
            index += 1
        }
    }

    private func addRooftopKites() {
        addCloud(at: worldWidth * 0.20, y: 360)
        addCloud(at: worldWidth * 0.78, y: 320)

        let kiteColors = [YumakInk.lavender, YumakInk.rose, YumakInk.gold]
        let positions: [(CGFloat, CGFloat)] = [
            (worldWidth * 0.24, 330),
            (worldWidth * 0.55, 400),
            (worldWidth * 0.86, 300)
        ]
        for index in 0..<positions.count {
            let (x, y) = positions[index]
            let kiteNode = SKNode()
            kiteNode.position = CGPoint(x: x, y: y)
            kiteNode.zRotation = CGFloat(index - 1) * 0.18
            kiteNode.zPosition = -184

            let kitePath = CGMutablePath()
            kitePath.move(to: CGPoint(x: 0, y: 54))
            kitePath.addLine(to: CGPoint(x: 40, y: 0))
            kitePath.addLine(to: CGPoint(x: 0, y: -54))
            kitePath.addLine(to: CGPoint(x: -40, y: 0))
            kitePath.closeSubpath()
            let kite = SKShapeNode(path: kitePath)
            kite.fillColor = kiteColors[index].withAlphaComponent(0.36)
            kite.strokeColor = YumakInk.paper.withAlphaComponent(0.20)
            kite.lineWidth = 1.4
            kiteNode.addChild(kite)

            let tail = CGMutablePath()
            tail.move(to: CGPoint(x: 0, y: -54))
            tail.addQuadCurve(
                to: CGPoint(x: 26, y: -128),
                control: CGPoint(x: -20, y: -92)
            )
            let tailNode = SKShapeNode(path: tail)
            tailNode.strokeColor = kiteColors[index].withAlphaComponent(0.28)
            tailNode.lineWidth = 2
            tailNode.fillColor = .clear
            kiteNode.addChild(tailNode)
            worldLayer.addChild(kiteNode)

            kiteNode.run(.repeatForever(.sequence([
                .moveBy(x: 0, y: 10, duration: 3.0 + Double(index)),
                .moveBy(x: 0, y: -10, duration: 3.0 + Double(index))
            ])))
        }

        var antennaX: CGFloat = 70
        while antennaX < worldWidth {
            let mast = SKShapeNode(rectOf: CGSize(width: 3, height: 120), cornerRadius: 1.5)
            mast.position = CGPoint(x: antennaX, y: 190)
            mast.fillColor = YumakInk.ink.withAlphaComponent(0.24)
            mast.strokeColor = .clear
            mast.zPosition = -185
            worldLayer.addChild(mast)
            let tip = SKShapeNode(circleOfRadius: 2.5)
            tip.position = CGPoint(x: antennaX, y: 252)
            tip.fillColor = YumakInk.gold.withAlphaComponent(0.40)
            tip.strokeColor = .clear
            tip.zPosition = -184.5
            worldLayer.addChild(tip)
            antennaX += 300
        }
    }

    private func addRooftopObservatory() {
        let moonX = worldWidth * 0.72
        addSoftHalo(at: CGPoint(x: moonX, y: 360), radius: 150, color: YumakInk.gold, alpha: 0.10, z: -190)
        let moon = SKShapeNode(circleOfRadius: 64)
        moon.position = CGPoint(x: moonX, y: 360)
        moon.fillColor = YumakInk.gold.withAlphaComponent(0.52)
        moon.strokeColor = .clear
        moon.zPosition = -189
        worldLayer.addChild(moon)

        for index in 0..<9 {
            let angle = CGFloat(index) * 0.7
            let radius: CGFloat = 130 + CGFloat(index % 3) * 26
            let star = SKShapeNode(circleOfRadius: 1.6)
            star.position = CGPoint(
                x: moonX + cos(angle) * radius,
                y: 360 + sin(angle) * radius
            )
            star.fillColor = YumakInk.paper.withAlphaComponent(0.55)
            star.strokeColor = .clear
            star.zPosition = -187
            worldLayer.addChild(star)
        }

        let constellation = CGMutablePath()
        constellation.move(to: CGPoint(x: 180, y: 390))
        constellation.addLine(to: CGPoint(x: 280, y: 430))
        constellation.addLine(to: CGPoint(x: 360, y: 380))
        constellation.addLine(to: CGPoint(x: 300, y: 320))
        constellation.addLine(to: CGPoint(x: 210, y: 330))
        constellation.closeSubpath()
        let lines = SKShapeNode(path: constellation)
        lines.strokeColor = YumakInk.gold.withAlphaComponent(0.16)
        lines.lineWidth = 1.2
        lines.fillColor = .clear
        lines.zPosition = -188
        worldLayer.addChild(lines)

        let dome = SKShapeNode(rectOf: CGSize(width: 280, height: 190), cornerRadius: 140)
        dome.position = CGPoint(x: worldWidth * 0.22, y: 190)
        dome.fillColor = YumakInk.ink.withAlphaComponent(0.18)
        dome.strokeColor = YumakInk.paper.withAlphaComponent(0.10)
        dome.lineWidth = 2
        dome.zPosition = -187
        worldLayer.addChild(dome)

        let tube = SKShapeNode(rectOf: CGSize(width: 120, height: 24), cornerRadius: 12)
        tube.position = CGPoint(x: worldWidth * 0.22 + 20, y: 240)
        tube.zRotation = -0.42
        tube.fillColor = YumakInk.ink.withAlphaComponent(0.30)
        tube.strokeColor = YumakInk.paper.withAlphaComponent(0.14)
        tube.lineWidth = 1.2
        tube.zPosition = -185
        worldLayer.addChild(tube)

        for index in 0..<3 {
            let leg = CGMutablePath()
            leg.move(to: CGPoint(x: worldWidth * 0.22, y: 226))
            leg.addLine(to: CGPoint(
                x: worldWidth * 0.22 + CGFloat(index - 1) * 56,
                y: 150
            ))
            let legNode = SKShapeNode(path: leg)
            legNode.strokeColor = YumakInk.ink.withAlphaComponent(0.26)
            legNode.lineWidth = 4
            legNode.fillColor = .clear
            legNode.zPosition = -185
            worldLayer.addChild(legNode)
        }
    }


    private func addAtelierWindowWall() {
        let wainscotHeight: CGFloat = 142
        let wainscot = SKShapeNode(rectOf: CGSize(width: worldWidth, height: wainscotHeight))
        wainscot.position = CGPoint(x: worldWidth / 2, y: wainscotHeight / 2)
        wainscot.fillColor = UIColor(red: 0.90, green: 0.93, blue: 0.88, alpha: 0.62)
        wainscot.strokeColor = .clear
        wainscot.zPosition = -190
        worldLayer.addChild(wainscot)

        let wainscotTrim = SKShapeNode(rectOf: CGSize(width: worldWidth, height: 2))
        wainscotTrim.position = CGPoint(x: worldWidth / 2, y: wainscotHeight)
        wainscotTrim.fillColor = YumakInk.gold.withAlphaComponent(0.24)
        wainscotTrim.strokeColor = .clear
        wainscotTrim.zPosition = -189
        worldLayer.addChild(wainscotTrim)

        var archX: CGFloat = 150
        var archIndex = 0
        let archTints = [YumakInk.mint, YumakInk.lavender, YumakInk.gold]
        while archX < worldWidth {
            let arch = SKShapeNode(rectOf: CGSize(width: 330, height: 440), cornerRadius: 165)
            arch.position = CGPoint(x: archX, y: 360)
            arch.fillColor = archTints[archIndex % archTints.count].withAlphaComponent(0.055)
            arch.strokeColor = YumakInk.teal.withAlphaComponent(0.07)
            arch.lineWidth = 1
            arch.zPosition = -192
            worldLayer.addChild(arch)
            archX += 470
            archIndex += 1
        }

        var fluteX: CGFloat = 28
        while fluteX < worldWidth {
            let flute = SKShapeNode(rectOf: CGSize(width: 1, height: worldHeight))
            flute.position = CGPoint(x: fluteX, y: worldHeight / 2)
            flute.fillColor = YumakInk.ink.withAlphaComponent(0.032)
            flute.strokeColor = .clear
            flute.zPosition = -191
            worldLayer.addChild(flute)
            fluteX += 44
        }

        var windowX: CGFloat = 290
        while windowX < worldWidth {
            addWindow(at: windowX)
            windowX += 520
        }

        addShelf(at: 95, y: 248)
        addShelf(at: worldWidth - 285, y: 248)

        var yarnX: CGFloat = 550
        while yarnX < worldWidth {
            addHangingYarn(at: yarnX)
            yarnX += 520
        }
    }

    private func atelierArchPath(width: CGFloat, height: CGFloat) -> CGPath {
        let path = CGMutablePath()
        let halfW = width / 2
        let halfH = height / 2
        let shoulder = height * 0.28
        path.move(to: CGPoint(x: -halfW, y: -halfH))
        path.addLine(to: CGPoint(x: -halfW, y: halfH - shoulder))
        path.addQuadCurve(
            to: CGPoint(x: 0, y: halfH),
            control: CGPoint(x: -halfW, y: halfH)
        )
        path.addQuadCurve(
            to: CGPoint(x: halfW, y: halfH - shoulder),
            control: CGPoint(x: halfW, y: halfH)
        )
        path.addLine(to: CGPoint(x: halfW, y: -halfH))
        path.closeSubpath()
        return path
    }

    private func addWindow(at x: CGFloat) {
        let node = SKNode()
        node.position = CGPoint(x: x, y: 328)
        node.zPosition = -180

        let glow = SKShapeNode(circleOfRadius: 154)
        glow.fillColor = YumakInk.gold.withAlphaComponent(0.055)
        glow.strokeColor = .clear
        node.addChild(glow)

        let outerPath = atelierArchPath(width: 198, height: 252)
        let frame = SKShapeNode(path: outerPath)
        frame.fillColor = YumakInk.teal.withAlphaComponent(0.92)
        frame.strokeColor = YumakInk.ink.withAlphaComponent(0.20)
        frame.lineWidth = 1.5
        node.addChild(frame)

        let innerPath = atelierArchPath(width: 164, height: 218)
        let innerShape = SKShapeNode(path: innerPath)
        innerShape.fillColor = .white
        let crop = SKCropNode()
        crop.maskNode = innerShape
        crop.zPosition = 1

        let glass = SKShapeNode(path: innerPath)
        glass.fillColor = UIColor(red: 0.84, green: 0.94, blue: 0.91, alpha: 1)
        glass.strokeColor = .clear
        crop.addChild(glass)

        let sun = SKShapeNode(circleOfRadius: 27)
        sun.position = CGPoint(x: 34, y: 48)
        sun.fillColor = YumakInk.gold.withAlphaComponent(0.42)
        sun.strokeColor = .clear
        crop.addChild(sun)

        let hillBack = SKShapeNode(ellipseOf: CGSize(width: 220, height: 86))
        hillBack.position = CGPoint(x: 10, y: -82)
        hillBack.fillColor = UIColor(red: 0.60, green: 0.78, blue: 0.58, alpha: 0.62)
        hillBack.strokeColor = .clear
        crop.addChild(hillBack)

        let hillFront = SKShapeNode(ellipseOf: CGSize(width: 168, height: 76))
        hillFront.position = CGPoint(x: 60, y: -70)
        hillFront.fillColor = UIColor(red: 0.44, green: 0.65, blue: 0.50, alpha: 0.68)
        hillFront.strokeColor = .clear
        crop.addChild(hillFront)

        let cloud = SKShapeNode(ellipseOf: CGSize(width: 72, height: 22))
        cloud.position = CGPoint(x: -34, y: 54)
        cloud.fillColor = YumakInk.paper.withAlphaComponent(0.66)
        cloud.strokeColor = .clear
        crop.addChild(cloud)

        let vertical = SKShapeNode(rectOf: CGSize(width: 3, height: 218))
        vertical.position = .zero
        vertical.fillColor = YumakInk.teal.withAlphaComponent(0.45)
        vertical.strokeColor = .clear
        vertical.zPosition = 2
        crop.addChild(vertical)

        let horizontal = SKShapeNode(rectOf: CGSize(width: 164, height: 3))
        horizontal.position = CGPoint(x: 0, y: -18)
        horizontal.fillColor = YumakInk.teal.withAlphaComponent(0.45)
        horizontal.strokeColor = .clear
        horizontal.zPosition = 2
        crop.addChild(horizontal)

        node.addChild(crop)

        let inner = SKShapeNode(path: innerPath)
        inner.fillColor = .clear
        inner.strokeColor = YumakInk.gold.withAlphaComponent(0.58)
        inner.lineWidth = 1.4
        inner.zPosition = 2
        node.addChild(inner)

        let sill = SKShapeNode(rectOf: CGSize(width: 224, height: 11), cornerRadius: 5.5)
        sill.position = CGPoint(x: 0, y: -132)
        sill.fillColor = YumakInk.paper.withAlphaComponent(0.96)
        sill.strokeColor = YumakInk.teal.withAlphaComponent(0.30)
        sill.lineWidth = 1
        sill.zPosition = 2
        node.addChild(sill)

        let sillLine = SKShapeNode(rectOf: CGSize(width: 214, height: 1.4))
        sillLine.position = CGPoint(x: 0, y: -127)
        sillLine.fillColor = YumakInk.gold.withAlphaComponent(0.50)
        sillLine.strokeColor = .clear
        sillLine.zPosition = 3
        node.addChild(sillLine)

        for side: CGFloat in [-1, 1] {
            let curtain = SKShapeNode(rectOf: CGSize(width: 25, height: 206), cornerRadius: 12)
            curtain.position = CGPoint(x: side * 87, y: 0)
            curtain.fillColor = YumakInk.paper.withAlphaComponent(0.50)
            curtain.strokeColor = YumakInk.teal.withAlphaComponent(0.10)
            curtain.lineWidth = 0.8
            curtain.zPosition = 3
            node.addChild(curtain)

            let tie = SKShapeNode(rectOf: CGSize(width: 30, height: 4), cornerRadius: 2)
            tie.position = CGPoint(x: side * 87, y: -18)
            tie.fillColor = YumakInk.gold.withAlphaComponent(0.58)
            tie.strokeColor = .clear
            tie.zPosition = 4
            node.addChild(tie)
        }

        worldLayer.addChild(node)

        let shaftPath = CGMutablePath()
        shaftPath.move(to: CGPoint(x: x - 72, y: 215))
        shaftPath.addLine(to: CGPoint(x: x + 72, y: 215))
        shaftPath.addLine(to: CGPoint(x: x + 165, y: 86))
        shaftPath.addLine(to: CGPoint(x: x - 165, y: 86))
        shaftPath.closeSubpath()
        let shaft = SKShapeNode(path: shaftPath)
        shaft.fillColor = YumakInk.white.withAlphaComponent(0.038)
        shaft.strokeColor = .clear
        shaft.zPosition = -195
        worldLayer.addChild(shaft)
    }

    private func addShelf(at x: CGFloat, y: CGFloat) {
        let node = SKNode()
        node.position = CGPoint(x: x, y: y)
        node.zPosition = -175

        let plank = SKShapeNode(rectOf: CGSize(width: 190, height: 10), cornerRadius: 5)
        plank.fillColor = YumakInk.teal.withAlphaComponent(0.60)
        plank.strokeColor = YumakInk.ink.withAlphaComponent(0.16)
        plank.lineWidth = 1
        node.addChild(plank)

        let lip = SKShapeNode(rectOf: CGSize(width: 186, height: 2.4), cornerRadius: 1.2)
        lip.position = CGPoint(x: 0, y: 4)
        lip.fillColor = YumakInk.paper.withAlphaComponent(0.82)
        lip.strokeColor = .clear
        node.addChild(lip)

        for index in 0..<3 {
            let tint = [YumakInk.mint, YumakInk.lavender, YumakInk.gold][index]
            let ball = SKShapeNode(circleOfRadius: 19)
            ball.position = CGPoint(x: -56 + CGFloat(index) * 56, y: 22)
            ball.fillColor = tint.withAlphaComponent(0.7)
            ball.strokeColor = YumakInk.ink.withAlphaComponent(0.18)
            ball.lineWidth = 1
            node.addChild(ball)

            let shine = SKShapeNode(ellipseOf: CGSize(width: 12, height: 6))
            shine.position = CGPoint(x: -5, y: 5)
            shine.fillColor = YumakInk.white.withAlphaComponent(0.26)
            shine.strokeColor = .clear
            ball.addChild(shine)
        }

        worldLayer.addChild(node)
    }

    private func addHangingYarn(at x: CGFloat) {
        let line = SKShapeNode(rectOf: CGSize(width: 1, height: 165))
        line.position = CGPoint(x: x, y: worldHeight - 82)
        line.fillColor = YumakInk.ink.withAlphaComponent(0.07)
        line.strokeColor = .clear
        line.zPosition = -176
        worldLayer.addChild(line)

        let ball = SKShapeNode(circleOfRadius: 13)
        ball.position = CGPoint(x: x, y: worldHeight - 172)
        ball.fillColor = YumakInk.mint.withAlphaComponent(0.28)
        ball.strokeColor = YumakInk.ink.withAlphaComponent(0.10)
        ball.lineWidth = 1
        ball.zPosition = -176
        worldLayer.addChild(ball)
        ball.run(.repeatForever(.sequence([
            .moveBy(x: 3, y: 0, duration: 2.8),
            .moveBy(x: -6, y: 0, duration: 3.4),
            .moveBy(x: 3, y: 0, duration: 2.8)
        ])))
    }

    /// Painterly translucent ribbons behind every world. They add depth
    /// without adding collision or gameplay noise.
    private func addSkyRibbons() {
        let colors = [chapter.accent, levelTint, YumakInk.paper]
        for index in 0..<3 {
            let y = 256 + CGFloat(index) * 76
            let path = CGMutablePath()
            path.move(to: CGPoint(x: -backdropLeftOverscan - 80, y: y))
            var x: CGFloat = -backdropLeftOverscan - 80
            while x < worldWidth + 140 {
                path.addQuadCurve(
                    to: CGPoint(x: x + 190, y: y),
                    control: CGPoint(x: x + 95, y: y + (index % 2 == 0 ? 32 : -26))
                )
                x += 190
            }
            let ribbon = SKShapeNode(path: path)
            ribbon.strokeColor = colors[index].withAlphaComponent(index == 0 ? 0.10 : 0.055)
            ribbon.lineWidth = 32 - CGFloat(index) * 7
            ribbon.lineCap = .round
            ribbon.fillColor = .clear
            ribbon.zPosition = -197.4
            worldLayer.addChild(ribbon)

            let drift = 8.0 + Double(index) * 2.4
            ribbon.run(.repeatForever(.sequence([
                .moveBy(x: 12, y: 3, duration: drift),
                .moveBy(x: -12, y: -3, duration: drift)
            ])))
        }
    }

    /// One oversized, chapter-specific landmark per world. It sits far behind
    /// the playable lane and gives each world a silhouette you can recognize
    /// at a glance.
    private func addChapterLandmark() {
        switch chapter {
        case .sewingRoom:
            addAtelierWindowLandmark()
        case .buttonKingdom:
            addButtonArchLandmark()
        case .threadFactory:
            addSpoolTowerLandmark()
        case .giantMachine:
            addGearWallLandmark()
        case .bigBasket:
            break
        }
    }

    private func addAtelierWindowLandmark() {
        let cx = worldWidth * 0.72
        let node = SKNode()
        node.position = CGPoint(x: cx, y: 222)
        node.zPosition = -185

        let frame = SKShapeNode(rectOf: CGSize(width: 360, height: 360), cornerRadius: 120)
        frame.fillColor = YumakInk.paper.withAlphaComponent(0.10)
        frame.strokeColor = YumakInk.wood.withAlphaComponent(0.16)
        frame.lineWidth = 8
        node.addChild(frame)

        for dx in [CGFloat(-112), CGFloat(0), CGFloat(112)] {
            let bar = SKShapeNode(rectOf: CGSize(width: 5, height: 330), cornerRadius: 2.5)
            bar.position = CGPoint(x: dx, y: 0)
            bar.fillColor = YumakInk.paper.withAlphaComponent(0.18)
            bar.strokeColor = .clear
            node.addChild(bar)
        }
        for dy in [CGFloat(-96), CGFloat(0), CGFloat(96)] {
            let bar = SKShapeNode(rectOf: CGSize(width: 330, height: 5), cornerRadius: 2.5)
            bar.position = CGPoint(x: 0, y: dy)
            bar.fillColor = YumakInk.paper.withAlphaComponent(0.18)
            bar.strokeColor = .clear
            node.addChild(bar)
        }

        for index in 0..<3 {
            let spool = SKShapeNode(circleOfRadius: 24 + CGFloat(index) * 4)
            spool.position = CGPoint(x: -94 + CGFloat(index) * 94, y: 150)
            spool.fillColor = [YumakInk.mint, YumakInk.gold, YumakInk.lavender][index]
                .withAlphaComponent(0.18)
            spool.strokeColor = YumakInk.paper.withAlphaComponent(0.24)
            spool.lineWidth = 1.4
            node.addChild(spool)
            let thread = SKShapeNode(rectOf: CGSize(width: 1.2, height: 110), cornerRadius: 0.6)
            thread.position = CGPoint(x: spool.position.x, y: 84)
            thread.fillColor = YumakInk.ink.withAlphaComponent(0.10)
            thread.strokeColor = .clear
            node.addChild(thread)
        }

        worldLayer.addChild(node)
    }

    private func addButtonArchLandmark() {
        let node = SKNode()
        node.position = CGPoint(x: worldWidth * 0.62, y: 220)
        node.zPosition = -185

        let radii: [CGFloat] = [118, 82]
        for (index, radius) in radii.enumerated() {
            let button = SKShapeNode(circleOfRadius: radius)
            button.position = CGPoint(x: CGFloat(index) * 220 - 110, y: CGFloat(index % 2) * 24)
            button.fillColor = (index == 0 ? YumakInk.rose : YumakInk.gold)
                .withAlphaComponent(0.10)
            button.strokeColor = YumakInk.paper.withAlphaComponent(0.22)
            button.lineWidth = 3
            node.addChild(button)
            for hole in 0..<4 {
                let dot = SKShapeNode(circleOfRadius: radius * 0.09)
                dot.position = CGPoint(
                    x: button.position.x + CGFloat(hole % 2 == 0 ? -1 : 1) * radius * 0.26,
                    y: button.position.y + CGFloat(hole < 2 ? 1 : -1) * radius * 0.26
                )
                dot.fillColor = YumakInk.ink.withAlphaComponent(0.10)
                dot.strokeColor = .clear
                node.addChild(dot)
            }
        }

        let ribbon = SKShapeNode(rectOf: CGSize(width: 540, height: 16), cornerRadius: 8)
        ribbon.position = CGPoint(x: 0, y: -112)
        ribbon.zRotation = -0.06
        ribbon.fillColor = YumakInk.lavender.withAlphaComponent(0.10)
        ribbon.strokeColor = .clear
        node.addChild(ribbon)

        worldLayer.addChild(node)
    }

    private func addSpoolTowerLandmark() {
        let node = SKNode()
        node.position = CGPoint(x: worldWidth * 0.52, y: 205)
        node.zPosition = -185

        for index in 0..<3 {
            let x = CGFloat(index - 1) * 190
            let body = SKShapeNode(rectOf: CGSize(width: 74, height: 280), cornerRadius: 20)
            body.position = CGPoint(x: x, y: 0)
            body.fillColor = YumakInk.teal.withAlphaComponent(0.08)
            body.strokeColor = YumakInk.paper.withAlphaComponent(0.14)
            body.lineWidth = 2
            node.addChild(body)

            for side: CGFloat in [-1, 1] {
                let disc = SKShapeNode(rectOf: CGSize(width: 108, height: 22), cornerRadius: 11)
                disc.position = CGPoint(x: x, y: side * 144)
                disc.fillColor = YumakInk.gold.withAlphaComponent(0.10)
                disc.strokeColor = YumakInk.paper.withAlphaComponent(0.16)
                disc.lineWidth = 1
                node.addChild(disc)
            }

            for wrap in 0..<5 {
                let thread = SKShapeNode(rectOf: CGSize(width: 66, height: 4), cornerRadius: 2)
                thread.position = CGPoint(x: x, y: -100 + CGFloat(wrap) * 46)
                thread.zRotation = -0.08
                thread.fillColor = YumakInk.paper.withAlphaComponent(0.10)
                thread.strokeColor = .clear
                node.addChild(thread)
            }
        }

        worldLayer.addChild(node)
    }

    private func addGearWallLandmark() {
        let node = SKNode()
        node.position = CGPoint(x: worldWidth * 0.58, y: 236)
        node.zPosition = -185

        let radii: [CGFloat] = [128, 92]
        for (index, radius) in radii.enumerated() {
            let gear = SKShapeNode(circleOfRadius: radius)
            gear.position = CGPoint(x: CGFloat(index) * 250 - 125, y: CGFloat(index % 2) * 42)
            gear.fillColor = YumakInk.ink.withAlphaComponent(0.10)
            gear.strokeColor = YumakInk.gold.withAlphaComponent(0.12)
            gear.lineWidth = 14
            node.addChild(gear)
            for tooth in 0..<10 {
                let angle = CGFloat(tooth) * 2 * .pi / 10
                let toothNode = SKShapeNode(rectOf: CGSize(width: radius * 0.30, height: 18), cornerRadius: 4)
                toothNode.position = CGPoint(
                    x: gear.position.x + cos(angle) * (radius + 10),
                    y: gear.position.y + sin(angle) * (radius + 10)
                )
                toothNode.zRotation = angle
                toothNode.fillColor = YumakInk.gold.withAlphaComponent(0.10)
                toothNode.strokeColor = .clear
                node.addChild(toothNode)
            }
        }

        let pipe = SKShapeNode(rectOf: CGSize(width: 620, height: 18), cornerRadius: 9)
        pipe.position = CGPoint(x: 0, y: -142)
        pipe.fillColor = YumakInk.teal.withAlphaComponent(0.10)
        pipe.strokeColor = YumakInk.paper.withAlphaComponent(0.10)
        pipe.lineWidth = 1
        node.addChild(pipe)

        worldLayer.addChild(node)
    }

    /// A huge woven basket on the garden horizon gives the last world a
    /// memorable silhouette. It stays behind the playable lane.
    private func addGardenBasketLandmark() {
        let landmarks: [(fraction: CGFloat, scale: CGFloat)] = [
            (0.22, 0.62),
            (0.72, 0.92)
        ]
        for landmark in landmarks {
            let node = SKNode()
            node.position = CGPoint(x: worldWidth * landmark.fraction, y: 166)
            node.zPosition = -184
            node.setScale(landmark.scale)

            let w: CGFloat = 430
            let h: CGFloat = 210
            let bodyPath = CGMutablePath()
            bodyPath.move(to: CGPoint(x: -w / 2, y: h / 2))
            bodyPath.addLine(to: CGPoint(x: -w * 0.34, y: -h / 2))
            bodyPath.addQuadCurve(
                to: CGPoint(x: w * 0.34, y: -h / 2),
                control: CGPoint(x: 0, y: -h / 2 - 34)
            )
            bodyPath.addLine(to: CGPoint(x: w / 2, y: h / 2))
            bodyPath.closeSubpath()

            let body = SKShapeNode(path: bodyPath)
            body.fillColor = UIColor(red: 0.72, green: 0.52, blue: 0.30, alpha: 0.13)
            body.strokeColor = YumakInk.wood.withAlphaComponent(0.20)
            body.lineWidth = 3
            node.addChild(body)

            for row in 0..<5 {
                let y = h / 2 - 26 - CGFloat(row) * 36
                let weave = CGMutablePath()
                weave.move(to: CGPoint(x: -w * 0.44, y: y))
                weave.addQuadCurve(
                    to: CGPoint(x: w * 0.44, y: y),
                    control: CGPoint(x: 0, y: y - 16)
                )
                let line = SKShapeNode(path: weave)
                line.strokeColor = YumakInk.woodDark.withAlphaComponent(0.10)
                line.lineWidth = 2
                line.fillColor = .clear
                node.addChild(line)
            }

            for side: CGFloat in [-1, 1] {
                let handlePath = CGMutablePath()
                handlePath.move(to: CGPoint(x: side * w * 0.30, y: h / 2))
                handlePath.addQuadCurve(
                    to: CGPoint(x: side * w * 0.12, y: h / 2),
                    control: CGPoint(x: side * w * 0.21, y: h / 2 + 86)
                )
                let handle = SKShapeNode(path: handlePath)
                handle.strokeColor = YumakInk.wood.withAlphaComponent(0.22)
                handle.lineWidth = 13
                handle.lineCap = .round
                handle.fillColor = .clear
                node.addChild(handle)
            }

            let rim = SKShapeNode(ellipseOf: CGSize(width: w * 0.92, height: 30))
            rim.position = CGPoint(x: 0, y: h / 2)
            rim.fillColor = YumakInk.woodDark.withAlphaComponent(0.16)
            rim.strokeColor = YumakInk.gold.withAlphaComponent(0.18)
            rim.lineWidth = 2
            node.addChild(rim)

            let yarnColors = [YumakInk.rose, YumakInk.mint, YumakInk.lavender, YumakInk.gold]
            for index in 0..<7 {
                let radius = CGFloat(18 + (index % 3) * 7)
                let ball = SKShapeNode(circleOfRadius: radius)
                ball.position = CGPoint(
                    x: CGFloat(index - 3) * 42,
                    y: h / 2 + 20 + CGFloat(index % 2) * 14
                )
                ball.fillColor = yarnColors[index % yarnColors.count].withAlphaComponent(0.22)
                ball.strokeColor = YumakInk.paper.withAlphaComponent(0.28)
                ball.lineWidth = 1.2
                node.addChild(ball)
            }

            worldLayer.addChild(node)
        }
    }

    private func addGardenPetals() {
        let colors = [YumakInk.rose, YumakInk.lavender, YumakInk.gold, YumakInk.mint]
        for index in 0..<16 {
            let petal = SKShapeNode(ellipseOf: CGSize(width: 7, height: 4))
            petal.position = CGPoint(
                x: CGFloat((index * 311 + 90) % max(1, Int(worldWidth))),
                y: CGFloat(170 + (index * 67) % 300)
            )
            petal.zRotation = CGFloat(index) * 0.4
            petal.fillColor = colors[index % colors.count].withAlphaComponent(0.24)
            petal.strokeColor = .clear
            petal.zPosition = -182.8
            worldLayer.addChild(petal)
            let drift = 4.0 + Double(index % 5)
            petal.run(.repeatForever(.sequence([
                .group([
                    .moveBy(x: CGFloat(index % 2 == 0 ? 18 : -18), y: 12, duration: drift),
                    .rotate(byAngle: CGFloat(index % 2 == 0 ? 0.5 : -0.5), duration: drift),
                    .fadeAlpha(to: 0.10, duration: drift)
                ]),
                .group([
                    .moveBy(x: CGFloat(index % 2 == 0 ? -18 : 18), y: -12, duration: drift),
                    .rotate(byAngle: CGFloat(index % 2 == 0 ? -0.5 : 0.5), duration: drift),
                    .fadeAlpha(to: 0.30, duration: drift)
                ])
            ])))
        }
    }

    private func addGardenBackdrop(scene: Int) {
        switch scene {
        case 1: addGardenGreenhouse()
        case 2: addGardenPergola()
        case 3: addGardenPond()
        default: addGardenSunny()
        }
    }

    private func addGardenSunny() {
        let glow = SKShapeNode(circleOfRadius: 78)
        glow.position = CGPoint(x: worldWidth * 0.16, y: 340)
        glow.fillColor = YumakInk.gold.withAlphaComponent(0.08)
        glow.strokeColor = .clear
        glow.zPosition = -189
        worldLayer.addChild(glow)

        let sun = SKShapeNode(circleOfRadius: 44)
        sun.position = CGPoint(x: worldWidth * 0.16, y: 340)
        sun.fillColor = YumakInk.gold.withAlphaComponent(0.42)
        sun.strokeColor = .clear
        sun.zPosition = -188
        worldLayer.addChild(sun)

        for index in 0..<2 {
            let ring = SKShapeNode(circleOfRadius: 58 + CGFloat(index) * 16)
            ring.position = sun.position
            ring.fillColor = .clear
            ring.strokeColor = (index == 0 ? YumakInk.gold : YumakInk.paper)
                .withAlphaComponent(index == 0 ? 0.18 : 0.10)
            ring.lineWidth = 1.4
            ring.zPosition = -188
            worldLayer.addChild(ring)
        }

        for fraction in [0.18, 0.52, 0.86] {
            let hill = SKShapeNode(ellipseOf: CGSize(width: 760, height: 280))
            hill.position = CGPoint(x: worldWidth * CGFloat(fraction), y: 84)
            hill.fillColor = UIColor(red: 0.54, green: 0.72, blue: 0.51, alpha: 0.34)
            hill.strokeColor = .clear
            hill.zPosition = -190
            worldLayer.addChild(hill)
        }

        var cloudX: CGFloat = 120
        while cloudX < worldWidth {
            addCloud(at: cloudX, y: 330)
            cloudX += 390
        }

        var bushX: CGFloat = 60
        while bushX < worldWidth {
            for index in 0..<3 {
                let bush = SKShapeNode(circleOfRadius: CGFloat(24 + index * 6))
                bush.position = CGPoint(x: bushX + CGFloat(index) * 26, y: 124)
                bush.fillColor = UIColor(red: 0.41, green: 0.60, blue: 0.39, alpha: 0.42)
                bush.strokeColor = .clear
                bush.zPosition = -186
                worldLayer.addChild(bush)
            }
            let dot = SKShapeNode(circleOfRadius: 2.2)
            dot.position = CGPoint(x: bushX + 28, y: 146)
            dot.fillColor = UIColor(red: 0.55, green: 0.68, blue: 0.38, alpha: 0.38)
            dot.strokeColor = .clear
            dot.zPosition = -185
            worldLayer.addChild(dot)
            bushX += 260
        }

        if chapter != .bigBasket {
            addClothesline()
        }
    }

    private func addCloud(at x: CGFloat, y: CGFloat) {
        let node = SKNode()
        node.position = CGPoint(x: x, y: y)
        node.zPosition = -187

        let puffs: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [(-34, 0, 70, 28), (0, 8, 84, 36), (34, 0, 64, 26)]
        for (dx, dy, width, height) in puffs {
            let puff = SKShapeNode(ellipseOf: CGSize(width: width, height: height))
            puff.position = CGPoint(x: dx, y: dy)
            puff.fillColor = YumakInk.white.withAlphaComponent(0.55)
            puff.strokeColor = .clear
            node.addChild(puff)
        }

        worldLayer.addChild(node)
        node.run(.repeatForever(.sequence([
            .moveBy(x: 26, y: 0, duration: 7.0),
            .moveBy(x: -26, y: 0, duration: 7.0)
        ])))
    }

    private func addClothesline() {
        let path = CGMutablePath()
        path.move(to: CGPoint(x: 0, y: 330))
        var x: CGFloat = 0
        while x < worldWidth {
            path.addQuadCurve(
                to: CGPoint(x: x + 120, y: 330),
                control: CGPoint(x: x + 60, y: 314)
            )
            x += 120
        }
        let line = SKShapeNode(path: path)
        line.strokeColor = YumakInk.ink.withAlphaComponent(0.16)
        line.lineWidth = 1.4
        line.fillColor = .clear
        line.zPosition = -178
        worldLayer.addChild(line)

        let colors = [YumakInk.mint, YumakInk.lavender, YumakInk.gold, YumakInk.rose]
        var clothX: CGFloat = 90
        var index = 0
        while clothX < worldWidth - 40 {
            let cloth = SKShapeNode(rectOf: CGSize(width: 34, height: 42), cornerRadius: 3)
            cloth.position = CGPoint(x: clothX, y: 306)
            cloth.zRotation = -0.025
            cloth.fillColor = colors[index % colors.count].withAlphaComponent(0.45)
            cloth.strokeColor = .clear
            cloth.zPosition = -177
            worldLayer.addChild(cloth)
            cloth.run(.repeatForever(.sequence([
                .rotate(toAngle: 0.035, duration: 2.4),
                .rotate(toAngle: -0.035, duration: 2.4)
            ])))

            let pin = SKShapeNode(rectOf: CGSize(width: 5, height: 11), cornerRadius: 2)
            pin.position = CGPoint(x: clothX, y: 328)
            pin.fillColor = YumakInk.gold.withAlphaComponent(0.5)
            pin.strokeColor = .clear
            pin.zPosition = -176
            worldLayer.addChild(pin)

            clothX += 250
            index += 1
        }
    }

    private func addRooftopBackdrop(scene: Int) {
        switch scene {
        case 1: addRooftopLanterns()
        case 2: addRooftopKites()
        case 3: addRooftopObservatory()
        default: addRooftopSkyline()
        }
    }

    private func addRooftopSkyline() {
        for index in 0..<60 {
            let x = CGFloat((index * 137) % max(1, Int(worldWidth)))
            let y = CGFloat(160 + (index * 83) % 250)
            let star = SKShapeNode(circleOfRadius: 1.2 + CGFloat(index % 3) * 0.5)
            star.position = CGPoint(x: x, y: y)
            star.fillColor = YumakInk.white.withAlphaComponent(0.22 + CGFloat(index % 4) * 0.12)
            star.strokeColor = .clear
            star.zPosition = -190
            worldLayer.addChild(star)
            if index % 5 == 0 {
                let duration = 1.4 + Double(index % 3) * 0.4
                star.run(.repeatForever(.sequence([
                    .fadeAlpha(to: 0.18, duration: duration),
                    .fadeAlpha(to: 1.0, duration: duration)
                ])))
            }
        }

        let moonGlow = SKShapeNode(circleOfRadius: 74)
        moonGlow.position = CGPoint(x: worldWidth * 0.74, y: 350)
        moonGlow.fillColor = YumakInk.gold.withAlphaComponent(0.06)
        moonGlow.strokeColor = .clear
        moonGlow.zPosition = -189
        worldLayer.addChild(moonGlow)

        let moon = SKShapeNode(circleOfRadius: 38)
        moon.position = CGPoint(x: worldWidth * 0.74, y: 350)
        moon.fillColor = UIColor(red: 0.96, green: 0.89, blue: 0.69, alpha: 1)
        moon.strokeColor = .clear
        moon.zPosition = -188
        worldLayer.addChild(moon)

        let moonCut = SKShapeNode(circleOfRadius: 34)
        moonCut.position = CGPoint(x: worldWidth * 0.74 + 12, y: 358)
        moonCut.fillColor = UIColor(red: 0.08, green: 0.18, blue: 0.23, alpha: 1)
        moonCut.strokeColor = .clear
        moonCut.zPosition = -187
        worldLayer.addChild(moonCut)

        var roofX: CGFloat = -40
        while roofX < worldWidth {
            let height = 70 + CGFloat(Int(roofX / 90) % 3) * 24
            let roof = SKShapeNode(rectOf: CGSize(width: 160, height: height), cornerRadius: 4)
            roof.position = CGPoint(x: roofX + 80, y: 130 + height / 2)
            roof.fillColor = YumakInk.ink.withAlphaComponent(0.38)
            roof.strokeColor = .clear
            roof.zPosition = -182
            worldLayer.addChild(roof)

            let chimney = SKShapeNode(rectOf: CGSize(width: 24, height: 42), cornerRadius: 2)
            chimney.position = CGPoint(x: roofX + 124, y: 130 + height + 20)
            chimney.fillColor = YumakInk.ink.withAlphaComponent(0.32)
            chimney.strokeColor = .clear
            chimney.zPosition = -181
            worldLayer.addChild(chimney)

            for windowIndex in 0..<2 {
                let window = SKShapeNode(rectOf: CGSize(width: 12, height: 14))
                window.position = CGPoint(
                    x: roofX + 42 + CGFloat(windowIndex) * 40,
                    y: 130 + height * 0.54
                )
                window.fillColor = YumakInk.gold.withAlphaComponent(0.35)
                window.strokeColor = .clear
                window.zPosition = -181
                worldLayer.addChild(window)
            }

            roofX += 190
        }

        addStringLights()
    }

    private func addStringLights() {
        let path = CGMutablePath()
        path.move(to: CGPoint(x: 0, y: 330))
        var x: CGFloat = 0
        while x < worldWidth {
            path.addQuadCurve(
                to: CGPoint(x: x + 110, y: 330),
                control: CGPoint(x: x + 55, y: 312)
            )
            x += 110
        }
        let wire = SKShapeNode(path: path)
        wire.strokeColor = YumakInk.gold.withAlphaComponent(0.22)
        wire.lineWidth = 1
        wire.fillColor = .clear
        wire.zPosition = -177
        worldLayer.addChild(wire)

        var lightX: CGFloat = 30
        var index = 0
        while lightX < worldWidth {
            let light = SKShapeNode(circleOfRadius: 2.6)
            light.position = CGPoint(x: lightX, y: 326 - abs(CGFloat(sin(Double(index) * 0.66))) * 10)
            light.fillColor = YumakInk.gold.withAlphaComponent(0.65)
            light.strokeColor = .clear
            light.zPosition = -176
            worldLayer.addChild(light)
            light.run(.sequence([
                .wait(forDuration: Double(index % 5) * 0.24),
                .repeatForever(.sequence([
                    .fadeAlpha(to: 0.28, duration: 1.4),
                    .fadeAlpha(to: 0.85, duration: 1.4)
                ]))
            ]))
            lightX += 46
            index += 1
        }
    }
}
