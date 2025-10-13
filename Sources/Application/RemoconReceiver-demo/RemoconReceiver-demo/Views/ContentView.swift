import SwiftUI
import Remocon

struct ContentView: View {
    @Environment(Model.self) var model
    
    var body: some View {
        TabView {
            SignalList(model.signals)
                .tabItem {
                    Label("Signals", systemImage: "doc.plaintext")
                }
            
            MyForm()
                .tabItem {
                    Label("Form", systemImage: "fish.fill")
                }
        }
    }
}

#Preview {
    MyForm()
}
