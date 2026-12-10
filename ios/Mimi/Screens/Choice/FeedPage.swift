import SwiftUI
import MimiCore

/// One dinner, full screen: the dish, what it costs a serving, and the one thing to do with it.
struct FeedPage: View {
    let meal: Meal
    /// True while this page is the one on screen: its words rise in.
    let isActive: Bool
    /// Already on the list: the button opens the list instead of making it again.
    let isOnList: Bool
    let onOpen: () -> Void
    let onChoose: () -> Void
    let onOpenList: () -> Void

    @Environment(AppState.self) private var appState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack(alignment: .bottom) {
            // Tapping the photo zooms it into the dish page. VoiceOver opens the dish from its name.
            Button(action: onOpen) { photo }
                .buttonStyle(MimiPressStyle(squish: false))
                .zoomSource("choice-\(meal.id)")
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 0) {
                info
                    // Over a full-screen photo there is a fixed height to fill; beyond AX2 the text
                    // climbs into the filters at the top.
                    .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                Button(action: isOnList ? onOpenList : onChoose) {
                    Text(isOnList ? "On your list · Open it" : "Make my list")
                }
                .buttonStyle(TonightButtonStyle(kind: .primary))
                .listButtonVoiceNames(isOnList: isOnList)
                .sheetZoomSource(Self.listZoomId(meal), cornerRadius: TicketShape().radius)
                .padding(.top, Space.lg)
                .rise(isActive, order: 4)
            }
            .padding(.horizontal, Space.xl)
            .padding(.bottom, Space.lg)
            .background(alignment: .bottom) {
                // Shade that grows with the words, so large text never lands on bright food.
                LinearGradient(
                    stops: [
                        .init(color: Color.mimiSurfaceInverse.opacity(0), location: 0),
                        .init(color: Color.mimiSurfaceInverse.opacity(0.75), location: 0.3),
                        .init(color: Color.mimiSurfaceInverse.opacity(0.92), location: 1),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .padding(.top, -90)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
        }
        .accessibilityElement(children: .contain)
    }

    /// The dish, edge to edge. It moves a little slower than the page as you swipe.
    private var photo: some View {
        let still = reduceMotion
        return MealPhotoView(meal: meal, monogramSize: 96)
            .scaleEffect(still ? 1 : 1.1)
            // The photo moves a little slower than the page as you swipe: depth.
            .scrollTransition(.interactive, axis: .vertical) { content, phase in
                content.offset(y: still ? 0 : phase.value * 90)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipped()
            .overlay {
                // Only as much shade as the words need; the food gets the rest.
                LinearGradient(
                    stops: [
                        .init(color: Color.mimiSurfaceInverse.opacity(0), location: 0.38),
                        .init(color: Color.mimiSurfaceInverse.opacity(0.7), location: 0.56),
                        .init(color: Color.mimiSurfaceInverse.opacity(0.92), location: 0.72),
                        .init(color: Color.mimiSurfaceInverse.opacity(0.97), location: 1),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .contentShape(Rectangle())
    }

    /// Where the list grows from on this page: its main button.
    static func listZoomId(_ meal: Meal) -> String { "list-pick-\(meal.id)" }

    private var info: some View {
        VStack(alignment: .leading, spacing: Space.sm) {
            // One number on the page: what the dish costs a serving.
            Button(action: onOpen) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(Format.money(meal.priceCentsPerServing))
                        .font(MimiFont.sans(54, .bold, relativeTo: .largeTitle))
                        // Already poster-sized; growing it further pushes the page up under the
                        // title at the largest text sizes. The words beside it still scale.
                        .dynamicTypeSize(...DynamicTypeSize.xLarge)
                        .foregroundStyle(Color.mimiHighlight)
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .shadow(color: .black.opacity(0.45), radius: 12, y: 2)
                    Text("a serving")
                        .font(MimiFont.sans(17, .medium, relativeTo: .headline))
                        .foregroundStyle(Color.mimiOnDark.opacity(0.8))
                }
            }
            .buttonStyle(.plain)
            // VoiceOver hears the price with the name, as one "opens the dish" button, not two.
            .accessibilityHidden(true)
            .rise(isActive, order: 0)

            Button(action: onOpen) {
                Text(meal.name)
                    .font(MimiFont.serif(32, relativeTo: .title))
                    .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                    .foregroundStyle(Color.mimiOnDark)
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)
                    .minimumScaleFactor(0.75)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(meal.name), \(Format.money(meal.priceCentsPerServing)) a serving")
            .accessibilityAddTraits(.isHeader)
            .accessibilityHint("Opens the dish")
            .accessibilityInputLabels([meal.name])
            .rise(isActive, order: 1)

            VStack(alignment: .leading, spacing: 2) {
                Text("\(Format.number(meal.proteinG))g protein · \(meal.timeMinutes) min")
                    .font(MimiFont.sans(15, .medium, relativeTo: .subheadline))
                    .foregroundStyle(Color.mimiOnDark.opacity(0.9))
                // What the list comes to, in the same breath as the price a serving, so the
                // store total is never a surprise. Then where the prices come from; tapping
                // either says how.
                PriceSourcesButton(summary: priceSourceLabel(meal.ingredients)) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(appState.storeLine(for: meal))
                            .font(MimiFont.sans(15, relativeTo: .subheadline))
                            .foregroundStyle(Color.mimiOnDark.opacity(0.9))
                            .fixedSize(horizontal: false, vertical: true)
                        priceSourceText(priceSourceLine(meals: [meal]))
                            .font(MimiFont.sans(13, .medium, relativeTo: .footnote))
                            .foregroundStyle(Color.mimiOnDark.opacity(0.78))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(.top, Space.xs)
            }
            .rise(isActive, order: 2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

}
