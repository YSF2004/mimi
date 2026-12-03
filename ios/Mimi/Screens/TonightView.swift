import SwiftUI
import MimiCore

/// Home: tonight's swap. Reads top to bottom as payoff → the trade → the goal → the proof
/// (the receipt), with the one decision pinned at the bottom.
/// Screen and shared image both come from `buildReceipt`.
struct TonightView: View {
    @Environment(AppState.self) private var appState

    @State private var index = 0
    @State private var shareImage: Image?

    private var dateLabel: String {
        Date.now.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day(.twoDigits)).uppercased()
    }

    var body: some View {
        let pairs = swapPairs(Fixtures.meals, goal: appState.goal)

        Group {
            if pairs.isEmpty {
                EmptyStateView(title: "No swaps tonight", message: "Every meal is already its best version.")
            } else {
                content(pairs[index % pairs.count], position: index % pairs.count + 1, of: pairs.count)
            }
        }
        // A new goal reorders the swaps, so start again from the featured meal.
        .onChange(of: appState.goal) { index = 0 }
        .background(Color.mimiSurfaceInverse.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .toolbarBackground(Color.mimiSurface, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
    }

    private func content(_ pair: SwapPair, position: Int, of count: Int) -> some View {
        let receipt = buildReceipt(original: pair.original, swap: pair.swap, dateLabel: dateLabel)
        let headline = swapHeadline(original: pair.original, swap: pair.swap, goal: appState.goal)
        let pairId = "\(pair.original.id)-\(pair.swap.id)"

        return ScrollView {
            VStack(alignment: .leading, spacing: Space.xxl) {
                topBar
                hero(headline)
                SwapStage(original: pair.original, swap: pair.swap)
                    .id(pairId)
                    .transition(.asymmetric(
                        insertion: .move(edge: .trailing).combined(with: .opacity),
                        removal: .move(edge: .leading).combined(with: .opacity)
                    ))
                goalSection
                VStack(spacing: Space.lg) {
                    ReceiptCard(receipt: receipt)
                    secondaryActions(pair, receipt: receipt)
                }
            }
            .padding(.horizontal, Space.xl)
            .padding(.top, Space.sm)
            .padding(.bottom, Space.xl)
        }
        .scrollIndicators(.hidden)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            decisionBar(pair, position: position, of: count)
        }
        // Keyed on both meals: a new goal can change the swap while the original stays.
        .task(id: pairId) { renderShareImage(pair, receipt: receipt) }
    }

    // MARK: Sections

    private var topBar: some View {
        HStack {
            Logo(size: 24, tone: .dark)
            Spacer()
            Text(dateLabel)
                .mimiText(.receiptCaps)
                .foregroundStyle(Color.mimiOnDark.opacity(0.6))
        }
    }

    /// The payoff, biggest thing on the page: "Save $1.45 / and keep 94% of the protein."
    private func hero(_ headline: SwapHeadline) -> some View {
        VStack(alignment: .leading, spacing: Space.sm) {
            Text("Tonight’s swap")
                .mimiText(.eyebrow)
                .foregroundStyle(Color.mimiHighlight)
            (Text("Save ") + Text(headline.savings).foregroundColor(.mimiHighlight))
                .font(.custom("Fraunces-SemiBold", size: 52, relativeTo: .largeTitle))
                .tracking(-1.2)
                .foregroundStyle(Color.mimiOnDark)
                .contentTransition(.numericText())
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(headline.detail)
                .font(.custom("Fraunces-SemiBold", size: 22, relativeTo: .title2))
                .foregroundStyle(Color.mimiOnDark.opacity(0.78))
                .fixedSize(horizontal: false, vertical: true)
                .contentTransition(.opacity)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
        .animation(.snappy, value: headline)
    }

    private var goalSection: some View {
        @Bindable var appState = appState
        return VStack(alignment: .leading, spacing: Space.sm) {
            Text("Optimize for")
                .mimiText(.eyebrow)
                .foregroundStyle(Color.mimiOnDark.opacity(0.6))
            GoalPicker(goal: $appState.goal, tone: .dark)
            Text(appState.goal.swapRule)
                .mimiText(.bodySmall)
                .foregroundStyle(Color.mimiOnDark.opacity(0.6))
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// Lower-stakes actions, kept small under the receipt.
    private func secondaryActions(_ pair: SwapPair, receipt: Receipt) -> some View {
        HStack(spacing: Space.sm) {
            Button {
                appState.choose(pair.original.id, comparedTo: pair.original.id)
            } label: {
                Label("Keep original", systemImage: "arrow.uturn.backward")
            }
            .buttonStyle(TonightButtonStyle(kind: .chip))

            if let shareImage {
                ShareLink(
                    item: shareImage,
                    subject: Text("Tonight’s swap"),
                    message: Text(receipt.shareText),
                    preview: SharePreview("Tonight’s swap", image: shareImage)
                ) {
                    Label("Share", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(TonightButtonStyle(kind: .chip))
            } else {
                // Same footprint while the image renders, so the row doesn't jump.
                Label("Share", systemImage: "square.and.arrow.up")
                    .modifier(TonightButtonStyle.ChipLook())
                    .opacity(0.4)
                    .accessibilityHidden(true)
            }

            NavigationLink(value: CompareRoute(originalId: pair.original.id)) {
                Label("Compare", systemImage: "chart.bar.xaxis")
            }
            .buttonStyle(TonightButtonStyle(kind: .chip))
        }
        .labelStyle(.titleAndIcon)
    }

    /// The one decision, always in reach: take the swap, or see another.
    private func decisionBar(_ pair: SwapPair, position: Int, of count: Int) -> some View {
        HStack(spacing: Space.md) {
            Button("Swap it · build my list") {
                appState.choose(pair.swap.id, comparedTo: pair.original.id)
            }
            .buttonStyle(TonightButtonStyle(kind: .primary))

            Button {
                withAnimation(.snappy) { index += 1 }
            } label: {
                VStack(spacing: 0) {
                    Image(systemName: "shuffle")
                        .font(.system(size: 16, weight: .semibold))
                    Text("\(position)/\(count)")
                        .font(.custom("IBMPlexMono-SemiBold", size: 10, relativeTo: .caption2))
                        .monospacedDigit()
                }
                .foregroundStyle(Color.mimiOnDark)
                .frame(width: 56, height: 56)
                .background(Color.mimiOnDark.opacity(0.12), in: Circle())
                .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Another swap")
            .accessibilityValue("\(position) of \(count)")
        }
        .padding(.horizontal, Space.xl)
        .padding(.top, Space.lg)
        .padding(.bottom, Space.md)
        // A short fade, then solid: a long one smears grey across the receipt paper.
        .background(
            VStack(spacing: 0) {
                LinearGradient(
                    colors: [Color.mimiSurfaceInverse.opacity(0), Color.mimiSurfaceInverse],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: Space.lg)
                Color.mimiSurfaceInverse
            }
        )
    }

    @MainActor
    private func renderShareImage(_ pair: SwapPair, receipt: Receipt) {
        let renderer = ImageRenderer(content: ReceiptPoster(pair: pair, receipt: receipt))
        renderer.scale = ReceiptPoster.renderScale
        if let image = renderer.uiImage {
            shareImage = Image(uiImage: image)
        }
    }
}

/// The trade, as a picture: the craving small and faded, the swap large and ringed,
/// each with its name and price.
private struct SwapStage: View {
    let original: Meal
    let swap: Meal

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            side(meal: original, label: "Craving", photoSize: 76, isSwap: false)
            Image(systemName: "arrow.right")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(Color.mimiHighlight)
                .frame(width: 40, height: 108)
                .accessibilityHidden(true)
            side(meal: swap, label: "Swap", photoSize: 108, isSwap: true)
        }
        .padding(Space.lg)
        .frame(maxWidth: .infinity)
        .background(Color.mimiOnDark.opacity(0.06), in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                .strokeBorder(Color.mimiOnDark.opacity(0.08))
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            "Swap \(original.name), \(Format.money(original.priceCentsPerServing)), "
                + "for \(swap.name), \(Format.money(swap.priceCentsPerServing))"
        )
    }

    private func side(meal: Meal, label: String, photoSize: CGFloat, isSwap: Bool) -> some View {
        VStack(spacing: Space.sm) {
            MealPhotoView(meal: meal, monogramSize: photoSize * 0.38)
                .frame(width: photoSize, height: photoSize)
                .clipShape(Circle())
                .padding(isSwap ? 4 : 0)
                .overlay {
                    if isSwap { Circle().strokeBorder(Color.mimiHighlight, lineWidth: 3) }
                }
                .saturation(isSwap ? 1 : 0.5)
                .opacity(isSwap ? 1 : 0.65)
                .frame(height: 116, alignment: .center)
            Text(label)
                .mimiText(.eyebrow)
                .foregroundStyle(isSwap ? Color.mimiHighlight : Color.mimiOnDark.opacity(0.5))
            Text(meal.name)
                .mimiText(.label)
                .foregroundStyle(Color.mimiOnDark.opacity(isSwap ? 1 : 0.65))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
            Text(Format.money(meal.priceCentsPerServing))
                .mimiText(.receipt)
                .strikethrough(!isSwap)
                .foregroundStyle(Color.mimiOnDark.opacity(isSwap ? 0.9 : 0.5))
        }
        .frame(maxWidth: .infinity)
    }
}

/// Buttons on the dark Tonight screen: the apricot primary, and small chips for the rest.
private struct TonightButtonStyle: ButtonStyle {
    enum Kind { case primary, chip }
    let kind: Kind

    func makeBody(configuration: Configuration) -> some View {
        Group {
            switch kind {
            case .primary:
                configuration.label
                    .mimiText(.label)
                    .foregroundStyle(Color.mimiInk)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .padding(.horizontal, Space.lg)
                    .background(Color.mimiHighlight, in: Capsule())
                    .contentShape(Capsule())
            case .chip:
                configuration.label.modifier(ChipLook())
            }
        }
        .opacity(configuration.isPressed ? 0.8 : 1)
        .scaleEffect(configuration.isPressed ? 0.98 : 1)
    }

    /// Shared by the chip buttons and the Share placeholder.
    struct ChipLook: ViewModifier {
        func body(content: Content) -> some View {
            content
                .font(.custom("Inter-SemiBold", size: 13, relativeTo: .footnote))
                .foregroundStyle(Color.mimiOnDark.opacity(0.85))
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .frame(maxWidth: .infinity, minHeight: 44)
                .padding(.horizontal, Space.sm)
                .background(Color.mimiOnDark.opacity(0.08), in: Capsule())
                .contentShape(Capsule())
        }
    }
}
