import SwiftUI
import Observation

// blue from the mockups (buttons, links and the selected tab)
let brandBlue = Color(red: 0.14, green: 0.31, blue: 0.78)

// the 3 risk levels a number can have
enum RiskLevel: String, Codable {
    case low, caution, high

    // text shown on the result screen
    var title: String {
        switch self {
        case .low:
            return "Valid Number"
        case .caution:
            return "Caution"
        case .high:
            return "Invalid Number"
        }
    }

    // color for the risk text (same colors as the mockups)
    var color: Color {
        switch self {
        case .low:
            return Color(red: 0.11, green: 0.27, blue: 0.68)
        case .caution:
            return Color(red: 0.54, green: 0.26, blue: 0.00)
        case .high:
            return Color(red: 0.63, green: 0.11, blue: 0.07)
        }
    }

    // light color behind the risk card and the risk pills
    var background: Color {
        switch self {
        case .low:
            return Color(red: 0.92, green: 0.94, blue: 0.99)
        case .caution:
            return Color(red: 1.00, green: 0.95, blue: 0.88)
        case .high:
            return Color(red: 0.99, green: 0.93, blue: 0.92)
        }
    }

    // one sentence under the risk level on the result screen
    var summary: String {
        switch self {
        case .low:
            return "Numverify recognizes this number as valid."
        case .caution:
            return "Numverify recognizes this number as valid. Calling it may incur additional charges."
        case .high:
            return "Numverify could not validate this number."
        }
    }

    // big icon next to the risk level
    var icon: String {
        switch self {
        case .low:
            return "checkmark.shield"
        case .caution:
            return "exclamationmark.octagon"
        case .high:
            return "exclamationmark.triangle"
        }
    }

    // small icon next to each reason
    var reasonIcon: String {
        switch self {
        case .low:
            return "checkmark"
        case .caution:
            return "exclamationmark.octagon"
        case .high:
            return "xmark"
        }
    }
}

// everything the screens need to show for one number
@Observable
class PhoneResult: Identifiable {
    // unique id so lists can tell results apart
    let id: UUID
    var number: String
    var location: String
    var lineType: String
    var carrier: String
    var country: String
    let isValid: Bool
    let internationalNumber: String?
    let countryCode: String?
    let lookedUpAt: Date
    var risk: RiskLevel
    // reasons shown under lookup findings
    var reasons: [String]
    // only report validated numbers with a usable international identity
    var reportIdentity: String? {
        guard isValid, let number = internationalNumber, number.hasPrefix("+") else { return nil }
        let digits = number.utf8.dropFirst()
        // 48 through 57 are the ascii values for 0 through 9
        guard (7...15).contains(digits.count), digits.first != 48,
              digits.allSatisfy({ (48...57).contains($0) }) else { return nil }
        return number
    }

    // format the display without changing the number used for reports or storage
    var displayNumber: String {
        let value = internationalNumber ?? number
        guard countryCode?.uppercased() == "US" else { return value }

        let digits: Substring
        if value.hasPrefix("+1"), value.utf8.count == 12 {
            digits = value.dropFirst(2)
        } else if value.hasPrefix("1"), value.utf8.count == 11 {
            digits = value.dropFirst()
        } else if value.utf8.count == 10 {
            digits = value[...]
        } else {
            return value
        }

        guard digits.utf8.allSatisfy({ (48...57).contains($0) }) else { return value }
        let local = digits.dropFirst(3)
        return "+1 (\(digits.prefix(3))) \(local.prefix(3))-\(local.suffix(4))"
    }

    var displayRegion: String { Self.displayMetadata(location) }
    var displayCarrier: String { Self.displayMetadata(carrier) }
    var displayCountry: String { Self.displayMetadata(country) }
    var displayLineType: String {
        switch Self.lineTypeKey(lineType) {
        case "mobile": return "Mobile"
        case "landline": return "Landline"
        case "tollfree": return "Toll-Free"
        case "premiumrate": return "Premium Rate"
        case "voip": return "VoIP"
        default: return Self.displayMetadata(lineType)
        }
    }

    // older lookups used "unknown" for metadata the api didn't supply
    private static func displayMetadata(_ value: String) -> String {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty || trimmed.lowercased() == "unknown" ? "Unavailable" : trimmed
    }

    private static func lineTypeKey(_ value: String) -> String {
        value.lowercased()
            .split(whereSeparator: { $0.isWhitespace || $0 == "_" || $0 == "-" })
            .joined()
    }

    init(number: String, location: String, lineType: String, carrier: String,
         country: String, isValid: Bool, risk: RiskLevel, reasons: [String],
         internationalNumber: String? = nil, countryCode: String? = nil,
         lookedUpAt: Date = Date(), id: UUID = UUID()) {
        self.id = id
        self.number = number
        self.location = location
        self.lineType = lineType
        self.carrier = carrier
        self.country = country
        self.isValid = isValid
        self.internationalNumber = internationalNumber
        self.countryCode = countryCode
        self.lookedUpAt = lookedUpAt
        self.risk = risk
        self.reasons = reasons
    }

    // map available api fields and keep the classification tied to validation
    convenience init(response: NumverifyResponse, submittedNumber: String) {
        func nonEmpty(_ value: String?) -> String? {
            guard let value = value?.trimmingCharacters(in: .whitespacesAndNewlines),
                  !value.isEmpty else { return nil }
            return value
        }

        let internationalNumber = nonEmpty(response.internationalFormat)
        let lineType = response.lineType ?? ""
        let isPremiumRate = response.valid && Self.lineTypeKey(lineType) == "premiumrate"

        var reasons = [response.valid
            ? "The number passed Numverify’s validation."
            : "The number did not pass Numverify’s validation."]
        if isPremiumRate {
            reasons.append("Numverify identified a premium-rate line.")
        }

        self.init(
            number: internationalNumber ?? nonEmpty(response.number) ?? submittedNumber,
            // keep provider text as sent and format it only when displaying it
            location: response.location ?? "",
            lineType: lineType,
            carrier: response.carrier ?? "",
            country: response.countryName ?? "",
            isValid: response.valid,
            risk: response.valid ? (isPremiumRate ? .caution : .low) : .high,
            reasons: reasons,
            internationalNumber: internationalNumber,
            countryCode: nonEmpty(response.countryCode)
        )
    }

    // fictional numbers for previews and tests
    static func samples() -> [PhoneResult] {
        let valid = PhoneResult(
            number: "(213) 555-0123", location: "Los Angeles, CA", lineType: "Mobile",
            carrier: "Sample Wireless", country: "United States", isValid: true, risk: .low,
            reasons: ["Sample valid number"], internationalNumber: "+12135550123", countryCode: "US")

        let caution = PhoneResult(
            number: "+44 909 879 0456", location: "United Kingdom", lineType: "Premium Rate",
            carrier: "Sample Premium Line", country: "United Kingdom", isValid: true, risk: .caution,
            reasons: ["Sample premium-rate line"])

        let invalid = PhoneResult(
            number: "(800) 555-0142", location: "Unknown", lineType: "Unknown",
            carrier: "Unknown", country: "Unknown", isValid: false, risk: .high,
            reasons: ["Sample invalid number"])

        return [valid, caution, invalid]
    }
}
