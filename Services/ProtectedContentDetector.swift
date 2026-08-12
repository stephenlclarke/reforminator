import Foundation

enum ProtectedContentKind: String, Hashable {
    case quote = "Quotation"
    case citation = "Citation"
    case reference = "Reference"
    case link = "Link or DOI"
}

struct ProtectedContentSpan: Hashable {
    let range: NSRange
    let kind: ProtectedContentKind
    let text: String
}

enum ProtectedContentDetector {
    static func spans(in text: String) -> [ProtectedContentSpan] {
        guard !text.isEmpty else { return [] }

        var matches: [(NSRange, ProtectedContentKind)] = []
        appendMatches(
            patterns: [
                #"“[^”\n]*(?:”|$)"#,
                #"\"[^\"\n]*(?:\"|$)"#,
                #"‘[^’\n]*(?:’|$)"#,
                #"(?<!\w)'[^'\n]{2,}'(?!\w)"#,
                #"(?m)^[ \t]*>[^\n]*(?:\n[ \t]*>[^\n]*)*"#
            ],
            kind: .quote,
            text: text,
            matches: &matches
        )
        appendMatches(
            patterns: [
                #"\[(?:\d{1,4}(?:\s*[-–]\s*\d{1,4})?)(?:\s*[,;]\s*\d{1,4}(?:\s*[-–]\s*\d{1,4})?)*\]"#,
                #"\[\^[^\]\n]+\]"#,
                #"\((?=[^()\n]{0,160}\b(?:19|20)\d{2}[a-z]?\b)[^()\n]{1,180}\)"#,
                #"\([A-Z][A-Za-z'’.-]+(?:\s+(?:et al\.|and\s+[A-Z][A-Za-z'’.-]+))?\s+\d{1,4}\)"#,
                #"\b[A-Z][A-Za-z'’.-]+(?:\s+(?:et al\.|&\s+[A-Z][A-Za-z'’.-]+))?\s+\((?:19|20)\d{2}[a-z]?(?:,\s*p{1,2}\.\s*\d+(?:[-–]\d+)?)?\)"#
            ],
            kind: .citation,
            text: text,
            matches: &matches
        )
        appendMatches(
            patterns: [
                #"https?://[^\s<>]+"#,
                #"(?i)\b(?:doi:\s*)?10\.\d{4,9}/[-._;()/:A-Z0-9]+"#
            ],
            kind: .link,
            text: text,
            matches: &matches
        )
        appendMatches(
            patterns: [
                #"(?m)^\s*\[\^[^\]\n]+\]:[^\n]*$"#,
                #"(?m)^\s*(?:\[\d+\]\s*|\d+\.\s*)[A-Z][^\n]{0,220}$"#,
                #"(?m)^\s*[A-Z][A-Za-z'’.-]+,\s+(?:[A-Z](?:\.[A-Z]?)*\.|[A-Z][A-Za-z'’.-]+)(?:[^\n]{0,120})\((?:19|20)\d{2}[a-z]?\)[^\n]*$"#
            ],
            kind: .reference,
            text: text,
            matches: &matches
        )

        if let headingRange = firstReferenceSectionRange(in: text) {
            matches.append((headingRange, .reference))
        }

        return merged(matches, in: text)
    }

    static func ranges(in text: String) -> [NSRange] {
        spans(in: text).map(\.range)
    }

    static func intersectsProtectedContent(_ range: NSRange, in text: String) -> Bool {
        ranges(in: text).contains { NSIntersectionRange($0, range).length > 0 }
    }

    static func preservesProtectedContent(from source: String, in result: String) -> Bool {
        let protectedStrings = spans(in: source).map(\.text)
        var searchStart = 0
        let resultString = result as NSString
        for protectedString in protectedStrings {
            let remaining = NSRange(location: searchStart, length: resultString.length - searchStart)
            let match = resultString.range(of: protectedString, options: [], range: remaining)
            guard match.location != NSNotFound else { return false }
            searchStart = NSMaxRange(match)
        }
        return true
    }

    private static func appendMatches(
        patterns: [String],
        kind: ProtectedContentKind,
        text: String,
        matches: inout [(NSRange, ProtectedContentKind)]
    ) {
        let fullRange = NSRange(text.startIndex..., in: text)
        for pattern in patterns {
            let expression = try? NSRegularExpression(pattern: pattern)
            expression?.enumerateMatches(in: text, range: fullRange) { match, _, _ in
                if let match, match.range.length > 0 {
                    matches.append((match.range, kind))
                }
            }
        }
    }

    private static func firstReferenceSectionRange(in text: String) -> NSRange? {
        let pattern = #"(?im)^(?:#{1,6}\s*)?(?:references|bibliography|works cited|reference list)\s*:?\s*$"#
        let expression = try? NSRegularExpression(pattern: pattern)
        let fullRange = NSRange(text.startIndex..., in: text)
        guard let heading = expression?.firstMatch(in: text, range: fullRange) else { return nil }
        return NSRange(location: heading.range.location, length: fullRange.length - heading.range.location)
    }

    private static func merged(
        _ matches: [(NSRange, ProtectedContentKind)],
        in text: String
    ) -> [ProtectedContentSpan] {
        let sorted = matches.sorted {
            if $0.0.location == $1.0.location { return $0.0.length > $1.0.length }
            return $0.0.location < $1.0.location
        }
        var merged: [(NSRange, ProtectedContentKind)] = []
        for match in sorted {
            guard let last = merged.last else {
                merged.append(match)
                continue
            }
            if NSIntersectionRange(last.0, match.0).length > 0 || last.0 == match.0 {
                let lower = min(last.0.location, match.0.location)
                let upper = max(NSMaxRange(last.0), NSMaxRange(match.0))
                merged[merged.count - 1] = (NSRange(location: lower, length: upper - lower), preferredKind(last.1, match.1))
            } else {
                merged.append(match)
            }
        }

        let nsText = text as NSString
        return merged.compactMap { range, kind in
            guard range.location != NSNotFound, NSMaxRange(range) <= nsText.length else { return nil }
            return ProtectedContentSpan(range: range, kind: kind, text: nsText.substring(with: range))
        }
    }

    private static func preferredKind(_ first: ProtectedContentKind, _ second: ProtectedContentKind) -> ProtectedContentKind {
        let priority: [ProtectedContentKind: Int] = [.reference: 4, .quote: 3, .citation: 2, .link: 1]
        return priority[first, default: 0] >= priority[second, default: 0] ? first : second
    }
}
