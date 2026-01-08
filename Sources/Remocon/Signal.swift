import Foundation
import os

/// An object transmitted from an emitter to a receiver.
///
/// This type is conceptually similar to `Notification` in Foundation.
///
/// A ``RemoconEmitter`` sends this object as a UDP packet.
///
/// A ``RemoconReceiver`` receives these signals.
/// You can retrieve values using the ``RemoconReceiver/publisher``.
public struct RemoconSignal {
    /// The name of a ``RemoconSignal`` object.
    ///
    /// Use this property to identify this signal.
    public let name: Name
    /// Extra data in this signal.
    public let content: String?
        
    nonisolated public init(name: Name, content: String? = nil) {
        self.name = name
        self.content = content
    }
    
    nonisolated public init(name: String, content: String? = nil) {
        self.name = Name(rawValue: name)
        self.content = content
    }
    
    nonisolated internal init?(rawData: Data) {
        guard rawData.count > 6 else { return nil }
        guard rawData.starts(with: REMOCON_SIGNATURE)
                && rawData.suffix(3) == REMOCON_SIGNATURE else {
            return nil
        }
        
        let body = rawData.dropFirst(3).dropLast(3)
        let splitIndex = body.firstRange(of: REMOCON_CONTENT_HEADER)
        if let splitIndex {
            guard let name = String(data: body[..<splitIndex.lowerBound], encoding: .utf8) else {
                logger.error("Undecodable signal name: \(body.base64EncodedString()) (full body)")
                return nil
            }
            guard let content = String(data: body[splitIndex.upperBound...], encoding: .utf8) else {
                logger.error("Undecodable signal content: \(body.base64EncodedString()) (full body)")
                return nil
            }
            self.name = .init(name)
            self.content = content
        } else {
            guard let name = String(data: body, encoding: .utf8) else {
                logger.error("Undecodable signal name: \(body.base64EncodedString()) (full body)")
                return nil
            }
            self.name = .init(name)
            self.content = nil
        }
    }
    
    /// Represents the name of a ``RemoconSignal``.
    ///
    /// This type is conceptually similar to `Notification.Name` in Foundation,
    /// providing a strongly-typed identifier for signals.
    public struct Name: RawRepresentable {
        public let rawValue: String
        
        nonisolated public init(_ string: some StringProtocol) {
            self.rawValue = String(string)
        }
        
        @_disfavoredOverload
        nonisolated public init(rawValue: String) {
            self.rawValue = rawValue
        }
    }
}

nonisolated internal extension RemoconSignal {
    var notification: Notification {
        Notification(name: .init(name.rawValue), object: content)
    }
}

// MARK: - Internal Signals

/// [ESC]rm
nonisolated internal let REMOCON_SIGNATURE: [UInt8] = [0x1B, 0x72, 0x6D]
/// 00[ESC]c
nonisolated internal let REMOCON_CONTENT_HEADER: [UInt8] = [0x00, 0x00, 0x1B, 0x63]
/// [ESC]RM
nonisolated internal let REMOCON_HELLO: [UInt8] = [0x1B, 0x52, 0x4D]
/// [ESC]!!
nonisolated internal let REMOCON_HERE: [UInt8] = [0x1B, 0x21, 0x21]

// MARK: - Protocol Conformances

extension RemoconSignal: Sendable, Hashable, Codable {}

extension RemoconSignal.Name: Sendable, Hashable, Codable {}

extension RemoconSignal.Name: CustomStringConvertible {
    public var description: String {
        rawValue
    }
}

extension RemoconSignal.Name: ExpressibleByStringLiteral {
    public init(stringLiteral value: StringLiteralType) {
        self.rawValue = value
    }
}
