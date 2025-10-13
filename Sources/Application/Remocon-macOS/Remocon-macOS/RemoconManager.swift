import SwiftUI
import Combine
@_spi(emitter) import Remocon

@Observable
final class RemoconManager {
    private let scanner = ReceiverScanner.shared
    private let emitter = RemoconEmitter.default
    
    var isScanning = false
    var signals: [SignalContainer]
    private(set) var detectedReceivers: Set<String> = []
    var userAddedReceivers: Set<String> = []
    var receivers: Set<String> { detectedReceivers.union(userAddedReceivers) }
    var selectedReceiver: String?
    
    @ObservationIgnored
    private var cancellables: Set<AnyCancellable> = []
    
    static let shared = RemoconManager()
    
    init() {
        do {
            self.signals = try .load(from: .stateFile)
        } catch {
            self.signals = .initial
        }
        
        // Watch changes and save state
        SignalContainer.signalContainerDidChange
            .publisher
            .debounce(for: .seconds(0.7), scheduler: RunLoop.main)
            .sink { [weak self] _ in
                try? self?.saveState()
            }
            .store(in: &cancellables)
        watchSignalChange()
    }
    
    func emitSignal(_ signal: RemoconSignal) {
        if let selectedReceiver {
            emitter.emit(signal, to: .init(selectedReceiver))
        } else {
            emitter.emit(signal, to: .ipv4(.broadcast))
        }
    }
    
    func scan() {
        do {
            try scanner.scan(for: .seconds(5))
            scanner.$foundReceivers
                .map {
                    $0.compactMap { endpoint in
                        if case .hostPort(host: let host, port: _) = endpoint {
                            return host.debugDescription
                        } else {
                            return nil
                        }
                    }
                }
                .sink { [weak self] hosts in
                    self?.detectedReceivers = Set(hosts)
                }
                .store(in: &cancellables)
            
            scanner.$isScanning
                .sink { [weak self] value in
                    self?.isScanning = value
                }
                .store(in: &cancellables)
        } catch {
            print("What the fuck: \(error)")
        }
    }
    
    func stopScanning() {
        scanner.cancel()
    }
    
    private func watchSignalChange() {
        withObservationTracking {
            _ = signals
        } onChange: {
            Task { [weak self] in
                guard let self else { return }
                try await Task.sleep(for: .milliseconds(20))
                
                // Not awaiting for debounced execution - waiting for init
                await Debounce(for: .seconds(0.7)) { [weak self] in
                    guard let self else { return }
                    do {
                        try saveState()
                    } catch {
                        print("Faield to save state")
                    }
                }
                
                await watchSignalChange()
            }
        }
    }
    
    private func saveState() throws {
        try URL.stateFile.createParentDirectory()
        try signals.save(to: .stateFile)
        let dtos = signals.map(\.dto)
        let jsonData = try JSONEncoder().encode(dtos)
        let location = URL.applicationSupportDirectory / "savedState" / "signals.json"
        try jsonData.write(to: location)
    }
    
    func reset() {
        self.selectedSignal = nil
        self.signals = .initial
    }
    
    // MARK: - View things
    var pinWindow = true {
        didSet { updateWindowLevel() }
    }
    var selectedSignal: SignalContainer? = nil
    var inEditMode: Bool = false {
        didSet {
            if !inEditMode {
                selectedSignal = nil
            }
        }
    }
    
    private func updateWindowLevel() {
        if let window = NSApp.mainWindow {
            window.level = pinWindow ? .floating : .normal
        } else {
            print("Failed to find main window")
        }
    }
}

extension [SignalContainer] {
    static var initial: Self {
        (0..<25).map { _ in SignalContainer() }
        + [
            SignalContainer(color: .red),
            SignalContainer(color: .yellow),
            SignalContainer(color: .orange),
            SignalContainer(color: .green),
            SignalContainer(color: .blue),
        ]
    }
    
    func save(to file: URL) throws {
        let dtos = self.map(\.dto)
        let jsonData = try JSONEncoder().encode(dtos)
        let location = URL.applicationSupportDirectory / "savedState" / "signals.json"
        try jsonData.write(to: location)
    }
    
    static func load(from file: URL) throws -> Self {
        let data = try Data(contentsOf: file)
        let dtos = try JSONDecoder().decode([SignalContainer.DTO].self, from: data)
        return dtos.map { SignalContainer(from: $0) }
    }
}

extension URL {
    static let stateFile: URL = {
        applicationSupportDirectory / "savedState" / "signals.json"
    }()
}

//_ = (0..<30).map { _ in SignalContainer() }
