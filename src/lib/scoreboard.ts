import type { Meal } from "../data/types";
import { compareMeals } from "./compareMeals";

export type Better = "original" | "swap" | "tie";

export interface ScoreRow {
  key: "protein" | "time" | "price";
  label: string;
  unit: string;
  original: number;
  swap: number;
  better: Better;
  /** Bar length as a % of the larger of the two values. */
  originalBarPct: number;
  swapBarPct: number;
  delta: string;
  deltaCaption: string;
  tone: "accent" | "ink" | "savings";
}

function pickBetter(original: number, swap: number, higherIsBetter: boolean): Better {
  if (original === swap) return "tie";
  return (original > swap) === higherIsBetter ? "original" : "swap";
}

function barPct(value: number, max: number): number {
  return max === 0 ? 0 : Math.round((value / max) * 1000) / 10;
}

/** The three rows of the Compare scoreboard, all derived from the two meals. */
export function scoreboardRows(original: Meal, swap: Meal): ScoreRow[] {
  const c = compareMeals(original, swap);

  const rows: Array<Omit<ScoreRow, "originalBarPct" | "swapBarPct" | "better"> & { higherIsBetter: boolean }> = [
    {
      key: "protein",
      label: "Protein",
      unit: "grams",
      original: original.proteinG,
      swap: swap.proteinG,
      higherIsBetter: true,
      delta: `${c.proteinRetainedPct}%`,
      deltaCaption: "protein kept",
      tone: "accent",
    },
    {
      key: "time",
      label: "Time",
      unit: "minutes",
      original: original.timeMinutes,
      swap: swap.timeMinutes,
      higherIsBetter: false,
      delta:
        c.extraMinutes === 0 ? "Same" : `${c.extraMinutes > 0 ? "+" : "−"}${Math.abs(c.extraMinutes)} min`,
      deltaCaption: c.extraMinutes > 0 ? "extra time" : c.extraMinutes < 0 ? "faster" : "same time",
      tone: "ink",
    },
    {
      key: "price",
      label: "Price",
      unit: "USD",
      original: original.pricePerServing,
      swap: swap.pricePerServing,
      higherIsBetter: false,
      delta: `${Math.abs(c.priceSavingsPct)}%`,
      deltaCaption: c.priceSavingsPct >= 0 ? "cheaper" : "pricier",
      tone: "savings",
    },
  ];

  return rows.map(({ higherIsBetter, ...row }) => {
    const max = Math.max(row.original, row.swap);
    return {
      ...row,
      better: pickBetter(row.original, row.swap, higherIsBetter),
      originalBarPct: barPct(row.original, max),
      swapBarPct: barPct(row.swap, max),
    };
  });
}
