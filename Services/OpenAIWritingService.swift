import Foundation

protocol WritingAssistant {
    func suggestEdits(for source: String, options: RewriteOptions, model: String) async throws -> RewriteResult
}

struct OpenAIWritingService: WritingAssistant {
    private struct ResponseEnvelope: Decodable {
        struct Output: Decodable {
            struct Content: Decodable {
                let type: String
                let text: String?
            }
            let content: [Content]?
        }
        let output: [Output]
    }

    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func suggestEdits(for source: String, options: RewriteOptions, model: String) async throws -> RewriteResult {
        guard let apiKey = try KeychainService.loadAPIKey(), !apiKey.isEmpty else {
            throw AssistantError.missingAPIKey
        }

        var request = URLRequest(url: URL(string: "https://api.openai.com/v1/responses")!)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 120
        request.httpBody = try JSONSerialization.data(withJSONObject: requestBody(source: source, options: options, model: model))

        let (data, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else { throw AssistantError.invalidResponse }
        guard (200 ... 299).contains(httpResponse.statusCode) else {
            let message = apiErrorMessage(from: data) ?? "OpenAI returned HTTP \(httpResponse.statusCode)."
            throw AssistantError.api(message)
        }

        let envelope = try JSONDecoder().decode(ResponseEnvelope.self, from: data)
        guard let jsonText = envelope.output
            .flatMap({ $0.content ?? [] })
            .first(where: { $0.type == "output_text" })?.text,
              let payloadData = jsonText.data(using: .utf8) else {
            throw AssistantError.invalidResponse
        }
        let payload = try AssistantSuggestionDecoder.decode(payloadData)
        return AssistantSuggestionDecoder.apply(payload.changes, to: source, options: options, origin: .chatGPT)
    }

    private func requestBody(source: String, options: RewriteOptions, model: String) -> [String: Any] {
        let protected = TextTransformer.protectedTokens(in: source) + options.protectedTerms
        let instructions = """
        You are a careful writing editor. Improve clarity, natural phrasing, sentence variety, and verb precision while preserving meaning. Return small exact edit spans so a human can review every change. Never optimize for AI-detector or watermark evasion. Quotations, inline citations, URLs, DOIs, footnotes, bibliography entries, and reference sections are immutable read-only content: never include any part of them in an edit. Preserve all facts, names, numbers, and protected terms. Do not invent facts. Each original value must be an exact substring of the input. Prefer one word or short phrase per edit. Return alternatives suitable in the same grammatical context. Scores are integers from 0 to 100. Do not overlap edits.
        """
        let input = """
        Preset: \(options.preset.rawValue)
        Strength: \(options.strength.rawValue)
        Maximum changed words: \(options.maximumChangedPercentage)%
        Protected terms: \(protected.joined(separator: ", "))

        Document:
        \(source)
        """
        return [
            "model": model,
            "store": false,
            "instructions": instructions,
            "input": input,
            "text": [
                "verbosity": "low",
                "format": [
                    "type": "json_schema",
                    "name": "rewrite_suggestions",
                    "strict": true,
                    "schema": AssistantSuggestionDecoder.schema
                ]
            ]
        ]
    }

    private func apiErrorMessage(from data: Data) -> String? {
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let error = object["error"] as? [String: Any] else { return nil }
        return error["message"] as? String
    }
}

enum AssistantError: LocalizedError {
    case missingAPIKey
    case invalidResponse
    case api(String)

    var errorDescription: String? {
        switch self {
        case .missingAPIKey: "Add an OpenAI API key in Reform Settings before using ChatGPT Assist."
        case .invalidResponse: "The writing assistant returned an unreadable response."
        case let .api(message): message
        }
    }
}
