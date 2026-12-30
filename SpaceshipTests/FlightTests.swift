import XCTest
@testable import Spaceship

final class FlightTests: XCTestCase {
    func testOpeningBreaksEvenWhenTheFirstGestureIsAnImmediateSwipe() {
        for aim in [-100.0, 195, 500] {
            var flight = Flight(seed: 1)
            var scores: [Int] = []
            for _ in 0..<120 {
                let events = flight.step(targetX: aim)
                for event in events {
                    switch event {
                    case .hit, .destroyed: scores.append(flight.score)
                    default: break
                    }
                }
            }
            XCTAssertEqual(scores, [1, 2, 7])
            XCTAssertEqual(flight.shipX, min(366, max(24, aim)))
            XCTAssertEqual(flight.destroyed, 1)
        }
    }

    func testARescueDoublesTheWholeRock() {
        var flight = Flight(seed: 1)
        for tick in 0..<600 {
            let events = flight.step(targetX: tick < 480 ? 195 : 91)
            for case let .destroyed(rock, points, close) in events where close {
                XCTAssertLessThanOrEqual(rock.y, Flight.closeCallY)
                XCTAssertEqual(points, 14)
                XCTAssertEqual(flight.score, 21)
            }
        }
        XCTAssertEqual(flight.saves, 1)
        XCTAssertEqual(flight.destroyed, 2)
        XCTAssertFalse(flight.isOver)
    }

    func testMissingAndCollidingBothEndTheRunExactlyOnce() {
        for collide in [false, true] {
            var flight = Flight(seed: 1)
            var losses: [Bool] = []
            for tick in 0..<960 {
                let events = flight.step(targetX: collide && tick >= 552 ? 91 : 195)
                for case let .lost(rock, collision) in events {
                    losses.append(collision)
                    if !collision { XCTAssertLessThanOrEqual(rock.y, rock.size / 2) }
                }
            }
            XCTAssertTrue(flight.isOver)
            XCTAssertEqual(losses, [collide])
            let end = flight.elapsed
            XCTAssertTrue(flight.step(targetX: 300).isEmpty)
            XCTAssertEqual(flight.elapsed, end)
        }
    }

    func testConsecutiveFormationsDifferAndStartInANewLane() {
        // Seed 9 originally repeated wave five. Its replacement also needs
        // mirroring to avoid starting where the previous wave finished.
        var flight = Flight(seed: 9)
        var lanes = [Double]()
        for _ in 0..<(120 * 90) {
            if let newest = flight.rocks.last, newest.id == lanes.count {
                lanes.append(newest.x)
            }
            _ = flight.step(targetX: flight.rocks.first?.x ?? flight.shipX)
        }
        guard lanes.count >= 8 * 6 else { return XCTFail("Did not reach the sixth formation") }
        for wave in 1..<(lanes.count / 8) {
            let start = wave * 8
            XCTAssertNotEqual(lanes[start - 1], lanes[start])
            XCTAssertNotEqual(lanes[(start - 8)..<start], lanes[start..<(start + 8)])
        }
    }

    func testEdgeLanesAndFastestWavesLeaveTimeToReact() {
        // Track the lowest incoming rock with a 200 ms delay. Movement, the
        // firing cycle and every collision still go through the actual model.
        for seed in [UInt64(0), 1, 17, 99, UInt64.max] {
            var flight = Flight(seed: seed)
            var delayed = Array(repeating: flight.shipX, count: 24)
            var clearedLanes = Set<Double>()
            var waves: [Int] = []
            for tick in 0..<(120 * 120) {
                let slot = tick % delayed.count
                let aim = delayed[slot]
                delayed[slot] = flight.rocks.first?.x ?? flight.shipX
                for event in flight.step(targetX: aim) {
                    switch event {
                    case .destroyed(let rock, _, _): clearedLanes.insert(rock.x)
                    case .wave(let wave): waves.append(wave)
                    default: break
                    }
                }
                if flight.isOver { break }
            }
            XCTAssertFalse(flight.isOver, "Seed \(seed) lost after \(flight.elapsed) seconds")
            XCTAssertGreaterThan(flight.wave, 12)
            XCTAssertEqual(waves, Array(2..<(flight.wave + 1)))
            XCTAssertTrue(clearedLanes.contains(39))
            XCTAssertTrue(clearedLanes.contains(351))
            let partial = flight.rocks.reduce(0) { $0 + $1.damage }
            XCTAssertEqual(flight.score, 7 * (flight.destroyed + flight.saves) + partial)
        }
    }
}
