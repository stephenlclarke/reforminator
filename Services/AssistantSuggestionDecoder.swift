import Foundation

struct AssistantSuggestedChange: Decodable, Sendable {
    let original: String
    let replacement: String
    let alternatives: [String]
    let category: String
    let rationale: String
    let meaningScore: Int
    let readabilityScore: Int
    let grammarScore: Int
}

struct AssistantSuggestionPayload: Decodable {
    let changes: [AssistantSuggestedChange]
}

enum AssistantSuggestionDecoder {
    static let schema: [String: Any] = {
        let changeSchema: [String: Any] = [
            "type": "object",
            "additionalProperties": false,
            "properties": [
                "original": ["type": "string"],
                "replacement": ["type": "string"],
                "alternatives": ["type": "array", "items": ["type": "string"], "minItems": 2, "maxItems": 5],
                "category": ["type": "string", "enum": RewriteCategory.allCases.map(\.rawValue)],
                "rationale": ["type": "string"],
                "meaningScore": ["type": "integer", "minimum": 0, "maximum": 100],
                "readabilityScore": ["type": "integer", "minimum": 0, "maximum": 100],
                "grammarScore": ["type": "integer", "minimum": 0, "maximum": 100]
            ],
            "required": ["original", "replacement", "alternatives", "category", "rationale", "meaningScore", "readabilityScore", "grammarScore"]
        ]
        return [
            "type": "object",
            "additionalProperties": false,
            "properties": ["changes": ["type": "array", "items": changeSchema]],
            "required": ["changes"]
        ]
    }()

    static func decode(_ data: Data) throws -> AssistantSuggestionPayload {
        try JSONDecoder().decode(AssistantSuggestionPayload.self, from: data)
    }

    static func apply(
        _ suggestions: [AssistantSuggestedChange],
        to source: String,
        options: RewriteOptions,
        origin: RewriteOrigin,
        protectedRanges suppliedProtectedRanges: [NSRange]? = nil,
        maximumChangedWords suppliedMaximumChangedWords: Int? = nil
    ) -> RewriteResult {
        let sourceNSString = source as NSString
        let protectedRanges = suppliedProtectedRanges ?? ProtectedContentDetector.ranges(in: source)
        let protectedTokens = options.preserveFactsAndQuotes ? Set(TextTransformer.protectedTokens(in: source)) : []
        let protectedTerms = Set(options.protectedTerms.filter { !$0.isEmpty })
        let maximumWords = suppliedMaximumChangedWords ?? max(
            1,
            Int(ceil(Double(source.split(whereSeparator: \.isWhitespace).count * options.maximumChangedPercentage) / 100.0))
        )
        var consumedRanges: [NSRange] = []
        var accepted: [(AssistantSuggestedChange, NSRange)] = []
        var changedWords = 0

        for suggestion in suggestions {
            guard !suggestion.original.isEmpty,
                  suggestion.original != suggestion.replacement,
                  protectedTokens.isDisjoint(with: TextTransformer.protectedTokens(in: suggestion.original)),
                  protectedTerms.allSatisfy({ !suggestion.original.localizedCaseInsensitiveContains($0) }) else { continue }
            let cost = max(1, suggestion.original.split(whereSeparator: \.isWhitespace).count)
            guard changedWords + cost <= maximumWords else { continue }

            var searchRange = NSRange(location: 0, length: sourceNSString.length)
            var match = sourceNSString.range(of: suggestion.original, options: [], range: searchRange)
            while match.location != NSNotFound,
                  consumedRanges.contains(where: { NSIntersectionRange($0, match).length > 0 }) {
                let nextLocation = NSMaxRange(match)
                searchRange = NSRange(location: nextLocation, length: sourceNSString.length - nextLocation)
                match = sourceNSString.range(of: suggestion.original, options: [], range: searchRange)
            }
            guard match.location != NSNotFound,
                  !protectedRanges.contains(where: { NSIntersectionRange($0, match).length > 0 }) else { continue }
            accepted.append((suggestion, match))
            consumedRanges.append(match)
            changedWords += cost
        }

        let output = NSMutableString()
        var cursor = 0
        var changes: [RewriteChange] = []
        for (suggestion, range) in accepted.sorted(by: { $0.1.location < $1.1.location }) {
            output.append(sourceNSString.substring(with: NSRange(location: cursor, length: range.location - cursor)))
            let outputRange = NSRange(location: output.length, length: (suggestion.replacement as NSString).length)
            output.append(suggestion.replacement)
            let alternatives = ([suggestion.replacement] + suggestion.alternatives).reduce(into: []) { result, value in
                if !result.contains(value) { result.append(value) }
            }.map {
                RewriteCandidate(
                    text: $0,
                    meaningScore: suggestion.meaningScore,
                    readabilityScore: suggestion.readabilityScore,
                    grammarScore: suggestion.grammarScore,
                    origin: origin
                )
            }
            changes.append(RewriteChange(
                original: suggestion.original,
                replacement: suggestion.replacement,
                alternatives: alternatives,
                sentence: sentence(containing: range, in: source),
                category: RewriteCategory(rawValue: suggestion.category) ?? .clarity,
                rationale: suggestion.rationale,
                outputRange: outputRange
            ))
            cursor = NSMaxRange(range)
        }
        output.append(sourceNSString.substring(from: cursor))
        let rewritten = output as String
        guard ProtectedContentDetector.preservesProtectedContent(from: source, in: rewritten) else {
            return RewriteResult(text: source, changes: [])
        }
        return RewriteResult(text: rewritten, changes: changes)
    }

    private static func sentence(containing range: NSRange, in source: String) -> String {
        let text = source as NSString
        var lower = range.location
        var upper = NSMaxRange(range)
        while lower > 0 && !".!?\n".contains(text.substring(with: NSRange(location: lower - 1, length: 1))) { lower -= 1 }
        while upper < text.length && !".!?\n".contains(text.substring(with: NSRange(location: upper, length: 1))) { upper += 1 }
        if upper < text.length { upper += 1 }
        return text.substring(with: NSRange(location: lower, length: upper - lower)).trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
