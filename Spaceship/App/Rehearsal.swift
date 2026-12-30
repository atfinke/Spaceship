#if DEBUG
import Foundation

/// Real fixed-step input for capturing an uninterrupted flight. Never writes scores.
struct Rehearsal {
    let enabled = ProcessInfo.processInfo.arguments.contains("-replay")
    private let captureTime: Double? = {
        let args = ProcessInfo.processInfo.arguments
        guard let index = args.firstIndex(of: "-holdAt"), index + 1 < args.count else { return nil }
        return Double(args[index + 1])
    }()
    private var start: TimeInterval?
    private var launched = false
    private var target = 195.0

    mutating func shouldStart(at time: TimeInterval) -> Bool {
        guard enabled, !launched else { return false }
        if start == nil { start = time }
        guard let start, time - start >= 2 else { return false }
        launched = true
        return true
    }

    func hold(_ flight: Flight) -> Bool {
        guard enabled, let captureTime else { return false }
        return flight.elapsed >= captureTime
    }

    mutating func aim(_ flight: Flight) -> Double {
        if let rock = flight.rocks.first, flight.elapsed < 28 {
            let wait = rock.id.isMultiple(of: 5) ? 168.0 : (rock.id.isMultiple(of: 3) ? 268 : 389)
            if rock.y < wait {
                target += min(4.6, max(-4.6, rock.x - target))
            }
        }
        return target
    }
}
#endif
