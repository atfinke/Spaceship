import SwiftUI

@MainActor
final class GameSession: ObservableObject {
    enum Mode { case title, playing, paused, impact, result }
    enum Panel { case settings, scores }

    @Published private(set) var mode: Mode = .title
    @Published private(set) var panel: Panel?
    @Published private(set) var score = 0
    @Published private(set) var wave = 1
    @Published private(set) var showHint = true
    @Published private(set) var sound = true
    @Published private(set) var haptics = true
    private(set) var log: PilotLog
    private(set) var lastRun: RunScore?
    private(set) var isRecord = false
    private(set) var collision = false
    private(set) var active = false
    let gameCenter: GameCenter?
    private let defaults: UserDefaults?
    let feedback = ArcadeFeedback()
    lazy var scene = FlightScene(game: self)

    init() {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        defaults = args.contains("-isolated") || args.contains("-replay") ? nil : UserDefaults.standard
        #else
        defaults = .standard
        #endif
        gameCenter = GameCenter(enabled: defaults != nil)
        log = PilotLog(defaults: defaults)
        sound = !(defaults?.bool(forKey: "muted") ?? false)
        haptics = !(defaults?.bool(forKey: "hapticsOff") ?? false)
        feedback.soundEnabled = sound
        feedback.hapticsEnabled = haptics
    }

    func setActive(_ value: Bool) {
        active = value
        if value {
            feedback.prepare()
        } else {
            if mode == .playing { pause() }
            feedback.suspend()
        }
        scene.resetClock()
    }

    func toggleAudio() {
        sound.toggle()
        feedback.soundEnabled = sound
        defaults?.set(!sound, forKey: "muted")
        feedback.tap()
    }

    func toggleHaptics() {
        haptics.toggle()
        feedback.hapticsEnabled = haptics
        defaults?.set(!haptics, forKey: "hapticsOff")
        feedback.tap()
    }

    func show(_ panel: Panel?) {
        guard mode != .playing && mode != .impact else { return }
        feedback.tap()
        self.panel = panel
    }

    func play() {
        guard active, panel == nil, mode == .title || mode == .result else { return }
        score = 0
        wave = 1
        isRecord = false
        showHint = log.best <= 7
        gameCenter?.beginFlight()
        scene.launch()
        mode = .playing
        feedback.start()
    }

    func updateScore(_ flight: Flight) {
        if score != flight.score { score = flight.score }
        if wave != flight.wave { wave = flight.wave }
    }

    func didSteer() {
        if showHint { showHint = false }
    }

    func lost(_ flight: Flight, collision: Bool) {
        guard mode == .playing else { return }
        self.collision = collision
        updateScore(flight)
        let run = RunScore(score: flight.score, wave: flight.wave,
                           destroyed: flight.destroyed, saves: flight.saves)
        lastRun = run
        isRecord = log.record(run)
        gameCenter?.submit(flight.score)
        feedback.loss()
        mode = .impact
    }

    func finish() {
        guard mode == .impact else { return }
        mode = .result
        if isRecord { feedback.record() }
    }

    func pause() {
        guard mode == .playing else { return }
        if active { feedback.tap() }
        scene.stopInput()
        mode = .paused
    }

    func resume() {
        guard active, mode == .paused, panel == nil else { return }
        feedback.tap()
        scene.resetClock()
        mode = .playing
    }

    func home() {
        feedback.tap()
        mode = .title
        panel = nil
        scene.returnToTitle()
    }
}
