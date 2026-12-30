/// The horizon is y = 0 and the visible sky spans 390 by 680 units.
/// Inputs are sampled at 120 Hz, independent of the display refresh rate.
struct Flight {
    static let stepDuration = 1.0 / 120.0
    static let shipY = 52.0
    static let closeCallY = 174.0
    static let shotLimit = 571.0
    private static let shotY = shipY + 22
    private static let shotStride = 7.0
    private static let shotInterval = 12

    struct Rock: Equatable {
        let id: Int
        let variant: Int
        let size: Double
        let x: Double
        var y: Double
        var damage = 0
        fileprivate let speed: Double
    }

    struct Bullet: Equatable {
        let id: Int
        let x: Double
        var y: Double
    }

    enum Event: Equatable {
        case shot(x: Double, y: Double)
        case hit(rock: Rock)
        /// Points include both earlier hits. A close call doubles the whole rock.
        case destroyed(rock: Rock, points: Int, closeCall: Bool)
        case wave(Int)
        case lost(rock: Rock, collision: Bool)
    }

    private(set) var shipX = 195.0
    private(set) var rocks: [Rock] = []
    private(set) var bullets: [Bullet] = []
    private(set) var score = 0
    private(set) var destroyed = 0
    private(set) var saves = 0
    private(set) var isOver = false
    var elapsed: Double { Double(tick) * Self.stepDuration }
    var wave: Int { 1 + destroyed / 8 }
    var danger: Double {
        guard let lowest = rocks.first else { return 0 }
        return min(1, max(0, (255 - lowest.y) / 165))
    }

    private var tick = 0
    private var nextRock = 0
    private var spawned = 0
    private var seed: UInt64
    private var pattern = 0
    private var mirrored = false
    private var lastLane = 3

    init(seed: UInt64) {
        self.seed = seed
        // Open in mid-volley. Even a player who drags immediately sees a clean
        // three-hit break, without locking the steering for a tutorial.
        let spacing = Double(Self.shotInterval) * Self.shotStride
        let origin = Self.shotY - Self.shotStride
        bullets = [
            Bullet(id: 0, x: shipX, y: origin + spacing * 2),
            Bullet(id: 1, x: shipX, y: origin + spacing)
        ]
        spawn()
    }

    mutating func step(targetX: Double) -> [Event] {
        guard !isOver else { return [] }
        var events = [Event]()
        if tick == nextRock { spawn() }
        if targetX.isFinite {
            let aim = min(366, max(24, targetX))
            shipX += min(10, max(-10, aim - shipX))
        }

        for index in rocks.indices {
            rocks[index].y -= rocks[index].speed * Self.stepDuration
        }
        for index in bullets.indices {
            bullets[index].y += Self.shotStride
        }
        if tick.isMultiple(of: Self.shotInterval) {
            let shot = Bullet(id: 2 + tick / Self.shotInterval, x: shipX, y: Self.shotY)
            bullets.append(shot)
            events.append(.shot(x: shot.x, y: shot.y))
        }
        tick += 1

        // Allow a killing hit on the last possible tick. The range limit keeps
        // the first cracks below the scoreboard, even when camping a lane.
        bullets.removeAll { $0.y > Self.shotLimit }
        for index in bullets.indices.reversed() {
            let shot = bullets[index]
            guard let target = rocks.firstIndex(where: {
                abs($0.x - shot.x) <= $0.size * 0.5 + 3.5 &&
                abs($0.y - shot.y) <= $0.size * 0.5 + 6.5
            }) else { continue }
            bullets.remove(at: index)
            rocks[target].damage += 1
            if rocks[target].damage == 3 {
                let rock = rocks.remove(at: target)
                let close = rock.y <= Self.closeCallY
                let points = close ? 14 : 7
                score += points - 2
                if close { saves += 1 }
                destroyed += 1
                events.append(.destroyed(rock: rock, points: points, closeCall: close))
                if destroyed.isMultiple(of: 8) { events.append(.wave(wave)) }
            } else {
                score += 1
                events.append(.hit(rock: rocks[target]))
            }
        }

        for rock in rocks {
            // Inset the collision box a few pixels to forgive transparent corners.
            let collision = abs(rock.x - shipX) < 16 + rock.size * 0.44 &&
                abs(rock.y - Self.shipY) < 12 + rock.size * 0.44
            if collision || rock.y <= rock.size * 0.5 {
                isOver = true
                events.append(.lost(rock: rock, collision: collision))
                break
            }
        }
        return events
    }

    // The first wave teaches center, left, right, then two quick corrections.
    // Each following phrase pairs short gaps with recovery beats. The slow
    // increase in speed and long final beat keep arrivals in spawn order.
    private static let patterns = [
        [3, 1, 5, 2, 4, 6, 1, 3],
        [2, 0, 4, 6, 1, 5, 3, 2],
        [0, 1, 3, 5, 6, 4, 2, 1],
        [1, 5, 3, 0, 6, 4, 2, 5],
        [4, 6, 2, 0, 4, 1, 3, 6],
        [5, 3, 1, 4, 2, 0, 2, 4]
    ]
    private static let openingGaps = [48, 192, 180, 138, 86, 148, 123, 165]
    // Percent of the current interval between arrivals.
    private static let rhythm = [100, 68, 118, 88, 114, 62, 100, 150]

    private mutating func separateFirstLane() {
        let start = Self.patterns[pattern][0]
        if (mirrored ? 6 - start : start) == lastLane { mirrored.toggle() }
    }

    private mutating func spawn() {
        let stage = spawned / 8
        let beat = spawned % 8
        if stage > 0, beat == 0 {
            // One seeded choice per phrase keeps a replay reproducible.
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            let previous = pattern
            let wasMirrored = mirrored
            let count = Self.patterns.count - 1
            pattern = 1 + Int((seed >> 32) % UInt64(count))
            mirrored = seed >> 63 != 0
            separateFirstLane()
            // Keep mirrored variations, but never repeat the same eight lanes.
            if pattern == previous && mirrored == wasMirrored {
                pattern = 1 + pattern % count
                separateFirstLane()
            }
        }
        let lane = Self.patterns[pattern][beat]
        lastLane = mirrored ? 6 - lane : lane
        let variant = (spawned + pattern) % 4
        let size = [56.0, 50, 52, 46][variant]
        let rock = Rock(
            id: spawned, variant: variant, size: size,
            x: Double(39 + lastLane * 52), y: spawned == 0 ? 430 : 708,
            speed: Double(140 + 10 * min(stage, 11))
        )
        rocks.append(rock)
        spawned += 1
        let tempo = max(85, 130 - 5 * stage)
        nextRock = tick + (stage == 0 ? Self.openingGaps[beat] : tempo * Self.rhythm[beat] / 100)
    }
}
