import Foundation
import SBCoachKit

/// Raw recordings saved as CSV in Documents/Sessions, for export and future tuning.
enum SessionFiles {
    static var directory: URL {
        URL.documentsDirectory.appending(path: "Sessions", directoryHint: .isDirectory)
    }

    static func url(for name: String) -> URL {
        directory.appending(path: name)
    }

    /// Saves samples as `<yyyy-MM-dd_HHmmss>_<label>.csv` and returns the file name.
    static func save(_ samples: [RawSample], label: String, date: Date = .now) throws -> String {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd_HHmmss"
        let name = "\(formatter.string(from: date))_\(label).csv"
        try SampleCSV.encode(samples).write(to: url(for: name), atomically: true, encoding: .utf8)
        return name
    }
}
