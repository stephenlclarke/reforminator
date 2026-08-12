import SwiftUI

struct SidebarView: View {
    @Binding var selection: SidebarDestination

    var body: some View {
        List(selection: $selection) {
            Section {
                Label("Documents", systemImage: "doc.text")
                    .tag(SidebarDestination.documents)
                Label("History", systemImage: "clock.arrow.circlepath")
                    .tag(SidebarDestination.history)
            }

            Section {
                SettingsLink {
                    Label("Preferences", systemImage: "slider.horizontal.3")
                }
            }
        }
        .navigationTitle("Reform")
        .listStyle(.sidebar)
    }
}
