import SwiftUI

/// Where the person is: the tab, Browse's pushed pages, and the one sheet over everything.
/// Kept apart from AppState, so moving around never redraws screens that only show data, and
/// every way in (a button, the widget, a link) goes through the same few calls.
@MainActor
@Observable
final class Router {
    /// The one the app shows, for Siri and Shortcuts.
    static let shared = Router()

    var tab: AppTab = .tonight
    var browsePath = NavigationPath()
    var sheet: AppSheet?
    /// The button the open sheet grew out of, so it shrinks back into it. Nil slides up.
    var sheetZoomSource: String?
    /// The one-time "Remind me at 5pm?" question.
    var showReminderOffer = false
    /// Set by the first list; the reminder is offered once the list sheet closes.
    var pendingReminderOffer = false
    /// True from making a list until the list has played its arrival (the total counting up).
    var listJustMade = false
    /// True while the pick's dark page is on screen and the tab bar is espresso: the tab icons
    /// switch to their on-dark drawings (they're Icons8 files in fixed colours, not tinted).
    var darkTabBar = false

    /// Opens a sheet. With `zoomingFrom`, it grows out of the button marked with that id
    /// (`sheetZoomSource`). Asking for the sheet that's already up changes nothing.
    func open(_ sheet: AppSheet, zoomingFrom source: String? = nil) {
        guard self.sheet != sheet else { return }
        sheetZoomSource = source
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
    func listMade(offerReminder: Bool, zoomingFrom source: String? = nil) {
        if offerReminder { pendingReminderOffer = true }
        listJustMade = true
        open(.list, zoomingFrom: source)
    }

    /// The list sheet closed: ask about the reminder if it's due.
    func sheetDismissed() {
        sheetZoomSource = nil
        guard pendingReminderOffer else { return }
        pendingReminderOffer = false
        showReminderOffer = true
    }
}
