import SwiftUI

// Tapping a meal card zooms the card into the meal page (iOS 18+), like the App Store and
// Photos. On iOS 17 the normal push is used.

private struct MealZoomNamespaceKey: EnvironmentKey {
    static let defaultValue: Namespace.ID? = nil
}

extension EnvironmentValues {
    var mealZoomNamespace: Namespace.ID? {
        get { self[MealZoomNamespaceKey.self] }
        set { self[MealZoomNamespaceKey.self] = newValue }
    }
}

/// Marks a meal card as the place its meal page zooms out of.
struct MealZoomSource: ViewModifier {
    let mealId: String
    @Environment(\.mealZoomNamespace) private var namespace

    func body(content: Content) -> some View {
        if #available(iOS 18.0, *), let namespace {
            content.matchedTransitionSource(id: mealId, in: namespace) { source in
                source.clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
        } else {
            content
        }
    }
}

/// Makes a meal page zoom out of its card.
struct MealZoomDestination: ViewModifier {
    let mealId: String
    @Environment(\.mealZoomNamespace) private var namespace

    func body(content: Content) -> some View {
        if #available(iOS 18.0, *), let namespace {
            content.navigationTransition(.zoom(sourceID: mealId, in: namespace))
        } else {
            content
        }
    }
}

extension View {
    /// Marks this view as the place a pushed page or a sheet zooms out of (iOS 18+).
    func zoomSource(_ id: String) -> some View { modifier(MealZoomSource(mealId: id)) }
    /// Makes this page or sheet zoom out of the view marked with `id` (iOS 18+).
    func zoomDestination(_ id: String) -> some View { modifier(MealZoomDestination(mealId: id)) }
}
