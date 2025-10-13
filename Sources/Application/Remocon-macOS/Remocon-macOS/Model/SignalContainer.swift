import SwiftUI
import Remocon

@Observable
final class SignalContainer: Identifiable, Equatable {
    let id: UUID = UUID()
    var buttonTitle: String
    var signal: RemoconSignal
    var name: String {
        get { signal.name.rawValue }
        set {
            signal = RemoconSignal(name: newValue,
                                   content: signal.content)
        }
    }
    var content: String {
        get { signal.content ?? "" }
        set {
            signal = RemoconSignal(
                name: signal.name,
                content: newValue.isEmpty ? nil : newValue
            )
        }
    }
    var color: Color? = nil
    
    init(buttonTitle: String = "", signal: RemoconSignal) {
        self.buttonTitle = buttonTitle
        self.signal = signal
        watchChanges()
    }
    
    init(
        buttonTitle: String = "",
        name: String = "",
        color: Color? = nil
    ) {
        self.buttonTitle = buttonTitle
        self.signal = RemoconSignal(name: .init(name))
        self.color = color
        watchChanges()
    }
    
    fileprivate init(
        title: String,
        signal: RemoconSignal,
        color: Color?
    ) {
        self.buttonTitle = title
        self.signal = signal
        self.color = color
        watchChanges()
    }
    
    nonisolated static let signalContainerDidChange = Notification.Name("com.GST.remocon.signalContainerDidChange")
    private func watchChanges() {
        withObservationTracking {
            _ = buttonTitle
            _ = signal
            _ = color
            _ = buttonTitle
        } onChange: {
            Task { @MainActor in
                try await Task.sleep(for: .milliseconds(20))
                Self.signalContainerDidChange.post(self)
            }
        }
    }
    
    static func == (
        lhs: SignalContainer,
        rhs: SignalContainer
    ) -> Bool {
        lhs.id == rhs.id
    }
}

extension SignalContainer {
    struct DTO: Codable {
        fileprivate let buttonTitle: String
        fileprivate let signal: RemoconSignal
        fileprivate let color: ColorDTO?
        
        init(_ source: SignalContainer) {
            self.buttonTitle = source.buttonTitle
            self.signal = source.signal
            self.color = ColorDTO(source.color)
        }
    }
    
    convenience init(from dto: DTO) {
        self.init(title: dto.buttonTitle,
                  signal: dto.signal,
                  color: dto.color?.color)
    }
    
    convenience init(jsonData: Data) throws {
        let dto = try JSONDecoder().decode(DTO.self, from: jsonData)
        self.init(from: dto)
    }
    
    var jsonData: Data {
        try! JSONEncoder().encode(DTO(self))
    }
    
    var dto: DTO { DTO(self) }
}

/// To encode SwiftUI Color
fileprivate enum ColorDTO: String, Hashable, Codable {
    case `default`
    case accent
    case red
    case orange
    case brown
    case yellow
    case cyan
    case teal
    case green
    case blue
    case purple
    
    init?(_ color: Color?) {
        switch color {
        case nil: self = .default
        case .accentColor: self = .accent
        case .red: self = .red
        case .orange: self = .orange
        case .brown: self = .brown
        case .yellow: self = .yellow
        case .cyan: self = .cyan
        case .teal: self = .teal
        case .green: self = .green
        case .blue: self = .blue
        case .purple: self = .purple
        default: return nil
        }
    }
    
    var color: Color? {
        switch self {
        case .default: return nil
        case .accent: return .accentColor
        case .red: return .red
        case .orange: return .orange
        case .brown: return .brown
        case .yellow: return .yellow
        case .cyan: return .cyan
        case .teal: return .teal
        case .green: return .green
        case .blue: return .blue
        case .purple: return .purple
        }
    }
    
    enum CodingKeys: String, CodingKey {
        case id
        case buttonTitle = "title"
        case signal
    }
}
