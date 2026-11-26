import SwiftUI

struct ContentView: View {
    // list of every number we checked (newest first), shared with all 3 tabs
    @State private var history = PhoneResult.samples()

    var body: some View {
        TabView {
            LookupView(history: $history)
                .tabItem {
                    Label("Lookup", systemImage: "magnifyingglass")
                }

            HistoryView(history: $history)
                .tabItem {
                    Label("History", systemImage: "clock")
                }

            ReportedView(history: history)
                .tabItem {
                    Label("Reported", systemImage: "flag")
                }
        }
        // makes buttons, links and the selected tab blue
        .tint(brandBlue)
    }
}

#Preview {
    ContentView()
}
