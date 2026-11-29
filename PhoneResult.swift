import SwiftUI
import Observation

// blue from the mockups (buttons, links and the selected tab)
let brandBlue = Color(red: 0.14, green: 0.31, blue: 0.78)

// the 3 risk levels a number can have
enum RiskLevel {
    case low, caution, high

    // text shown on the result screen
    var title: String {
        switch self {
        case .low:
            return "Low Risk"
        case .caution:
            return "Caution"
        case .high:
            return "High Risk"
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
            return "No community reports found for this number."
        case .caution:
            return "Some community reports. Be careful before calling back."
        case .high:
            return "Multiple community reports. Do not call back."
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
// (backend fills this in from numverify, frontend just displays it)
@Observable
class PhoneResult: Identifiable {
    // unique id so lists can tell results apart
    let id = UUID()
    var number: String
    var location: String
    var lineType: String
    var carrier: String
    var country: String
    var risk: RiskLevel
    // reasons shown under "What we checked" / "Why we flagged this number"
    var reasons: [String]
    // when the user tapped Report Number (nil = not reported)
    var reportedDate: Date?

    // true once the user taps Report Number
    // setting it to true saves today's date, setting it to false clears it
    var isReported: Bool {
        get {
            reportedDate != nil
        }
        set {
            reportedDate = newValue ? Date() : nil
        }
    }

    init(number: String, location: String, lineType: String, carrier: String,
         country: String, risk: RiskLevel, reasons: [String]) {
        self.number = number
        self.location = location
        self.lineType = lineType
        self.carrier = carrier
        self.country = country
        self.risk = risk
        self.reasons = reasons
    }

    // fake numbers to test the screens with
    // (555 and uk tv/film numbers so they do not belong to real people)
    static func samples() -> [PhoneResult] {
        let low = PhoneResult(
            number: "(213) 555-0123", location: "Los Angeles, CA", lineType: "Mobile",
            carrier: "Sample Wireless", country: "United States", risk: .low,
            reasons: ["Number is valid", "Same country as you", "No reports for this number"])

        let caution = PhoneResult(
            number: "(800) 555-0142", location: "United States", lineType: "Toll-free",
            carrier: "Unknown", country: "United States", risk: .caution,
            reasons: ["Toll-free numbers are often used by companies and telemarketers",
                      "2 reports for this number"])

        let high = PhoneResult(
            number: "+44 909 879 0456", location: "United Kingdom", lineType: "Premium Rate",
            carrier: "Sample Premium Line", country: "United Kingdom", risk: .high,
            reasons: ["Premium-rate numbers charge per minute when you call back",
                      "Different country from you",
                      "Multiple reports for this number"])
        // start this one as reported so the reported tab is not empty
        high.isReported = true

        return [low, caution, high]
    }
}
