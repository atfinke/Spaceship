import XCTest
@testable import Spaceship

final class PilotTests: XCTestCase {
    func testRegripAndReverseAtTheEdgeWithoutJumping() {
        var input = Steering()
        input.begin(at: 356)
        XCTAssertEqual(input.target, 195)
        input.move(to: 0, sensitivity: 1.3)
        XCTAssertEqual(input.target, 24)
        input.move(to: 10, sensitivity: 1.3)
        XCTAssertEqual(input.target, 37)
        input.release()
        input.move(to: 320, sensitivity: 1.3)
        XCTAssertEqual(input.target, 37)
        input.begin(at: 110)
        XCTAssertEqual(input.target, 37)
        input.move(to: 374, sensitivity: 1.3)
        XCTAssertEqual(input.target, 366)
        input.move(to: 364, sensitivity: 1.3)
        XCTAssertEqual(input.target, 353)
    }

    func testScoresAreLocalOrderedAndSurviveLaunch() throws {
        let suite = "test.scores.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        var log = PilotLog(defaults: defaults)
        XCTAssertEqual(log.best, 0)
        var records: [Int] = []
        for score in [0, 14, 7, 70, 21, 70, 35, 8, 42] {
            let run = RunScore(score: score, wave: 1, destroyed: score / 7, saves: 0)
            if log.record(run) { records.append(score) }
        }
        XCTAssertEqual(records, [14, 70])
        XCTAssertEqual(PilotLog(defaults: defaults).flights.map(\.score), [70, 70, 42, 35, 21])
        XCTAssertEqual(PilotLog(defaults: nil).best, 0)
    }
}
