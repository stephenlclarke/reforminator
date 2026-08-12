import SwiftUI

struct SettingsView: View {
    @Bindable var configuration: AssistantConfiguration
    @State private var apiKey = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header
                assistantCard
                openAICard
                documentCard
            }
            .padding(24)
        }
        .frame(width: 620, height: 700)
        .background(.background)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Preferences")
                .font(.title.bold())
            Text("Choose how Reform generates suggestions and handles your document.")
                .foregroundStyle(.secondary)
        }
    }

    private var assistantCard: some View {
        SettingsCard(
            title: "Writing assistant",
            subtitle: "The selected provider is used by the primary Assist button.",
            systemImage: "wand.and.stars"
        ) {
            Picker("Provider", selection: $configuration.provider) {
                ForEach(AssistantProvider.allCases) { provider in
                    Label(provider.displayName, systemImage: provider.systemImage)
                        .tag(provider)
                }
            }
            .pickerStyle(.menu)
            .labelsHidden()
            .frame(maxWidth: .infinity, alignment: .leading)

            Divider()

            VStack(spacing: 10) {
                ProviderStatusRow(
                    title: "Apple Intelligence",
                    detail: configuration.appleIntelligenceStatus,
                    systemImage: "apple.intelligence",
                    isAvailable: configuration.isAppleIntelligenceAvailable
                )
                ProviderStatusRow(
                    title: "Codex session",
                    detail: configuration.codexStatus,
                    systemImage: "terminal",
                    isAvailable: configuration.isCodexAvailable
                )
            }

            HStack(alignment: .firstTextBaseline) {
                Text(selectedProviderDescription)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 16)
                Button("Refresh Status", systemImage: "arrow.clockwise") {
                    configuration.refreshAppleIntelligenceStatus()
                    configuration.refreshCodexStatus()
                }
                .controlSize(.small)
            }
        }
    }

    private var openAICard: some View {
        SettingsCard(
            title: "OpenAI API",
            subtitle: "Optional fallback for ChatGPT-assisted editing.",
            systemImage: "key"
        ) {
            HStack(spacing: 10) {
                SecureField("Paste an API key", text: $apiKey)
                    .textFieldStyle(.roundedBorder)

                Button(configuration.hasAPIKey ? "Replace" : "Save") {
                    configuration.saveAPIKey(apiKey)
                    apiKey = ""
                }
                .disabled(apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                if configuration.hasAPIKey {
                    Button("Remove", role: .destructive) {
                        configuration.removeAPIKey()
                    }
                }
            }

            HStack(spacing: 10) {
                Picker("Model", selection: $configuration.model) {
                    Text("GPT-5.6 Terra · balanced").tag("gpt-5.6-terra")
                    Text("GPT-5.6 Luna · efficient").tag("gpt-5.6-luna")
                    Text("GPT-5.6 Sol · highest quality").tag("gpt-5.6-sol")
                }
                .frame(maxWidth: 300)

                Spacer()

                Label(
                    configuration.hasAPIKey ? "Key configured" : "No key saved",
                    systemImage: configuration.hasAPIKey ? "checkmark.shield.fill" : "key.slash"
                )
                .font(.caption.weight(.medium))
                .foregroundStyle(configuration.hasAPIKey ? .green : .secondary)
            }

            Text("The key is protected by user presence in the device-only macOS Keychain. Only OpenAI API requests send document text off this Mac.")
                .font(.caption)
                .foregroundStyle(.secondary)

            if let message = configuration.statusMessage {
                Label(message, systemImage: "info.circle")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var documentCard: some View {
        SettingsCard(
            title: "Document privacy",
            subtitle: "Reform keeps document text in memory until you copy it.",
            systemImage: "lock.doc"
        ) {
            Label {
                Text("Quotations, citations, URLs, DOIs, footnotes, bibliography entries, and reference sections remain read-only.")
                    .fixedSize(horizontal: false, vertical: true)
            } icon: {
                Image(systemName: "checkmark.shield.fill")
                    .foregroundStyle(.green)
            }
            .font(.callout)
        }
    }

    private var selectedProviderDescription: String {
        switch configuration.provider {
        case .appleIntelligence:
            "Runs privately and offline with Apple's on-device Foundation Model."
        case .codex:
            "Uses an ephemeral, read-only Codex CLI session and your existing ChatGPT sign-in."
        case .openAI:
            "Uses the selected OpenAI model and the API key stored in Keychain."
        case .onDevice:
            "Uses Reform's deterministic local rules with no model or network connection."
        }
    }
}

private struct SettingsCard<Content: View>: View {
    let title: String
    let subtitle: String
    let systemImage: String
    @ViewBuilder let content: Content

    init(
        title: String,
        subtitle: String,
        systemImage: String,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.subtitle = subtitle
        self.systemImage = systemImage
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: systemImage)
                    .font(.title3)
                    .foregroundStyle(.tint)
                    .frame(width: 24)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.headline)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            content
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
        .overlay {
            RoundedRectangle(cornerRadius: 14)
                .stroke(.separator.opacity(0.45))
        }
    }
}

private struct ProviderStatusRow: View {
    let title: String
    let detail: String
    let systemImage: String
    let isAvailable: Bool

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: systemImage)
                .foregroundStyle(.secondary)
                .frame(width: 20)
            Text(title)
                .font(.callout.weight(.medium))
                .frame(width: 120, alignment: .leading)
            Text(detail)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)
            Spacer(minLength: 8)
            Image(systemName: isAvailable ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                .foregroundStyle(isAvailable ? .green : .orange)
                .accessibilityLabel(isAvailable ? "Available" : "Unavailable")
        }
    }
}
