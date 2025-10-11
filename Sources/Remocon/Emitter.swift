import Foundation
import Network
@preconcurrency import Combine

@_spi(emitter) nonisolated public
final class RemoconEmitter: Sendable {
    public let port: UInt16
    private var _port: NWEndpoint.Port {
        NWEndpoint.Port(rawValue: port)!
    }
    
    public init(port: UInt16 = 30405) {
        self.port = port
    }
    
    private func send(to receiver: NWEndpoint.Host, data: Data) {
        // TODO-LATER: Handle error
        let connection = NWConnection(host: receiver, port: _port, using: .udp)
        connection.start(queue: .global())
        connection.send(content: data, completion: .contentProcessed({ _ in }))
    }
    
    public func send(to receiver: NWEndpoint.Host, signal: RemoconSignal) {
        send(to: receiver, data: signal.data)
    }
    
    // TODO-LATER: Separate this code to other class + implement cancel
    public func searchReceivers(for duration: Duration? = .seconds(10)) throws -> AnyPublisher<NWEndpoint, Never> {
        let subject = PassthroughSubject<NWEndpoint, Never>()
        let listener = try NWListener(using: .udp, on: 30405)
        listener.newConnectionHandler = { connection in
            connection.start(queue: .global())
            connection.receiveMessage { data, contentContext, isComplete, error in
                if data == Data(REMOCON_HERE) {
                    Task { @MainActor in
                        subject.send(connection.endpoint)
                    }
                }
            }
        }
        listener.start(queue: .global())
        
        let start = ContinuousClock.now
        let timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] timer in
            if let duration, (start + duration) < .now {
                timer.invalidate()
                Task {
                    try? await Task.sleep(for: .milliseconds(100))
                    subject.send(completion: .finished)
                }
            } else {
                self?.send(to: .ipv4(.broadcast), data: Data(REMOCON_HELLO))
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        
        return subject.eraseToAnyPublisher()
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
