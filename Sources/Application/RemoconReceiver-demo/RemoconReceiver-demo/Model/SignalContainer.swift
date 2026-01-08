import Foundation
import Remocon

struct SignalContainer: Identifiable {
    let id = UUID()
    let signal: RemoconSignal
    let timestamp: Date
    
    init(_ signal: RemoconSignal, timestamp: Date = .now) {
        self.signal = signal
        self.timestamp = timestamp
    }
}
