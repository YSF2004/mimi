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

/// Makes a meal page zoom out of its card. With no id, it opens the normal way.
struct MealZoomDestination: ViewModifier {
    let mealId: String?
    @Environment(\.mealZoomNamespace) private var namespace

    func body(content: Content) -> some View {
        if #available(iOS 18.0, *), let namespace, let mealId {
            content.navigationTransition(.zoom(sourceID: mealId, in: namespace))
        } else {
            content
        }
    }
}

private struct SheetZoomAllowedKey: EnvironmentKey {
    static let defaultValue = true
}

extension EnvironmentValues {
    /// False inside the list sheet: a dish opened there must not become a second place for the
    /// list to zoom back into.
    var sheetZoomAllowed: Bool {
        get { self[SheetZoomAllowedKey.self] }
        set { self[SheetZoomAllowedKey.self] = newValue }
    }
}

/// Marks a button as the place a sheet grows out of. The source is a clear shape behind the
/// button, not the button itself: a zoom source isn't redrawn while its sheet is up, and the
/// first try left the pick's button saying "Make my list" after the list was made. Zoom sources
/// only take rounded rectangles, so the button's shape is given as its corner radius.
struct SheetZoomSource: ViewModifier {
    let id: String
    let cornerRadius: CGFloat
    @Environment(\.mealZoomNamespace) private var namespace
    @Environment(\.sheetZoomAllowed) private var allowed

    func body(content: Content) -> some View {
        if #available(iOS 18.0, *), let namespace, allowed {
            let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            content.background {
                shape.fill(Color.clear)
                    .matchedTransitionSource(id: id, in: namespace) { source in
                        source.clipShape(shape)
                    }
            }
        } else {
            content
        }
    }
}

extension View {
    /// Marks this view as the place a pushed page or a sheet zooms out of (iOS 18+).
    func zoomSource(_ id: String) -> some View { modifier(MealZoomSource(mealId: id)) }
    /// Makes this page or sheet zoom out of the view marked with `id` (iOS 18+); nil opens it the
    /// normal way.
    func zoomDestination(_ id: String?) -> some View { modifier(MealZoomDestination(mealId: id)) }
    /// Marks a button as the place a sheet grows out of, with the button's corners (iOS 18+).
    func sheetZoomSource(_ id: String, cornerRadius: CGFloat) -> some View {
        modifier(SheetZoomSource(id: id, cornerRadius: cornerRadius))
    }
}
