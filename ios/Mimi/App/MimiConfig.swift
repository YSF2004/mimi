import SwiftUI
import MimiCore

/// App-wide settings to fill in before release.
enum MimiConfig {
    /// Where "Send feedback" writes to. Empty hides the link; set it to your support address.
    static let feedbackEmail = ""

    static func feedbackURL(version: String) -> URL? {
        guard !feedbackEmail.isEmpty else { return nil }
        let subject = "Mimi feedback (\(version))".addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        return URL(string: "mailto:\(feedbackEmail)?subject=\(subject)")
    }
}
