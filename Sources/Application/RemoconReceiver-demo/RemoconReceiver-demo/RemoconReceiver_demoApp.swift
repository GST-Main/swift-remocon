import SwiftUI

#if DEBUG
import Remocon
#endif


@main
struct RemoconReceiver_demoApp: App {
    #if DEBUG
    init() {
        do {
            try RemoconReceiver.start()
        } catch {
            print("Failed to start RemoconReceiver: \(error)")
        }
    }
    #endif
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(Model.shared)
        }
    }
}
