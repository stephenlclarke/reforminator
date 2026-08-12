import SwiftUI

struct HistoryView: View {
    @Bindable var store: DocumentStore
    let showDocument: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Revision History").font(.headline)
                    Text("Restore any generated or manually adjusted version.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Clear History", systemImage: "trash", role: .destructive) {
                    store.clearHistory()
                }
                .disabled(store.history.isEmpty)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 15)

            Divider()

            if store.history.isEmpty {
                ContentUnavailableView(
                    "No Revisions",
                    systemImage: "clock.arrow.circlepath",
                    description: Text("Run a local, Apple Intelligence, Codex, or ChatGPT rewrite to create history.")
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(store.history) { revision in
                        HistoryRow(
                            revision: revision,
                            restore: {
                                store.restore(revision)
                                showDocument()
                            },
                            delete: { store.deleteRevision(revision.id) }
                        )
                    }
                }
                .listStyle(.inset)
            }
        }
    }
}

private struct HistoryRow: View {
    let revision: DocumentRevision
    let restore: () -> Void
    let delete: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: revision.assistantName.hasPrefix("ChatGPT") ? "sparkles" : "clock.arrow.circlepath")
                .font(.title3)
                .foregroundStyle(revision.assistantName.hasPrefix("ChatGPT") ? .indigo : .secondary)
                .frame(width: 26)

            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 8) {
                    Text(revision.documentTitle).font(.headline)
                    Text(revision.reason)
                        .font(.caption2)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(.quaternary, in: Capsule())
                }
                Text(revision.preview)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                HStack(spacing: 10) {
                    Text(revision.createdAt, format: .dateTime.day().month().year().hour().minute())
                    Text(revision.assistantName)
                    Text("\(revision.changes.count) edits")
                }
                .font(.caption)
                .foregroundStyle(.tertiary)
            }

            Spacer()

            Button("Restore", action: restore)
                .buttonStyle(.borderedProminent)
                .tint(.indigo)
            Button("Delete", systemImage: "trash", role: .destructive, action: delete)
                .labelStyle(.iconOnly)
                .buttonStyle(.borderless)
                .help("Delete this revision")
        }
        .padding(.vertical, 8)
    }
}
