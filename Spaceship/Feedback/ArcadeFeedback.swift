import AVFAudio
import UIKit

/// Short, independent one-shots. No audio is required for the game to run.
@MainActor
final class ArcadeFeedback: NSObject {
    var soundEnabled = true {
        didSet {
            guard active, soundEnabled != oldValue else { return }
            if soundEnabled { rack.prepare() } else { rack.suspend() }
        }
    }
    var hapticsEnabled = true

    private let rack = EffectRack()
    private let impact = UIImpactFeedbackGenerator(style: .rigid)
    private let thud = UIImpactFeedbackGenerator(style: .soft)
    private let selection = UISelectionFeedbackGenerator()
    private var active = false
    private var heavyRock = false
    private var nextLaser = ContinuousClock.now
    private var nextImpact = ContinuousClock.now

    override init() {
        super.init()
        NotificationCenter.default.addObserver(
            self, selector: #selector(resetAudio), name: AVAudioSession.mediaServicesWereResetNotification, object: nil
        )
    }

    func prepare() {
        guard !active else { return }
        active = true
        if soundEnabled { rack.prepare() }
        if hapticsEnabled { impact.prepare() }
    }

    func suspend() {
        guard active else { return }
        active = false
        if soundEnabled { rack.suspend() }
    }

    @objc private func resetAudio(_ notification: Notification) {
        rack.reset()
        if active && soundEnabled { rack.prepare() }
    }

    func fire() {
        let now = ContinuousClock.now
        guard now >= nextLaser else { return }
        nextLaser = now + .milliseconds(145)
        play(.laser)
    }

    func hit(damage: Int, pan: Float = 0) {
        // Leave space in the mix for the two individual cracks before impact.
        nextLaser = max(nextLaser, ContinuousClock.now + .milliseconds(90))
        play(damage == 1 ? .chip : .crack, pan: pan)
    }

    func shatter(closeCall: Bool, pan: Float = 0) {
        let now = ContinuousClock.now
        nextLaser = now + .milliseconds(140)
        if closeCall {
            play(.rescue, pan: pan)
        } else {
            play(heavyRock ? .crumble : .burst, pan: pan)
            heavyRock.toggle()
        }
        guard active, hapticsEnabled, now >= nextImpact else { return }
        nextImpact = now + .milliseconds(120)
        impact.impactOccurred(intensity: closeCall ? 0.8 : 0.38)
    }

    func start() {
        nextLaser = ContinuousClock.now + .milliseconds(150)
        play(.ignition)
        if active && hapticsEnabled { thud.impactOccurred(intensity: 0.5) }
    }

    func loss() {
        play(.loss)
        if active && hapticsEnabled { thud.impactOccurred(intensity: 1) }
    }

    func record() {
        play(.record)
        if active && hapticsEnabled { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    }

    func tap() {
        play(.tap)
        if active && hapticsEnabled { selection.selectionChanged() }
    }

    private func play(_ cue: SoundEffect, pan: Float = 0) {
        if active && soundEnabled { rack.play(cue, pan: pan) }
    }
}

/// Keep audio setup, playback and teardown in order and off the render thread.
/// The serial queue owns the players. AVAudioPlayer pauses on system interruptions.
/// Never resume a stale effect, start each new event from its first sample.
private final class EffectRack: @unchecked Sendable {
    private let queue = DispatchQueue(label: "Spaceship.effects", qos: .userInitiated)
    private var players: [SoundEffect: AVAudioPlayer] = [:]

    func reset() {
        queue.async { [self] in players.removeAll() }
    }

    func prepare() {
        queue.async { [self] in
            let session = AVAudioSession.sharedInstance()
            do {
                // Ambient respects the silent switch and mixes with other apps.
                try session.setCategory(.ambient)
            } catch {
                players.removeAll()
                return
            }
            // Preparing a player activates its session. A later play() can
            // retry if another app has temporarily claimed the route.
            for cue in SoundEffect.allCases {
                if players[cue] == nil {
                    players[cue] = try? AVAudioPlayer(data: cue.waveData())
                }
                players[cue]?.prepareToPlay()
            }
        }
    }

    func play(_ cue: SoundEffect, pan: Float) {
        let deadline = ContinuousClock.now + .milliseconds(85)
        queue.async { [self] in
            guard ContinuousClock.now < deadline, let voice = players[cue] else { return }
            voice.pan = max(-1, min(1, pan))
            voice.currentTime = 0
            voice.play()
        }
    }

    func suspend() {
        queue.async { [self] in
            for voice in players.values { voice.stop() }
            try? AVAudioSession.sharedInstance().setActive(false)
        }
    }
}
