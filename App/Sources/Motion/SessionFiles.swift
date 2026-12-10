import Foundation
import SBCoachKit

/// Raw recordings saved as CSV in Documents/Sessions, for export and future tuning.
enum SessionFiles {
    static var directory: URL {
        AppDirectory.documents.appendingPathComponent("Sessions", isDirectory: true)
    }

    static func url(for name: String) -> URL {
        directory.appendingPathComponent(name)
    }

    /// Saves samples (with their calibration, so the file can be re-analyzed) as `<yyyy-MM-dd_HHmmss>_<label>.csv` and returns the file name.
    static func save(_ samples: [RawSample], calibration: Calibration, label: String, date: Date = Date()) throws -> String {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd_HHmmss"
        let name = "\(formatter.string(from: date))_\(label).csv"
        try SampleCSV.encode(samples, calibration: calibration).write(to: url(for: name), atomically: true, encoding: .utf8)
        return name
    }
}
