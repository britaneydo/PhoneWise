import SwiftUI

// tab 2; every number checked, newest first
struct HistoryView: View {
    let store: PhoneHistoryStore

    var body: some View {
        NavigationSplitView {
            // group so the title works for both the empty screen and the list
            Group {
                if store.history.isEmpty {
                    ContentUnavailableView("No Lookups Yet", systemImage: "clock")
                } else {
                    List {
                        ForEach(store.history) { result in
                            NavigationLink {
                                ResultView(result: result, store: store)
                            } label: {
                                NumberRow(result: result)
                            }
                        }
                        // swipe left on a row to delete it
                        .onDelete(perform: store.deleteHistory(at:))
                    }
                }
            }
            .navigationTitle("Lookup History")
        } detail: {
            Text("Select a number")
        }
    }
}

// tab 3; only the numbers the user reported
struct ReportedView: View {
    let store: PhoneHistoryStore

    var body: some View {
        NavigationSplitView {
            Group {
                if store.reports.isEmpty {
                    ContentUnavailableView("No Reports Yet", systemImage: "flag")
                } else {
                    List {
                        ForEach(store.reports) { report in
                            NavigationLink {
                                ResultView(result: report.result, store: store)
                            } label: {
                                HStack {
                                    Image(systemName: "flag")
                                        .foregroundStyle(RiskLevel.high.color)
                                    NumberRow(result: report.result, reportedAt: report.reportedAt)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Reported Numbers")
        } detail: {
            Text("Select a number")
        }
    }
}

// one row in the lists; number, where it is from, and the risk level
struct NumberRow: View {
    let result: PhoneResult
    var reportedAt: Date? = nil

    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                Text(result.displayNumber)
                    .bold()
                Text("\(result.displayRegion) · \(result.displayLineType)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                // date the user reported it, like "Reported 11/16/2026"
                if let reportedAt {
                    Text("Reported \(reportedAt.formatted(date: .numeric, time: .omitted))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            // colored pill
            Text(result.risk.title)
                .font(.caption)
                .bold()
                .foregroundStyle(result.risk.color)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(result.risk.background)
                // rounds the background into a pill shape
                .clipShape(Capsule())
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    @Previewable @State var store = PhoneHistoryStore.preview()
    HistoryView(store: store)
}
