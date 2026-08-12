import Foundation

enum TextTransformer {
    private struct Opportunity {
        let range: NSRange
        let original: String
        let candidates: [String]
        let category: RewriteCategory
        let rationale: String
        let sentence: String
        let priority: Double
    }

    private static let verbSynonyms: [String: [String]] = [
        "analyze": ["examine", "assess", "review", "evaluate"],
        "build": ["develop", "shape", "create", "assemble"],
        "create": ["craft", "develop", "produce", "design"],
        "ensure": ["confirm", "make sure", "verify", "maintain"],
        "explain": ["outline", "clarify", "describe", "show"],
        "help": ["support", "assist", "enable", "strengthen"],
        "improve": ["strengthen", "refine", "enhance", "sharpen"],
        "increase": ["expand", "raise", "grow", "boost"],
        "make": ["create", "shape", "produce", "form"],
        "need": ["require", "call for", "benefit from"],
        "show": ["demonstrate", "reveal", "illustrate", "signal"],
        "support": ["reinforce", "advance", "sustain", "back"],
        "use": ["draw on", "apply", "employ", "adopt"]
    ]

    private static let contextualPhrases: [String: [String]] = [
        "need to": ["must", "should", "have to"],
        "helps to": ["supports", "enables"],
        "in a way that": ["so that", "to"]
    ]

    private static let concisePhrases: [String: [String]] = [
        "in order to": ["to"],
        "at this point in time": ["now", "currently"],
        "due to the fact that": ["because", "since"],
        "has the ability to": ["can"],
        "a large number of": ["many", "numerous"],
        "for the purpose of": ["to", "for"],
        "it is important to": ["we should", "it matters to"]
    ]

    private static let plainLanguagePhrases: [String: [String]] = [
        "utilize": ["use", "apply"],
        "facilitate": ["help", "enable"],
        "commence": ["start", "begin"],
        "subsequent": ["next", "later"],
        "demonstrate": ["show", "prove"],
        "approximately": ["about", "roughly"],
        "sufficient": ["enough", "adequate"]
    ]

    static func transform(_ source: String, options: RewriteOptions, seed: UInt64? = nil) -> RewriteResult {
        guard !source.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return RewriteResult(text: "", changes: [])
        }

        let protectedRanges = protectedRanges(in: source, options: options)
        var opportunities = verbOpportunities(in: source)
        opportunities += contextualOpportunities(in: source)
        opportunities += phraseOpportunities(in: source, options: options)
        opportunities += leadOpportunities(in: source, preset: options.preset)
        opportunities = opportunities.filter { opportunity in
            !protectedRanges.contains { NSIntersectionRange($0, opportunity.range).length > 0 }
        }

        let selected = selectOpportunities(opportunities, source: source, options: options, seed: seed)
        return apply(selected, to: source, preset: options.preset)
    }

    static func scoreCandidate(original: String, candidate: String) -> (meaning: Int, readability: Int, grammar: Int) {
        let originalTerms = Set(words(in: original))
        let candidateTerms = Set(words(in: candidate))
        let overlap = originalTerms.isEmpty ? 1 : Double(originalTerms.intersection(candidateTerms).count) / Double(originalTerms.count)
        let lengthDelta = abs(candidate.count - original.count)
        let lengthPenalty = min(20, lengthDelta * 2)
        let meaning = max(72, min(99, 84 + Int(overlap * 12) - min(10, lengthDelta)))
        let readability = max(65, min(99, 94 - lengthPenalty + (candidate.count <= original.count ? 4 : 0)))
        let grammar = candidate.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0 : 96
        return (meaning, readability, grammar)
    }

    static func protectedTokens(in text: String) -> [String] {
        var tokens = ProtectedContentDetector.spans(in: text).map(\.text)
        let patterns = [
            #"\b\d[\d,.]*(?:%|[A-Za-z]+)?\b"#,
            #"https?://\S+"#,
            #"\b[A-Z]{2,}(?:-[A-Z0-9]+)*\b"#
        ]
        for pattern in patterns {
            let expression = try? NSRegularExpression(pattern: pattern)
            let range = NSRange(text.startIndex..., in: text)
            expression?.enumerateMatches(in: text, range: range) { match, _, _ in
                guard let match, let swiftRange = Range(match.range, in: text) else { return }
                tokens.append(String(text[swiftRange]))
            }
        }
        return tokens.reduce(into: []) { result, token in
            if !result.contains(token) { result.append(token) }
        }
    }

    private static func verbOpportunities(in source: String) -> [Opportunity] {
        var results: [Opportunity] = []
        for (verb, replacements) in verbSynonyms {
            let expression = try? NSRegularExpression(pattern: "\\b\(NSRegularExpression.escapedPattern(for: verb))\\b", options: [.caseInsensitive])
            let fullRange = NSRange(source.startIndex..., in: source)
            expression?.enumerateMatches(in: source, range: fullRange) { match, _, _ in
                guard let match, let range = Range(match.range, in: source) else { return }
                let original = String(source[range])
                let adjusted = replacements.map { matchCase(of: original, replacement: $0) }
                results.append(Opportunity(
                    range: match.range,
                    original: original,
                    candidates: adjusted,
                    category: .verb,
                    rationale: "A more specific verb can make the sentence clearer.",
                    sentence: sentence(containing: match.range, in: source),
                    priority: 0.82
                ))
            }
        }
        return results
    }

    private static func phraseOpportunities(in source: String, options: RewriteOptions) -> [Opportunity] {
        var dictionaries = concisePhrases
        if options.preset == .plainLanguage || options.preset == .polish {
            dictionaries.merge(plainLanguagePhrases) { current, _ in current }
        }
        guard options.preset == .concise || options.preset == .plainLanguage || options.strength != .light else { return [] }

        var results: [Opportunity] = []
        for (phrase, replacements) in dictionaries {
            let expression = try? NSRegularExpression(pattern: "\\b\(NSRegularExpression.escapedPattern(for: phrase))\\b", options: [.caseInsensitive])
            let fullRange = NSRange(source.startIndex..., in: source)
            expression?.enumerateMatches(in: source, range: fullRange) { match, _, _ in
                guard let match, let range = Range(match.range, in: source) else { return }
                let original = String(source[range])
                results.append(Opportunity(
                    range: match.range,
                    original: original,
                    candidates: replacements.map { matchCase(of: original, replacement: $0) },
                    category: options.preset == .concise ? .concise : .clarity,
                    rationale: "This version is shorter and easier to scan.",
                    sentence: sentence(containing: match.range, in: source),
                    priority: 0.94
                ))
            }
        }
        return results
    }

    private static func contextualOpportunities(in source: String) -> [Opportunity] {
        var results: [Opportunity] = []
        for (phrase, replacements) in contextualPhrases {
            let expression = try? NSRegularExpression(pattern: "\\b\(NSRegularExpression.escapedPattern(for: phrase))\\b", options: [.caseInsensitive])
            expression?.enumerateMatches(in: source, range: NSRange(source.startIndex..., in: source)) { match, _, _ in
                guard let match, let range = Range(match.range, in: source) else { return }
                let original = String(source[range])
                results.append(Opportunity(
                    range: match.range,
                    original: original,
                    candidates: replacements.map { matchCase(of: original, replacement: $0) },
                    category: .clarity,
                    rationale: "This construction is more direct while preserving the sentence meaning.",
                    sentence: sentence(containing: match.range, in: source),
                    priority: 0.98
                ))
            }
        }
        return results
    }

    private static func leadOpportunities(in source: String, preset: RewritePreset) -> [Opportunity] {
        guard preset == .varied else { return [] }
        let leads: [String: [String]] = [
            "This ": ["In practice, this ", "As a result, this "],
            "The ": ["Notably, the ", "More specifically, the "],
            "We ": ["Our team ", "Together, we "]
        ]
        var results: [Opportunity] = []
        for (lead, candidates) in leads {
            let expression = try? NSRegularExpression(pattern: "(?m)(?<=^|[.!?]\\s)\(NSRegularExpression.escapedPattern(for: lead))")
            let fullRange = NSRange(source.startIndex..., in: source)
            expression?.enumerateMatches(in: source, range: fullRange) { match, _, _ in
                guard let match, let range = Range(match.range, in: source) else { return }
                results.append(Opportunity(
                    range: match.range,
                    original: String(source[range]),
                    candidates: candidates,
                    category: .rhythm,
                    rationale: "A varied sentence opening improves rhythm.",
                    sentence: sentence(containing: match.range, in: source),
                    priority: 0.55
                ))
            }
        }
        return results
    }

    private static func selectOpportunities(
        _ opportunities: [Opportunity],
        source: String,
        options: RewriteOptions,
        seed: UInt64?
    ) -> [Opportunity] {
        let wordCount = max(1, words(in: source).count)
        let changeBudget = max(1, Int(ceil(Double(wordCount * options.maximumChangedPercentage) / 100.0)))
        var random = SeededGenerator(seed: seed ?? UInt64.random(in: .min ... .max))
        let ranked = opportunities
            .filter { opportunity in
                opportunity.priority >= 0.95 || Double.random(in: 0 ... 1, using: &random) < options.strength.selectionProbability * opportunity.priority
            }
            .sorted { lhs, rhs in
                if lhs.priority == rhs.priority { return lhs.range.location < rhs.range.location }
                return lhs.priority > rhs.priority
            }

        var selected: [Opportunity] = []
        var changedWords = 0
        for opportunity in ranked {
            let cost = max(1, words(in: opportunity.original).count)
            guard changedWords + cost <= changeBudget else { continue }
            guard !selected.contains(where: { NSIntersectionRange($0.range, opportunity.range).length > 0 }) else { continue }
            selected.append(opportunity)
            changedWords += cost
        }
        return selected.sorted { $0.range.location < $1.range.location }
    }

    private static func apply(_ opportunities: [Opportunity], to source: String, preset: RewritePreset) -> RewriteResult {
        let output = NSMutableString()
        var cursor = 0
        var changes: [RewriteChange] = []

        for opportunity in opportunities {
            guard opportunity.range.location >= cursor else { continue }
            let prefixRange = NSRange(location: cursor, length: opportunity.range.location - cursor)
            output.append((source as NSString).substring(with: prefixRange))
            let replacement = preferredCandidate(from: opportunity.candidates, original: opportunity.original, preset: preset)
            let outputRange = NSRange(location: output.length, length: (replacement as NSString).length)
            output.append(replacement)

            let candidates = opportunity.candidates.map { candidate -> RewriteCandidate in
                let score = scoreCandidate(original: opportunity.original, candidate: candidate)
                return RewriteCandidate(
                    text: candidate,
                    meaningScore: score.meaning,
                    readabilityScore: score.readability,
                    grammarScore: score.grammar,
                    origin: .local
                )
            }.sorted { $0.overallScore > $1.overallScore }

            changes.append(RewriteChange(
                original: opportunity.original,
                replacement: replacement,
                alternatives: candidates,
                revisionHistory: [replacement],
                sentence: opportunity.sentence,
                category: opportunity.category,
                rationale: opportunity.rationale,
                outputRange: outputRange
            ))
            cursor = NSMaxRange(opportunity.range)
        }

        output.append((source as NSString).substring(from: cursor))
        return RewriteResult(text: output as String, changes: changes)
    }

    private static func preferredCandidate(from candidates: [String], original: String, preset: RewritePreset) -> String {
        guard preset == .concise else { return candidates.first ?? original }
        return candidates.max { lhs, rhs in
            let left = scoreCandidate(original: original, candidate: lhs)
            let right = scoreCandidate(original: original, candidate: rhs)
            let leftScore = left.meaning * 5 + left.readability * 3 + left.grammar * 2 + (preset == .concise ? -lhs.count : 0)
            let rightScore = right.meaning * 5 + right.readability * 3 + right.grammar * 2 + (preset == .concise ? -rhs.count : 0)
            return leftScore < rightScore
        } ?? original
    }

    private static func protectedRanges(in source: String, options: RewriteOptions) -> [NSRange] {
        var ranges = ProtectedContentDetector.ranges(in: source)
        if options.preserveFactsAndQuotes {
            let patterns = [#"\b\d[\d,.]*(?:%|[A-Za-z]+)?\b"#, #"\b[A-Z]{2,}(?:-[A-Z0-9]+)*\b"#]
            for pattern in patterns {
                let expression = try? NSRegularExpression(pattern: pattern)
                expression?.enumerateMatches(in: source, range: NSRange(source.startIndex..., in: source)) { match, _, _ in
                    if let match { ranges.append(match.range) }
                }
            }
        }
        for term in options.protectedTerms where !term.isEmpty {
            let expression = try? NSRegularExpression(pattern: NSRegularExpression.escapedPattern(for: term), options: [.caseInsensitive])
            expression?.enumerateMatches(in: source, range: NSRange(source.startIndex..., in: source)) { match, _, _ in
                if let match { ranges.append(match.range) }
            }
        }
        return ranges
    }

    private static func sentence(containing range: NSRange, in source: String) -> String {
        let nsSource = source as NSString
        var lower = range.location
        var upper = NSMaxRange(range)
        while lower > 0 && !".!?\n".contains(Character(nsSource.substring(with: NSRange(location: lower - 1, length: 1)))) { lower -= 1 }
        while upper < nsSource.length && !".!?\n".contains(Character(nsSource.substring(with: NSRange(location: upper, length: 1)))) { upper += 1 }
        if upper < nsSource.length { upper += 1 }
        return nsSource.substring(with: NSRange(location: lower, length: upper - lower)).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func matchCase(of original: String, replacement: String) -> String {
        guard original.first?.isUppercase == true else { return replacement }
        return replacement.prefix(1).uppercased() + replacement.dropFirst()
    }

    private static func words(in text: String) -> [String] {
        text.lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init)
    }
}

private struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed == 0 ? 0x9E3779B97F4A7C15 : seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var value = state
        value = (value ^ (value >> 30)) &* 0xBF58476D1CE4E5B9
        value = (value ^ (value >> 27)) &* 0x94D049BB133111EB
        return value ^ (value >> 31)
    }
}
