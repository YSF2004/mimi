import { describe, expect, it } from "vitest";
import { rankSwaps } from "./rankSwaps";
import type { Meal } from "../data/types";

function meal(id: string, proteinG: number, pricePerServing: number): Meal {
  return {
    id,
    name: id,
    description: "",
    photo: "",
    tags: [],
    timeMinutes: 20,
    proteinG,
    kcal: 500,
    pricePerServing,
    note: "",
    priceSource: "",
    ingredients: [],
  };
}

describe("rankSwaps", () => {
  const original = meal("original", 32, 4.85);

  it("picks the sesame tofu bowl over a cheaper but low-protein option", () => {
    const sesameTofu = meal("sesame-tofu-bowl", 24, 2.95); // 75% protein, biggest qualifying saving
    const tooLowProtein = meal("too-low-protein", 10, 1.0); // cheaper, but under 70% protein

    const result = rankSwaps(original, [sesameTofu, tooLowProtein]);
    expect(result?.id).toBe("sesame-tofu-bowl");
  });

  it("returns null when no candidate keeps 70% of the protein", () => {
    const tooLowProtein = meal("too-low", 15, 1.0);
    expect(rankSwaps(original, [tooLowProtein])).toBeNull();
  });

  it("returns null when the only protein-sufficient candidate costs more", () => {
    const pricier = meal("pricier", 30, 6.0);
    expect(rankSwaps(original, [pricier])).toBeNull();
  });

  it("prefers the bigger saving among qualifying candidates", () => {
    const smallSaving = meal("small-saving", 30, 4.5);
    const bigSaving = meal("big-saving", 25, 3.0);

    expect(rankSwaps(original, [smallSaving, bigSaving])?.id).toBe("big-saving");
  });

  it("never suggests the meal itself", () => {
    expect(rankSwaps(original, [original])).toBeNull();
  });
});
