import Foundation
@_exported import Network
@preconcurrency import Combine

/// A Remocon-signal emitter.
///
/// Use this object to emit signals.
///
/// - To transmit signals to devices on the local network, use their private IP addresses.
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
