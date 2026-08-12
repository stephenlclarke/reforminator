import SwiftUI

struct HighlightedDocumentView: View {
    let text: String
    let highlightedTerms: [String]
    let highlightColor: Color

    var body: some View {
        ScrollView {
            highlightedText
                .font(.body)
                .lineSpacing(5)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
                .textSelection(.enabled)
        }
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private var highlightedText: Text {
        let matches = matchingRanges()
        var attributed = AttributedString(text)

        for range in matches {
            guard let lowerBound = AttributedString.Index(range.lowerBound, within: attributed),
                  let upperBound = AttributedString.Index(range.upperBound, within: attributed) else { continue }
            attributed[lowerBound..<upperBound].backgroundColor = highlightColor.opacity(0.28)
            attributed[lowerBound..<upperBound].foregroundColor = highlightColor
            attributed[lowerBound..<upperBound].inlinePresentationIntent = .stronglyEmphasized
        }

        return Text(attributed)
    }

    private func matchingRanges() -> [Range<String.Index>] {
        let terms = Set(highlightedTerms.filter { !$0.isEmpty })
        var matches: [Range<String.Index>] = []

        for term in terms {
            var searchStart = text.startIndex
            while searchStart < text.endIndex,
                  let range = text.range(of: term, options: .caseInsensitive, range: searchStart..<text.endIndex) {
                matches.append(range)
                searchStart = range.upperBound
            }
        }

        return matches
            .sorted { $0.lowerBound < $1.lowerBound }
            .reduce(into: []) { collected, candidate in
                guard let previous = collected.last else {
                    collected.append(candidate)
                    return
                }
                if candidate.lowerBound >= previous.upperBound {
                    collected.append(candidate)
                }
            }
    }
}
