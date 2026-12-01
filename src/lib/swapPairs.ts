import type { Meal } from "../data/types";
import { rankSwaps } from "./rankSwaps";

export interface SwapPair {
  original: Meal;
  swap: Meal;
}

/**
 * Every meal that has a qualifying swap, paired with it. The featured meal
 * comes first so "Tonight" opens on it; the rest follow fixture order.
 */
export function swapPairs(meals: Meal[], featuredId?: string): SwapPair[] {
  const pairs = meals
    .map((original) => ({ original, swap: rankSwaps(original, meals) }))
    .filter((pair): pair is SwapPair => pair.swap !== null);

  return pairs.sort((a, b) => Number(b.original.id === featuredId) - Number(a.original.id === featuredId));
}
