import SwiftUI

struct ReviewInspector: View {
    @Bindable var store: DocumentStore

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Review changes").font(.headline)
                Text("\(store.changes.count) adjusted phrases").font(.caption).foregroundStyle(.secondary)
            }

            Text("Rewrite strength").font(.subheadline.weight(.medium))
            Picker("Rewrite strength", selection: $store.options.strength) {
                ForEach(RewriteStrength.allCases) { strength in
                    Text(strength.rawValue).tag(strength)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .onChange(of: store.options.strength) { _, _ in store.transform() }

            Divider()

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 10) {
                    if store.changes.isEmpty {
                        ContentUnavailableView("No changes yet", systemImage: "text.badge.checkmark", description: Text("Transform the document to review its changes."))
                    }
                    ForEach(store.changes) { change in
                        ChangeReviewRow(change: change, store: store)
                        Divider()
                    }
                }
            }
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
    }
}

private struct ChangeReviewRow: View {
    let change: RewriteChange
    let store: DocumentStore
    @State private var customReplacement = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 6) {
                Text(change.original)
                    .strikethrough()
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 4)
                    .background(.red.opacity(0.2), in: RoundedRectangle(cornerRadius: 3))
                Image(systemName: "arrow.right").font(.caption).foregroundStyle(.tertiary)
                Text(change.replacement)
                    .foregroundStyle(.indigo)
                    .fontWeight(.semibold)
                    .padding(.horizontal, 4)
                    .background(.purple.opacity(0.2), in: RoundedRectangle(cornerRadius: 3))
            }
            Text(change.sentence)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)
            Menu("Choose synonym") {
                ForEach(change.alternatives) { alternative in
                    Button(alternative.text) {
                        store.selectAlternative(for: change.id, replacement: alternative.text)
                    }
                    .disabled(alternative.text == change.replacement)
                }
            }
            .menuStyle(.borderlessButton)
            .font(.caption)

            TextField("Type your own replacement", text: $customReplacement)
                .textFieldStyle(.roundedBorder)
                .font(.caption)
                .onSubmit(applyTypedReplacement)
        }
        .padding(.vertical, 3)
    }

    private func applyTypedReplacement() {
        let replacement = customReplacement.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !replacement.isEmpty else { return }
        store.selectAlternative(for: change.id, replacement: replacement)
        customReplacement = ""
    }
}
