import { describe, expect, it } from "vitest";
import { swapPairs } from "./swapPairs";
import { compareMeals } from "./compareMeals";
import { meals, featuredMealId } from "../data/fixtures";

describe("swapPairs", () => {
  const pairs = swapPairs(meals, featuredMealId);

  it("opens on the featured meal and its tofu swap", () => {
    expect(pairs[0].original.id).toBe("miso-salmon-bowl");
    expect(pairs[0].swap.id).toBe("sesame-tofu-bowl");
  });

  it("only pairs swaps that keep 70% of the protein and cost less", () => {
    expect(pairs.length).toBeGreaterThan(1);
    for (const { original, swap } of pairs) {
      const c = compareMeals(original, swap);
      expect(c.proteinRetainedPct).toBeGreaterThanOrEqual(70);
      expect(c.priceSavingsUsd).toBeGreaterThan(0);
      expect(swap.id).not.toBe(original.id);
    }
  });
});
