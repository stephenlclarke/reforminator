import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @Bindable var store: DocumentStore
    @State private var showingImporter = false
    @State private var selection = SidebarDestination.documents

    var body: some View {
        NavigationSplitView {
            SidebarView(selection: $selection)
        } detail: {
            Group {
                switch selection {
                case .documents:
                    VStack(spacing: 0) {
                        DocumentToolbar(title: store.documentTitle, importAction: { showingImporter = true }, copyAction: store.copyResult)
                        Divider()
                        EditorWorkspace(store: store)
                    }
                case .history:
                    HistoryView(store: store) { selection = .documents }
                }
            }
            .alert("Reform needs attention", isPresented: Binding(get: { store.errorMessage != nil }, set: { if !$0 { store.errorMessage = nil } })) {
                Button("OK", role: .cancel) { store.errorMessage = nil }
            } message: {
                Text(store.errorMessage ?? "")
            }
        }
        .fileImporter(
            isPresented: $showingImporter,
            allowedContentTypes: [.plainText, .rtf, .text, UTType(filenameExtension: "doc") ?? .data, UTType(filenameExtension: "docx") ?? .data, UTType(filenameExtension: "pages") ?? .data],
            allowsMultipleSelection: false
        ) { result in
            guard case let .success(urls) = result, let url = urls.first else { return }
            guard url.startAccessingSecurityScopedResource() else { return }
            defer { url.stopAccessingSecurityScopedResource() }
            store.importDocument(from: url)
        }
    }
}

private struct DocumentToolbar: View {
    let title: String
    let importAction: () -> Void
    let copyAction: () -> Void

    var body: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                Text("Claude document workspace").font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Button("Import", systemImage: "arrow.down.doc", action: importAction)
            Button("Copy result", systemImage: "doc.on.doc", action: copyAction)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 15)
    }
}
