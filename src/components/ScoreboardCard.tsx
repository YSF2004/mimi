import type { CSSProperties } from "react";
import type { Meal, MealComparison } from "../data/types";
import { scoreboardRows, type ScoreRow } from "../lib/scoreboard";
import { MealPhoto } from "./MealPhoto";

export type CompareSide = "original" | "swap";

type ScoreboardCardProps = {
  original: Meal;
  swap: Meal;
  comparison: MealComparison;
  selected: CompareSide;
  onSelect: (side: CompareSide) => void;
};

const toneClass: Record<ScoreRow["tone"], string> = {
  accent: "text-accent",
  ink: "text-ink",
  savings: "text-savings",
};

function formatValue(row: ScoreRow, value: number) {
  if (row.key === "price") return { value: `$${value.toFixed(2)}`, unit: "" };
  return { value: String(value), unit: row.key === "protein" ? "g" : "min" };
}

function at(column: number, row: number): CSSProperties {
  return { gridColumn: column, gridRow: row };
}

/** Card/Scoreboard: both meals in one nutrition-label-style table, Mimi's pick highlighted. */
export function ScoreboardCard({ original, swap, comparison, selected, onSelect }: ScoreboardCardProps) {
  const rows = scoreboardRows(original, swap);
  const sides: Array<{ side: CompareSide; meal: Meal; who: string; column: number }> = [
    { side: "original", meal: original, who: "Original", column: 2 },
    { side: "swap", meal: swap, who: "Swap", column: 3 },
  ];

  return (
    <div className="overflow-hidden rounded-card bg-surface shadow-card ring-1 ring-line/60">
      <div className="flex items-baseline justify-between px-4 pb-2.5 pt-4">
        <h2 className="text-heading text-ink">Compare facts</h2>
        <p className="text-body-sm text-ink-muted">Per serving</p>
      </div>

      <div className="relative mx-2 grid grid-cols-[auto_minmax(0,1fr)_minmax(0,1fr)_auto] tabular-nums">
        <div
          aria-hidden="true"
          className="-mb-1.5 -mt-0.5 rounded-[14px] bg-surface-accent ring-[1.5px] ring-inset ring-accent/20 transition-[grid-column] motion-reduce:transition-none"
          style={{ gridColumn: selected === "original" ? 2 : 3, gridRow: "1 / 5" }}
        />

        <div className="relative z-10 flex items-end px-1.5 pb-2.5" style={at(1, 1)}>
          <span className="text-eyebrow text-ink-muted">Bowl</span>
        </div>

        {sides.map(({ side, meal, who, column }) => {
          const isSelected = selected === side;
          return (
            <button
              key={side}
              type="button"
              aria-pressed={isSelected}
              aria-label={`${side === "swap" ? "Mimi’s pick, swap" : who}: ${meal.name}${isSelected ? ", selected" : ""}`}
              onClick={() => onSelect(side)}
              className="relative z-10 flex min-h-[44px] flex-col items-start gap-1.5 rounded-[14px] px-2 pb-2.5 pt-10 text-left"
              style={at(column, 1)}
            >
              {side === "swap" && (
                <span className="text-eyebrow absolute left-1/2 top-2 -translate-x-1/2 whitespace-nowrap rounded-pill bg-accent px-2 py-0.5 text-on-dark">
                  Mimi’s pick
                </span>
              )}
              <span className="relative">
                <MealPhoto
                  photo={meal.photo}
                  name={meal.name}
                  className={`size-11 rounded-sm ${side === "swap" ? "ring-2 ring-accent ring-offset-2 ring-offset-surface" : ""}`}
                />
                {isSelected && (
                  <span className="absolute -bottom-1.5 -right-1.5 flex size-5 items-center justify-center rounded-pill bg-accent ring-2 ring-surface-accent">
                    <svg width="11" height="11" viewBox="0 0 12 12" fill="none" aria-hidden="true">
                      <path d="M2.5 6.2 5 8.5l4.5-5" stroke="var(--color-on-dark)" strokeWidth={2} strokeLinecap="round" strokeLinejoin="round" />
                    </svg>
                  </span>
                )}
              </span>
              <span className={`text-eyebrow ${side === "swap" ? "text-accent" : "text-ink-muted"}`}>{who}</span>
              <span className="text-[13px] font-semibold leading-4 text-ink">{meal.name}</span>
            </button>
          );
        })}

        <div className="relative z-10 flex items-end justify-end px-1.5 pb-2.5" style={at(4, 1)}>
          <span className="text-eyebrow text-ink-muted">Trade</span>
        </div>

        {rows.map((row, index) => {
          const gridRow = index + 2;
          const border = index === 0 ? "border-t-[6px] border-ink" : "border-t border-line";
          return [
            <div key={`${row.key}-label`} className={`relative z-10 flex flex-col justify-center px-1.5 py-3 ${border}`} style={at(1, gridRow)}>
              <span className="text-eyebrow text-ink">{row.label}</span>
              <span className="text-[12px] leading-4 text-ink-muted">{row.unit}</span>
            </div>,
            ...sides.map(({ side, column }) => {
              const value = side === "original" ? row.original : row.swap;
              const bar = side === "original" ? row.originalBarPct : row.swapBarPct;
              const wins = row.better === side;
              const { value: shown, unit } = formatValue(row, value);
              return (
                <div key={`${row.key}-${side}`} className={`relative z-10 px-1.5 py-3 ${border}`} style={at(column, gridRow)}>
                  <p className="relative inline-flex items-baseline gap-0.5 whitespace-nowrap">
                    <span className="font-display text-[22px] leading-7 text-ink">{shown}</span>
                    {unit && <span className="text-[12px] font-medium leading-4 text-ink-muted">{unit}</span>}
                    {wins && (
                      <span
                        className="absolute -right-2.5 top-1 size-1.5 rounded-pill bg-highlight ring-2 ring-highlight/25"
                        role="img"
                        aria-label="Better"
                      />
                    )}
                  </p>
                  <div className={`mt-2 h-1 overflow-hidden rounded-pill ${side === "swap" ? "bg-accent/15" : "bg-line"}`}>
                    <div className={`h-full rounded-pill ${side === "swap" ? "bg-accent" : "bg-ink-muted"}`} style={{ width: `${bar}%` }} />
                  </div>
                </div>
              );
            }),
            <div key={`${row.key}-delta`} className={`relative z-10 flex flex-col items-end justify-center px-1.5 py-3 text-right ${border}`} style={at(4, gridRow)}>
              <span className={`whitespace-nowrap font-display text-[20px] leading-6 ${toneClass[row.tone]}`}>{row.delta}</span>
              <span className="whitespace-nowrap text-[12px] leading-4 text-ink-muted">{row.deltaCaption}</span>
            </div>,
          ];
        })}
      </div>

      <div className="mx-2 mt-1.5 flex items-center gap-1.5 border-t-[6px] border-ink px-1.5 py-3 text-[12px] leading-4 text-ink-muted">
        <span>{original.priceSource}</span>
        <span className="flex-1" />
        <span className="size-1.5 rounded-pill bg-highlight" aria-hidden="true" />
        <span>Better in this row</span>
      </div>

      <div className="grid grid-cols-[1fr_auto] items-end gap-3.5 bg-surface-inverse px-5 py-[18px] text-on-dark">
        <div>
          <p className="text-eyebrow text-highlight">Why Mimi chose this</p>
          <p className="text-body mt-1.5 text-on-dark/90">
            Swap {original.name.toLowerCase()} for {swap.name.toLowerCase()} and keep{" "}
            <span className="font-semibold text-surface-accent">{comparison.proteinRetainedPct}% of the protein</span>, for{" "}
            <span className="font-semibold text-highlight">{comparison.priceSavingsPct}% less</span>.
          </p>
        </div>
        <div className="border-l border-on-dark/15 pl-3.5 text-right">
          <p className="text-data text-highlight">${comparison.priceSavingsUsd.toFixed(2)}</p>
          <p className="text-[12px] leading-4 text-on-dark/70">saved</p>
        </div>
      </div>
    </div>
  );
}
