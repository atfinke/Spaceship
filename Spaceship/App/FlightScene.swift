import SpriteKit

/// One scene survives a whole session. New runs clear only the moving layers.
@MainActor
final class FlightScene: SKScene {
    private weak var game: GameSession?
    private let board = FlightBoard()
    private var flight = Flight(seed: 1)
    private var steering = Steering()
    private weak var finger: UITouch?
    private var lastTime: TimeInterval?
    private var accumulator: Double = 0
    private var skyTime: Double = 0
    private var impactTime: Double = 0
    private var turn = 0.0
    private var currentRate = 0
    var reducedMotion = false

    #if DEBUG
    private var rehearsal = Rehearsal()
    #endif

    init(game: GameSession) {
        self.game = game
        super.init(size: CGSize(width: 390, height: 844))
        scaleMode = .resizeFill
        backgroundColor = UIColor(named: "Night") ?? .black
        addChild(board)
    }

    required init?(coder: NSCoder) { nil }

    override func didMove(to view: SKView) {
        fit(to: view.bounds.size)
        resetClock()
    }

    func fit(to bounds: CGSize) {
        guard bounds.width > 0, bounds.height > 0 else { return }
        let scale = min(bounds.width / 390, bounds.height / 690)
        board.setScale(scale)
        board.topMargin = (view?.window?.safeAreaInsets.top ?? 0) / scale + 56
        board.resize(to: CGSize(width: bounds.width / scale, height: bounds.height / scale))
        // A window can draw before the scene phase becomes active.
        if game?.mode == .title { board.attract(time: skyTime) }
    }

    func resetClock() {
        lastTime = nil
        accumulator = 0
    }

    func stopInput() {
        finger = nil
        steering.release()
        resetClock()
    }

    func launch() {
        stopInput()
        turn = 0
        steering = Steering()
        var seed = UInt64.random(in: .min ... .max)
        #if DEBUG
        if rehearsal.enabled { seed = 2014 }
        #endif
        flight = Flight(seed: seed)
        board.clear(fromTitle: game?.mode == .title)
    }

    func returnToTitle() {
        stopInput()
        board.clear()
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let game, game.active, game.panel == nil, finger == nil,
              let touch = touches.first else { return }
        switch game.mode {
        case .title, .result: game.play()
        case .paused: game.resume()
        case .playing: break
        case .impact: return
        }
        guard game.mode == .playing else { return }
        finger = touch
        steering.begin(at: touch.location(in: board).x)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let finger, touches.contains(finger), game?.mode == .playing else { return }
        steering.move(to: finger.location(in: board).x, sensitivity: board.steeringGain)
        if abs(steering.target - 195) > 12 { game?.didSteer() }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let finger, touches.contains(finger) else { return }
        self.finger = nil
        steering.release()
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        touchesEnded(touches, with: event)
    }

    override func update(_ currentTime: TimeInterval) {
        guard let game, game.active, board.ready else { return }
        let dt = max(0, min(0.1, currentTime - (lastTime ?? currentTime)))
        lastTime = currentTime
        #if DEBUG
        if rehearsal.shouldStart(at: currentTime) { game.play() }
        if rehearsal.hold(flight) {
            board.isPaused = true
            return
        }
        #endif
        let fast = game.mode == .playing || game.mode == .impact
        let desired = fast ? (view?.window?.screen.maximumFramesPerSecond ?? 60) : 30
        if currentRate != desired {
            currentRate = desired
            view?.preferredFramesPerSecond = desired
        }
        let paused = game.mode == .paused
        board.isPaused = paused
        board.showSkyOnly(game.panel != nil)
        if !paused { skyTime += dt }
        board.reducedMotion = reducedMotion
        if game.mode == .title {
            board.attract(time: skyTime)
            return
        }
        if game.mode == .playing {
            advance(game, dt: dt)
        } else if game.mode == .impact {
            impactTime += dt
            if impactTime >= 0.57 {
                game.finish()
                if game.isRecord { board.celebrate(record: true) }
            }
        }
        board.present(flight, time: skyTime, turn: turn, impactTime: impactTime,
                      ended: game.mode == .result)
    }

    private func advance(_ game: GameSession, dt: Double) {
        let previousX = flight.shipX
        accumulator += dt
        while accumulator >= Flight.stepDuration && !flight.isOver {
            accumulator -= Flight.stepDuration
            var target = steering.target
            #if DEBUG
            if rehearsal.hold(flight) { break }
            if rehearsal.enabled {
                target = rehearsal.aim(flight)
                if abs(target - 195) > 10 { game.didSteer() }
            }
            #endif
            for event in flight.step(targetX: target) {
                board.animate(event)
                switch event {
                case .shot:
                    game.feedback.fire()
                case .hit(let rock):
                    game.feedback.hit(damage: rock.damage, pan: Float((rock.x - 195) / 330))
                case .destroyed(let rock, _, let rescue):
                    game.feedback.shatter(closeCall: rescue, pan: Float((rock.x - 195) / 330))
                case .wave:
                    break
                case .lost(_, let collision):
                    stopInput()
                    impactTime = 0
                    game.lost(flight, collision: collision)
                }
            }
        }
        game.updateScore(flight)
        let velocity = (flight.shipX - previousX) / max(dt, Flight.stepDuration)
        turn += (max(-1, min(1, velocity / 550)) - turn) * min(1, dt * 19)
    }
}
