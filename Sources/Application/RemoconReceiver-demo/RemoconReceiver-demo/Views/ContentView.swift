import SwiftUI
import Remocon

struct ContentView: View {
    @Environment(Model.self) var model
    
    var body: some View {
        TabView {
            Tab("Signals", systemImage: "doc.plaintext") {
                SignalList(model.signals)
            }
            
            Tab("Form", systemImage: "fish.fill") {
                MyForm()
            }
        }
    }
}

#Preview {
    MyForm()
}
