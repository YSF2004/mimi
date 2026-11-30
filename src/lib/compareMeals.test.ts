import { describe, expect, it } from "vitest";
import { compareMeals } from "./compareMeals";
import type { Meal } from "../data/types";

function meal(overrides: Partial<Meal>): Meal {
  return {
    id: "m",
    name: "Meal",
    description: "",
    photo: "",
    tags: [],
    timeMinutes: 20,
    proteinG: 30,
    kcal: 500,
    pricePerServing: 5,
    note: "",
    priceSource: "Sample prices · Nov 2026",
    ingredients: [],
    ...overrides,
  };
}

describe("compareMeals", () => {
  it("matches the sample numbers: 24g/32g protein and $2.95/$4.85 give 75% retained and 39% saved", () => {
    const original = meal({ proteinG: 32, pricePerServing: 4.85, timeMinutes: 25 });
    const swap = meal({ proteinG: 24, pricePerServing: 2.95, timeMinutes: 30 });

    const result = compareMeals(original, swap);

    expect(result.proteinRetainedPct).toBe(75);
    expect(result.priceSavingsPct).toBe(39);
    expect(result.priceSavingsUsd).toBeCloseTo(1.9, 2);
    expect(result.extraMinutes).toBe(5);
  });

  it("reports a negative saving when the swap costs more", () => {
    const original = meal({ proteinG: 20, pricePerServing: 4 });
    const swap = meal({ proteinG: 20, pricePerServing: 5 });

    const result = compareMeals(original, swap);

    expect(result.priceSavingsUsd).toBeCloseTo(-1, 2);
    expect(result.priceSavingsPct).toBe(-25);
  });

  it("can report protein gained above 100%", () => {
    const original = meal({ proteinG: 20 });
    const swap = meal({ proteinG: 30 });

    expect(compareMeals(original, swap).proteinRetainedPct).toBe(150);
  });
});
