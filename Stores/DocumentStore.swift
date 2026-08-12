import AppKit
import Foundation
import Observation

@MainActor
@Observable
final class DocumentStore {
    var documentTitle = "Market Notes - Q3"
    var sourceText = """
    We need to analyze the next phase of our market approach. The team will use the customer interviews to create a clearer brief for each audience. This work should help us explain why the product matters, improve our message, and ensure every channel supports the same idea.

    We will build the plan around the moments that show the strongest intent. The research can help us make confident choices and increase the relevance of the campaign without losing the character that already works.
    """
    var rewrittenText = ""
    var changes: [RewriteChange] = []
    var options = RewriteOptions()
    var errorMessage: String?
    var statusMessage: String?
    var isAssisting = false
    var lastAssistantName = "Local rules"
    var history: [DocumentRevision] = []

    let assistantConfiguration: AssistantConfiguration
    private let openAIWritingAssistant: WritingAssistant
    private let codexWritingAssistant: WritingAssistant
    private let appleWritingAssistant: WritingAssistant

    var sourceWordCount: Int { countWords(in: sourceText) }
    var rewrittenWordCount: Int { countWords(in: rewrittenText) }
    var changedWordPercentage: Int {
        guard sourceWordCount > 0 else { return 0 }
        let changedWords = changes.reduce(0) { $0 + max(1, countWords(in: $1.original)) }
        return Int((Double(changedWords) / Double(sourceWordCount) * 100).rounded())
    }
    var lockedContentCount: Int {
        ProtectedContentDetector.spans(in: rewrittenText).count
    }

    init(
        assistantConfiguration: AssistantConfiguration = AssistantConfiguration(),
        writingAssistant: WritingAssistant = OpenAIWritingService(),
        codexWritingAssistant: WritingAssistant = CodexWritingService(),
        appleWritingAssistant: WritingAssistant = AppleFoundationWritingService()
    ) {
        self.assistantConfiguration = assistantConfiguration
        self.openAIWritingAssistant = writingAssistant
        self.codexWritingAssistant = codexWritingAssistant
        self.appleWritingAssistant = appleWritingAssistant
        transform()
    }

    func transform(seed: UInt64? = nil) {
        let result = TextTransformer.transform(sourceText, options: options, seed: seed)
        apply(result)
        lastAssistantName = "Local rules"
        recordRevision(reason: "Local rules rewrite")
        statusMessage = "Created \(changes.count) reviewable local edits."
    }

    func assistWithChatGPT() async {
        await assist(using: .openAI)
    }

    func assistUsingSelectedProvider() async {
        await assist(using: assistantConfiguration.provider)
    }

    private func assist(using provider: AssistantProvider) async {
        if provider == .onDevice {
            transform()
            return
        }
        guard !isAssisting else { return }
        isAssisting = true
        errorMessage = nil
        statusMessage = provider.progressMessage
        defer { isAssisting = false }
        do {
            let assistant: WritingAssistant
            switch provider {
            case .codex: assistant = codexWritingAssistant
            case .openAI: assistant = openAIWritingAssistant
            case .appleIntelligence: assistant = appleWritingAssistant
            case .onDevice: return
            }
            let result = try await assistant.suggestEdits(
                for: sourceText,
                options: options,
                model: assistantConfiguration.model
            )
            apply(result)
            let assistantName = provider.assistantName
            lastAssistantName = provider == .openAI || provider == .codex
                ? "\(assistantName) · \(assistantConfiguration.model)"
                : assistantName
            recordRevision(reason: "\(assistantName) rewrite")
            statusMessage = "\(assistantName) proposed \(changes.count) edits. Review each highlight before copying."
        } catch {
            errorMessage = error.localizedDescription
            statusMessage = nil
        }
    }

    func importDocument(from url: URL) {
        do {
            sourceText = try DocumentImporter.readText(from: url)
            documentTitle = url.deletingPathExtension().lastPathComponent
            errorMessage = nil
            transform()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func copyResult() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(rewrittenText, forType: .string)
        statusMessage = "Copied the revised document."
    }

    func selectAlternative(for changeID: RewriteChange.ID, replacement: String) {
        guard let index = changes.firstIndex(where: { $0.id == changeID }) else { return }
        let trimmed = replacement.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed != changes[index].replacement else { return }

        let oldRange = changes[index].outputRange
        guard oldRange.location != NSNotFound, NSMaxRange(oldRange) <= (rewrittenText as NSString).length else { return }
        guard !ProtectedContentDetector.intersectsProtectedContent(oldRange, in: rewrittenText) else {
            statusMessage = "Quotes, citations, links, and references are read-only."
            return
        }
        let mutable = NSMutableString(string: rewrittenText)
        mutable.replaceCharacters(in: oldRange, with: trimmed)
        rewrittenText = mutable as String

        let lengthDelta = (trimmed as NSString).length - oldRange.length
        changes[index].replacement = trimmed
        changes[index].outputRange.length = (trimmed as NSString).length
        if !changes[index].revisionHistory.contains(trimmed) {
            changes[index].revisionHistory.append(trimmed)
        }
        if changes[index].candidate(for: trimmed) == nil {
            let score = TextTransformer.scoreCandidate(original: changes[index].original, candidate: trimmed)
            changes[index].alternatives.append(RewriteCandidate(
                text: trimmed,
                meaningScore: score.meaning,
                readabilityScore: score.readability,
                grammarScore: score.grammar,
                origin: .manual
            ))
        }

        if lengthDelta != 0 {
            for laterIndex in changes.indices where changes[laterIndex].outputRange.location > oldRange.location {
                changes[laterIndex].outputRange.location += lengthDelta
            }
        }
        recordRevision(reason: "Changed “\(changes[index].original)”")
    }

    func cycleReplacement(for changeID: RewriteChange.ID) {
        guard let change = changes.first(where: { $0.id == changeID }) else { return }
        let versions = change.allVersions
        guard versions.count > 1,
              let currentIndex = versions.firstIndex(of: change.replacement) else { return }
        selectAlternative(for: changeID, replacement: versions[(currentIndex + 1) % versions.count])
    }

    func segments() -> [DocumentSegment] {
        let text = rewrittenText as NSString
        var result: [DocumentSegment] = []
        var cursor = 0
        let protectedSpans = ProtectedContentDetector.spans(in: rewrittenText)
        let validChanges = changes.filter { change in
            !protectedSpans.contains { NSIntersectionRange($0.range, change.outputRange).length > 0 }
        }
        let items: [(range: NSRange, kind: DocumentSegment.Kind)] =
            validChanges.map { ($0.outputRange, .change($0.id, text.substring(with: $0.outputRange))) }
            + protectedSpans.map { ($0.range, .protected($0.kind, $0.text)) }

        for item in items.sorted(by: { $0.range.location < $1.range.location }) {
            guard item.range.location >= cursor,
                  NSMaxRange(item.range) <= text.length else { continue }
            if item.range.location > cursor {
                result.append(DocumentSegment(kind: .plain(text.substring(with: NSRange(location: cursor, length: item.range.location - cursor)))))
            }
            result.append(DocumentSegment(kind: item.kind))
            cursor = NSMaxRange(item.range)
        }
        if cursor < text.length {
            result.append(DocumentSegment(kind: .plain(text.substring(from: cursor))))
        }
        return result
    }

    func restore(_ revision: DocumentRevision) {
        documentTitle = revision.documentTitle
        sourceText = revision.sourceText
        rewrittenText = revision.rewrittenText
        changes = revision.changes
        options = revision.options
        lastAssistantName = revision.assistantName
        statusMessage = "Restored the revision from \(revision.createdAt.formatted(date: .abbreviated, time: .shortened))."
    }

    func deleteRevision(_ revisionID: DocumentRevision.ID) {
        history.removeAll { $0.id == revisionID }
    }

    func clearHistory() {
        history.removeAll()
        statusMessage = "Cleared revision history."
    }

    private func apply(_ result: RewriteResult) {
        rewrittenText = result.text
        changes = result.changes
    }

    private func recordRevision(reason: String) {
        let revision = DocumentRevision(
            documentTitle: documentTitle,
            sourceText: sourceText,
            rewrittenText: rewrittenText,
            changes: changes,
            options: options,
            assistantName: lastAssistantName,
            reason: reason
        )
        history.insert(revision, at: 0)
        if history.count > 50 {
            history.removeLast(history.count - 50)
        }
    }

    private func countWords(in text: String) -> Int {
        text.split(whereSeparator: { $0.isWhitespace || $0.isNewline }).count
    }
}

private extension AssistantProvider {
    var assistantName: String {
        switch self {
        case .codex: "Codex"
        case .openAI: "ChatGPT"
        case .onDevice: "Local rules"
        case .appleIntelligence: "Apple Intelligence"
        }
    }

    var progressMessage: String {
        switch self {
        case .codex: "Codex is drafting reviewable suggestions in a read-only session…"
        case .openAI: "ChatGPT is drafting reviewable suggestions…"
        case .appleIntelligence: "Apple Intelligence is drafting suggestions entirely on this Mac…"
        case .onDevice: "Applying local writing rules…"
        }
    }
}

struct DocumentSegment: Identifiable {
    enum Kind {
        case plain(String)
        case change(RewriteChange.ID, String)
        case protected(ProtectedContentKind, String)
    }

    let id = UUID()
    let kind: Kind
}
