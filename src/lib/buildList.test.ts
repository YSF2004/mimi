import { describe, expect, it } from "vitest";
import { buildList } from "./buildList";
import type { Meal } from "../data/types";

const mealA: Meal = {
  id: "a",
  name: "Meal A",
  description: "",
  photo: "",
  tags: [],
  timeMinutes: 20,
  proteinG: 20,
  kcal: 400,
  pricePerServing: 3,
  note: "",
  priceSource: "",
  ingredients: [
    { id: "rice", name: "Cooked rice", quantityPerServing: 100, unit: "g", pricePerServing: 1 },
    { id: "egg", name: "Eggs", quantityPerServing: 1, unit: "", pricePerServing: 0.5 },
  ],
};

const mealB: Meal = {
  id: "b",
  name: "Meal B",
  description: "",
  photo: "",
  tags: [],
  timeMinutes: 20,
  proteinG: 15,
  kcal: 300,
  pricePerServing: 2,
  note: "",
  priceSource: "",
  ingredients: [
    { id: "rice-2", name: "Cooked Rice", quantityPerServing: 50, unit: "g", pricePerServing: 0.5 },
    { id: "carrot", name: "Carrot", quantityPerServing: 40, unit: "g", pricePerServing: 0.3 },
  ],
};

describe("buildList", () => {
  it("merges the same ingredient (case-insensitive) across meals into one row", () => {
    const list = buildList([mealA, mealB], 1);

    const rice = list.rows.find((row) => row.name.toLowerCase() === "cooked rice");
    expect(rice).toMatchObject({ quantity: 150, price: 1.5 });
    expect(list.rows).toHaveLength(3);
  });

  it("totals equal the sum of the rows, at any serving count", () => {
    const list = buildList([mealA, mealB], 2);
    const sumOfRows = list.rows.reduce((sum, row) => sum + row.price, 0);

    expect(list.total).toBeCloseTo(sumOfRows, 2);
    // ingredient prices per serving: meal A 1.5, meal B 0.8, doubled for 2 servings
    expect(list.total).toBeCloseTo((1.5 + 0.8) * 2, 2);
  });

  it("returns an empty list for no meals", () => {
    expect(buildList([], 2)).toEqual({ rows: [], total: 0 });
  });
});
