import Foundation

struct DocumentRevision: Identifiable {
    let id: UUID
    let createdAt: Date
    let documentTitle: String
    let sourceText: String
    let rewrittenText: String
    let changes: [RewriteChange]
    let options: RewriteOptions
    let assistantName: String
    let reason: String

    init(
        id: UUID = UUID(),
        createdAt: Date = Date(),
        documentTitle: String,
        sourceText: String,
        rewrittenText: String,
        changes: [RewriteChange],
        options: RewriteOptions,
        assistantName: String,
        reason: String
    ) {
        self.id = id
        self.createdAt = createdAt
        self.documentTitle = documentTitle
        self.sourceText = sourceText
        self.rewrittenText = rewrittenText
        self.changes = changes
        self.options = options
        self.assistantName = assistantName
        self.reason = reason
    }

    var preview: String {
        rewrittenText
            .replacingOccurrences(of: "\n", with: " ")
            .split(whereSeparator: \.isWhitespace)
            .prefix(24)
            .joined(separator: " ")
    }
}

enum SidebarDestination: String, Hashable {
    case documents
    case history
}
