import type { Meal } from "../data/types";
import { compareMeals } from "./compareMeals";
import { scoreboardRows, type ScoreRow } from "./scoreboard";

export interface Receipt {
  dateLabel: string;
  items: Array<{ label: string; name: string; price: string; struck: boolean }>;
  rows: Array<{ label: string; change: string; delta: string; tone: ScoreRow["tone"] }>;
  savings: string;
  finePrint: string[];
  shareText: string;
}

function formatValue(row: ScoreRow, value: number) {
  if (row.key === "price") return `$${value.toFixed(2)}`;
  return row.key === "protein" ? `${value}g` : `${value} min`;
}

/**
 * Everything printed on a swap receipt, for the screen and the shared image
 * alike, so the two can never disagree. Every figure comes from the meal data.
 */
export function buildReceipt(original: Meal, swap: Meal, dateLabel: string): Receipt {
  const c = compareMeals(original, swap);
  const savings = `$${c.priceSavingsUsd.toFixed(2)}`;

  return {
    dateLabel,
    items: [
      { label: "Craving", name: original.name, price: `$${original.pricePerServing.toFixed(2)}`, struck: true },
      { label: "Swap", name: swap.name, price: `$${swap.pricePerServing.toFixed(2)}`, struck: false },
    ],
    rows: scoreboardRows(original, swap).map((row) => ({
      label: row.label,
      change: `${formatValue(row, row.original)} → ${formatValue(row, row.swap)}`,
      delta: `${row.delta}${row.key === "protein" ? " kept" : row.key === "price" ? " less" : ""}`,
      tone: row.tone,
    })),
    savings,
    finePrint: [original.priceSource, "Check labels for allergens."],
    shareText:
      `Swapped ${original.name.toLowerCase()} for ${swap.name.toLowerCase()}: ` +
      `kept ${c.proteinRetainedPct}% of the protein and saved ${savings} (${c.priceSavingsPct}% less). ` +
      `${original.priceSource}.`,
  };
}
