import Combine
import FocusCore
import Foundation

/// App-side store. Owns the timer task and persists blooms with UserDefaults.
/// The business rules themselves live in FocusCore, which is tested on Windows.
@MainActor
final class GardenStore: ObservableObject {
    @Published private(set) var session: FocusSession
    @Published private(set) var blooms: [Bloom]

    private let defaults: UserDefaults
    private var tickTask: Task<Void, Never>?
    private let storageKey = "focusGarden.blooms"

    init(
        defaults: UserDefaults? = nil,
        durationSeconds: Int? = nil,
        resetStoredBlooms: Bool = false
    ) {
        let arguments = ProcessInfo.processInfo.arguments
        let isUITesting = arguments.contains("-uiTesting")
        let isFastSession = isUITesting || arguments.contains("-fastSession")
        let resolvedDefaults = defaults
            ?? (isUITesting ? (UserDefaults(suiteName: "focusgarden.uitests") ?? .standard) : .standard)

        self.defaults = resolvedDefaults
        self.session = FocusSession(durationSeconds: durationSeconds ?? (isFastSession ? 2 : 25 * 60))

        if resetStoredBlooms || isUITesting {
            resolvedDefaults.removeObject(forKey: "focusGarden.blooms")
        }

        if let data = resolvedDefaults.data(forKey: "focusGarden.blooms"),
           let decoded = try? JSONDecoder().decode([Bloom].self, from: data) {
            self.blooms = decoded
        } else {
            self.blooms = []
        }
    }

    var progress: Double { session.progress }
    var remainingText: String { session.remainingText }
    var isRunning: Bool { session.isRunning }
    var isPaused: Bool { session.state == .paused }
    var isCompleted: Bool { session.state == .completed }

    func toggleSession() {
        switch session.state {
        case .running:
            pause()
        case .idle, .paused:
            start()
        case .completed:
            reset()
            start()
        }
    }

    func start() {
        session.start()
        guard session.isRunning else { return }

        tickTask?.cancel()
        tickTask = Task { [weak self] in
            while !Task.isCancelled {
                do {
                    try await Task.sleep(for: .seconds(1))
                } catch {
                    return
                }
                guard let self else { return }
                self.tick()
                if !self.session.isRunning { return }
            }
        }
    }

    func pause() {
        session.pause()
        tickTask?.cancel()
        tickTask = nil
    }

    func reset() {
        tickTask?.cancel()
        tickTask = nil
        session.reset()
    }

    private func tick() {
        session.tick()
        if session.state == .completed, let bloom = session.bloom() {
            blooms.append(bloom)
            persist()
            tickTask?.cancel()
            tickTask = nil
        }
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(blooms) {
            defaults.set(data, forKey: storageKey)
        }
    }
}
