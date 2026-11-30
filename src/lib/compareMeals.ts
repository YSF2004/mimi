import type { Meal, MealComparison } from "../data/types";
import { round2 } from "./round";

/**
 * Compares a candidate swap against an original meal, on a per-serving basis.
 * All percentages are rounded to the nearest whole number for display.
 */
export function compareMeals(original: Meal, swap: Meal): MealComparison {
  const proteinRetainedPct = Math.round((swap.proteinG / original.proteinG) * 100);
  const priceSavingsUsd = round2(original.pricePerServing - swap.pricePerServing);
  const priceSavingsPct = Math.round((priceSavingsUsd / original.pricePerServing) * 100);
  const extraMinutes = swap.timeMinutes - original.timeMinutes;

  return { proteinRetainedPct, priceSavingsPct, priceSavingsUsd, extraMinutes };
}
