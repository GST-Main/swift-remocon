// From my personal library

import SwiftUI

public struct LabeledTextField<V>: View {
    @Environment(\.labeledTextFieldColorStyle) var colorStyle
    
    let titleKey: LocalizedStringKey
    let prompt: LocalizedStringKey?
    var _prompt: Text? {
        if let prompt {
            return Text(prompt)
        } else {
            return nil
        }
    }
    @Binding var value: V
    let formatter: Formatter?
    
    public init(
        _ titleKey: LocalizedStringKey,
        text: Binding<String>,
        prompt: LocalizedStringKey? = nil
    ) where V == String {
        self.titleKey = titleKey
        self._value = text
        self.prompt = prompt
        self.formatter = nil
    }
    
    public init(
        _ titleKey: LocalizedStringKey,
        value: Binding<V>,
        formatter: Formatter,
        prompt: LocalizedStringKey? = nil
    ) {
        self.titleKey = titleKey
        self._value = value
        self.prompt = prompt
        self.formatter = formatter
    }
    
    public var body: some View {
        LabeledContent(titleKey) {
            textField
                .frame(maxWidth: .infinity)
                .multilineTextAlignment(.trailing)
                .foregroundStyle(colorStyle == .faintTextField ? .secondary : .primary)
                .contentShape(Rectangle())
        }
        .foregroundStyle(colorStyle == .faintLabel ? .secondary : .primary)
    }
    
    var textField: TextField<Text> {
        if let stringBinding = $value as? Binding<String> {
            return TextField(titleKey, text: stringBinding, prompt: _prompt)
        } else if let formatter {
            return TextField(titleKey, value: $value, formatter: formatter, prompt: _prompt)
        } else {
            return TextField(titleKey, value: $value, formatter: NumberFormatter(), prompt: _prompt)
        }
    }
}

fileprivate extension EnvironmentValues {
    @Entry var labeledTextFieldColorStyle: LabeledTextFieldHierarchicalStyle = .default
}

fileprivate struct LabelColorModifier: ViewModifier {
    let style: LabeledTextFieldHierarchicalStyle
    
    func body(content: Content) -> some View {
        content
            .environment(\.labeledTextFieldColorStyle, style)
    }
}

public extension View {
    /// Set which heirarchical color to use as foreground color.
    ///
    /// ## Possible Styles
    /// - **default**: Both use the primary style
    /// - **faintLabel**: The label uses the secondary style and the textfield uses the primary style
    /// - **faintTextField**: The label uses the primary style and the textfield uses the secondary style
    ///
    /// - Tip: Use `foregroundStyle(_:_:)` to set the primary color and the secondary color separately.
    func labeledTextFieldHierarchicalStyle(_ style: LabeledTextFieldHierarchicalStyle) -> some View {
        modifier(LabelColorModifier(style: style))
    }
}

public enum LabeledTextFieldHierarchicalStyle {
    /// Both primary.
    case `default`
    /// Use secondary as the label color.
    case faintLabel
    /// Use secondary as the content color.
    case faintTextField
}
