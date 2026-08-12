import SwiftUI

@main
struct ReformApp: App {
    @State private var store = DocumentStore()

    var body: some Scene {
        WindowGroup(id: "main") {
            ContentView(store: store)
                .frame(minWidth: 1_100, minHeight: 680)
        }
        .commands {
            AboutReformCommands()

            CommandGroup(after: .newItem) {
                Button("Transform Document") { store.transform() }
                    .keyboardShortcut("r", modifiers: [.command, .shift])
                    .disabled(store.sourceText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }

        Window("About Reform", id: "about") {
            AboutView()
        }
        .defaultSize(width: 700, height: 680)

        Settings {
            SettingsView(configuration: store.assistantConfiguration)
        }
    }
}

private struct AboutReformCommands: Commands {
    @Environment(\.openWindow) private var openWindow

    var body: some Commands {
        CommandGroup(replacing: .appInfo) {
            Button("About Reform") {
                openWindow(id: "about")
            }
        }
    }
}
