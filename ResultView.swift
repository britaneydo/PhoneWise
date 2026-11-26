import SwiftUI

// result screen: risk level, reasons, details, report button
struct ResultView: View {
    // the number to show (it is a class, so reporting it updates every tab)
    let result: PhoneResult

    var body: some View {
        List {
            // number + line type at the top
            Section {
                Text(result.number)
                    .font(.largeTitle)
                    .bold()
                Text(result.lineType)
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
                    }
                }
                .padding(.vertical, 8)
            }
            // light risk color behind the whole card
            .listRowBackground(result.risk.background)

            // header changes depending on the risk (low risk = checks that passed)
            Section(result.risk == .low ? "What we checked" : "Why we flagged this number") {
                ForEach(result.reasons, id: \.description) { reason in
                    HStack {
                        // icon in the risk color (checkmark, ! or x)
                        Image(systemName: result.risk.reasonIcon)
                            .foregroundStyle(result.risk.color)
                        Text(reason)
                    }
                }
            }

            Section("Details") {
                DetailRow(label: "Carrier", value: result.carrier)
                DetailRow(label: "Line Type", value: result.lineType)
                DetailRow(label: "Location", value: result.location)
                DetailRow(label: "Country", value: result.country)
            }

            Section {
                Button {
                    // flip reported on/off (shows up in the Reported tab)
                    result.isReported = !result.isReported
                } label: {
                    Label(result.isReported ? "Remove Report" : "Report Number", systemImage: "flag")
                        .font(.headline)
                        .foregroundStyle(RiskLevel.high.color)
                        .frame(maxWidth: .infinity)
                }
            }
        }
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
    ResultView(result: PhoneResult.samples()[2])
}
