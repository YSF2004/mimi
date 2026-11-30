import { describe, expect, it } from "vitest";
import { scaleMeal } from "./scaleMeal";
import type { Meal } from "../data/types";

const baseMeal: Meal = {
  id: "sesame-tofu-bowl",
  name: "Sesame tofu bowl",
  description: "",
  photo: "",
  tags: ["high-protein"],
  timeMinutes: 30,
  proteinG: 24,
  kcal: 480,
  pricePerServing: 2.95,
  note: "",
  priceSource: "Sample prices · Nov 2026",
  ingredients: [
    { id: "tofu", name: "Firm tofu", quantityPerServing: 200, unit: "g", pricePerServing: 1.2 },
    { id: "rice", name: "Cooked rice", quantityPerServing: 180, unit: "g", pricePerServing: 0.35 },
  ],
};

describe("scaleMeal", () => {
  it("scales nutrition, price and ingredient quantities linearly with servings", () => {
    const scaled = scaleMeal(baseMeal, 3);

    expect(scaled.servings).toBe(3);
    expect(scaled.proteinG).toBe(72);
    expect(scaled.kcal).toBe(1440);
    expect(scaled.price).toBeCloseTo(8.85, 2);
    expect(scaled.ingredients[0]).toMatchObject({ quantity: 600, price: 3.6 });
    expect(scaled.ingredients[1]).toMatchObject({ quantity: 540, price: 1.05 });
  });

  it("treats servings below 1 as 1 serving", () => {
    const scaled = scaleMeal(baseMeal, 0);
    expect(scaled.servings).toBe(1);
    expect(scaled.price).toBeCloseTo(2.95, 2);
  });

  it("is a no-op in effect at 1 serving", () => {
    const scaled = scaleMeal(baseMeal, 1);
    expect(scaled.proteinG).toBe(baseMeal.proteinG);
    expect(scaled.price).toBeCloseTo(baseMeal.pricePerServing, 2);
  });
});
