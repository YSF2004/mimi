import ActivityKit
import Foundation
import MimiCore

/// Keeps the shop's Live Activity in step with the list. It starts at the first item ticked off,
/// which is when the person is in the store, follows every tick (in the app or on the Lock Screen),
/// and ends when it's all bought, the dinner changes, or the ticks are all undone.
@MainActor
enum ShoppingTrip {
    /// Today's dinner and how far its shop has got; nil when there's no list.
    struct Trip {
        let mealId: String
        let mealName: String
        let progress: ShoppingProgress
    }

    /// A finished shop stays on the Lock Screen this long, then clears itself.
    static let doneLingers: TimeInterval = 15 * 60

    static func sync(_ trip: Trip?) {
        let activities = Activity<ShoppingAttributes>.activities
        let state = trip.map(contentState)

        for activity in activities {
            let current = activity.activityState == .active || activity.activityState == .stale
            guard let trip, let state, activity.attributes.mealId == trip.mealId else {
                // Another dinner's shop, or none: it no longer means anything.
                end(activity, nil, .immediate)
                continue
            }
            if trip.progress.isDone, current {
                end(activity, state, .after(.now + doneLingers))
            } else if trip.progress.isUnderway, current {
                if activity.content.state != state {
                    Task { await activity.update(ActivityContent(state: state, staleDate: nil)) }
                }
            } else if !trip.progress.isDone {
                // Every tick undone, or an item unticked after the shop ended: a new one starts below.
                end(activity, nil, .immediate)
            }
        }

        guard let trip, let state, trip.progress.isUnderway,
              !activities.contains(where: { $0.attributes.mealId == trip.mealId && $0.activityState == .active }),
              ActivityAuthorizationInfo().areActivitiesEnabled
        else { return }
        // Only possible while Mimi is open; a tick from the Lock Screen only ever updates.
        _ = try? Activity.request(
            attributes: ShoppingAttributes(mealId: trip.mealId, mealName: trip.mealName),
            content: ActivityContent(state: state, staleDate: nil),
            pushType: nil
        )
    }

    private static func contentState(_ trip: Trip) -> ShoppingAttributes.ContentState {
        let next = trip.progress.next
        return ShoppingAttributes.ContentState(
            left: trip.progress.left,
            total: trip.progress.total,
            nextRowId: next?.id,
            nextName: next?.name,
            nextAmount: next?.buyText,
            nextAisle: next?.aisle.rawValue
        )
    }

    private static func end(
        _ activity: Activity<ShoppingAttributes>,
        _ state: ShoppingAttributes.ContentState?,
        _ policy: ActivityUIDismissalPolicy
    ) {
        Task { await activity.end(state.map { ActivityContent(state: $0, staleDate: nil) }, dismissalPolicy: policy) }
    }
}
