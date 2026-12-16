import SwiftUI

@main
struct BarTabApp: App {
    @State private var model = AppModel()
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    static let mainWindowID = "main"

    var body: some Scene {
        // `Window`, not `WindowGroup`: BarTab has one main window, and a single-
        // instance scene with an id is what `openWindow(id:)` can bring back
        // after it has been closed. It also drops File → New Window, which only
        // ever produced a second view of the same state.
        Window("BarTab", id: BarTabApp.mainWindowID) {
            RootView()
                .environment(model)
                .frame(minWidth: 900, minHeight: 560)
                .task { await model.start() }
        }
        .windowToolbarStyle(.unified)
        .defaultSize(width: 1180, height: 760)
        .commands {
            CommandGroup(after: .toolbar) {
                // ⌘1–⌘9 only: Character("10") traps, so a tenth section would
                // crash the app at launch rather than just going without a key.
                ForEach(Array(SidebarSection.allCases.prefix(9).enumerated()), id: \.element) { index, section in
                    Button(section.title) { model.section = section }
                        .keyboardShortcut(KeyEquivalent(Character("\(index + 1)")), modifiers: .command)
                }
                Divider()
            }
            CommandGroup(after: .newItem) {
                Button("Refresh") { Task { await model.refreshLocal() } }
                    .keyboardShortcut("r", modifiers: .command)
                Button("Update Homebrew") { model.updateHomebrew() }
                    .keyboardShortcut("u", modifiers: [.command, .shift])
                Divider()
                Button("Upgrade All Packages") { model.upgradeAll() }
                    .disabled(model.upgradableCount == 0)
            }
            CommandGroup(replacing: .help) {
                Link("Homebrew Documentation", destination: URL(string: "https://docs.brew.sh")!)
            }
        }

        MenuBarExtra(isInserted: $model.showMenuBarIcon) {
            MenuBarMenu()
                .environment(model)
        } label: {
            MenuBarLabel(pending: model.outdated.count)
        }
        .menuBarExtraStyle(.menu)

        Settings {
            BarTabSettings()
                .environment(model)
        }
    }
}
