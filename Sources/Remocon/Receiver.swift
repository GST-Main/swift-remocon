import Foundation
@preconcurrency import Combine
@_exported import Network
import os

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
    
    static func stop() {
        shared = nil
    }
    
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
    
    static var publisher: Publisher {
        .init()
    }
    
    nonisolated(unsafe) static var notificationCenter = NotificationCenter()
}

// MARK: - Protocol Conformances
extension RemoconReceiver: Sendable {}
