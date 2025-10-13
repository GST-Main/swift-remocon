import SwiftUI

@main
struct Remocon_macOSApp: App {
    var body: some Scene {
        Window("Remocon", id: "main") {
            ContentView()
                .environment(RemoconManager.shared)
                .windowMinimizeBehavior(.disabled)
                .windowFullScreenBehavior(.disabled)
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification), perform: { _ in
                    NSApp.mainWindow?.standardWindowButton(.zoomButton)?.isHidden = true
                    NSApp.mainWindow?.standardWindowButton(.miniaturizeButton)?.isHidden = true
                })
        }
        .windowLevel(RemoconManager.shared.pinWindow ? .floating : .normal) // This only sets the initial state
        .windowToolbarLabelStyle(fixed: .iconOnly)
        .windowToolbarStyle(.unifiedCompact)
        .windowIdealSize(.fitToContent)
    }
}
