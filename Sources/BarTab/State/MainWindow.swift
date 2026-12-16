import AppKit
import SwiftUI

/// The one way to bring the main window back — from the Dock, the menu bar
/// item, or anything else.
///
/// SwiftUI only hands out `openWindow` through a view's environment, and the
/// AppKit delegate that receives a Dock click has no environment. So views store
/// the action here as they appear, and everything else calls `show()`.
@MainActor
enum MainWindow {
    private static var openAction: OpenWindowAction?

    static func register(_ action: OpenWindowAction) {
        openAction = action
    }

    /// Brings the window forward if it's open, recreates it if it was closed.
    /// `Window` is a single-instance scene, so this can never make a second one.
    static func show() {
        NSApp.activate()
        openAction?(id: BarTabApp.mainWindowID)
    }
}

/// Handles the two AppKit decisions SwiftUI gets wrong for an app that keeps
/// running in the menu bar after its window is closed.
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        // In 1.3 a Dock click did nothing once the window had been closed, so
        // don't leave this to SwiftUI's default handling: show the window
        // ourselves and tell AppKit nothing more is needed. (`flag` was false in
        // testing, so the default's failure wasn't a miscounted window.)
        MainWindow.show()
        return false
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        // BarTab carries on in the menu bar and the Dock after its window closes.
        false
    }
}
