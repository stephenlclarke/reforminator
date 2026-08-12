import Foundation
import XCTest
@testable import Reform

@MainActor
final class DocumentStoreTests: XCTestCase {
    func testRewriteModelPresentationAndScoring() {
        let candidate = RewriteCandidate(
            text: "require",
            meaningScore: 93,
            readabilityScore: 87,
            grammarScore: 96,
            origin: .local
        )

        XCTAssertEqual(candidate.id, "Local rules:require")
        XCTAssertEqual(candidate.overallScore, 92)
        XCTAssertEqual(AssistantProvider.onDevice.displayName, "Local rules")
        XCTAssertEqual(AssistantProvider.codex.displayName, "Codex session")
        XCTAssertEqual(AssistantProvider.openAI.systemImage, "sparkles")
        XCTAssertEqual(AssistantProvider.appleIntelligence.systemImage, "apple.intelligence")
        XCTAssertEqual(RewriteStrength.light.selectionProbability, 0.35)
        XCTAssertEqual(RewriteStrength.balanced.selectionProbability, 0.65)
        XCTAssertEqual(RewriteStrength.bold.selectionProbability, 0.9)
        XCTAssertEqual(RewritePreset.polish.summary, "Refine clarity and verb choice")
        XCTAssertEqual(RewritePreset.concise.summary, "Remove avoidable wording")
        XCTAssertEqual(RewritePreset.varied.summary, "Vary rhythm and sentence structure")
        XCTAssertEqual(RewritePreset.plainLanguage.summary, "Prefer direct, familiar language")
    }

    func testRewriteChangeCombinesUniqueVersionsAndFindsCandidate() {
        let candidate = RewriteCandidate(
            text: "require",
            meaningScore: 93,
            readabilityScore: 87,
            grammarScore: 96,
            origin: .local
        )
        let change = RewriteChange(
            original: "need",
            replacement: "require",
            alternatives: [candidate],
            revisionHistory: ["require", "must have"],
            sentence: "We need a plan."
        )

        XCTAssertTrue(change.isVerbChange)
        XCTAssertEqual(change.allVersions, ["require", "must have"])
        XCTAssertEqual(change.candidate(for: "require"), candidate)
        XCTAssertNil(change.candidate(for: "missing"))
    }

    func testRevisionPreviewIsSingleLineAndWordLimited() {
        let rewritten = (1 ... 30).map { "word\($0)" }.joined(separator: " ") + "\ntrailing"
        let revision = DocumentRevision(
            documentTitle: "Draft",
            sourceText: "Original",
            rewrittenText: rewritten,
            changes: [],
            options: RewriteOptions(),
            assistantName: "Local rules",
            reason: "Test"
        )

        XCTAssertEqual(revision.preview.split(separator: " ").count, 24)
        XCTAssertFalse(revision.preview.contains("\n"))
        XCTAssertEqual(SidebarDestination.documents.rawValue, "documents")
        XCTAssertEqual(SidebarDestination.history.rawValue, "history")
    }

    func testResearchReferencesAreCompleteUniqueAndSecure() {
        let references = ResearchReference.reformReferences

        XCTAssertEqual(references.count, 7)
        XCTAssertEqual(references.first?.id, "doofenshmirtz-inators")
        XCTAssertEqual(references.first?.usage, .namingInspiration)
        XCTAssertTrue(references.first?.relevance.contains("Reforminator") == true)
        XCTAssertEqual(Set(references.map(\.id)).count, references.count)
        XCTAssertEqual(Set(references.map(\.url)).count, references.count)
        XCTAssertTrue(references.allSatisfy { reference in
            reference.url.scheme == "https"
                && !reference.title.isEmpty
                && !reference.authors.isEmpty
                && !reference.publication.isEmpty
                && !reference.relevance.isEmpty
        })
    }

    func testResearchReferencesDescribeAttackOnlyMaterialAsUnimplemented() throws {
        let references = ResearchReference.reformReferences
        let stealing = try XCTUnwrap(references.first { $0.id == "watermark-stealing" })
        let sira = try XCTUnwrap(references.first { $0.id == "sira" })

        XCTAssertEqual(stealing.usage, .backgroundOnly)
        XCTAssertTrue(stealing.relevance.localizedCaseInsensitiveContains("does not"))
        XCTAssertTrue(sira.relevance.localizedCaseInsensitiveContains("does not"))
    }

    func testAppleDocumentChunksReconstructUnicodeSourceExactly() {
        let source = String(repeating: "A careful sentence with an emoji 🧠 and context. ", count: 40)
        let chunks = AppleFoundationWritingService.chunks(in: source, maximumLength: 500)

        XCTAssertGreaterThan(chunks.count, 1)
        XCTAssertEqual(chunks.map(\.text).joined(), source)
        XCTAssertEqual(chunks.first?.range.location, 0)
        XCTAssertEqual(chunks.last.map { NSMaxRange($0.range) }, (source as NSString).length)
        XCTAssertTrue(chunks.allSatisfy { $0.range.length <= 502 })
    }

    func testAppleProviderUsesSharedProtectedContentValidation() async throws {
        let source = "We need a clearer plan. Smith (2024) wrote \"We need this exact quote.\""
        let service = AppleFoundationWritingService(
            availabilityProvider: {
                AppleIntelligenceAvailability(isAvailable: true, message: "Available for test.")
            },
            suggestionGenerator: { _, _ in
                [
                    AssistantSuggestedChange(
                        original: "need",
                        replacement: "require",
                        alternatives: ["call for", "would benefit from"],
                        category: RewriteCategory.verb.rawValue,
                        rationale: "Uses a more precise verb.",
                        meaningScore: 96,
                        readabilityScore: 90,
                        grammarScore: 95
                    ),
                    AssistantSuggestedChange(
                        original: "We need this exact quote.",
                        replacement: "We require this exact quote.",
                        alternatives: ["Keep it", "Retain it"],
                        category: RewriteCategory.clarity.rawValue,
                        rationale: "Would alter protected content.",
                        meaningScore: 80,
                        readabilityScore: 80,
                        grammarScore: 80
                    )
                ]
            }
        )
        let result = try await service.suggestEdits(for: source, options: RewriteOptions(), model: "")

        XCTAssertEqual(result.text, "We require a clearer plan. Smith (2024) wrote \"We need this exact quote.\"")
        XCTAssertEqual(result.changes.count, 1)
        XCTAssertEqual(result.changes.first?.alternatives.first?.origin, .appleIntelligence)
    }

    func testAppleProviderRejectsUnavailableModelBeforeGeneration() async {
        var generated = false
        let service = AppleFoundationWritingService(
            availabilityProvider: {
                AppleIntelligenceAvailability(isAvailable: false, message: "Enable Apple Intelligence.")
            },
            suggestionGenerator: { _, _ in
                generated = true
                return []
            }
        )

        do {
            _ = try await service.suggestEdits(for: "Some text.", options: RewriteOptions(), model: "")
            XCTFail("Expected an unavailable-model error.")
        } catch {
            XCTAssertEqual(error.localizedDescription, "Enable Apple Intelligence.")
        }
        XCTAssertFalse(generated)
    }

    func testLiveAppleIntelligenceWhenExplicitlyEnabled() async throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["REFORM_LIVE_APPLE_MODEL_TEST"] == "1")
        let availability = AppleFoundationWritingService.availability()
        try XCTSkipUnless(availability.isAvailable, availability.message)

        let source = "We need to improve this sentence. Smith (2024) wrote \"Keep this exact quote.\""
        let result = try await AppleFoundationWritingService().suggestEdits(
            for: source,
            options: RewriteOptions(strength: .light, preset: .polish, maximumChangedPercentage: 25),
            model: ""
        )

        XCTAssertTrue(ProtectedContentDetector.preservesProtectedContent(from: source, in: result.text))
        XCTAssertTrue(result.changes.allSatisfy { change in
            change.alternatives.allSatisfy { $0.origin == .appleIntelligence }
        })
    }

    func testSelectingAReplacementUpdatesOnlyTheTargetRange() {
        let store = DocumentStore()
        let first = makeChange(original: "need", replacement: "require", range: NSRange(location: 3, length: 7))
        let second = makeChange(original: "need", replacement: "require", range: NSRange(location: 21, length: 7))
        store.rewrittenText = "We require focus. We require time."
        store.changes = [first, second]

        store.selectAlternative(for: second.id, replacement: "must have")

        XCTAssertEqual(store.rewrittenText, "We require focus. We must have time.")
        XCTAssertEqual(store.changes[0].replacement, "require")
        XCTAssertEqual(store.changes[1].replacement, "must have")
    }

    func testChangingReplacementMovesLaterRanges() {
        let store = DocumentStore()
        let first = makeChange(original: "need", replacement: "require", range: NSRange(location: 3, length: 7))
        let second = makeChange(original: "use", replacement: "apply", range: NSRange(location: 18, length: 5))
        store.rewrittenText = "We require it and apply it."
        store.changes = [first, second]

        store.selectAlternative(for: first.id, replacement: "must have")

        XCTAssertEqual(store.rewrittenText, "We must have it and apply it.")
        XCTAssertEqual(store.changes[1].outputRange.location, 20)
    }

    func testCyclingReplacementUsesTheNextAvailableVersion() {
        let store = DocumentStore()
        let change = makeChange(original: "need", replacement: "require", range: NSRange(location: 3, length: 7))
        store.rewrittenText = "We require a clearer brief."
        store.changes = [change]

        store.cycleReplacement(for: change.id)

        XCTAssertEqual(store.rewrittenText, "We call for a clearer brief.")
    }

    func testTransformerPreservesQuotesNumbersAndProtectedTerms() {
        let source = "We need to analyze \"Project Atlas\" and use 42 samples."
        let options = RewriteOptions(
            strength: .bold,
            preset: .polish,
            maximumChangedPercentage: 60,
            preserveFactsAndQuotes: true,
            protectedTerms: ["analyze"]
        )

        let result = TextTransformer.transform(source, options: options, seed: 1)

        XCTAssertTrue(result.text.contains("\"Project Atlas\""))
        XCTAssertTrue(result.text.contains("42"))
        XCTAssertTrue(result.text.contains("analyze"))
        XCTAssertFalse(result.changes.contains { $0.original.localizedCaseInsensitiveContains("analyze") })
    }

    func testTransformerHonorsChangePercentage() {
        let source = "We need to analyze and use data to create plans and improve results."
        var options = RewriteOptions()
        options.strength = .bold
        options.maximumChangedPercentage = 10

        let result = TextTransformer.transform(source, options: options, seed: 2)
        let changedWords = result.changes.reduce(0) { $0 + $1.original.split(whereSeparator: \.isWhitespace).count }

        XCTAssertLessThanOrEqual(changedWords, 2)
    }

    func testTransformerUsesGrammarAwareNeedToPhrase() {
        var options = RewriteOptions()
        options.strength = .bold
        options.maximumChangedPercentage = 40

        let result = TextTransformer.transform("We need to analyze the plan.", options: options, seed: 4)

        XCTAssertFalse(result.text.contains("require to"))
        XCTAssertTrue(result.text.hasPrefix("We must "))
    }

    func testEveryChangeRangePointsAtItsReplacement() {
        var options = RewriteOptions()
        options.strength = .bold
        options.maximumChangedPercentage = 60
        let result = TextTransformer.transform("We need to analyze and use the data.", options: options, seed: 8)
        let output = result.text as NSString

        for change in result.changes {
            XCTAssertEqual(output.substring(with: change.outputRange), change.replacement)
        }
    }

    func testTransformCreatesHistoryAndRestoreReturnsToRevision() throws {
        let store = DocumentStore()
        store.sourceText = "We need to analyze the plan."
        store.transform(seed: 4)
        let revision = try XCTUnwrap(store.history.first)
        let expectedText = revision.rewrittenText

        if let change = store.changes.first {
            store.selectAlternative(for: change.id, replacement: "must carefully")
        }
        store.restore(revision)

        XCTAssertEqual(store.rewrittenText, expectedText)
        XCTAssertEqual(store.documentTitle, revision.documentTitle)
        XCTAssertFalse(store.history.isEmpty)
    }

    func testEqualLengthManualChangeIsRecordedInHistory() throws {
        let store = DocumentStore()
        let change = RewriteChange(
            original: "make",
            replacement: "form",
            alternatives: [],
            sentence: "We make plans.",
            outputRange: NSRange(location: 3, length: 4)
        )
        store.rewrittenText = "We form plans."
        store.changes = [change]
        let initialCount = store.history.count

        store.selectAlternative(for: change.id, replacement: "craft")

        XCTAssertEqual(store.history.count, initialCount + 1)
        XCTAssertEqual(store.history.first?.rewrittenText, "We craft plans.")
    }

    func testQuotesCitationsAndReferenceSectionAreAlwaysReadOnly() {
        let source = """
        We need to improve the introduction. Smith (2024) writes “We need to analyze this result.” The evidence supports the claim [12]. See https://example.com/paper and doi:10.1000/xyz123.

        References
        Smith, J. (2024). We need to analyze evidence. Example Press.
        """
        var options = RewriteOptions()
        options.strength = .bold
        options.maximumChangedPercentage = 100
        options.preserveFactsAndQuotes = false

        let result = TextTransformer.transform(source, options: options, seed: 3)

        XCTAssertTrue(result.text.contains("Smith (2024)"))
        XCTAssertTrue(result.text.contains("“We need to analyze this result.”"))
        XCTAssertTrue(result.text.contains("[12]"))
        XCTAssertTrue(result.text.contains("https://example.com/paper"))
        XCTAssertTrue(result.text.contains("doi:10.1000/xyz123"))
        XCTAssertTrue(result.text.contains("Smith, J. (2024). We need to analyze evidence. Example Press."))
        XCTAssertTrue(ProtectedContentDetector.preservesProtectedContent(from: source, in: result.text))

        let protectedRanges = ProtectedContentDetector.ranges(in: source)
        XCTAssertFalse(result.changes.contains { change in
            protectedRanges.contains { NSIntersectionRange($0, change.outputRange).length > 0 }
        })
    }

    func testProtectedContentDetectorFindsCommonReferenceForms() {
        let source = "As noted by Jones et al. (2025), \"quoted words\" remain [3–5].\n\nWorks Cited\nJones, A. (2025). A title. https://doi.org/10.1000/test"
        let spans = ProtectedContentDetector.spans(in: source)

        XCTAssertTrue(spans.contains { $0.kind == .quote && $0.text == "\"quoted words\"" })
        XCTAssertTrue(spans.contains { $0.kind == .citation && $0.text.contains("Jones et al. (2025)") })
        XCTAssertTrue(spans.contains { $0.kind == .citation && $0.text == "[3–5]" })
        XCTAssertTrue(spans.contains { $0.kind == .reference && $0.text.contains("Works Cited") })
    }

    func testManualEditCannotModifyProtectedRange() {
        let store = DocumentStore()
        let quote = "\"make this exact\""
        store.rewrittenText = quote
        let change = RewriteChange(
            original: "make",
            replacement: "make",
            alternatives: [],
            sentence: quote,
            outputRange: NSRange(location: 1, length: 4)
        )
        store.changes = [change]

        store.selectAlternative(for: change.id, replacement: "alter")

        XCTAssertEqual(store.rewrittenText, quote)
        XCTAssertEqual(store.statusMessage, "Quotes, citations, links, and references are read-only.")
    }

    func testSegmentsRenderProtectedContentAsLocked() {
        let store = DocumentStore()
        store.rewrittenText = "Text [7] and \"a quote\"."
        store.changes = []

        let lockedCount = store.segments().filter { segment in
            if case .protected = segment.kind { return true }
            return false
        }.count

        XCTAssertEqual(lockedCount, 2)
    }

    func testCodexServiceUsesEphemeralReadOnlySessionAndSharedValidation() async throws {
        let runner = FakeCodexProcessRunner()
        let service = CodexWritingService(
            executableURL: URL(fileURLWithPath: "/usr/bin/true"),
            processRunner: runner
        )
        let source = "We need to improve this. \"We need to keep this quote.\""

        let result = try await service.suggestEdits(for: source, options: RewriteOptions(), model: "test-model")

        XCTAssertTrue(runner.arguments.contains("--ephemeral"))
        XCTAssertTrue(runner.arguments.contains("read-only"))
        XCTAssertTrue(runner.arguments.contains("--ignore-user-config"))
        XCTAssertTrue(runner.arguments.contains("--ignore-rules"))
        XCTAssertEqual(result.text, "We must improve this. \"We need to keep this quote.\"")
        XCTAssertEqual(result.changes.count, 1)
        XCTAssertEqual(result.changes.first?.alternatives.first?.origin, .codex)
    }

    func testLiveCodexSessionWhenExplicitlyEnabled() async throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["REFORM_LIVE_CODEX_TEST"] == "1")
        let availability = CodexWritingService.availability()
        try XCTSkipUnless(availability.isAvailable, availability.message)

        let source = "We need to improve this sentence. Smith (2024) wrote \"Keep this exact quote.\""
        let result = try await CodexWritingService().suggestEdits(
            for: source,
            options: RewriteOptions(strength: .light, preset: .polish, maximumChangedPercentage: 25),
            model: "gpt-5.6-terra"
        )

        XCTAssertTrue(ProtectedContentDetector.preservesProtectedContent(from: source, in: result.text))
        XCTAssertFalse(result.changes.isEmpty)
    }

    private func makeChange(original: String, replacement: String, range: NSRange) -> RewriteChange {
        RewriteChange(
            original: original,
            replacement: replacement,
            alternatives: [
                RewriteCandidate(text: "require", meaningScore: 95, readabilityScore: 90, grammarScore: 96, origin: .local),
                RewriteCandidate(text: "call for", meaningScore: 90, readabilityScore: 88, grammarScore: 96, origin: .local),
                RewriteCandidate(text: "benefit from", meaningScore: 86, readabilityScore: 84, grammarScore: 92, origin: .local)
            ],
            sentence: "We need a clearer brief.",
            outputRange: range
        )
    }
}

private final class FakeCodexProcessRunner: ProcessRunning, @unchecked Sendable {
    private(set) var arguments: [String] = []

    func run(executable: URL, arguments: [String], standardInput: String?, timeout: TimeInterval) throws -> ProcessResult {
        self.arguments = arguments
        guard let outputFlag = arguments.firstIndex(of: "--output-last-message"),
              arguments.indices.contains(outputFlag + 1) else {
            return ProcessResult(exitCode: 2, standardOutput: "", standardError: "Missing output path")
        }
        let response = """
        {"changes":[
          {"original":"need to","replacement":"must","alternatives":["should","have to"],"category":"Clarity","rationale":"More direct.","meaningScore":96,"readabilityScore":97,"grammarScore":98},
          {"original":"need to keep","replacement":"must preserve","alternatives":["should retain","have to preserve"],"category":"Clarity","rationale":"Shorter.","meaningScore":95,"readabilityScore":96,"grammarScore":98}
        ]}
        """
        try Data(response.utf8).write(to: URL(fileURLWithPath: arguments[outputFlag + 1]))
        return ProcessResult(exitCode: 0, standardOutput: "", standardError: "")
    }
}
