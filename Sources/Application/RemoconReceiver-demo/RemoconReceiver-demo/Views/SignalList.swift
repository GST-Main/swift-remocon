import SwiftUI
import Remocon

struct SignalList: View {
    let signals: [SignalContainer]
    
    init(_ signals: [SignalContainer]) {
        self.signals = signals
    }
    
    var body: some View {
        List(signals) { signalContainer in
            DisclosureGroup {
                if let content = signalContainer.signal.content {
                    Text(content)
                } else {
                    Text("No content")
                        .foregroundStyle(.tertiary)
                }
            } label: {
                VStack(alignment: .leading) {
                    Text(signalContainer.signal.name.rawValue)
                    Text(signalContainer.timestamp, format: .dateTime.hour().minute().second())
                }
            }
        }
    }
}
