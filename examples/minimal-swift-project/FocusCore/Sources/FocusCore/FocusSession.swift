import Foundation

/// A single bloom earned by completing a focus session.
public struct Bloom: Identifiable, Equatable, Codable, Sendable {
    public let id: UUID
    public let createdAt: Date
    public let minutes: Int

    public init(id: UUID = UUID(), createdAt: Date = Date(), minutes: Int) {
        self.id = id
        self.createdAt = createdAt
        self.minutes = minutes
    }
}

/// Platform-independent focus timer state machine.
///
/// This type imports only Foundation and has no SwiftUI or UIKit dependency,
/// so it compiles and its tests run on Windows, Linux and macOS.
public struct FocusSession: Equatable, Sendable {
    public enum State: String, Equatable, Sendable {
        case idle
        case running
        case paused
        case completed
    }

    public let totalSeconds: Int
    public private(set) var elapsedSeconds: Int
    public private(set) var state: State

    public init(durationSeconds: Int) {
        self.totalSeconds = Swift.max(1, durationSeconds)
        self.elapsedSeconds = 0
        self.state = .idle
    }

    public init(durationMinutes: Int) {
        self.init(durationSeconds: Swift.max(1, durationMinutes) * 60)
    }

    public var remainingSeconds: Int {
        Swift.max(0, totalSeconds - elapsedSeconds)
    }

    public var progress: Double {
        Double(elapsedSeconds) / Double(totalSeconds)
    }

    public var isRunning: Bool {
        state == .running
    }

    public var isCompleted: Bool {
        state == .completed
    }

    public var remainingText: String {
        let seconds = remainingSeconds
        return String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }

    public mutating func start() {
        guard state == .idle || state == .paused else { return }
        state = .running
    }

    public mutating func pause() {
        guard state == .running else { return }
        state = .paused
    }

    public mutating func tick(_ seconds: Int = 1) {
        guard state == .running, seconds > 0 else { return }
        elapsedSeconds = Swift.min(totalSeconds, elapsedSeconds + seconds)
        if elapsedSeconds >= totalSeconds {
            state = .completed
        }
    }

    public mutating func reset() {
        elapsedSeconds = 0
        state = .idle
    }

    /// Returns the bloom earned by this session, or nil if it is not complete.
    public func bloom(at date: Date = Date()) -> Bloom? {
        guard state == .completed else { return nil }
        let minutes = Swift.max(1, Int((Double(totalSeconds) / 60.0).rounded(.up)))
        return Bloom(createdAt: date, minutes: minutes)
    }
}
