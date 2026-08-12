import SwiftUI

struct InteractiveDocumentView: View {
    @Bindable var store: DocumentStore
    @Environment(\.openSettings) private var openSettings
    @State private var hoveredChangeID: RewriteChange.ID?
    @State private var editingChangeID: RewriteChange.ID?

    private var hoveredChange: RewriteChange? {
        store.changes.first { $0.id == hoveredChangeID }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header

            ScrollView {
                FlowLayout(spacing: 6) {
                    ForEach(store.segments()) { segment in
                        switch segment.kind {
                        case let .plain(text):
                            ForEach(textPieces(in: text)) { piece in
                                Text(piece.text)
                                    .font(.body)
                            }
                        case let .protected(kind, text):
                            ForEach(textPieces(in: text)) { piece in
                                Text(piece.text)
                                    .font(.body)
                                    .foregroundStyle(.secondary)
                                    .padding(.vertical, 2)
                                    .background(.quaternary, in: RoundedRectangle(cornerRadius: 3))
                                    .help("\(kind.rawValue) · Read-only")
                            }
                        case let .change(changeID, text):
                            if let change = store.changes.first(where: { $0.id == changeID }) {
                                InteractiveChangeToken(
                                    change: change,
                                    displayedText: text,
                                    store: store,
                                    hoveredChangeID: $hoveredChangeID,
                                    editingChangeID: $editingChangeID
                                )
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(22)
            }
            .background(.background)
            .clipShape(RoundedRectangle(cornerRadius: 12))

            VariantPicker(change: hoveredChange, store: store)

            HStack {
                Label("Click to cycle · Double-click to edit", systemImage: "cursorarrow.click")
                Spacer()
                Text(store.statusMessage ?? "All edits remain under your control.")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(18)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    private var header: some View {
        HStack(spacing: 8) {
            ClaudeLikeSourceMark()
            VStack(alignment: .leading, spacing: 1) {
                Text("Rewritten document")
                    .font(.headline)
                    .foregroundStyle(.orange)
                Text(store.lastAssistantName)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Label("\(store.lockedContentCount) locked", systemImage: "lock.fill")
                .font(.caption)
                .foregroundStyle(.secondary)
                .help("Quotations, citations, links, DOIs, and reference sections are read-only")
            Text("\(store.changes.count) edits · \(store.changedWordPercentage)% changed")
                .font(.caption)
                .foregroundStyle(.secondary)
            Button("Local rules", systemImage: "wand.and.stars") { store.transform() }
                .buttonStyle(.bordered)
            Button {
                if assistantIsConfigured {
                    Task { await store.assistUsingSelectedProvider() }
                } else {
                    openSettings()
                }
            } label: {
                if store.isAssisting {
                    ProgressView().controlSize(.small)
                } else {
                    Label(assistantButtonTitle, systemImage: store.assistantConfiguration.provider.systemImage)
                }
            }
            .buttonStyle(.borderedProminent)
            .tint(.indigo)
            .disabled(store.isAssisting || store.sourceText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .help(assistantHelp)
        }
    }

    private var assistantIsConfigured: Bool {
        switch store.assistantConfiguration.provider {
        case .codex: store.assistantConfiguration.isCodexAvailable
        case .openAI: store.assistantConfiguration.hasAPIKey
        case .onDevice: true
        case .appleIntelligence: store.assistantConfiguration.isAppleIntelligenceAvailable
        }
    }

    private var assistantButtonTitle: String {
        switch store.assistantConfiguration.provider {
        case .codex: "Codex Assist"
        case .openAI: "ChatGPT Assist"
        case .onDevice: "Local rules"
        case .appleIntelligence: "Apple Intelligence"
        }
    }

    private var assistantHelp: String {
        guard assistantIsConfigured else {
            switch store.assistantConfiguration.provider {
            case .codex: return "Open Settings to check Codex sign-in"
            case .openAI: return "Open Settings to add an OpenAI API key"
            case .appleIntelligence: return "Open Settings to check Apple Intelligence availability"
            case .onDevice: return "Apply Reform's deterministic local writing rules"
            }
        }
        switch store.assistantConfiguration.provider {
        case .codex: return "Use an ephemeral, read-only Codex session with your current ChatGPT sign-in"
        case .appleIntelligence: return "Generate suggestions privately with Apple's on-device model"
        default: return "Generate reviewable writing suggestions with the selected assistant"
        }
    }

    private func textPieces(in text: String) -> [TextPiece] {
        let expression = try? NSRegularExpression(pattern: #"[^\s]+\s*|\s+"#)
        let range = NSRange(text.startIndex..., in: text)
        return expression?.matches(in: text, range: range).compactMap { match in
            Range(match.range, in: text).map { TextPiece(text: String(text[$0])) }
        } ?? [TextPiece(text: text)]
    }
}

private struct TextPiece: Identifiable {
    let id = UUID()
    let text: String
}

private struct InteractiveChangeToken: View {
    let change: RewriteChange
    let displayedText: String
    let store: DocumentStore
    @Binding var hoveredChangeID: RewriteChange.ID?
    @Binding var editingChangeID: RewriteChange.ID?
    @State private var draft = ""
    @FocusState private var isEditing: Bool

    var body: some View {
        Group {
            if editingChangeID == change.id {
                TextField("Replacement", text: $draft)
                    .textFieldStyle(.roundedBorder)
                    .frame(minWidth: 90, idealWidth: 150)
                    .focused($isEditing)
                    .onAppear {
                        draft = change.replacement
                        isEditing = true
                    }
                    .onSubmit(commitDraft)
                    .onExitCommand { editingChangeID = nil }
            } else {
                Text(displayedText)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(change.isVerbChange ? .red : .purple)
                    .padding(.horizontal, 4)
                    .padding(.vertical, 2)
                    .background(highlightColor.opacity(0.2), in: RoundedRectangle(cornerRadius: 4))
                    .overlay(alignment: .bottom) {
                        Rectangle().fill(highlightColor.opacity(0.65)).frame(height: 1)
                    }
                    .contentShape(Rectangle())
                    .onHover { isHovering in
                        if isHovering { hoveredChangeID = change.id }
                    }
                    .gesture(tapGesture)
                    .contextMenu {
                        ForEach(change.allVersions, id: \.self) { version in
                            Button(version) { store.selectAlternative(for: change.id, replacement: version) }
                        }
                        Divider()
                        Button("Edit in place") { editingChangeID = change.id }
                    }
                    .help("Before: \(change.original)\nAfter: \(change.replacement)\n\(change.rationale)")
            }
        }
    }

    private var highlightColor: Color { change.isVerbChange ? .red : .purple }

    private var tapGesture: some Gesture {
        TapGesture(count: 2)
            .onEnded { editingChangeID = change.id }
            .exclusively(before: TapGesture(count: 1).onEnded { store.cycleReplacement(for: change.id) })
    }

    private func commitDraft() {
        let replacement = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !replacement.isEmpty else { return }
        store.selectAlternative(for: change.id, replacement: replacement)
        editingChangeID = nil
    }
}

private struct VariantPicker: View {
    let change: RewriteChange?
    let store: DocumentStore

    var body: some View {
        Group {
            if let change {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Text(change.original)
                            .foregroundStyle(change.isVerbChange ? .red : .secondary)
                            .strikethrough()
                        Image(systemName: "arrow.right")
                            .foregroundStyle(.secondary)
                        Text(change.replacement).fontWeight(.semibold)
                        Text(change.category.rawValue).font(.caption2).padding(.horizontal, 6).padding(.vertical, 2).background(.quaternary, in: Capsule())
                        Spacer()
                        if let candidate = change.candidate(for: change.replacement) {
                            ScoreBadge(title: "Meaning", score: candidate.meaningScore)
                            ScoreBadge(title: "Readability", score: candidate.readabilityScore)
                            ScoreBadge(title: "Grammar", score: candidate.grammarScore)
                        }
                    }
                    HStack(spacing: 8) {
                        Text(change.rationale).foregroundStyle(.secondary)
                        ForEach(change.allVersions, id: \.self) { version in
                            Button(version) { store.selectAlternative(for: change.id, replacement: version) }
                                .buttonStyle(.bordered)
                                .tint(version == change.replacement ? .indigo : .gray)
                                .disabled(version == change.replacement)
                        }
                        Spacer()
                    }
                }
            } else {
                Label("Hover a highlighted edit to see its before, after, alternatives, and quality scores", systemImage: "cursorarrow.rays")
                    .foregroundStyle(.secondary)
            }
        }
        .font(.caption)
        .frame(minHeight: 48, alignment: .leading)
    }
}

private struct ScoreBadge: View {
    let title: String
    let score: Int

    var body: some View {
        Text("\(title) \(score)")
            .font(.caption2.monospacedDigit())
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .background(score >= 85 ? Color.green.opacity(0.16) : Color.orange.opacity(0.16), in: Capsule())
    }
}

private struct FlowLayout: Layout {
    var spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 800
        var x: CGFloat = 0
        var y: CGFloat = 0
        var lineHeight: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > width {
                x = 0
                y += lineHeight + spacing
                lineHeight = 0
            }
            x += size.width
            lineHeight = max(lineHeight, size.height)
        }
        return CGSize(width: width, height: y + lineHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var lineHeight: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > bounds.minX && x + size.width > bounds.maxX {
                x = bounds.minX
                y += lineHeight + spacing
                lineHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width
            lineHeight = max(lineHeight, size.height)
        }
    }
}
