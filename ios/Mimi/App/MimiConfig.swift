import SwiftUI
import MimiCore

/// App-wide settings to fill in before release.
enum MimiConfig {
    /// Where "Send feedback" writes to (About › Feedback). Empty hides the link.
    static let feedbackEmail = "aitaddiyoussef1@gmail.com"

    static func feedbackURL(version: String) -> URL? {
        guard !feedbackEmail.isEmpty else { return nil }
        let subject = "Mimi feedback (\(version))".addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        return URL(string: "mailto:\(feedbackEmail)?subject=\(subject)")
    }
}
