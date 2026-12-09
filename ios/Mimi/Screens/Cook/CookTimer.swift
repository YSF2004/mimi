import SwiftUI
import MimiCore

/// A running kitchen timer, tied to the step that started it.
struct CookTimer: Identifiable, Equatable {
    let id = UUID()
    let label: String
    let step: Int
    let seconds: Int
    let end: Date

    init(label: String, step: Int, seconds: Int) {
        self.label = label
        self.step = step
        self.seconds = seconds
        self.end = .now.addingTimeInterval(TimeInterval(seconds))
    }

    func remaining(at now: Date) -> Int { max(0, Int(end.timeIntervalSince(now).rounded(.up))) }
    func isFinished(at now: Date) -> Bool { remaining(at: now) == 0 }
}
