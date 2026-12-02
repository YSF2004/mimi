import SwiftUI
import MimiCore

/// Both meals itemized on one receipt. Tapping a meal's column header selects it; a yolk
/// "highlighter" band follows the selection.
struct ScoreboardCard: View {
    let original: Meal
    let swap: Meal
    let comparison: MealComparison
    @Binding var selected: CompareSide

    private var rows: [ScoreRow] { scoreboardRows(original, swap) }

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text("ITEMIZED")
                    .mimiText(.receiptCaps)
                    .foregroundStyle(Color.mimiInk)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Text("Per serving")
                    .mimiText(.receipt)
                    .foregroundStyle(Color.mimiInkMuted)
            }
            .padding(.horizontal, Space.lg)
            .padding(.top, Space.lg)
            .padding(.bottom, 10)

            table
                .padding(.horizontal, Space.sm)

            legend
                .padding(.horizontal, Space.sm)

            ReceiptRule(double: true)
                .padding(.horizontal, Space.sm)
            verdict
        }
        .padding(.bottom, Space.lg)
        .background(Color.mimiPaper, in: TornPaperShape())
        .overlay {
            ThermalGrain()
                .clipShape(TornPaperShape())
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .cardShadow()
        // Paper is paper in dark mode too.
        .environment(\.colorScheme, .light)
    }

    // MARK: Table

    private var table: some View {
        Grid(horizontalSpacing: 0, verticalSpacing: 0) {
            GridRow(alignment: .bottom) {
                headerLabel("Item", alignment: .leading)
                header(for: .original, meal: original, who: "Original")
                header(for: .swap, meal: swap, who: "Swap")
                headerLabel("Trade", alignment: .trailing)
            }

            ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                GridRow {
                    labelCell(row, isFirst: index == 0)
                    valueCell(row, side: .original, isFirst: index == 0, isLast: index == rows.count - 1)
                    valueCell(row, side: .swap, isFirst: index == 0, isLast: index == rows.count - 1)
                    deltaCell(row, isFirst: index == 0)
                }
            }
        }
    }

    private func band(_ side: CompareSide, top: Bool = false, bottom: Bool = false) -> some View {
        UnevenRoundedRectangle(
            topLeadingRadius: top ? 14 : 0,
            bottomLeadingRadius: bottom ? 14 : 0,
            bottomTrailingRadius: bottom ? 14 : 0,
            topTrailingRadius: top ? 14 : 0,
            style: .continuous
        )
        .fill(selected == side ? Color.mimiHighlight.opacity(0.22) : Color.clear)
    }

    private func headerLabel(_ text: String, alignment: Alignment) -> some View {
        Text(text)
            .mimiText(.eyebrow)
            .foregroundStyle(Color.mimiInkMuted)
            .padding(.horizontal, 6)
            .padding(.bottom, 10)
            .gridColumnAlignment(alignment == .trailing ? .trailing : .leading)
    }

    private func header(for side: CompareSide, meal: Meal, who: String) -> some View {
        let isSelected = selected == side
        return Button {
            selected = side
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                MealPhotoView(meal: meal, monogramSize: 22)
                    .frame(width: 44, height: 44)
                    .clipShape(RoundedRectangle(cornerRadius: Radius.sm, style: .continuous))
                    .padding(side == .swap ? 3 : 0)
                    .overlay {
                        if side == .swap {
                            RoundedRectangle(cornerRadius: Radius.sm + 3, style: .continuous)
                                .strokeBorder(Color.mimiAccent, lineWidth: 2)
                        }
                    }
                    .overlay(alignment: .bottomTrailing) {
                        if isSelected {
                            Image(systemName: "checkmark")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(Color.mimiOnDark)
                                .frame(width: 20, height: 20)
                                .background(Color.mimiAccentFill, in: Circle())
                                .overlay(Circle().strokeBorder(Color.mimiSurfaceAccent, lineWidth: 2))
                                .offset(x: 6, y: 6)
                        }
                    }
                Text(who)
                    .mimiText(.eyebrow)
                    .foregroundStyle(side == .swap ? Color.mimiAccent : Color.mimiInkMuted)
                Text(meal.name)
                    .font(.custom("BricolageGrotesque-SemiBold", size: 13, relativeTo: .footnote))
                    .foregroundStyle(Color.mimiInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 8)
            .padding(.top, 40)
            .padding(.bottom, 10)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .overlay(alignment: .top) {
                if side == .swap {
                    Text("Mimi’s pick")
                        .mimiText(.eyebrow)
                        .foregroundStyle(Color.mimiOnDark)
                        .padding(.horizontal, Space.sm)
                        .padding(.vertical, 2)
                        .background(Color.mimiAccentFill, in: Capsule())
                        .fixedSize()
                        .padding(.top, Space.sm)
                }
            }
            .background(band(side, top: true))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(side == .swap ? "Mimi’s pick, swap: \(meal.name)" : "\(who): \(meal.name)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityHint("Selects this meal for your list")
    }

    private func rule(isFirst: Bool) -> some View {
        Rectangle()
            .fill(isFirst ? Color.mimiInk : Color.mimiLine)
            .frame(height: isFirst ? 2 : 1)
    }

    private func labelCell(_ row: ScoreRow, isFirst: Bool) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(row.label)
                .mimiText(.eyebrow)
                .foregroundStyle(Color.mimiInk)
            Text(row.unit)
                .font(.custom("BricolageGrotesque-Regular", size: 12, relativeTo: .caption))
                .foregroundStyle(Color.mimiInkMuted)
        }
        .padding(.horizontal, 6)
        .padding(.vertical, Space.md)
        .frame(maxHeight: .infinity, alignment: .leading)
        .overlay(alignment: .top) { rule(isFirst: isFirst) }
        .accessibilityElement(children: .combine)
    }

    private func valueCell(_ row: ScoreRow, side: CompareSide, isFirst: Bool, isLast: Bool) -> some View {
        let value = side == .original ? row.originalValue : row.swapValue
        let fraction = side == .original ? row.originalBar : row.swapBar
        let wins = (row.better == .original && side == .original) || (row.better == .swap && side == .swap)

        return VStack(alignment: .leading, spacing: Space.sm) {
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value)
                    .font(.custom("IBMPlexMono-SemiBold", size: 20, relativeTo: .title3))
                    .foregroundStyle(Color.mimiInk)
                if !row.valueUnit.isEmpty {
                    Text(row.valueUnit)
                        .font(.custom("BricolageGrotesque-Medium", size: 12, relativeTo: .caption))
                        .foregroundStyle(Color.mimiInkMuted)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .overlay(alignment: .topTrailing) {
                if wins {
                    Circle()
                        .fill(Color.mimiHighlight)
                        .frame(width: 6, height: 6)
                        .overlay(Circle().stroke(Color.mimiHighlight.opacity(0.25), lineWidth: 4))
                        .offset(x: 10, y: 2)
                }
            }

            Capsule()
                .fill(side == .swap ? Color.mimiAccent.opacity(0.15) : Color.mimiLine)
                .frame(height: 4)
                .overlay(alignment: .leading) {
                    GeometryReader { proxy in
                        Capsule()
                            .fill(side == .swap ? Color.mimiAccent : Color.mimiInkMuted)
                            .frame(width: proxy.size.width * fraction)
                    }
                }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, Space.md)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(band(side, bottom: isLast))
        .overlay(alignment: .top) { rule(isFirst: isFirst) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(row.label), \(side == .original ? original.name : swap.name): \(value)\(row.valueUnit.isEmpty ? "" : " \(row.valueUnit)")\(wins ? ", better" : "")")
    }

    private func deltaCell(_ row: ScoreRow, isFirst: Bool) -> some View {
        let tone: Color
        switch row.tone {
        case .accent: tone = .mimiAccent
        case .ink: tone = .mimiInk
        case .savings: tone = .mimiSavings
        }
        return VStack(alignment: .trailing, spacing: 0) {
            Text(row.delta)
                .font(.custom("IBMPlexMono-SemiBold", size: 17, relativeTo: .headline))
                .foregroundStyle(tone)
            Text(row.deltaCaption)
                .font(.custom("BricolageGrotesque-Regular", size: 12, relativeTo: .caption))
                .foregroundStyle(Color.mimiInkMuted)
        }
        .lineLimit(1)
        .fixedSize()
        .padding(.horizontal, 6)
        .padding(.vertical, Space.md)
        .frame(maxHeight: .infinity, alignment: .trailing)
        .overlay(alignment: .top) { rule(isFirst: isFirst) }
        .accessibilityElement(children: .combine)
    }

    // MARK: Legend and verdict

    private var legend: some View {
        HStack(spacing: 6) {
            Text(priceSourceLabel(meals: [original, swap]))
            Spacer(minLength: Space.sm)
            Circle().fill(Color.mimiHighlight).frame(width: 6, height: 6)
            Text("Better in this row")
        }
        .font(.custom("BricolageGrotesque-Regular", size: 12, relativeTo: .caption))
        .foregroundStyle(Color.mimiInkMuted)
        .padding(.horizontal, 6)
        .padding(.vertical, Space.md)
        .overlay(alignment: .top) { rule(isFirst: true) }
        .padding(.top, 6)
    }

    private var proteinKept: Text {
        Text("\(comparison.proteinRetainedPct)% of the protein")
            .foregroundStyle(Color.mimiAccent)
            .bold()
    }

    private var savedPct: Text {
        Text("\(comparison.priceSavingsPct)% less")
            .foregroundStyle(Color.mimiSavings)
            .bold()
    }

    private var verdict: some View {
        HStack(alignment: .bottom, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text("WHY MIMI CHOSE THIS")
                    .mimiText(.receiptCaps)
                    .foregroundStyle(Color.mimiInkMuted)
                Text("Swap \(original.name.lowercased()) for \(swap.name.lowercased()) and keep \(proteinKept), for \(savedPct).")
                    .mimiText(.body)
                    .foregroundStyle(Color.mimiInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(alignment: .trailing, spacing: 0) {
                Text(Format.money(comparison.priceSavingsCents))
                    .font(.custom("IBMPlexMono-SemiBold", size: 30, relativeTo: .title))
                    .foregroundStyle(Color.mimiSavings)
                Text("SAVED")
                    .mimiText(.receiptCaps)
                    .foregroundStyle(Color.mimiInkMuted)
            }
            .padding(.leading, 14)
            .overlay(alignment: .leading) {
                Rectangle().fill(Color.mimiLine).frame(width: 1)
            }
        }
        .padding(.horizontal, Space.lg)
    }
}
