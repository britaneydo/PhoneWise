import SwiftUI

// result screen: risk level, reasons, details, report button
struct ResultView: View {
    let result: PhoneResult
    let store: PhoneHistoryStore

    var body: some View {
        List {
            // number + line type at the top
            Section {
                Text(result.displayNumber)
                    .font(.largeTitle)
                    .bold()
                Text(result.displayLineType)
                    .foregroundStyle(.secondary)
            }

            // colored risk card like the mockup
            Section {
                HStack(spacing: 14) {
                    Image(systemName: result.risk.icon)
                        .font(.title)
                        .foregroundStyle(result.risk.color)
                    VStack(alignment: .leading) {
                        Text(result.risk.title)
                            .font(.title2)
                            .bold()
                            .foregroundStyle(result.risk.color)
                        Text(result.risk.summary)
                            .font(.subheadline)
                        Text("Scam risk has not been assessed.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 8)
            }
            // light risk color behind the whole card
            .listRowBackground(result.risk.background)

            Section("Lookup Findings") {
                ForEach(result.reasons, id: \.description) { reason in
                    HStack {
                        // icon in the risk color (checkmark, ! or x)
                        Image(systemName: result.risk.reasonIcon)
                            .foregroundStyle(result.risk.color)
                        Text(reason)
                    }
                }
            }

            Section {
                DetailRow(label: "Reported Carrier", value: result.displayCarrier)
                DetailRow(label: "Reported Line Type", value: result.displayLineType)
                DetailRow(label: "Number Region", value: result.displayRegion)
                DetailRow(label: "Country", value: result.displayCountry)
            } header: {
                Text("Details")
            } footer: {
                Text("Numverify’s region, carrier, and line type can be outdated, especially after a number is ported. The number region does not show the caller’s current location.")
            }

            Section {
                Button {
                    // flip reported on/off (shows up in the Reported tab)
                    if store.isReported(result) {
                        store.removeReport(for: result)
                    } else {
                        store.addReport(for: result)
                    }
                } label: {
                    Label(store.isReported(result) ? "Remove Report" : "Report Number", systemImage: "flag")
                        .font(.headline)
                        .foregroundStyle(RiskLevel.high.color)
                        .frame(maxWidth: .infinity)
                }
                .disabled(result.reportIdentity == nil)
            } header: {
                EmptyView()
            } footer: {
                if result.reportIdentity == nil {
                    Text("Reporting requires a valid number with an international format.")
                } else {
                    Text("Personal reports stay on this device. They don’t verify scam activity or count as community reports.")
                }
            }
        }
        // keep the controls distinct from the list and leave room to scroll past the footer
        .toolbarBackgroundVisibility(.visible, for: .navigationBar, .tabBar)
        .contentMargins(.bottom, 24, for: .scrollContent)
        .navigationBarTitleDisplayMode(.inline)
    }
}

// one "Carrier ... Sample Wireless" row in the details section
struct DetailRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .bold()
        }
    }
}

#Preview {
    @Previewable @State var store = PhoneHistoryStore.preview()
    ResultView(result: store.history[0], store: store)
}
