import SwiftUI

fileprivate let columns = [
    GridItem(
        .adaptive(minimum: 50, maximum: 50),
        spacing: 15,
        alignment: .leading
    )
]

struct ContentView: View {
    @Environment(RemoconManager.self) var manager
    @State var host: String = ""
    
    var body: some View {
        ScrollView {
            buttonGrid
                .frame(minWidth: 315,
                       maxWidth: .infinity,
                       maxHeight: .infinity,
                       alignment: .topLeading)
                .padding()
        }
        .safeAreaPadding(.bottom, 70)
        .frame(minHeight: 400)
        .scrollBounceBehavior(.basedOnSize)
        .overlay(alignment: .bottom) {
            BottomBar()
                .frame(maxWidth: .infinity, minHeight: 50, alignment: .topLeading)
                .padding()
                .padding(.top, -8)
                .background {
                    // Workaround
                    Color.clear
                        .background(.ultraThinMaterial)
                }
        }
    }
    
    @ViewBuilder
    var buttonGrid: some View {
        LazyVGrid(columns: columns, alignment: .leading) {
            ForEach(manager.signals) { signal in
                RemoconButton(signal)
                    .contextMenu {
                        Button("Remove", role: .destructive) {
                            remove(signal)
                        }
                    }
            }
        }
    }
    
    func remove(_ signal: SignalContainer) {
        guard manager.inEditMode else { return }
        if manager.selectedSignal === signal {
            manager.selectedSignal = nil
        }
        manager.signals.removeAll { $0 === signal }
    }
}
