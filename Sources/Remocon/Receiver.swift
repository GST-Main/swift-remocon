import Foundation
@preconcurrency import Combine
@_exported import Network
import os

/// A Remocon-signal receiver.
///
/// Use this type to receive Remocon-signals.
///
/// Start the receiver by calling ``start(port:queue:)``.
///
/// You can retrieve signals through the global ``publisher`` property.
/// The output type is ``RemoconSignal``.
///
/// Using Combine is the recommeded way to receive signals, but you can also use `Notification`.
/// Each signal's ``RemoconSignal/name`` and ``RemoconSignal/content``
/// are mapped to the `name` and `object` in `Notification`properties
/// and they are posted to the global ``notificationCenter`` property
/// (NOT `NotificationCenter.default`).
///
/// ---
/// ## Limitations
///
/// Currently, instantiating ``RemoconReceiver`` is not allowed.
/// Instead, use the provided static members.
nonisolated
public final class RemoconReceiver {
    private let port: NWEndpoint.Port
    private let listener: NWListener
    private let publisher: PassthroughSubject<Data, Never> = .init()
    
    deinit {
        listener.cancel()
    }
    
    private init(port: NWEndpoint.Port, queue: DispatchQueue) throws {
        self.port = port
        self.listener = try NWListener(using: .udp, on: port)
        
        listener.newConnectionHandler = { connection in
            connection.start(queue: queue)
            connection.receiveMessage { [weak self] data, contentContext, isComplete, error in
                guard let publisher = self?.publisher else { return }
                if let data {
                    if Array(data) == REMOCON_HELLO {
                        if case let .hostPort(host: host, port: _) = connection.endpoint {
                            Self.answerHello(to: host)
                        }
                        
                        return // Drop
                    }
                    
                    Task { @MainActor in
                        publisher.send(data)
                    }
                }
            }
        }
        
        listener.start(queue: queue)
        logger.info("RemoconReceiver started to listening on port \(port.rawValue)")
    }
    
    private static func answerHello(to host: NWEndpoint.Host) {
        let connection = NWConnection(host: host, port: 30405, using: .udp)
        connection.start(queue: .global())
        connection.send(content: Data(REMOCON_HERE),
                        completion: .contentProcessed({ _ in }))
    }
}

// Private global objects
nonisolated fileprivate extension RemoconReceiver {
    nonisolated(unsafe) static var shared: RemoconReceiver? {
        didSet { updateSubscription() }
    }
    nonisolated(unsafe) static var cancellables: Set<AnyCancellable> = []
    nonisolated(unsafe) static var broadcaster: PassthroughSubject<Data, Never> = .init()
    
    static func updateSubscription() {
        cancellables.removeAll()
        if let shared {
            shared.publisher
                .subscribe(broadcaster)
                .store(in: &cancellables)
            
            shared.publisher
                .compactMap(RemoconSignal.init)
                .map(\.notification)
                .receive(on: DispatchQueue.main)
                .sink {
                    notificationCenter.post($0)
                }
                .store(in: &cancellables)
        }
    }
}

// Public API
nonisolated public extension RemoconReceiver {
    /// Begins receiving signals on the specified port.
    ///
    /// Call this method to start listening for signal packets.
    ///
    /// - Note: If this method is called multiple times without stopping, subsequent calls will be ignored.
    static func start(
        port: UInt16 = 30405,
        queue: DispatchQueue = DispatchQueue(label: "com.GST.remocon", qos: .background)
    ) throws {
        guard shared == nil else {
            logger.warning("Attempt to start Remocon again")
            return
        }
        
        shared = try RemoconReceiver(port: .init(rawValue: port)!, queue: queue)
    }
    
    /// Stops receiving signals.
    static func stop() {
        shared = nil
    }
    
    /// A publisher that streams the received signals.
    struct Publisher: Combine.Publisher {
        public typealias Output = RemoconSignal
        public typealias Failure = Never
        
        public func receive<S: Subscriber>(subscriber: S)
        where Never == S.Failure, RemoconSignal == S.Input {
            broadcaster
                .compactMap(RemoconSignal.init)
                .receive(subscriber: subscriber)
        }
    }
    
    /// A publisher that streams received signals.
    ///
    /// The publisher never compelets.
    /// You can continue to use this publisher even after stopping and restarting the receiver.
    ///
    /// This publisher broadcasts its outputs by default.
    static var publisher: Publisher {
        .init()
    }
    
    /// A NotificationCenter for posting notification-mapped signals.
    ///
    /// Incoming signals are converted to `Notification` objec and posted to this center.  \
    /// Each notification uses the same `name` value, and
    /// the ``RemoconSignal/content`` is assigned to the notification's `object` property.
    ///
    /// - Note: Signal notifications posted here cannot be received from `NotificationCenter.default`.
    nonisolated(unsafe) static var notificationCenter = NotificationCenter()
}

// MARK: - Protocol Conformances
extension RemoconReceiver: Sendable {}
