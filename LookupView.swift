import SwiftUI
import UIKit

// tab 1; type a number, check it, see recent lookups
struct LookupView: View {
    let store: PhoneHistoryStore
    // what the user typed
    @State private var phone = ""
    // country code picked in the dropdown next to the number
    @State private var country = PhoneLookupCountry.us
    @State private var isLoading = false
    @State private var errorMessage: String?
    private let lookupService = PhoneLookupService()

    private var isInputEmpty: Bool {
        phone.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationSplitView {
            List {
                // intro sentence under the title (clear background so it is not in a card)
                Text("Check a number’s validity and available carrier and line details.")
                    .foregroundStyle(.secondary)
                    .listRowBackground(Color.clear)

                Section {
                    HStack {
                        // country code dropdown (+1, +44, ...)
                        Picker("Country Code", selection: $country) {
                            ForEach(PhoneLookupCountry.supported, id: \.self) { option in
                                Text(option.callingCode).tag(option)
                            }
                        }
                        .pickerStyle(.menu)
                        .labelsHidden()
                        .fixedSize()
                        .disabled(isLoading)

                        TextField(country == .us ? "(555) 010-0000" : "National phone number", text: $phone)
                            .font(.title3)
                            .disabled(isLoading)
                            .submitLabel(.search)
                            // pressing return also checks the number
                            .onSubmit {
                                checkNumber()
                            }
                    }

                    // fills the text field with whatever number the user copied
                    Button {
                        if let copied = UIPasteboard.general.string {
                            phone = copied
                            errorMessage = nil
                        }
                    } label: {
                        Label("Paste from Clipboard", systemImage: "doc.on.clipboard")
                            .font(.subheadline)
                            // blue link like the mockup
                            .foregroundStyle(brandBlue)
                            .frame(maxWidth: .infinity)
                    }
                    .disabled(isLoading)

                    // big blue button only lights up blue if user types a num
                    Button {
                        checkNumber()
                    } label: {
                        HStack(spacing: 8) {
                            if isLoading {
                                ProgressView()
                                    .tint(.white)
                                    .accessibilityHidden(true)
                            }
                            Text(isLoading ? "Checking Number…" : "Check Number")
                        }
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                    }
                    // cannot check an empty number
                    .disabled(isLoading || isInputEmpty)
                    // whole row turns blue (gray while the text field is empty)
                    .listRowBackground(isLoading || isInputEmpty ? Color.gray : brandBlue)
                    if let errorMessage {
                        Text(errorMessage)
                            .font(.subheadline)
                            .foregroundStyle(RiskLevel.high.color)
                    }
                } header: {
                    Text("Phone Number")
                } footer: {
                    Text("Choose a country code for national numbers. A number starting with + uses its own country code.")
                }

                // 3 newest numbers show up here, tap one to see the result
                // (the full list is in the History tab)
                if !store.history.isEmpty {
                    Section("Recent") {
                        ForEach(store.history.prefix(3)) { result in
                            NavigationLink {
                                ResultView(result: result, store: store)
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

    // validate before starting a request and leave the input available for retries
    @MainActor
    func checkNumber() {
        guard !isLoading else { return }
        errorMessage = nil

        let input: PhoneLookupInput
        do {
            input = try PhoneLookupInput(phone, country: country)
        } catch {
            errorMessage = error.localizedDescription
            return
        }

        isLoading = true
        Task { @MainActor in
            defer { isLoading = false }
            do {
                let response = try await lookupService.lookup(input)
                let result = PhoneResult(response: response, submittedNumber: input.number)
                if store.insert(result) {
                    phone = ""
                }
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}

#Preview {
    @Previewable @State var store = PhoneHistoryStore.preview()
    LookupView(store: store)
}
