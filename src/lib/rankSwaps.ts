import type { Goal, Meal } from "../data/types";
import { compareMeals } from "./compareMeals";

const MIN_PROTEIN_RETAINED_PCT = 70;

/**
 * Finds the best swap for a meal: the candidate that keeps at least 70% of the
 * original's protein and costs less per serving, preferring the biggest saving
 * and, on a tie, the one that keeps the most protein. Returns null if nothing
 * qualifies, rather than suggesting a swap that fails the protein floor.
 */
export function rankSwaps(meal: Meal, candidates: Meal[], _goal: Goal = "protein"): Meal | null {
  const qualifying = candidates
    .filter((candidate) => candidate.id !== meal.id)
    .map((candidate) => ({ candidate, comparison: compareMeals(meal, candidate) }))
    .filter(
      ({ comparison }) =>
        comparison.proteinRetainedPct >= MIN_PROTEIN_RETAINED_PCT && comparison.priceSavingsUsd > 0,
    )
    .sort((a, b) => {
      if (b.comparison.priceSavingsUsd !== a.comparison.priceSavingsUsd) {
        return b.comparison.priceSavingsUsd - a.comparison.priceSavingsUsd;
      }
      return b.comparison.proteinRetainedPct - a.comparison.proteinRetainedPct;
    });

  return qualifying[0]?.candidate ?? null;
}
