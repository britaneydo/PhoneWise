import SwiftUI

struct ContentView: View {
    let store: PhoneHistoryStore

    var body: some View {
        TabView {
            LookupView(store: store)
                .tabItem {
                    Label("Lookup", systemImage: "magnifyingglass")
                }

            HistoryView(store: store)
                .tabItem {
                    Label("History", systemImage: "clock")
                }

            ReportedView(store: store)
                .tabItem {
                    Label("Reported", systemImage: "flag")
                }
        }
        // makes buttons, links and the selected tab blue
        .tint(brandBlue)
        .alert("Storage Problem", isPresented: Binding(
            get: { store.errorMessage != nil },
            set: { if !$0 { store.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { store.errorMessage = nil }
        } message: {
            Text(store.errorMessage ?? "")
        }
    }
}

#Preview {
    ContentView(store: .preview())
}
