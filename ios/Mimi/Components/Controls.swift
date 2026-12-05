import SwiftUI
import MimiCore

/// Card/Meal content: a tall photo tile in the feed's style, with the price, name, protein and
/// time set on the photo itself. Callers wrap it in a NavigationLink.
struct MealCardContent: View {
    let meal: Meal
    /// A small yolk badge on the photo, e.g. "SMART PICK".
    var badge: String?
    /// How much of the meal is already at home, e.g. "4/6".
    var atHome: String?

    var body: some View {
        MealPhotoView(meal: meal)
            .aspectRatio(3 / 4, contentMode: .fit)
            .frame(maxWidth: .infinity)
            .overlay {
                LinearGradient(
                    stops: [
                        .init(color: Color.mimiSurfaceInverse.opacity(0), location: 0.4),
                        .init(color: Color.mimiSurfaceInverse.opacity(0.88), location: 1),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .overlay(alignment: .bottomLeading) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(Format.money(meal.priceCentsPerServing))
                            .font(.custom("IBMPlexMono-SemiBold", size: 13, relativeTo: .footnote))
                            .monospacedDigit()
                            .foregroundStyle(Color.mimiSurfaceInverse)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(Color.mimiPaper, in: Capsule())
                        if let atHome {
                            Label { Text(atHome) } icon: { MiIcon(.pantryFill, size: 12, relativeTo: .caption2) }
                                .font(.custom("BricolageGrotesque-SemiBold", size: 11, relativeTo: .caption2))
                                .foregroundStyle(Color.mimiOnDark)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(Color.mimiAccentFill, in: Capsule())
                                .accessibilityLabel("\(atHome) ingredients already at home")
                        }
                    }
                    Text(meal.name)
                        .font(.custom(MimiFont.chunky, size: 19, relativeTo: .headline))
                        .foregroundStyle(Color.mimiOnDark)
                        .lineLimit(3)
                        .minimumScaleFactor(0.8)
                    Text("\(Format.number(meal.proteinG))g protein · \(meal.timeMinutes) min")
                        .font(.custom("BricolageGrotesque-Medium", size: 12, relativeTo: .caption))
                        .foregroundStyle(Color.mimiOnDark.opacity(0.8))
                        .lineLimit(1)
                }
                .padding(10)
                // The words sit on a fixed-size photo: past xxxLarge the name gets cut off. The meal
                // page and VoiceOver carry the full details at any size.
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            }
            .overlay(alignment: .topLeading) {
                if let badge {
                    Text(badge)
                        .font(.custom("IBMPlexMono-SemiBold", size: 11, relativeTo: .caption2))
                        .tracking(0.6)
                        .foregroundStyle(Color.mimiSurfaceInverse)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Color.mimiHighlight, in: Capsule())
                        .padding(10)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .modifier(MealZoomSource(mealId: meal.id))
            .contentShape(Rectangle())
            .accessibilityElement(children: .combine)
    }
}

/// Save heart laid over a meal photo: a 32pt circle inside a 44pt tap area.
struct SaveHeartButton: View {
    let mealName: String
    let isSaved: Bool
    let action: () -> Void

    var body: some View {
        Button(action: {
            if !isSaved { SoundEffects.shared.play(.pop) }
            action()
        }) {
            MiIcon(isSaved ? .heartFill : .heart, size: 17)
                .foregroundStyle(isSaved ? Color.mimiAction : Color.mimiInk)
                .pop(trigger: isSaved)
                .frame(width: 32, height: 32)
                .background(Color.mimiSurface.opacity(0.95), in: Circle())
                .cardShadow()
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(MimiPressStyle())
        .sensoryFeedback(.selection, trigger: isSaved)
        .accessibilityLabel(isSaved ? "Remove \(mealName) from saved" : "Save \(mealName)")
        .accessibilityAddTraits(isSaved ? .isSelected : [])
    }
}

/// Chip: pill filter toggle, at least 44pt tall.
struct ChipButton: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .mimiText(.label)
                .foregroundStyle(isSelected ? Color.mimiOnDark : Color.mimiInk)
                .padding(.horizontal, Space.lg)
                .frame(minHeight: 44)
                .background(isSelected ? Color.mimiActionFill : Color.mimiSurface, in: Capsule())
                .overlay(Capsule().strokeBorder(isSelected ? Color.clear : Color.mimiLine))
        }
        .buttonStyle(MimiPressStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct StatView: View {
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: 2) {
            Text(value)
                .mimiText(.data)
                .foregroundStyle(Color.mimiInk)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(label)
                .mimiText(.bodySmall)
                .foregroundStyle(Color.mimiInkMuted)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

/// Servings stepper: 44pt buttons, and one adjustable element for VoiceOver.
struct ServingsStepper: View {
    @Binding var value: Int
    var range: ClosedRange<Int> = 1...8

    var body: some View {
        HStack(spacing: Space.xs) {
            stepButton("minus", enabled: value > range.lowerBound) { value -= 1 }
            Text("\(value)")
                .mimiText(.label)
                .monospacedDigit()
                .foregroundStyle(Color.mimiInk)
                .frame(minWidth: 20)
            stepButton("plus", enabled: value < range.upperBound) { value += 1 }
        }
        .padding(.horizontal, Space.xs)
        .background(Color.mimiSurface, in: Capsule())
        .overlay(Capsule().strokeBorder(Color.mimiLine))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Servings")
        .accessibilityValue("\(value)")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: if value < range.upperBound { value += 1 }
            case .decrement: if value > range.lowerBound { value -= 1 }
            @unknown default: break
            }
        }
    }

    private func stepButton(_ symbol: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color.mimiAccent)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(MimiPressStyle())
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.3)
    }
}

/// Card/Insight: the "Mimi pick" callout, dark or mint.
struct InsightCard: View {
    enum Tone { case dark, mint }

    var tone: Tone = .dark
    var eyebrow: String? = nil
    let title: String
    var subtitle: String?
    var action: (() -> Void)?
    /// Show the chevron without an action, e.g. when a NavigationLink wraps the card.
    var showsChevron = false

    var body: some View {
        if let action {
            Button(action: action) { content(showsChevron: true) }
                .buttonStyle(MimiPressStyle())
        } else {
            content(showsChevron: showsChevron)
        }
    }

    private func content(showsChevron: Bool) -> some View {
        HStack(spacing: Space.md) {
            VStack(alignment: .leading, spacing: 2) {
                if let eyebrow {
                    Text(eyebrow)
                        .mimiText(.eyebrow)
                        .foregroundStyle(tone == .dark ? Color.mimiHighlight : Color.mimiAccent)
                }
                Text(title)
                    .mimiText(.label)
                    .foregroundStyle(tone == .dark ? Color.mimiOnDark : Color.mimiInk)
                if let subtitle {
                    Text(subtitle)
                        .mimiText(.bodySmall)
                        .foregroundStyle(tone == .dark ? Color.mimiOnDark.opacity(0.75) : Color.mimiInkMuted)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(tone == .dark ? Color.mimiOnDark.opacity(0.7) : Color.mimiInkMuted)
            }
        }
        .padding(.horizontal, Space.lg)
        .padding(.vertical, 14)
        .frame(minHeight: 44)
        .background(tone == .dark ? Color.mimiSurfaceInverse : Color.mimiSurfaceAccent,
                    in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// Row/Grocery: tap anywhere to check the item off.
struct GroceryRowView: View {
    let row: GroceryRow
    let isChecked: Bool
    let onToggle: () -> Void

    private var plan: PackPlan? { packPlan(for: row) }

    private var nameText: some View {
        Text(row.name)
            .mimiText(.body)
            .strikethrough(isChecked)
            .foregroundStyle(isChecked ? Color.mimiInkMuted : Color.mimiInk)
    }

    /// "1 block (14 oz)", or the recipe amount when Mimi doesn't know the pack.
    private var buyText: some View {
        Text(plan?.text(needed: row.quantity) ?? Format.quantity(row.quantity, unit: row.unit))
            .mimiText(.bodySmall)
            .foregroundStyle(isChecked ? Color.mimiInkMuted : Color.mimiInk)
    }

    /// "Uses 400g · Store price · median of 3"; "Your price" stays green.
    private func sourceLine(withUses: Bool) -> Text {
        let uses = plan == nil || !withUses ? Text("") : Text("Uses \(Format.quantity(row.quantity, unit: row.unit)) · ")
        if row.priceSource == .yours {
            return uses + Text("Your price").foregroundStyle(Color.mimiAccent)
        }
        let source: String
        if row.priceSource.isUSAverage {
            source = "\(row.priceSource.scopeName) avg · \(USAveragePrices.periodLabel)"
        } else if row.priceSource.isStore {
            source = "\(row.priceSource.region.map { "\($0.name) store" } ?? "Store") price · median of \(row.priceSource.storePrice?.priceCount ?? 0)"
        } else {
            source = "Sample price · \(samplePriceMonth)"
        }
        return uses + Text(source)
    }

    var body: some View {
        Button(action: onToggle) {
            HStack(spacing: Space.md) {
                Image(systemName: isChecked ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22))
                    .foregroundStyle(isChecked ? Color.mimiAccent : Color.mimiInkMuted)
                VStack(alignment: .leading, spacing: 1) {
                    // What to pick up sits beside the name; it drops under it only when it won't fit.
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            nameText.lineLimit(1)
                            buyText.lineLimit(1).fixedSize()
                        }
                        VStack(alignment: .leading, spacing: 1) {
                            nameText.lineLimit(2)
                            buyText
                        }
                    }
                    // How much the recipe uses, then where the price comes from. The source always
                    // shows; the amount drops when both won't fit on one line.
                    ViewThatFits(in: .horizontal) {
                        sourceLine(withUses: true).lineLimit(1)
                        sourceLine(withUses: false).lineLimit(2)
                    }
                    .mimiText(.bodySmall)
                    .foregroundStyle(Color.mimiInkMuted)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text(Format.money(row.priceCents))
                    .mimiText(.label)
                    .monospacedDigit()
                    .foregroundStyle(Color.mimiInk)
                    .frame(width: 60, alignment: .trailing)
            }
            .padding(.vertical, 11)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: isChecked)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isChecked ? .isSelected : [])
        .accessibilityHint(isChecked ? "Marks as not bought" : "Marks as bought")
    }
}

/// Swipe a grocery row right to check it off (or back on), or left to mark it "already at home".
/// Tapping still checks; the swipes are faster one-thumb gestures in the store and the kitchen.
struct SwipeToCheck<Content: View>: View {
    let isChecked: Bool
    let onToggle: () -> Void
    /// Left swipe: "I already have this". Nil turns the left swipe off.
    var onHome: (() -> Void)? = nil
    @ViewBuilder let content: Content

    @State private var offset: CGFloat = 0
    private let threshold: CGFloat = 72

    var body: some View {
        content
            .background(Color.mimiSurface)
            .offset(x: offset)
            .background(alignment: .leading) {
                HStack(spacing: 6) {
                    Image(systemName: isChecked ? "arrow.uturn.backward" : "checkmark")
                        .font(.system(size: 15, weight: .bold))
                        .scaleEffect(offset > threshold ? 1.2 : 1)
                    Text(isChecked ? "Undo" : "Got it")
                        .mimiText(.label)
                }
                .foregroundStyle(Color.mimiOnDark)
                .padding(.leading, Space.lg)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                .background(isChecked ? Color.mimiInkMuted : Color.mimiAccentFill)
                .opacity(offset > 4 ? 1 : 0)
                .animation(.snappy, value: offset > threshold)
                .accessibilityHidden(true)
            }
            .background(alignment: .trailing) {
                HStack(spacing: 6) {
                    Text("At home")
                        .mimiText(.label)
                    MiIcon(.pantryFill, size: 17)
                        .scaleEffect(offset < -threshold ? 1.2 : 1)
                }
                .foregroundStyle(Color.mimiOnDark)
                .padding(.trailing, Space.lg)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
                .background(Color.mimiSurfaceInverse)
                .opacity(offset < -4 ? 1 : 0)
                .animation(.snappy, value: offset < -threshold)
                .accessibilityHidden(true)
            }
            .clipShape(RoundedRectangle(cornerRadius: Radius.sm, style: .continuous))
            .simultaneousGesture(
                DragGesture(minimumDistance: 14)
                    .onChanged { value in
                        let dx = value.translation.width
                        guard dx > 0 || (dx < 0 && onHome != nil), abs(dx) > abs(value.translation.height) else { return }
                        // Follows the finger, then resists past the threshold.
                        let distance = abs(dx)
                        let banded = distance < threshold ? distance : threshold + (distance - threshold) * 0.35
                        offset = dx > 0 ? banded : -banded
                    }
                    .onEnded { _ in
                        let check = offset > threshold
                        let home = offset < -threshold
                        withAnimation(.snappy) { offset = 0 }
                        if check { onToggle() }
                        if home { onHome?() }
                    }
            )
            // A light tick when the swipe is far enough to count.
            .sensoryFeedback(.impact(weight: .light), trigger: abs(offset) > threshold) { _, armed in armed }
            .accessibilityAction(named: Text("Already at home")) { onHome?() }
    }
}

/// The receipt-style stamp shown when every item on the list is checked.
struct DoneStamp: View {
    let savedCents: Int?

    var body: some View {
        VStack(spacing: 2) {
            Text("LIST DONE")
                .font(.custom("IBMPlexMono-SemiBold", size: 22, relativeTo: .title3))
                .tracking(3)
            if let savedCents, savedCents > 0 {
                Text("Saved \(Format.money(savedCents)) today")
                    .font(.custom("IBMPlexMono-Medium", size: 13, relativeTo: .footnote))
            }
        }
        .foregroundStyle(Color.mimiAccent)
        .padding(.horizontal, Space.xl)
        .padding(.vertical, Space.md)
        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.mimiAccent, lineWidth: 3))
        .overlay(
            RoundedRectangle(cornerRadius: 5)
                .strokeBorder(Color.mimiAccent.opacity(0.45), lineWidth: 1)
                .padding(5)
        )
        .rotationEffect(.degrees(-6))
        .frame(maxWidth: .infinity)
        .padding(.vertical, Space.md)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            savedCents.map { $0 > 0 ? "List done. Saved \(Format.money($0)) today." : "List done." } ?? "List done."
        )
    }
}

/// Section header for branded lists and forms: small caps eyebrow in muted ink.
struct MimiSectionHeader: View {
    let title: String
    init(_ title: String) { self.title = title }

    var body: some View {
        Text(title.uppercased())
            .mimiText(.eyebrow)
            .foregroundStyle(Color.mimiInkMuted)
            .accessibilityAddTraits(.isHeader)
    }
}

extension View {
    /// A list or form row on Mimi's card surface with warm separators, instead of iOS gray.
    func mimiRow() -> some View {
        listRowBackground(Color.mimiSurface)
            .listRowSeparatorTint(Color.mimiLine)
    }
}

/// A label-and-value row: side by side normally, stacked once text is at an accessibility
/// size, so neither side has to break a word in half to fit.
struct AdaptiveRow<Leading: View, Trailing: View>: View {
    @ViewBuilder var leading: Leading
    @ViewBuilder var trailing: Trailing
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: Space.xs) {
                leading
                trailing
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            HStack(alignment: .firstTextBaseline) {
                leading
                Spacer(minLength: Space.sm)
                trailing
            }
        }
    }
}

/// A short confirmation that slides up from the bottom, with an optional action like Undo.
struct Toast: Equatable {
    var message: String
    var actionTitle: String?
    var id = UUID()

    static func == (a: Toast, b: Toast) -> Bool { a.id == b.id }
}

private struct ToastModifier: ViewModifier {
    @Binding var toast: Toast?
    var action: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .bottom) {
                if let toast {
                    HStack(spacing: Space.md) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(Color.mimiHighlight)
                            .accessibilityHidden(true)
                        Text(toast.message)
                            .mimiText(.label)
                            .foregroundStyle(Color.mimiOnDark)
                        Spacer(minLength: 0)
                        if let title = toast.actionTitle {
                            Button(title) {
                                action()
                                withAnimation(.snappy) { self.toast = nil }
                            }
                            .mimiText(.label)
                            .foregroundStyle(Color.mimiHighlight)
                            .frame(minHeight: 44)
                        }
                    }
                    .padding(.horizontal, Space.lg)
                    .frame(minHeight: 52)
                    .background(Color.mimiSurfaceInverse, in: Capsule())
                    .shadow(color: Color.mimiSurfaceInverse.opacity(0.25), radius: 14, x: 0, y: 8)
                    .padding(.horizontal, Space.lg)
                    .padding(.bottom, Space.md)
                    .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                    .accessibilityElement(children: .contain)
                    .task(id: toast.id) {
                        UIAccessibility.post(notification: .announcement, argument: toast.message)
                        try? await Task.sleep(for: .seconds(toast.actionTitle == nil ? 2.5 : 6))
                        withAnimation(.snappy) { self.toast = nil }
                    }
                }
            }
    }
}

extension View {
    /// Shows `toast` over the bottom of the screen, then hides it; `action` runs its button.
    func toast(_ toast: Binding<Toast?>, action: @escaping () -> Void = {}) -> some View {
        modifier(ToastModifier(toast: toast, action: action))
    }
}

/// Mimi's segmented switch: tomato pill on cream, in Mimi's type, so it grows with the
/// person's text size (UIKit's segmented control doesn't) and each option reads as a button.
struct MimiSegmented<Value: Hashable>: View {
    @Binding var selection: Value
    let options: [(value: Value, title: String)]
    /// The selected pill. Espresso on the List tab's colored headers, where tomato would vanish.
    var pillColor: Color = .mimiActionFill
    @Namespace private var pill

    var body: some View {
        HStack(spacing: 4) {
            ForEach(options.indices, id: \.self) { index in
                let option = options[index]
                let selected = option.value == selection
                Button {
                    withAnimation(.snappy) { selection = option.value }
                } label: {
                    Text(option.title)
                        .mimiText(.label)
                        .foregroundStyle(selected ? Color.mimiOnDark : Color.mimiInk)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity, minHeight: 36)
                        .padding(.horizontal, Space.sm)
                        .background {
                            if selected {
                                Capsule()
                                    .fill(pillColor)
                                    .matchedGeometryEffect(id: "pill", in: pill)
                            }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
            }
        }
        .padding(4)
        .background(Color.mimiSurface, in: Capsule())
        .overlay(Capsule().strokeBorder(Color.mimiLine))
    }
}

/// Mimi's own icons, drawn for the app (see Assets.xcassets/mi-*). Apple's symbols stay for
/// universal controls: back, close, share, search, checkmarks.
enum MimiIcon: String {
    case pantry = "mi-pantry", pantryFill = "mi-pantry-fill"
    case weekAdd = "mi-week-add", weekAdded = "mi-week-added"
    case cook = "mi-cook", cookFill = "mi-cook-fill"
    case takeout = "mi-takeout", tag = "mi-tag"
    case heart = "mi-heart", heartFill = "mi-heart-fill"
    case timer = "mi-timer", flame = "mi-flame"
}

/// One of Mimi's icons at `size` points, growing with the person's text size like a symbol.
struct MiIcon: View {
    let icon: MimiIcon
    @ScaledMetric private var size: CGFloat

    init(_ icon: MimiIcon, size: CGFloat = 18, relativeTo style: Font.TextStyle = .body) {
        self.icon = icon
        _size = ScaledMetric(wrappedValue: size, relativeTo: style)
    }

    var body: some View {
        Image(icon.rawValue)
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

extension View {
    /// A quick spring "pop" whenever `trigger` changes, for saved hearts and ticks.
    func pop<T: Equatable>(trigger: T) -> some View {
        keyframeAnimator(initialValue: 1.0, trigger: trigger) { view, scale in
            view.scaleEffect(scale)
        } keyframes: { _ in
            SpringKeyframe(1.18, duration: 0.12, spring: .snappy)
            SpringKeyframe(1.0, duration: 0.24, spring: .smooth)
        }
    }
}
