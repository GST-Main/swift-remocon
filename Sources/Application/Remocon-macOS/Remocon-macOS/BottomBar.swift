import SwiftUI

struct BottomBar: View {
    @Environment(RemoconManager.self) var manager
    @State var tab: Tab = .signal
    @State var showWarning = false
    @State var addressField: String = ""
    
    var body: some View {
        @Bindable var manager = manager
        
        VStack(spacing: 0) {
            tabBar
                .padding(.bottom, 9)
            
            switch tab {
            case .signal:
                settingsContent
            case .edit:
                editContent
            }
        }
        .onChange(of: tab) {
            if tab == .edit {
                manager.inEditMode = true
            } else {
                manager.inEditMode = false
            }
        }
    }
    
    enum Tab: Hashable {
        case signal
        case edit
        
        var image: Image {
            switch self {
            case .signal: Image(systemName: "wave.3.up")
            case .edit: Image(systemName: "gearshape.fill")
            }
        }
    }
    
    @ViewBuilder
    func tabButton(_ tab: Tab) -> some View {
        var selected: Bool { self.tab == tab }
        Button {
            if self.tab != tab {
                self.tab = tab
            }
        } label: {
            tab.image
                .foregroundStyle(selected ? Color.accentColor : .secondary)
        }
        .buttonStyle(.plain)
    }
    
    @ViewBuilder
    var tabBar: some View {
        HStack(spacing: 10) {
            tabButton(.signal)
                .help("Emit signals")
            tabButton(.edit)
                .help("Edit signals")
            
            Spacer()
            
            // Pin Button
            Button {
                manager.pinWindow.toggle()
            } label: {
                Image(systemName: "pin.fill")
                    .foregroundStyle(manager.pinWindow ? Color.accentColor : .secondary)
            }
            .help("Pin window")
            
            // Reset Button
            Button {
                showWarning = true
            } label: {
                Image(systemName: "arrow.counterclockwise")
            }
            .alert("Reset?", isPresented: $showWarning) {
                Button("Cancel", role: .cancel) { showWarning = false }
                Button("Reset", role: .destructive) {
                    manager.reset()
                    showWarning = false
                }
            }
            .help("Reset")
            
            // Add Button
            Button(action: addSignal) {
                Image(systemName: "plus")
            }
            .help("Add signal")
        }
        .buttonStyle(.plain)
    }
    
    @ViewBuilder
    var settingsContent: some View {
        @Bindable var manager = manager
        
        HStack {
            Picker("Receiver", selection: $manager.selectedReceiver) {
                Text("Broadcast")
                    .tag(nil as String?)
                
                Text("localhost")
                    .tag("localhost")
                
                ForEach(manager.receivers.sorted(), id: \.self) { receiver in
                    Text(receiver)
                        .tag(receiver)
                }
            }
            
            Button(action: manager.scan) {
                VStack {
                    if manager.isScanning {
                        ProgressView()
                            .controlSize(.small)
                    } else {
                        Image(systemName: "magnifyingglass")
                    }
                }
                .frame(width: 18)
            }
        }
        .padding(.bottom, 8)
        
        HStack {
            Text("Address")
            
            TextField("Address", text: $addressField, prompt: Text("192.168.0.0"))
                .labelsVisibility(.visible)
            
            Button {
                guard !addressField.isEmpty else { return }
                manager.userAddedReceivers.insert(addressField)
                addressField = ""
            } label: {
                Image(systemName: "plus")
                    .frame(width: 18)
            }
        }
    }
    
    @ViewBuilder
    var editContent: some View {
        if let selectedSignal = manager.selectedSignal {
            EditView(selectedSignal: selectedSignal)
        } else {
            Text("Select a signal")
        }
    }

    
    func addSignal() {
        manager.signals.append(SignalContainer())
    }
}
