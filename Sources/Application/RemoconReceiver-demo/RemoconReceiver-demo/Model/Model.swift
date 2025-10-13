import Foundation
import Combine
import AudioToolbox
import Remocon

@Observable @MainActor
final class Model {
    private(set) var signals: [SignalContainer] = []
    @ObservationIgnored
    private var cancellables: Set<AnyCancellable> = []
    
    init() {
        // Catch signals and save to `signals` property
        RemoconReceiver.publisher
            .map { SignalContainer($0) }
            .receive(on: DispatchQueue.main)
            .sink { [weak self] signal in
                self?.signals.append(signal)
            }
            .store(in: &cancellables)
        
        // Catch signals and play the corresponding sound
        // Process: catch signals -> filter by signals named 'playSound'
        // -> map to SystemSoundID (i.e. UInt32) -> play sound
        RemoconReceiver.publisher
            .filter { $0.name == .playSound }
            .compactMap(\.content)
            .compactMap(SystemSoundID.init)
            .sink { (signalContent: SystemSoundID) in
                AudioServicesPlaySystemSound(signalContent)
            }
            .store(in: &cancellables)
    }
    
    static let shared = Model()
}

fileprivate extension RemoconSignal.Name {
    static let playSound: Self = "PLAY"
}
