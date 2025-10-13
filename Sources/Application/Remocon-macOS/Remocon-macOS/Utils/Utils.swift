import SwiftUI

public extension View {
    /// Applies the given transform if the given condition evaluates to `true`.
    ///
    /// - Parameters:
    ///   - condition: The condition to evaluate.
    ///   - transform: The transform to apply to the source `View`.
    ///
    /// - Returns: Either the original `View` or the modified `View` if the condition is `true`.
    @ViewBuilder func `if`<Content: View>(
        _ condition: @autoclosure () -> Bool,
        transform: (Self) -> Content
    ) -> some View {
        if condition() {
            transform(self)
        } else {
            self
        }
    }
    
    /// Applies the given transform if the given condition evaluates to `true`.
    ///
    /// - Parameters:
    ///   - condition: The condition to evaluate.
    ///   - transform: The transform to apply to the source `View` if condition is false.
    ///   - anotherTransform: The transform to apply to the source `View` if condition is false.
    ///
    /// - Returns: Either the original `View` or the modified `View` if the condition is `true`.
    @ViewBuilder func `if`<IfContent: View, ElseContent: View>(
        _ condition: @autoclosure () -> Bool,
        transform: (Self) -> IfContent,
        else anotherTransform: (Self) -> ElseContent
    ) -> some View {
        if condition() {
            transform(self)
        } else {
            anotherTransform(self)
        }
    }
}

public extension Notification.Name {
    @MainActor
    func post(_ object: Any? = nil, userInfo: [AnyHashable: Any]? = nil) {
        NotificationCenter.default.post(name: self, object: object, userInfo: userInfo)
    }
}

public extension Notification.Name {
    var publisher: NotificationCenter.Publisher {
        NotificationCenter.default.publisher(for: self)
    }
}

/// Appending path component
///
/// ```swift
/// let home = URL.homeDirectory
/// let myFile = home / "Documents" / "MyFile.txt"
/// ```
public func / (lhs: URL, rhs: String) -> URL {
    lhs.appending(component: rhs)
}

extension URL {
    /// Create a parent directory of this URL.
    ///
    /// Create a parent directory of this URL including the intermeidate directories.
    ///
    /// - Note: This is a bridged method of `FileManager`.
    func createParentDirectory(attributes: [FileAttributeKey: Any]? = nil) throws {
        try FileManager.default.createDirectory(at: self.deletingLastPathComponent(),
                                                withIntermediateDirectories: true,
                                                attributes: attributes)
    }
}
