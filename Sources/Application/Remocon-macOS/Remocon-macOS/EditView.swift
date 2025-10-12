import SwiftUI

fileprivate let colors: [Color] = [
    .accentColor,
    .red,
    .orange,
    .brown,
    .yellow,
    .cyan,
    .teal,
    .green,
    .blue,
    .purple,
]

struct EditView: View {
    @Bindable var selection: SignalContainer
    
    init(selectedSignal: SignalContainer) {
        self.selection = selectedSignal
    }
    
    var body: some View {
        Form {
            TextField("Title", text: $selection.buttonTitle)
            LabeledContent {
                HStack(alignment: .center, spacing: 7) {
                    colorItem(nil)
                    
                    ForEach(colors, id: \.self) { color in
                        colorItem(color)
                    }
                }
                .frame(height: 11) // To fix alignmnet issue
            } label: {
                Text("Color")
                    .frame(height: 17)
            }
            
            TextField("Signal", text: $selection.name)
            TextField("Content", text: $selection.content)
        }
    }
    
    @ViewBuilder
    func colorItem(_ color: Color?) -> some View {
        var selected: Bool {
            selection.color == color
        }
        
        RoundedRectangle(cornerRadius: 4)
            .stroke(selected ? Color.accentColor : .clear, lineWidth: 3)
            .fill(.white)
            .if(color != nil) {
                $0.fill(color!)
            }
            .onTapGesture {
                selection.color = color
            }
            .frame(width: 16, height: 16)
    }
}
