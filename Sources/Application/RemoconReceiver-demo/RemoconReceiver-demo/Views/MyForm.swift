// This file demonstrates how Remocon can be utilized in SwiftUI

import SwiftUI
import Remocon

struct MyForm: View, Animatable {
    @State var value: Int = 0
    @State var isOn: Bool = false
    @State var text: String = "Hello, World!"
    
    @State var textColor: TextColor = .primary
    @State var textSize: CGFloat = 14
    @State var textHue: Double = 0.0
    var animatableData: Double {
        get { textHue }
        set { textHue = newValue }
    }
    var animation: Animation {
        .linear(duration: 1.3)
        .repeatForever(autoreverses: false)
    }
    
    var body: some View {
        Form {
            // Resetting value by signal
            Section {
                LabeledContent("Value", value: value, format: .number)
                Stepper("Adjust", value: $value)
            }
            .onReceiveSignal(.resetValue) { _ in
                value = 0
            }
            
            // Toggling switch by signal
            Toggle("Switch", isOn: $isOn)
                .onReceiveSignal(.toggleSwitch) { _ in
                    isOn.toggle()
                }
            
            // Modifying text style by signal
            Section {
                LabeledTextField("Text", text: $text)
                    .labeledTextFieldHierarchicalStyle(.faintTextField)
                
                LabeledContent("Styled Text") {
                    Text(text)
                        .font(.system(size: textSize))
                        .foregroundStyle(textColor.color)
                        .hueRotation(textColor == .magic ? .degrees(textHue * 360.0) : .zero)
                }
            }
            .onReceiveSignal(.increaseTextSize) { _ in
                textSize += 2
            }
            .onReceiveSignal(.decreaseTextSize) { _ in
                textSize -= 2
            }
            .onReceiveSignal(.changeTextColor) { content in
                if let content {
                    if let color = TextColor(rawValue: content) {
                        textColor = color
                    } else {
                        print("Unknown color: \(content)")
                    }
                } else {
                    textColor = textColor.next()
                }
            }
        }
        .onReceiveSignal(.dump) { _ in
            // Dumping this view by signal
            dump(self)
        }
        .onReceiveSignal(.triggerBreak) { _ in
            // Trigger breakpoint by signal
            // This allows this view to be included in the LLDB backtrace stack.
            // And it can be triggered at any arbitrary point.
            stop()
        }
        .onChange(of: textColor) { old, new in
            if old != new {
                if new == .magic {
                    Task { @MainActor in
                        try await Task.sleep(for: .milliseconds(20))
                        withAnimation(animation) {
                            textHue = 1
                        }
                    }
                } else {
                    withAnimation(nil) {
                        textHue = 0
                    }
                }
            }
        }
    }
    
    enum TextColor: String, CaseIterable {
        case primary
        case red
        case green
        case blue
        case magic
        
        var color: Color {
            switch self {
            case .primary: return .primary
            case .red: return .red
            case .green: return .green
            case .blue: return .blue
            case .magic: return .green
            }
        }
        
        func next() -> TextColor {
            var all: [Self] { Self.allCases }
            let index = all.firstIndex(of: self)!
            if all.indices.contains(index + 1) {
                return all[index + 1]
            } else {
                return all[0]
            }
        }
    }
    
    func stop() {
        raise(SIGSTOP)
    }
}

// MARK: Signal Definition
// You can emit these signals using 'Remocon-macOS' or implement a custom one
fileprivate extension RemoconSignal.Name {
    static let resetValue: Self = "RSTV"
    static let toggleSwitch: Self = "TGL"
    static let dump: Self = "DMP"
    static let increaseTextSize: Self = "TXT-S+"
    static let decreaseTextSize: Self = "TXT-S-"
    static let changeTextColor: Self = "TXT-COL"
    static let triggerBreak: Self = "BRK"
}

// MARK: Utility
extension View {
    /// Call a block when the specified signal is caught.
    func onReceiveSignal(
        _ name: RemoconSignal.Name,
        perform action: @escaping (_ content: String?) -> ()
    ) -> some View {
        self.onReceive(RemoconReceiver.publisher) { signal in
            guard signal.name == name else { return }
            action(signal.content)
        }
    }
}
