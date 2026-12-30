import Foundation

struct RunScore: Codable, Equatable {
    let score: Int
    let wave: Int
    let destroyed: Int
    let saves: Int
}

/// The game always works offline. Only this device's top five flights are kept.
struct PilotLog {
    private let defaults: UserDefaults?
    private let key = "topFlights"
    private(set) var flights: [RunScore]
    var best: Int { flights.first?.score ?? 0 }

    init(defaults: UserDefaults? = .standard) {
        self.defaults = defaults
        let data = defaults?.data(forKey: key) ?? Data()
        flights = (try? JSONDecoder().decode([RunScore].self, from: data)) ?? []
    }

    @discardableResult
    mutating func record(_ run: RunScore) -> Bool {
        guard run.score > 0 else { return false }
        let improved = run.score > best
        let index = flights.firstIndex { $0.score < run.score } ?? flights.endIndex
        guard index < 5 else { return false }
        flights.insert(run, at: index)
        if flights.count > 5 { flights.removeLast() }
        if let data = try? JSONEncoder().encode(flights) { defaults?.set(data, forKey: key) }
        return improved
    }
}

struct Steering {
    private(set) var target = 195.0
    private var anchor: Double?

    mutating func begin(at x: Double) { anchor = x }

    /// Consume every delta, including overshoot, so the first movement back from a wall counts.
    mutating func move(to x: Double, sensitivity: Double) {
        guard let last = anchor else { return }
        target = min(366, max(24, target + (x - last) * sensitivity))
        anchor = x
    }

    mutating func release() { anchor = nil }
}
