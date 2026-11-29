import SwiftUI

// tab 1; type a number, check it, see the last number checked
struct LookupView: View {
    let store: PhoneHistoryStore
    // what the user typed
    @State private var phone = ""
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
                    TextField("(555) 010-0000", text: $phone)
                        .font(.title3)
                        .disabled(isLoading)
                        .submitLabel(.search)
                        // pressing return also checks the number
                        .onSubmit {
                            checkNumber()
                        }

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
                    Text("Numbers without + use the US default. For other countries, enter + and the country code.")
                }

                // newest number shows up here, tap it to see the result
                if let newest = store.history.first {
                    Section("Last Checked") {
                        NavigationLink {
                            ResultView(result: newest, store: store)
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

    // validate before starting a request and leave the input available for retries
    @MainActor
    func checkNumber() {
        guard !isLoading else { return }
        errorMessage = nil

        let input: PhoneLookupInput
        do {
            input = try PhoneLookupInput(phone)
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
