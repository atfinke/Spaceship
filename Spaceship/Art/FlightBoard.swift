import SpriteKit

/// Flight stays in a single coordinate space on every device. Match the height
/// of the surface and leave the area below it available to a steering thumb.
@MainActor
final class FlightBoard: SKNode {
    private let fleet = PixelFleet()
    private let plane = SKNode()
    private let effects = SKNode()
    private let ship = SKSpriteNode()
    private let jet = SKSpriteNode()
    private let glow = Flare.light(.orange, size: 72)
    private let target = SKNode()
    private var rocks: [SKSpriteNode] = []
    private var shots: [SKSpriteNode] = []
    private var sky: OrbitSky!
    private var area = CGSize.zero
    private var playWidth: CGFloat { min(area.width, 546) }
    private var scale: CGFloat { playWidth / 390 }
    private var horizon: CGFloat { area.height * 0.145 }
    var topMargin: CGFloat = 56
    private var lostRock: Int?
    private var launching = false
    private var nextSpark = 0.0
    var reducedMotion = false
    var ready: Bool { sky != nil }
    var steeringGain: Double { 1.38 / scale }

    override init() {
        super.init()
        addChild(plane)
        effects.zPosition = 20
        addChild(effects)
        ship.texture = fleet.ship(bank: 0)
        ship.zPosition = 10
        plane.addChild(ship)
        glow.zPosition = -2
        ship.addChild(glow)
        jet.anchorPoint = CGPoint(x: 0.5, y: 1)
        jet.zPosition = -1
        ship.addChild(jet)

        for side: CGFloat in [-1, 1] {
            for i in 0..<5 {
                let mark = SKSpriteNode(color: .white, size: CGSize(width: 4, height: 4))
                mark.position = CGPoint(x: side * (18 + CGFloat(abs(i - 2)) * 3), y: CGFloat(i - 2) * 3)
                target.addChild(mark)
            }
        }
        target.zPosition = 3
        target.isHidden = true
        plane.addChild(target)
    }

    required init?(coder: NSCoder) { nil }

    func resize(to size: CGSize) {
        guard area != size else { return }
        area = size
        sky?.removeFromParent()
        sky = OrbitSky(size: size, horizonY: horizon)
        addChild(sky)
        effects.removeAllChildren()
    }

    private func point(_ x: Double, _ y: Double) -> CGPoint {
        let px = area.width / 2 + (x - 195) * scale
        let base = sky.surfaceY(at: px)
        // Keep hit boxes round near the ship. Spread the rest of the flight
        // over the available height, including the short landscape iPad field.
        let neck = min(y, 105)
        let extra = max(0, y - 105) * (area.height - topMargin - base - 105 * scale) / 575
        return CGPoint(x: px, y: base + neck * scale + extra)
    }

    func showSkyOnly(_ skyOnly: Bool) {
        plane.isHidden = skyOnly
        effects.isHidden = skyOnly
    }

    func clear(fromTitle: Bool = false) {
        launching = fromTitle && !reducedMotion
        plane.setScale(1)
        plane.position = .zero
        lostRock = nil
        effects.removeAllChildren()
        target.isHidden = true
        plane.alpha = 1
        rocks.forEach { $0.isHidden = true }
        shots.forEach { $0.isHidden = true }
    }

    func attract(time: Double) {
        let t = reducedMotion ? 0 : time
        let p = CGPoint(x: area.width / 2, y: area.height * 0.447 + sin(t * 2.3) * 4)
        sky.update(time: time, shipX: p.x, danger: 0, wave: 1)
        drawShip(at: p, scale: min(4.5, area.height / 210), time: time, turn: 0, isTitle: true)
    }

    func present(_ flight: Flight, time: Double, turn: Double, impactTime: Double, ended: Bool) {
        let pos = point(flight.shipX, Flight.shipY)
        // Zoom out from the title without delaying the first input. The ship,
        // laser volley and incoming rock share one continuous camera move.
        if launching {
            let progress = min(1, flight.elapsed / 0.19)
            let remaining = pow(1 - progress, 3)
            let zoom = 1 + (min(4.5, area.height / 210) / (1.92 * scale) - 1) * remaining
            plane.setScale(zoom)
            plane.position = CGPoint(x: pos.x * (1 - zoom),
                                     y: pos.y * (1 - zoom) + (area.height * 0.447 - pos.y) * remaining)
            launching = progress < 1
        }
        let danger = flight.isOver ? max(0, 1 - impactTime * 1.8) : flight.danger
        sky.update(time: time, shipX: pos.x, danger: danger, wave: flight.wave)
        if ended {
            plane.alpha = 0
            return
        }
        plane.alpha = flight.isOver ? max(0, 1 - impactTime * 2.1) : 1
        drawShip(at: pos, scale: 1.92 * scale, time: time, turn: turn)
        if flight.isOver { ship.isHidden = true }

        // Keep a bounded pool, indexed by drawing order. No allocations in steady flight.
        while rocks.count < flight.rocks.count {
            let rock = SKSpriteNode()
            rock.zPosition = 5
            plane.addChild(rock)
            rocks.append(rock)
        }
        for (i, node) in rocks.enumerated() {
            node.isHidden = i >= flight.rocks.count
            if node.isHidden { continue }
            let item = flight.rocks[i]
            node.isHidden = flight.isOver && item.id == lostRock
            node.position = point(item.x, item.y)
            node.texture = fleet.rock(variant: item.variant, damage: item.damage)
            let side = item.size * scale
            node.size = CGSize(width: side, height: side)
            node.alpha = min(1, max(0, (677 - item.y) / 66), flight.elapsed * 9)
            node.zRotation = reducedMotion ? 0 : 0.085 * sin(time * 2 + Double(item.id * 7))
        }

        while shots.count < flight.bullets.count {
            let shot = SKSpriteNode(texture: fleet.shot())
            shot.zPosition = 7
            let light = Flare.light(.cyan, size: 26)
            light.alpha = 0.45
            light.zPosition = -1
            shot.addChild(light)
            plane.addChild(shot)
            shots.append(shot)
        }
        for (i, node) in shots.enumerated() {
            node.isHidden = i >= flight.bullets.count || flight.isOver
            if node.isHidden { continue }
            let bullet = flight.bullets[i]
            node.position = point(bullet.x, bullet.y)
            node.size = CGSize(width: 7 * scale, height: 13 * scale)
            node.alpha = min(1, max(0, (Flight.shotLimit - bullet.y) / 40), flight.elapsed * 13)
        }

        target.isHidden = true
        if let threat = flight.rocks.first, threat.y < 235, !flight.isOver {
            target.isHidden = false
            target.setScale(scale)
            target.position = point(threat.x, 8)
            target.alpha = min(1, max(0, (235 - threat.y) / 40))
        }
    }

    private func drawShip(at p: CGPoint, scale unit: CGFloat, time: Double, turn: Double, isTitle: Bool = false) {
        let t = reducedMotion ? 0 : time
        let bank = reducedMotion || abs(turn) < 0.13 ? 0 : (turn < 0 ? -1 : 1)
        ship.isHidden = false
        ship.texture = fleet.ship(bank: bank)
        ship.position = p
        ship.size = CGSize(width: unit * 25, height: unit * 17)
        ship.zRotation = reducedMotion ? 0 : -0.12 * turn
        jet.texture = fleet.plume(frame: Int(t * 14))
        jet.size = CGSize(width: unit * 9, height: unit * (isTitle ? 20 : 16))
        jet.position = CGPoint(x: 0, y: -unit * 7.5)
        glow.size = CGSize(width: unit * 40, height: unit * 41)
        glow.position = CGPoint(x: 0, y: -unit * 15)
        glow.alpha = 0.45 + 0.05 * sin(t * 16)
        if t >= nextSpark && !launching && !reducedMotion && !isPaused && lostRock == nil {
            nextSpark = t + 0.075
            let nozzle = CGPoint(x: p.x, y: p.y - unit * (isTitle ? 19 : 17))
            effects.addChild(Flare.ember(at: nozzle, unit: unit, time: t, distance: isTitle ? 14 : 7))
        }
    }

    /// Small lights travel out along the defended rim, leaving the play area clear.
    func celebrate(record: Bool = false) {
        guard !reducedMotion else { return }
        let center = area.width / 2
        for side: CGFloat in [-1, 1] {
            for step in 0..<12 {
                let glow = Flare.light(record ? .systemYellow : .cyan, size: 46 * scale)
                let x = center + side * (CGFloat(step) + 0.5) * center / 12
                glow.position = CGPoint(x: x, y: sky.surfaceY(at: x))
                glow.alpha = 0
                effects.addChild(glow)
                glow.run(.sequence([.wait(forDuration: Double(step) * 0.036),
                                    .fadeAlpha(to: 0.78, duration: 0.06),
                                    .fadeOut(withDuration: 0.26), .removeFromParent()]))
            }
        }
    }

    func animate(_ event: Flight.Event) {
        switch event {
        case .shot: break
        case .wave: celebrate()
        case .hit(let rock):
            let p = point(rock.x, rock.y - rock.size * 0.32)
            effects.addChild(Flare.burst(.chip, at: p, scale: scale, reduced: reducedMotion))
        case .destroyed(let rock, let points, let rescue):
            let p = point(rock.x, rock.y)
            effects.addChild(Flare.burst(rescue ? .rescue : .rock, at: p, scale: scale, reduced: reducedMotion))
            let text = rescue ? "SAVE ×2" : "+\(points)"
            let label = Flare.reward(text, rescue: rescue, reduced: reducedMotion)
            let inset: CGFloat = rescue ? 64 : 31
            label.position = CGPoint(x: min(area.width - inset, max(inset, p.x)), y: min(area.height - topMargin - 46, p.y + 13))
            effects.addChild(label)
        case .lost(let rock, let collision):
            lostRock = rock.id
            let p = point(rock.x, collision ? Flight.shipY : 0)
            effects.addChild(Flare.burst(.loss, at: p, scale: scale, reduced: reducedMotion))
        }
    }
}
