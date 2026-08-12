import AppKit
import SwiftUI

struct AboutView: View {
    private let references = ResearchReference.reformReferences

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            header
            researchBoundary

            VStack(alignment: .leading, spacing: 6) {
                Text("References")
                    .font(.title2.bold())

                Text("The first entry explains the Reforminator name; the remaining papers document the research reviewed while shaping Reform.")
                    .foregroundStyle(.secondary)
            }

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 12) {
                    ForEach(references) { reference in
                        ResearchReferenceRow(reference: reference)
                    }
                }
                .padding(.trailing, 8)
            }
            .scrollIndicators(.visible)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(28)
        .frame(minWidth: 620, minHeight: 520)
        .background(.background)
    }

    private var header: some View {
        HStack(alignment: .top, spacing: 18) {
            Image(nsImage: NSApplication.shared.applicationIconImage)
                .resizable()
                .scaledToFit()
                .frame(width: 84, height: 84)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 5) {
                Text("Reform")
                    .font(.largeTitle.bold())
                Text(versionDescription)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text("Reviewable writing assistance for macOS")
                    .font(.headline)
                Text("Reform proposes focused edits, keeps quotations and references read-only, and leaves every accepted wording choice under your control.")
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var researchBoundary: some View {
        Label {
            Text("Research informed Reform's quality and review design. The app does not detect, remove, steal, or optimize against statistical watermarks or AI detectors.")
                .fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: "checkmark.shield")
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.quaternary.opacity(0.65), in: RoundedRectangle(cornerRadius: 12))
        .accessibilityElement(children: .combine)
    }

    private var versionDescription: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "Development"
        let build = info?["CFBundleVersion"] as? String

        guard let build, !build.isEmpty else {
            return "Version \(version)"
        }

        return "Version \(version) (\(build))"
    }
}

private struct ResearchReferenceRow: View {
    let reference: ResearchReference

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(reference.usage.rawValue.uppercased())
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(reference.usage == .backgroundOnly ? Color.secondary : Color.accentColor)
                Spacer()
                Text(reference.publication)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Link(destination: reference.url) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(reference.title)
                        .font(.headline)
                        .multilineTextAlignment(.leading)
                    Image(systemName: "arrow.up.right.square")
                        .font(.caption)
                }
            }
            .buttonStyle(.plain)
            .foregroundStyle(.tint)

            Text(reference.authors)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Text(reference.relevance)
                .font(.callout)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
        .overlay {
            RoundedRectangle(cornerRadius: 12)
                .stroke(.separator.opacity(0.5))
        }
        .accessibilityElement(children: .contain)
    }
}
