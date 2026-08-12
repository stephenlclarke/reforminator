import Foundation

struct RewriteCandidate: Identifiable, Hashable {
    let text: String
    let meaningScore: Int
    let readabilityScore: Int
    let grammarScore: Int
    let origin: RewriteOrigin

    var id: String { "\(origin.rawValue):\(text)" }

    var overallScore: Int {
        Int((Double(meaningScore) * 0.5 + Double(readabilityScore) * 0.3 + Double(grammarScore) * 0.2).rounded())
    }
}

enum RewriteOrigin: String, Hashable {
    case local = "Local rules"
    case appleIntelligence = "Apple Intelligence"
    case chatGPT = "ChatGPT"
    case codex = "Codex"
    case manual = "Manual"
}

enum AssistantProvider: String, CaseIterable, Identifiable {
    case codex = "Codex session"
    case openAI = "OpenAI API"
    case onDevice = "On-device only"
    case appleIntelligence = "Apple Intelligence"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .onDevice: "Local rules"
        default: rawValue
        }
    }

    var systemImage: String {
        switch self {
        case .codex: "terminal"
        case .openAI: "sparkles"
        case .onDevice: "desktopcomputer"
        case .appleIntelligence: "apple.intelligence"
        }
    }
}

enum RewriteCategory: String, CaseIterable, Identifiable {
    case verb = "Verb"
    case clarity = "Clarity"
    case concise = "Concise"
    case structure = "Structure"
    case rhythm = "Rhythm"

    var id: String { rawValue }
}

struct RewriteChange: Identifiable, Hashable {
    let id: UUID
    let original: String
    var replacement: String
    var alternatives: [RewriteCandidate]
    var revisionHistory: [String]
    let sentence: String
    let category: RewriteCategory
    let rationale: String
    var outputRange: NSRange

    init(
        id: UUID = UUID(),
        original: String,
        replacement: String,
        alternatives: [RewriteCandidate] = [],
        revisionHistory: [String] = [],
        sentence: String,
        category: RewriteCategory = .verb,
        rationale: String = "A more precise wording option.",
        outputRange: NSRange = NSRange(location: NSNotFound, length: 0)
    ) {
        self.id = id
        self.original = original
        self.replacement = replacement
        self.alternatives = alternatives
        self.revisionHistory = revisionHistory.isEmpty ? [replacement] : revisionHistory
        self.sentence = sentence
        self.category = category
        self.rationale = rationale
        self.outputRange = outputRange
    }

    var isVerbChange: Bool { category == .verb }

    var allVersions: [String] {
        (alternatives.map(\.text) + revisionHistory).reduce(into: []) { result, value in
            if !result.contains(value) { result.append(value) }
        }
    }

    func candidate(for text: String) -> RewriteCandidate? {
        alternatives.first { $0.text == text }
    }
}

enum RewriteStrength: String, CaseIterable, Identifiable {
    case light = "Light"
    case balanced = "Balanced"
    case bold = "Bold"

    var id: String { rawValue }

    var selectionProbability: Double {
        switch self {
        case .light: 0.35
        case .balanced: 0.65
        case .bold: 0.9
        }
    }
}

enum RewritePreset: String, CaseIterable, Identifiable {
    case polish = "Polish"
    case concise = "Concise"
    case varied = "Varied"
    case plainLanguage = "Plain language"

    var id: String { rawValue }

    var summary: String {
        switch self {
        case .polish: "Refine clarity and verb choice"
        case .concise: "Remove avoidable wording"
        case .varied: "Vary rhythm and sentence structure"
        case .plainLanguage: "Prefer direct, familiar language"
        }
    }
}

struct RewriteOptions: Equatable {
    var strength: RewriteStrength = .balanced
    var preset: RewritePreset = .polish
    var maximumChangedPercentage = 25
    var preserveFactsAndQuotes = true
    var protectedTerms: [String] = []
}

struct RewriteResult {
    let text: String
    let changes: [RewriteChange]
}
