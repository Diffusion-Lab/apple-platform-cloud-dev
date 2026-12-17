import XCTest
@testable import FocusGarden

@MainActor
final class GardenStoreTests: XCTestCase {
    private func makeDefaults() throws -> (UserDefaults, String) {
        let suiteName = "GardenStoreTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
        return (defaults, suiteName)
    }

    func testCompletingSessionAddsAndPersistsBloom() async throws {
        let (defaults, suiteName) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = GardenStore(defaults: defaults, durationSeconds: 1, resetStoredBlooms: true)
        XCTAssertTrue(store.blooms.isEmpty)

        store.toggleSession()
        try await Task.sleep(for: .milliseconds(1_400))

        XCTAssertTrue(store.isCompleted)
        XCTAssertEqual(store.blooms.count, 1)
        XCTAssertEqual(store.blooms.first?.minutes, 1)

        let reloaded = GardenStore(defaults: defaults)
        XCTAssertEqual(reloaded.blooms.count, 1, "Blooms should survive a new store instance.")
    }

    func testPauseStopsTheClock() async throws {
        let (defaults, suiteName) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = GardenStore(defaults: defaults, durationSeconds: 5, resetStoredBlooms: true)
        store.toggleSession()
        try await Task.sleep(for: .milliseconds(1_100))
        store.pause()

        let pausedText = store.remainingText
        try await Task.sleep(for: .milliseconds(1_200))

        XCTAssertTrue(store.isPaused)
        XCTAssertEqual(store.remainingText, pausedText)
        XCTAssertTrue(store.blooms.isEmpty)
    }
}
