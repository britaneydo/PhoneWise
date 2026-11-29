import SwiftUI

// tab 2; every number checked, newest first
struct HistoryView: View {
    // shared list from ContentView (binding so we can delete from it)
    @Binding var history: [PhoneResult]

    var body: some View {
        NavigationSplitView {
            // group so the title works for both the empty screen and the list
            Group {
                if history.isEmpty {
                    ContentUnavailableView("No Lookups Yet", systemImage: "clock")
                } else {
                    List {
                        ForEach(history) { result in
                            NavigationLink {
                                ResultView(result: result)
                            } label: {
                                NumberRow(result: result)
                            }
                        }
                        // swipe left on a row to delete it
                        .onDelete(perform: deleteNumbers(indexes:))
                    }
                }
            }
            .navigationTitle("Lookup History")
        } detail: {
            Text("Select a number")
        }
    }

    // removes the swiped row from the list (a swipe only ever sends one index)
    func deleteNumbers(indexes: IndexSet) {
        for index in indexes {
            history.remove(at: index)
        }
    }
}

// tab 3; only the numbers the user reported
struct ReportedView: View {
    let history: [PhoneResult]

    // filter out everything that is not reported
    var reported: [PhoneResult] {
        history.filter { $0.isReported }
    }

    var body: some View {
        NavigationSplitView {
            Group {
                if reported.isEmpty {
                    ContentUnavailableView("No Reports Yet", systemImage: "flag")
                } else {
                    List {
                        ForEach(reported) { result in
                            NavigationLink {
                                ResultView(result: result)
                            } label: {
                                HStack {
                                    Image(systemName: "flag")
                                        .foregroundStyle(RiskLevel.high.color)
                                    VStack(alignment: .leading) {
                                        NumberRow(result: result)
                                        // date the user reported it, like "Reported 11/16/2026"
                                        if let date = result.reportedDate {
                                            Text("Reported \(date.formatted(date: .numeric, time: .omitted))")
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                    }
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

    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                Text(result.number)
                    .bold()
                Text("\(result.location) · \(result.lineType)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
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
    @Previewable @State var history = PhoneResult.samples()
    HistoryView(history: $history)
}
