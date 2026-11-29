import SwiftUI

// tab 1; type a number, check it, see the last number checked
struct LookupView: View {
    // shared list from ContentView (binding so we can add to it)
    @Binding var history: [PhoneResult]
    // what the user typed
    @State private var phone = ""
    // country code picked in the dropdown next to the number
    @State private var countryCode = "+1"

    // country codes in the dropdown
    let countryCodes = ["+1", "+44", "+52", "+61", "+63", "+81", "+82", "+84", "+86", "+91"]

    var body: some View {
        NavigationSplitView {
            List {
                // intro sentence under the title (clear background so it is not in a card)
                Text("Paste a number from your Recents or a text to see who it belongs to and whether it looks risky.")
                    .foregroundStyle(.secondary)
                    .listRowBackground(Color.clear)

                Section("Phone Number") {
                    HStack {
                        // country code dropdown (+1, +44, ...)
                        Picker("Country Code", selection: $countryCode) {
                            ForEach(countryCodes, id: \.self) { code in
                                Text(code)
                            }
                        }
                        .pickerStyle(.menu)
                        // hide the "Country Code" text so only the +1 shows
                        .labelsHidden()
                        .fixedSize()

                        TextField("(555) 010-0000", text: $phone)
                            .font(.title3)
                            .keyboardType(.phonePad)
                            // pressing return also checks the number
                            .onSubmit {
                                checkNumber()
                            }
                    }

                    // fills the text field with whatever number the user copied
                    Button {
                        if let copied = UIPasteboard.general.string {
                            phone = copied
                        }
                    } label: {
                        Label("Paste from Clipboard", systemImage: "doc.on.clipboard")
                            .font(.subheadline)
                            // blue link like the mockup
                            .foregroundStyle(brandBlue)
                            .frame(maxWidth: .infinity)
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

                // 3 newest numbers show up here, tap one to see the result
                // (the full list is in the History tab)
                if !history.isEmpty {
                    Section("Recent") {
                        ForEach(history.prefix(3)) { result in
                            NavigationLink {
                                ResultView(result: result)
                            } label: {
                                NumberRow(result: result)
                            }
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
        // put the country code in front, like "+1 (555) 010-0000"
        let result = lookUp("\(countryCode) \(phone)")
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
