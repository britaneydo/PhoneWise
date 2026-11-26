import SwiftUI

// tab 1; type a number, check it, see the last number checked
struct LookupView: View {
    // shared list from ContentView (binding so we can add to it)
    @Binding var history: [PhoneResult]
    // what the user typed
    @State private var phone = ""

    var body: some View {
        NavigationSplitView {
            List {
                // intro sentence under the title (clear background so it is not in a card)
                Text("Paste a number from your Recents or a text to see who it belongs to and whether it looks risky.")
                    .foregroundStyle(.secondary)
                    .listRowBackground(Color.clear)

                Section("Phone Number") {
                    TextField("(555) 010-0000", text: $phone)
                        .font(.title3)
                        // pressing return also checks the number
                        .onSubmit {
                            checkNumber()
                        }

                    // big blue button only lights up blue if user types a num
                    Button {
                        checkNumber()
                    } label: {
                        Text("Check Number")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                    }
                    // cannot check an empty number
                    .disabled(phone.isEmpty)
                    // whole row turns blue (gray while the text field is empty)
                    .listRowBackground(phone.isEmpty ? Color.gray : brandBlue)
                }

                // newest number shows up here, tap it to see the result
                if let newest = history.first {
                    Section("Last Checked") {
                        NavigationLink {
                            ResultView(result: newest)
                        } label: {
                            NumberRow(result: newest)
                        }
                    }
                }
            }
            .navigationTitle("Look up a Number")
        } detail: {
        }
    }

    // adds the new result to the top of the list
    func checkNumber() {
        let result = lookUp(phone)
        history.insert(result, at: 0)
        // clear the text field for the next number
        phone = ""
    }

    // for backend: replace this with the real numverify lookup + risk check
    // rn it just returns a placeholder so the screens can be tested
    func lookUp(_ number: String) -> PhoneResult {
        return PhoneResult(
            number: number, location: "Unknown", lineType: "Unknown",
            carrier: "Unknown", country: "Unknown", risk: .low,
            reasons: ["Not checked yet (numverify lookup is not connected)"])
    }
}

#Preview {
    @Previewable @State var history = PhoneResult.samples()
    LookupView(history: $history)
}
