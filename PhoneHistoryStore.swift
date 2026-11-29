import Foundation
import Observation

struct PersonalReport: Identifiable {
    let id: String
    let reportedAt: Date
    let result: PhoneResult
}

@MainActor
@Observable
final class PhoneHistoryStore {
    private(set) var history: [PhoneResult] = []
    private(set) var reports: [PersonalReport] = []
    var errorMessage: String?

    private let fileURL: URL?
    private var canWrite = true

    convenience init() {
        let directory = URL.applicationSupportDirectory.appendingPathComponent("PhoneWise", isDirectory: true)
        self.init(fileURL: directory.appendingPathComponent("history.json"))
    }

    init(fileURL: URL) {
        self.fileURL = fileURL
        load()
    }

    // previews can exercise the same actions without touching disk
    private init(previewHistory: [PhoneResult]) {
        fileURL = nil
        history = previewHistory
        if let result = history.first {
            addReport(for: result)
        }
    }

    static func preview(_ history: [PhoneResult] = PhoneResult.samples()) -> PhoneHistoryStore {
        PhoneHistoryStore(previewHistory: history)
    }

    func insert(_ result: PhoneResult) -> Bool {
        save(history: [result] + history, reports: reports)
    }

    func deleteHistory(at offsets: IndexSet) {
        // filter against the original indices so multiple deletions don't shift them
        let remaining = history.enumerated().compactMap { offsets.contains($0.offset) ? nil : $0.element }
        save(history: remaining, reports: reports)
    }

    func isReported(_ result: PhoneResult) -> Bool {
        guard let key = result.reportIdentity else { return false }
        return reports.contains { $0.id == key }
    }

    func addReport(for result: PhoneResult) {
        // one report per international number, with its own copy of the details
        guard let key = result.reportIdentity, !isReported(result) else { return }
        let report = PersonalReport(id: key, reportedAt: Date(), result: ResultSnapshot(result).restore())
        save(history: history, reports: [report] + reports)
    }

    func removeReport(for result: PhoneResult) {
        guard let key = result.reportIdentity, isReported(result) else { return }
        save(history: history, reports: reports.filter { $0.id != key })
    }

    private func load() {
        guard let fileURL else { return }
        do {
            let snapshot = try JSONDecoder().decode(Snapshot.self, from: Data(contentsOf: fileURL))
            guard snapshot.version == Snapshot.currentVersion else { throw StorageError.unsupportedVersion }

            var reportIDs = Set<String>()
            let restoredReports = try snapshot.reports.map { saved in
                let result = saved.result.restore()
                guard result.reportIdentity == saved.id, reportIDs.insert(saved.id).inserted else {
                    throw StorageError.invalidReport
                }
                return PersonalReport(id: saved.id, reportedAt: saved.reportedAt, result: result)
            }
            history = snapshot.history.map { $0.restore() }
            reports = restoredReports
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
            // a fresh install gets a file on the first successful save
        } catch {
            // leave unreadable data alone, even if the user tries another lookup
            canWrite = false
            errorMessage = "PhoneWise couldn’t read your saved history and reports. The existing file was left untouched, and changes can’t be saved in this session."
        }
    }

    @discardableResult
    private func save(history: [PhoneResult], reports: [PersonalReport]) -> Bool {
        guard canWrite else {
            errorMessage = "Changes can’t be saved because PhoneWise couldn’t read the existing storage file."
            return false
        }

        // the main actor keeps changes serial, and the views only see saved updates
        if let fileURL {
            do {
                let snapshot = Snapshot(
                    version: Snapshot.currentVersion,
                    history: history.map(ResultSnapshot.init),
                    reports: reports.map(ReportSnapshot.init)
                )
                let data = try JSONEncoder().encode(snapshot)
                try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(),
                                                        withIntermediateDirectories: true)
                try data.write(to: fileURL, options: .atomic)
            } catch {
                errorMessage = "PhoneWise couldn’t save this change. Try again."
                return false
            }
        }
        self.history = history
        self.reports = reports
        return true
    }
}

private enum StorageError: Error {
    case unsupportedVersion, invalidReport
}

private struct Snapshot: Codable {
    static let currentVersion = 1
    let version: Int
    let history: [ResultSnapshot]
    let reports: [ReportSnapshot]
}

private struct ReportSnapshot: Codable {
    let id: String
    let reportedAt: Date
    let result: ResultSnapshot

    init(_ report: PersonalReport) {
        id = report.id
        reportedAt = report.reportedAt
        result = ResultSnapshot(report.result)
    }
}

// keep the json fields separate from the observable model
private struct ResultSnapshot: Codable {
    let id: UUID
    let number: String
    let location: String
    let lineType: String
    let carrier: String
    let country: String
    let isValid: Bool
    let internationalNumber: String?
    let countryCode: String?
    let lookedUpAt: Date
    let risk: RiskLevel
    let reasons: [String]

    init(_ result: PhoneResult) {
        id = result.id
        number = result.number
        location = result.location
        lineType = result.lineType
        carrier = result.carrier
        country = result.country
        isValid = result.isValid
        internationalNumber = result.internationalNumber
        countryCode = result.countryCode
        lookedUpAt = result.lookedUpAt
        risk = result.risk
        reasons = result.reasons
    }

    func restore() -> PhoneResult {
        PhoneResult(number: number, location: location, lineType: lineType, carrier: carrier,
                    country: country, isValid: isValid, risk: risk, reasons: reasons,
                    internationalNumber: internationalNumber, countryCode: countryCode,
                    lookedUpAt: lookedUpAt, id: id)
    }
}
