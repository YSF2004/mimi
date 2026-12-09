import SwiftUI

/// Where the person is: the tab, Browse's pushed pages, and the one sheet over everything.
/// Kept apart from AppState, so moving around never redraws screens that only show data, and
/// every way in (a button, the widget, a link) goes through the same few calls.
@MainActor
@Observable
final class Router {
    var tab: AppTab = .tonight
    var browsePath = NavigationPath()
    var sheet: AppSheet?
    /// The one-time "Remind me at 5pm?" question.
    var showReminderOffer = false
    /// Set by the first list; the reminder is offered once the list sheet closes.
    var pendingReminderOffer = false
    /// True from making a list until the list has played its arrival (the total counting up).
    var listJustMade = false
    /// True while the pick's dark page is on screen and the tab bar is espresso: the tab icons
    /// switch to their on-dark drawings (they're Icons8 files in fixed colours, not tinted).
    var darkTabBar = false

    func open(_ sheet: AppSheet) {
        self.sheet = sheet
    }

    func dismissSheet() {
        sheet = nil
    }

    /// Closes any sheet and switches tab.
    func show(_ tab: AppTab) {
        sheet = nil
        self.tab = tab
    }

    /// A list was just made: it slides up and plays its arrival. The first time, the reminder is
    /// offered once it closes.
    func listMade(offerReminder: Bool) {
        if offerReminder { pendingReminderOffer = true }
        listJustMade = true
        sheet = .list
    }

    /// The list sheet closed: ask about the reminder if it's due.
    func sheetDismissed() {
        guard pendingReminderOffer else { return }
        pendingReminderOffer = false
        showReminderOffer = true
    }
}
