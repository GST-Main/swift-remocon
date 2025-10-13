import Foundation
@_exported import Network
@preconcurrency import Combine

/// A Remocon-signal emitter.
///
/// Use this object to emit signals.
///
/// - To transmit signals to devices on the local network, use ther private IP addresses.
/// - To broadcast signals to all devices on the local network, use the broadcast address `255.255.255.255`.
/// - To transmit signals to simulators or applications running on the same device, use `localhost` (`127.0.0.1`).
///
/// - Note: Transmitting signals over a public network should work, but this has not been tested.
@_spi(emitter) nonisolated public
final class RemoconEmitter: Sendable {
    public let port: UInt16
    private var _port: NWEndpoint.Port {
        NWEndpoint.Port(rawValue: port)!
    }
    
    public init(port: UInt16 = 30405) {
        self.port = port
    }
    
    public static let `default` = RemoconEmitter()
    
    internal func emit(_ data: Data, to receiver: NWEndpoint.Host) {
        // TODO-LATER: Handle error
        let connection = NWConnection(host: receiver, port: _port, using: .udp)
        connection.start(queue: .global())
        connection.send(content: data, completion: .contentProcessed({ _ in }))
    }
    
    public func emit(_ signal: RemoconSignal, to receiver: NWEndpoint.Host) {
        emit(signal.data, to: receiver)
    }
}

/// A scanner that discovers endpoints capable of receiving Remocon-signals on the local network.
///
/// Use this object to find Remocon-signal receivers on the local network.
/// This scanner broadcasts a 'hello' packets over the local network,
/// and any running instance of ``RemoconReceiver`` will automatically respond to these packets.
///
/// To begin scanning, use the ``scan(for:)`` or ``scan(until:)`` methods.
/// Discovered receivers are added to the ``foundReceivers`` property.
///
/// Applications using this scanner need permission to acess the local network.
/// Similarly, receivers also require permission to respond to the packets.
///
/// - Note: You don't need to know the receiver's IP address to transmit signals.
/// Instead, you can broadcast signals to the entire local network (255.255.255.255) if you don't mind.
@MainActor
public final class ReceiverScanner: Sendable {
    @Published public private(set) var foundReceivers: Set<NWEndpoint> = []
    @Published public private(set) var isScanning = false
    /// The polling rate of the scanner.
    ///
    /// Changes to this value are applied to the ongoing scan.
    public var scanningRate: TimeInterval = 0.5 {
        didSet {
            if isScanning {
                startPolling()
            }
        }
    }
    
    private let lightBar = RemoconEmitter()
    private var listener: NWListener?
    private var timer: Timer?
    private var dueTime: ContinuousClock.Instant?
    
    nonisolated private static
    let queue = DispatchQueue(label: "com.GST.remocon.scanner", qos: .background)
    
    private init() { }
    public static let shared = ReceiverScanner()
    
    /// Start scanning
    ///
    /// If scanning is already in progress, this method updates the due time.
    ///
    /// If `dueTime` is nil, scanning will continue until it is cancelled.
    public func scan(until dueTime: ContinuousClock.Instant) throws {
        if isScanning {
            self.dueTime = dueTime
        }
        
        // Start UDP listener
        let subject = PassthroughSubject<NWEndpoint, Never>()
        let listener = try NWListener(using: .udp, on: 30405)
        listener.newConnectionHandler = { connection in
            connection.start(queue: Self.queue)
            connection.receiveMessage { data, contentContext, isComplete, error in
                if data == Data(REMOCON_HERE) {
                    Task { @MainActor in
                        subject.send(connection.endpoint)
                    }
                }
            }
        }
        listener.start(queue: Self.queue)
        self.listener = listener
        
        // Assign published output to property
        subject
            .filter { [unowned self] in
                !foundReceivers.contains($0)
            }
            .scan(foundReceivers) { current, next in
                var current = current
                current.insert(next)
                return current
            }
            .assign(to: &$foundReceivers)
        
        self.dueTime = dueTime
        startPolling()
        
        isScanning = true
    }
    
    /// Start scanning
    ///
    /// If scanning is already in progress, this method updates the due time.
    public func scan(for duration: Duration) throws {
        try scan(until: .now + duration)
    }
    
    private func startPolling() {
        timer?.invalidate()
        let timer = Timer.scheduledTimer(withTimeInterval: scanningRate, repeats: true, block: scheduledBeam)
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }
    
    /// You must call this on main queue
    ///
    /// The 'nonisolated' keyword is for resolving concurrency+legacy-framework issues.
    /// This must be call on main actor
    nonisolated private func scheduledBeam(timer: Timer) {
        var shouldStop = false
        MainActor.assumeIsolated {
            if let dueTime, dueTime < .now {
                shouldStop = true
            }
        }
        if shouldStop {
            MainActor.assumeIsolated {
                cancel()
            }
            return
        }
        
        lightBar.emit(Data(REMOCON_HELLO), to: .ipv4(.broadcast))
    }
        
    public func cancel() {
        listener?.cancel()
        timer?.invalidate()
        isScanning = false
        listener = nil
        timer = nil
        dueTime = nil
    }
}

nonisolated fileprivate extension RemoconSignal {
    var data: Data {
        var data = Data(REMOCON_SIGNATURE)
        data.append(contentsOf: name.rawValue.utf8)
        if let content {
            data.append(contentsOf: REMOCON_CONTENT_HEADER)
            data.append(contentsOf: content.utf8)
        }
        data.append(contentsOf: REMOCON_SIGNATURE)
        
        return data
    }
}
