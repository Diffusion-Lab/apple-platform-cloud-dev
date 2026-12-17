import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var store: GardenStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .largeTitle) private var ringDiameter: CGFloat = 220

    private var statusText: String {
        if store.isRunning { return "Growing…" }
        if store.isCompleted { return "Bloom earned" }
        if store.isPaused { return "Paused" }
        return "Ready to focus"
    }

    private var primaryButtonTitle: String {
        if store.isRunning { return "Pause focus" }
        if store.isCompleted { return "Start another focus" }
        if store.isPaused { return "Resume focus" }
        return "Start focus"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                VStack(spacing: 8) {
                    Text("Focus Garden")
                        .font(.largeTitle.weight(.bold))
                        .multilineTextAlignment(.center)
                        .accessibilityAddTraits(.isHeader)
                    Text("Plant a seed with one focused session. Every finished session grows a bloom.")
                        .font(.body)
                        .multilineTextAlignment(.center)
                }

                ZStack {
                    ZStack {
                        Circle()
                            .stroke(Color.secondary.opacity(0.2), lineWidth: 18)

                        Circle()
                            .trim(from: 0, to: store.progress)
                            .stroke(
                                Color.green,
                                style: StrokeStyle(lineWidth: 18, lineCap: .round)
                            )
                            .rotationEffect(.degrees(-90))
                            .animation(
                                reduceMotion ? nil : .easeInOut(duration: 0.35),
                                value: store.progress
                            )
                    }
                    .frame(width: ringDiameter, height: ringDiameter)

                    VStack(spacing: 4) {
                        Text(store.remainingText)
                            .font(.system(.largeTitle, design: .rounded).weight(.bold))
                            .monospacedDigit()
                            .fixedSize(horizontal: true, vertical: true)
                            .accessibilityLabel("Time remaining \(store.remainingText)")
                            .accessibilityIdentifier("timerLabel")

                        Text(statusText)
                            .font(.headline)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("sessionStateLabel")
                    }
                    .padding(.horizontal, 12)
                }
                .padding(8)
                .accessibilityElement(children: .contain)
                .accessibilityLabel("Focus timer")
                .accessibilityValue("\(Int((store.progress * 100).rounded())) percent")
                .accessibilityIdentifier("progressRing")

                if store.isCompleted {
                    Text("Bloom earned — open your garden to see it.")
                        .font(.callout)
                        .multilineTextAlignment(.center)
                        .accessibilityIdentifier("bloomNoticeLabel")
                }

                Button(action: store.toggleSession) {
                    Text(primaryButtonTitle)
                        .font(.headline)
                        .foregroundStyle(Color.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.brandButtonFill, in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("startFocusButton")

                NavigationLink {
                    GardenView()
                } label: {
                    Label("Open garden", systemImage: "leaf")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                .tint(Color.brandTint)
                .accessibilityIdentifier("openGardenButton")
            }
            .padding(24)
        }
        .navigationTitle("Home")
        .navigationBarTitleDisplayMode(.inline)
    }
}
