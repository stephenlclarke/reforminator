import Foundation
import Observation

@Observable
final class AssistantConfiguration {
    private enum DefaultsKey {
        static let model = "assistant.model"
        static let provider = "assistant.provider"
    }

    var model: String {
        didSet { UserDefaults.standard.set(model, forKey: DefaultsKey.model) }
    }
    var provider: AssistantProvider {
        didSet { UserDefaults.standard.set(provider.rawValue, forKey: DefaultsKey.provider) }
    }
    var hasAPIKey = false
    var isCodexAvailable = false
    var codexStatus = "Checking Codex…"
    var isAppleIntelligenceAvailable = false
    var appleIntelligenceStatus = "Checking Apple Intelligence…"
    var statusMessage: String?

    init() {
        model = UserDefaults.standard.string(forKey: DefaultsKey.model) ?? "gpt-5.6-terra"
        provider = AssistantProvider(rawValue: UserDefaults.standard.string(forKey: DefaultsKey.provider) ?? "") ?? .codex
        hasAPIKey = KeychainService.hasAPIKey()
        refreshCodexStatus()
        refreshAppleIntelligenceStatus()
    }

    func saveAPIKey(_ key: String) {
        do {
            try KeychainService.saveAPIKey(key)
            hasAPIKey = !key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            statusMessage = hasAPIKey ? "API key saved securely in Keychain." : "API key removed."
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    func removeAPIKey() {
        saveAPIKey("")
    }

    func refreshCodexStatus() {
        let status = CodexWritingService.availability()
        isCodexAvailable = status.isAvailable
        codexStatus = status.message
    }

    func refreshAppleIntelligenceStatus() {
        let status = AppleFoundationWritingService.availability()
        isAppleIntelligenceAvailable = status.isAvailable
        appleIntelligenceStatus = status.message
    }
}
