import Foundation

struct PhoneLookupCountry: Hashable {
    let callingCode: String
    let regionCode: String

    static let us = Self(callingCode: "+1", regionCode: "US")
    static let supported: [Self] = [
        .us,
        Self(callingCode: "+44", regionCode: "GB"),
        Self(callingCode: "+52", regionCode: "MX"),
        Self(callingCode: "+61", regionCode: "AU"),
        Self(callingCode: "+63", regionCode: "PH"),
        Self(callingCode: "+81", regionCode: "JP"),
        Self(callingCode: "+82", regionCode: "KR"),
        Self(callingCode: "+84", regionCode: "VN"),
        Self(callingCode: "+86", regionCode: "CN"),
        Self(callingCode: "+91", regionCode: "IN")
    ]
}

struct PhoneLookupInput {
    let number: String
    let countryCode: String?

    // strip common formatting before asking the api to validate the number
    init(_ input: String, country: PhoneLookupCountry = .us) throws {
        let separators = CharacterSet.whitespacesAndNewlines.union(CharacterSet(charactersIn: "().-"))
        let normalized = input.trimmingCharacters(in: .whitespacesAndNewlines)
            .components(separatedBy: separators).joined()
        let isInternational = normalized.hasPrefix("+")
        let digits = isInternational ? String(normalized.dropFirst()) : normalized

        guard !digits.isEmpty, digits.utf8.allSatisfy({ (48...57).contains($0) }) else {
            throw PhoneLookupError.invalidInput
        }

        if isInternational {
            guard (7...15).contains(digits.count), digits.first != "0" else {
                throw PhoneLookupError.invalidInput
            }
            // a number with its own calling code takes precedence over the picker
            number = normalized
            countryCode = nil
        } else if country == .us {
            switch digits.count {
            case 10:
                number = digits
            case 11 where digits.hasPrefix("1"):
                number = String(digits.dropFirst())
            default:
                throw PhoneLookupError.invalidInput
            }
            countryCode = country.regionCode
        } else {
            guard (7...15).contains(digits.count), !digits.hasPrefix("00") else {
                throw PhoneLookupError.invalidInput
            }
            // keep the national trunk prefix and let numverify apply the selected country's rules
            number = digits
            countryCode = country.regionCode
        }
    }
}

struct NumverifyResponse: Decodable {
    let valid: Bool
    let number: String?
    let localFormat: String?
    let internationalFormat: String?
    let countryPrefix: String?
    let countryCode: String?
    let countryName: String?
    let location: String?
    let carrier: String?
    let lineType: String?

    enum CodingKeys: String, CodingKey {
        case valid, number, location, carrier
        case localFormat = "local_format"
        case internationalFormat = "international_format"
        case countryPrefix = "country_prefix"
        case countryCode = "country_code"
        case countryName = "country_name"
        case lineType = "line_type"
    }
}

enum PhoneLookupError: LocalizedError {
    case invalidInput, missingKey, credentials, quota, provider, http(Int)
    case httpsRestricted, network, timeout, decoding

    var errorDescription: String? {
        switch self {
        case .invalidInput:
            return "Enter a 10-digit US number or an international number starting with + and its country code."
        case .missingKey:
            return "Numverify API key is missing. Set NUMVERIFY_API_KEY in Numverify.local.xcconfig, then rebuild and run."
        case .credentials:
            return "Numverify rejected the API key or account access. Check your local configuration and account."
        case .quota:
            return "The Numverify request limit was reached. Check your account quota and try again later."
        case .provider:
            return "Numverify couldn't complete this lookup. Try again later."
        case .http(let status):
            return "Numverify returned an HTTP error (\(status)). Try again later."
        case .httpsRestricted:
            return "This Numverify account does not allow HTTPS lookups. Check your account settings."
        case .network:
            return "Couldn't connect to Numverify. Check your internet connection and try again."
        case .timeout:
            return "The lookup timed out. Try again."
        case .decoding:
            return "Numverify returned an unreadable response. Try again later."
        }
    }
}

struct PhoneLookupService {
    private struct ProviderError: Decodable {
        struct Details: Decodable {
            let code: Int?
            let type: String?
        }

        let success: Bool?
        let error: Details?
    }

    // keep the key and number on the configured endpoint
    private final class NoRedirects: NSObject, URLSessionTaskDelegate {
        func urlSession(
            _ session: URLSession,
            task: URLSessionTask,
            willPerformHTTPRedirection response: HTTPURLResponse,
            newRequest request: URLRequest,
            completionHandler: @escaping (URLRequest?) -> Void
        ) {
            completionHandler(nil)
        }
    }

    func lookup(_ input: PhoneLookupInput) async throws -> NumverifyResponse {
        let key = (Bundle.main.object(forInfoDictionaryKey: "NumverifyAPIKey") as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard let key, !key.isEmpty else { throw PhoneLookupError.missingKey }

        let request = try Self.makeRequest(input, key: key)
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request, delegate: NoRedirects())
        } catch let error as URLError where error.code == .timedOut {
            throw PhoneLookupError.timeout
        } catch {
            throw PhoneLookupError.network
        }
        guard let http = response as? HTTPURLResponse else { throw PhoneLookupError.network }
        return try Self.decode(data, status: http.statusCode)
    }

    static func makeRequest(_ input: PhoneLookupInput, key: String) throws -> URLRequest {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "apilayer.net"
        components.path = "/api/validate"
        var items = [
            URLQueryItem(name: "access_key", value: key),
            URLQueryItem(name: "number", value: input.number)
        ]
        if let countryCode = input.countryCode {
            items.append(URLQueryItem(name: "country_code", value: countryCode))
        }
        components.queryItems = items
        // encode the plus so the provider gets it as part of the number
        components.percentEncodedQuery = components.percentEncodedQuery?
            .replacingOccurrences(of: "+", with: "%2B")
        guard let url = components.url else { throw PhoneLookupError.invalidInput }

        return URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
    }

    // check provider errors first because they can arrive with a successful http status
    static func decode(_ data: Data, status: Int) throws -> NumverifyResponse {
        let decoder = JSONDecoder()
        let envelope = try? decoder.decode(ProviderError.self, from: data)
        let code = envelope?.error?.code
        let type = envelope?.error?.type
        if status == 429 || code == 104 || code == 106
            || type == "usage_limit_reached" || type == "rate_limit_reached" {
            throw PhoneLookupError.quota
        }
        if status == 401 || status == 403 || code == 101 || code == 102
            || type == "invalid_access_key" || type == "missing_access_key" {
            throw PhoneLookupError.credentials
        }
        if code == 105 || type == "https_access_restricted" {
            throw PhoneLookupError.httpsRestricted
        }
        guard (200..<300).contains(status) else { throw PhoneLookupError.http(status) }
        if envelope?.success == false || envelope?.error != nil {
            throw PhoneLookupError.provider
        }
        do {
            return try decoder.decode(NumverifyResponse.self, from: data)
        } catch {
            throw PhoneLookupError.decoding
        }
    }
}
