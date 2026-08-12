import SwiftUI

struct EditorWorkspace: View {
    @Bindable var store: DocumentStore

    var body: some View {
        VStack(spacing: 0) {
            RewriteControls(store: store)
            Divider()
            InteractiveDocumentView(store: store)
                .padding(20)
        }
        .background(Color(nsColor: .textBackgroundColor).opacity(0.45))
    }
}

private struct RewriteControls: View {
    @Bindable var store: DocumentStore
    @State private var protectedTermsText = ""

    var body: some View {
        HStack(spacing: 14) {
            Picker("Style", selection: $store.options.preset) {
                ForEach(RewritePreset.allCases) { Text($0.rawValue).tag($0) }
            }
            .frame(width: 190)
            .help(store.options.preset.summary)

            Picker("Strength", selection: $store.options.strength) {
                ForEach(RewriteStrength.allCases) { Text($0.rawValue).tag($0) }
            }
            .frame(width: 175)

            VStack(alignment: .leading, spacing: 2) {
                Text("Change limit \(store.options.maximumChangedPercentage)%")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Slider(value: changeLimit, in: 5 ... 60, step: 5)
                    .frame(width: 150)
            }

            Toggle("Preserve facts & terms", isOn: $store.options.preserveFactsAndQuotes)
                .help("Quotes, citations, links, and references are always locked")

            TextField("Protected terms, comma-separated", text: $protectedTermsText)
                .textFieldStyle(.roundedBorder)
                .frame(minWidth: 180)
                .onSubmit(updateProtectedTerms)
                .onChange(of: protectedTermsText) { _, _ in updateProtectedTerms() }
        }
        .controlSize(.small)
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
    }

    private var changeLimit: Binding<Double> {
        Binding(
            get: { Double(store.options.maximumChangedPercentage) },
            set: { store.options.maximumChangedPercentage = Int($0) }
        )
    }

    private func updateProtectedTerms() {
        store.options.protectedTerms = protectedTermsText
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }
}
