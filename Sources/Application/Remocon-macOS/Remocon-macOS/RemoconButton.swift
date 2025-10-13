import SwiftUI
import Remocon

struct RemoconButton: View {
    @Environment(RemoconManager.self) var manager
    
    var selected: Binding<Bool> {
        Binding {
            manager.selectedSignal === signal
        } set: {
            if $0 {
                manager.selectedSignal = signal
            } else {
                manager.selectedSignal = nil
            }
        }
    }
    
    let signal: SignalContainer
    
    init(_ signal: SignalContainer) {
        self.signal = signal
    }
    
    var body: some View {
        Button(action: action) {
            label
        }
        .if(signal.color != nil) {
            $0.buttonStyle(.borderedProminent)
                .tint(signal.color!)
        }
        .if(selected.wrappedValue) {
            $0.shadow(color: .accentColor, radius: 3)
        }
        .help(signal.name)
    }
    
    @ViewBuilder
    var label: some View {
        VStack {
            Text(signal.buttonTitle)
                .fontWeight(.semibold)
                .minimumScaleFactor(0.6)
                .lineLimit(2)
        }
        .frame(width: 40, height: 40)
    }
    
    func action() {
        if !manager.inEditMode {
            manager.emitSignal(signal.signal)
        } else {
            selected.wrappedValue.toggle()
        }
    }
}
