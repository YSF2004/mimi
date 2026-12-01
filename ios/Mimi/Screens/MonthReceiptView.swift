import SwiftUI
import MimiCore

/// The month's swaps as a receipt, with a share button that sends it as an image.
struct MonthReceiptView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    @State private var shareImage: Image?

    var body: some View {
        let receipt = appState.monthReceiptNow()

        ScrollView {
            VStack(spacing: Space.xl) {
                MonthReceiptCard(receipt: receipt, maxLines: nil, takeoutCents: appState.takeoutCents)
                    .padding(.top, Space.lg)

                if receipt.swapCount > 0, let shareImage {
                    ShareLink(
                        item: shareImage,
                        subject: Text("My month with mimi"),
                        message: Text(shareMessage(receipt)),
                        preview: SharePreview("My month with mimi", image: shareImage)
                    ) {
                        Label("Share my month", systemImage: "square.and.arrow.up")
                    }
                    .buttonStyle(TonightButtonStyle(kind: .primary))
                }
            }
            .padding(.horizontal, Space.xl)
            .padding(.bottom, Space.xxl)
        }
        .background(Color.mimiSurfaceInverse.ignoresSafeArea())
        .navigationTitle(receipt.monthLabel)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") { dismiss() }
                    .foregroundStyle(Color.mimiOnDark)
            }
        }
        .task { render(receipt) }
    }

    private func shareMessage(_ receipt: MonthReceipt) -> String {
        "\(receipt.monthLabel) with mimi: \(receipt.swapCount) swap\(receipt.swapCount == 1 ? "" : "s"), "
            + "\(Format.money(receipt.totalSavedCents)) saved, \(receipt.averageProteinKeptPct)% of the protein kept on average. "
            + "Estimated from US average and sample prices."
    }

    @MainActor
    private func render(_ receipt: MonthReceipt) {
        let renderer = ImageRenderer(content: MonthPoster(receipt: receipt, takeoutCents: appState.takeoutCents))
        renderer.scale = ReceiptPoster.renderScale
        if let image = renderer.uiImage { shareImage = Image(uiImage: image) }
    }
}

/// The month on paper: each swap, then the totals. `maxLines` trims long months for the poster.
struct MonthReceiptCard: View {
    let receipt: MonthReceipt
    var maxLines: Int?
    /// The person's usual takeout price, if they've set one, for a "vs takeout" line.
    var takeoutCents: Int?

    var body: some View {
        let shown = maxLines.map { Array(receipt.lines.suffix($0)) } ?? receipt.lines
        let hidden = receipt.lines.count - shown.count

        VStack(spacing: 0) {
            Text("MIMI · MY MONTH")
                .mimiText(.receiptCaps)
                .foregroundStyle(Color.mimiInk)
            Text(receipt.monthLabel)
                .mimiText(.receipt)
                .foregroundStyle(Color.mimiInkMuted)
                .padding(.top, 2)

            ReceiptRule()

            if receipt.lines.isEmpty {
                VStack(spacing: Space.sm) {
                    TomatoMark(size: 48)
                    Text("No swaps yet this month. Make tonight’s swap to start your receipt.")
                        .mimiText(.receipt)
                        .foregroundStyle(Color.mimiInkMuted)
                        .multilineTextAlignment(.center)
                }
                .padding(.vertical, Space.md)
            } else {
                if hidden > 0 {
                    Text("+ \(hidden) earlier swap\(hidden == 1 ? "" : "s")")
                        .mimiText(.receipt)
                        .foregroundStyle(Color.mimiInkMuted)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.bottom, Space.xs)
                }
                ForEach(Array(shown.enumerated()), id: \.offset) { _, line in
                    HStack(alignment: .firstTextBaseline, spacing: Space.sm) {
                        Text(line.date.formatted(.dateTime.month(.abbreviated).day(.twoDigits)).uppercased())
                            .mimiText(.receiptCaps)
                            .foregroundStyle(Color.mimiInkMuted)
                            .frame(width: 56, alignment: .leading)
                        Text(line.swap.name)
                            .mimiText(.receipt)
                            .foregroundStyle(Color.mimiInk)
                            .lineLimit(1)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text(Format.money(line.savedCents))
                            .mimiText(.receipt)
                            .foregroundStyle(Color.mimiSavings)
                    }
                    .padding(.vertical, 3)
                    .accessibilityElement(children: .combine)
                }

                ReceiptRule()
                totalRow("SWAPS", "\(receipt.swapCount)")
                totalRow("PROTEIN KEPT", "\(receipt.averageProteinKeptPct)% avg")
                if let takeoutCents {
                    let vsTakeout = receipt.lines.reduce(0) { $0 + max(0, takeoutCents - $1.swap.priceCentsPerServing) }
                    if vsTakeout > 0 {
                        totalRow("VS TAKEOUT", "\(Format.money(vsTakeout)) less")
                    }
                }

                ReceiptRule(double: true)
                HStack(alignment: .firstTextBaseline) {
                    Text("You saved")
                        .mimiText(.receiptCaps)
                        .foregroundStyle(Color.mimiInk)
                    Spacer()
                    Text(Format.money(receipt.totalSavedCents))
                        .font(.custom("IBMPlexMono-SemiBold", size: 34, relativeTo: .largeTitle))
                        .tracking(-0.7)
                        .foregroundStyle(Color.mimiSavings)
                }
                .accessibilityElement(children: .combine)
                ReceiptRule()
                Text(takeoutCents == nil
                     ? "Estimated from US average and sample prices."
                     : "Estimated from US average and sample prices. Takeout is your own estimate.")
                    .mimiText(.receipt)
                    .foregroundStyle(Color.mimiInkMuted)
            }
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, Space.xl)
        .padding(.top, Space.xl)
        .padding(.bottom, Space.xxxl)
        .background(Color.mimiPaper, in: TornPaperShape())
        .overlay {
            ThermalGrain()
                .clipShape(TornPaperShape())
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .environment(\.colorScheme, .light)
    }

    private func totalRow(_ label: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label)
                .mimiText(.receiptCaps)
                .foregroundStyle(Color.mimiInkMuted)
            Spacer()
            Text(value)
                .mimiText(.receipt)
                .foregroundStyle(Color.mimiInk)
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }
}

/// The shareable image: the month receipt on Mimi's night background, same size as the
/// Tonight poster (1080 × 1350 when rendered).
struct MonthPoster: View {
    let receipt: MonthReceipt
    var takeoutCents: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: Space.md) {
            Logo(size: 26, tone: .dark)
            Text("My month with mimi")
                .font(.custom(MimiFont.chunky, size: 28))
                .foregroundStyle(Color.mimiOnDark)
            MonthReceiptCard(receipt: receipt, maxLines: 6, takeoutCents: takeoutCents)
            Spacer(minLength: 0)
            HStack {
                TomatoMark(size: 22)
                Text("Same craving, smarter price")
                    .mimiText(.receipt)
                    .foregroundStyle(Color.mimiOnDark.opacity(0.75))
            }
            .frame(maxWidth: .infinity)
        }
        .padding(Space.xxl)
        .frame(width: ReceiptPoster.size.width, height: ReceiptPoster.size.height)
        .background(Color.mimiSurfaceInverse)
        .environment(\.colorScheme, .light)
    }
}
