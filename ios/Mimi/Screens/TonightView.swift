import SwiftUI
import MimiCore

/// Home: tonight's swap, printed as a receipt. Screen and shared image both come from `buildReceipt`.
struct TonightView: View {
    @Environment(AppState.self) private var appState

    @State private var index = 0
    @State private var shareImage: Image?

    private var pairs: [SwapPair] { swapPairs(appState.meals, preferences: appState.effectivePreferences) }

    private var dateLabel: String {
        Date.now.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day(.twoDigits)).uppercased()
    }

    var body: some View {
        Group {
            if pairs.isEmpty {
                EmptyStateView(title: "No swaps tonight", message: "Every meal is already its best version.")
            } else {
                content(pairs[index % pairs.count])
            }
        }
        .background(Color.mimiSurfaceInverse.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .toolbarBackground(Color.mimiSurface, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
        .sensoryFeedback(.success, trigger: appState.ledger.entries.count)
        .sensoryFeedback(.selection, trigger: index)
    }

    private func content(_ pair: SwapPair) -> some View {
        let receipt = buildReceipt(original: pair.original, swap: pair.swap, dateLabel: dateLabel)

        return ScrollView {
            VStack(alignment: .leading, spacing: Space.xl) {
                HStack {
                    Logo(size: 28, tone: .dark)
                    Spacer()
                    Text(dateLabel)
                        .mimiText(.receiptCaps)
                        .foregroundStyle(Color.mimiOnDark.opacity(0.7))
                    Button {
                        appState.showPreferences = true
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 17, weight: .medium))
                            .foregroundStyle(Color.mimiOnDark)
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("Goal and foods to skip")
                }

                VStack(alignment: .leading, spacing: Space.xs) {
                    Text("Tonight’s swap.")
                        .mimiText(.display)
                        .foregroundStyle(Color.mimiOnDark)
                        .accessibilityAddTraits(.isHeader)
                    Text("Craving \(pair.original.craving.phrase)? Here’s a smarter version.")
                        .mimiText(.body)
                        .foregroundStyle(Color.mimiOnDark.opacity(0.75))
                }

                let summary = appState.ledger.summary(today: .now)
                if summary.swapCount > 0 {
                    LedgerStrip(summary: summary)
                }

                SwapPhotos(original: pair.original, swap: pair.swap)
                    .frame(maxWidth: .infinity)

                ReceiptCard(receipt: receipt, footnote: "Swap \(index % pairs.count + 1) of \(pairs.count)")
                    .id(pair.original.id)
                    .transition(.move(edge: .top).combined(with: .opacity))

                actions(pair, receipt: receipt)
            }
            .padding(.horizontal, Space.xl)
            .padding(.top, Space.sm)
            .padding(.bottom, Space.xxl)
        }
        .task(id: "\(pair.original.id)-\(pair.swap.id)-\(appState.pricesVersion)") { renderShareImage(pair, receipt: receipt) }
    }

    private func actions(_ pair: SwapPair, receipt: Receipt) -> some View {
        VStack(spacing: Space.md) {
            Button("Swap it · build my list") {
                appState.recordSwap(original: pair.original, swap: pair.swap)
                appState.choose(pair.swap.id, comparedTo: pair.original.id)
            }
            .buttonStyle(TonightButtonStyle(kind: .primary))

            HStack(spacing: Space.md) {
                Button("Keep original") {
                    appState.choose(pair.original.id, comparedTo: pair.original.id)
                }
                .buttonStyle(TonightButtonStyle(kind: .outline))

                Button("Another swap") {
                    withAnimation(.easeOut(duration: 0.28)) { index += 1 }
                }
                .buttonStyle(TonightButtonStyle(kind: .outline))
            }

            if let shareImage {
                ShareLink(
                    item: shareImage,
                    subject: Text("Tonight’s swap"),
                    message: Text(receipt.shareText),
                    preview: SharePreview("Tonight’s swap", image: shareImage)
                ) {
                    Label("Share this receipt", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(TonightButtonStyle(kind: .subtle))
            }

            NavigationLink(value: CompareRoute(originalId: pair.original.id)) {
                Text("See the full comparison")
                    .mimiText(.label)
                    .underline()
                    .foregroundStyle(Color.mimiOnDark.opacity(0.8))
                    .frame(minHeight: 44)
            }
            .buttonStyle(.plain)
        }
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

/// Buttons on the dark Tonight screen: apricot primary, outlined, and a subtle filled one.
struct TonightButtonStyle: ButtonStyle {
    enum Kind { case primary, outline, subtle }
    let kind: Kind

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .mimiText(.label)
            .foregroundStyle(kind == .primary ? Color.mimiInk : Color.mimiOnDark)
            .frame(maxWidth: .infinity, minHeight: kind == .primary ? 52 : 48)
            .padding(.horizontal, Space.lg)
            .background(background, in: Capsule())
            .overlay(Capsule().strokeBorder(kind == .outline ? Color.mimiOnDark.opacity(0.3) : Color.clear))
            .opacity(configuration.isPressed ? 0.85 : 1)
            .contentShape(Capsule())
    }

    private var background: Color {
        switch kind {
        case .primary: return .mimiHighlight
        case .outline: return .clear
        case .subtle: return Color.mimiOnDark.opacity(0.1)
        }
    }
}

/// "Saved so far" running total, swap count and streak, from the person's own swaps.
private struct LedgerStrip: View {
    let summary: LedgerSummary

    var body: some View {
        VStack(alignment: .leading, spacing: Space.sm) {
            HStack(spacing: 0) {
                stat(Format.money(summary.totalSavedCents), "saved so far", tint: .mimiHighlight)
                stat("\(summary.swapCount)", summary.swapCount == 1 ? "swap" : "swaps", tint: .mimiOnDark)
                stat("\(summary.streakDays)", "night streak", tint: .mimiOnDark)
            }
            Text("Estimated from US average and sample prices")
                .mimiText(.receipt)
                .foregroundStyle(Color.mimiOnDark.opacity(0.6))
        }
        .padding(Space.lg)
        .background(Color.mimiOnDark.opacity(0.08), in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .animation(.snappy, value: summary)
        .accessibilityElement(children: .combine)
    }

    private func stat(_ value: String, _ label: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .mimiText(.data)
                .foregroundStyle(tint)
                .contentTransition(.numericText())
            Text(label)
                .mimiText(.receiptCaps)
                .foregroundStyle(Color.mimiOnDark.opacity(0.7))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
