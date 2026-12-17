import XCTest
@testable import FocusCore

final class FocusSessionTests: XCTestCase {
    func testNewSessionIsIdleWithFullDurationRemaining() {
        let session = FocusSession(durationMinutes: 25)
        XCTAssertEqual(session.state, .idle)
        XCTAssertEqual(session.totalSeconds, 1_500)
        XCTAssertEqual(session.remainingSeconds, 1_500)
        XCTAssertEqual(session.remainingText, "25:00")
        XCTAssertEqual(session.progress, 0, accuracy: 0.0001)
        XCTAssertNil(session.bloom())
    }

    func testTickBeforeStartDoesNothing() {
        var session = FocusSession(durationSeconds: 60)
        session.tick(30)
        XCTAssertEqual(session.elapsedSeconds, 0)
        XCTAssertEqual(session.state, .idle)
    }

    func testTickingAdvancesAndCompletes() {
        var session = FocusSession(durationSeconds: 3)
        session.start()
        session.tick()
        XCTAssertEqual(session.elapsedSeconds, 1)
        XCTAssertEqual(session.remainingText, "00:02")
        XCTAssertEqual(session.progress, 1.0 / 3.0, accuracy: 0.0001)
        session.tick()
        XCTAssertEqual(session.state, .running)
        session.tick()
        XCTAssertEqual(session.state, .completed)
        XCTAssertEqual(session.remainingSeconds, 0)
        XCTAssertEqual(session.remainingText, "00:00")
    }

    func testProgressNeverExceedsOne() {
        var session = FocusSession(durationSeconds: 2)
        session.start()
        session.tick(99)
        XCTAssertEqual(session.elapsedSeconds, 2)
        XCTAssertEqual(session.progress, 1.0, accuracy: 0.0001)
        XCTAssertEqual(session.state, .completed)
    }

    func testPauseFreezesElapsedTimeAndCanResume() {
        var session = FocusSession(durationSeconds: 10)
        session.start()
        session.tick(4)
        session.pause()
        session.tick(3)
        XCTAssertEqual(session.elapsedSeconds, 4)
        XCTAssertEqual(session.state, .paused)
        session.start()
        session.tick(2)
        XCTAssertEqual(session.elapsedSeconds, 6)
        XCTAssertEqual(session.state, .running)
    }

    func testCompletedSessionOnlyProducesBloomWhenComplete() {
        var session = FocusSession(durationSeconds: 5)
        session.start()
        session.tick(4)
        XCTAssertNil(session.bloom())
        session.tick(1)
        let date = Date(timeIntervalSince1970: 1_800_000_000)
        let bloom = session.bloom(at: date)
        XCTAssertNotNil(bloom)
        XCTAssertEqual(bloom?.minutes, 1)
        XCTAssertEqual(bloom?.createdAt, date)
    }

    func testBloomMinutesRoundUpForSubMinuteSessions() {
        var session = FocusSession(durationSeconds: 2)
        session.start()
        session.tick(2)
        XCTAssertEqual(session.bloom()?.minutes, 1)
    }

    func testResetReturnsToIdleAndClearsElapsedTime() {
        var session = FocusSession(durationSeconds: 10)
        session.start()
        session.tick(6)
        session.reset()
        XCTAssertEqual(session.state, .idle)
        XCTAssertEqual(session.elapsedSeconds, 0)
        XCTAssertEqual(session.remainingText, "00:10")
    }

    func testBloomSurvivesCodableRoundTrip() throws {
        let bloom = Bloom(createdAt: Date(timeIntervalSince1970: 1_800_000_000), minutes: 25)
        let data = try JSONEncoder().encode(bloom)
        let decoded = try JSONDecoder().decode(Bloom.self, from: data)
        XCTAssertEqual(decoded, bloom)
    }
}
