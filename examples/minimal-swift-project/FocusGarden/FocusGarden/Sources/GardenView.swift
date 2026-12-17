import FocusCore
import SwiftUI

struct GardenView: View {
    @EnvironmentObject private var store: GardenStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("\(store.blooms.count) bloom\(store.blooms.count == 1 ? "" : "s")")
                    .font(.title2.weight(.bold))
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("gardenCountLabel")

                if store.blooms.isEmpty {
                    Text("No blooms yet. Finish a focus session on the home screen to plant your first one.")
                        .font(.body)
                } else {
                    ForEach(store.blooms) { bloom in
                        bloomRow(for: bloom)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(24)
        }
        .navigationTitle("Garden")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func bloomRow(for bloom: Bloom) -> some View {
        let dateText = bloom.createdAt.formatted(date: .abbreviated, time: .shortened)
        return HStack(alignment: .center, spacing: 16) {
            Image(systemName: "camera.macro")
                .font(.title)
                .foregroundStyle(Color.green)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text("Focus bloom")
                    .font(.headline)
                Text("\(bloom.minutes) min • \(dateText)")
                    .font(.subheadline)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color.secondary.opacity(0.1), in: RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Focus bloom, \(bloom.minutes) minutes, \(dateText)")
    }
}

#Preview {
    NavigationStack {
        GardenView()
            .environmentObject(GardenStore())
    }
}
