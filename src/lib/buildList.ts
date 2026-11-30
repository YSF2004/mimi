import type { GroceryList, GroceryRow, Meal } from "../data/types";
import { AISLES, aisleFor, type Aisle } from "../data/aisles";
import { scaleMeal } from "./scaleMeal";
import { round2 } from "./round";

/**
 * Builds a merged grocery list for one or more meals at a given number of servings.
 * Ingredients that share a name and unit are combined into a single row, with
 * quantity and price summed, so the same item bought for two meals shows once.
 */
export function buildList(meals: Meal[], servings: number): GroceryList {
  const rowsByKey = new Map<string, GroceryRow>();

  for (const meal of meals) {
    const scaled = scaleMeal(meal, servings);

    for (const ingredient of scaled.ingredients) {
      const key = `${ingredient.name.trim().toLowerCase()}|${ingredient.unit.trim().toLowerCase()}`;
      const existing = rowsByKey.get(key);

      if (existing) {
        existing.quantity = round2(existing.quantity + ingredient.quantity);
        existing.price = round2(existing.price + ingredient.price);
      } else {
        rowsByKey.set(key, {
          id: key,
          name: ingredient.name,
          unit: ingredient.unit,
          quantity: ingredient.quantity,
          price: ingredient.price,
          aisle: aisleFor(ingredient.name),
        });
      }
    }
  }

  const rows = Array.from(rowsByKey.values());
  const total = round2(rows.reduce((sum, row) => sum + row.price, 0));

  return { rows, total };
}

export interface AisleGroup {
  aisle: Aisle;
  rows: GroceryRow[];
}

/** Groups rows by store aisle in walking order, dropping empty aisles. */
export function groupByAisle(rows: GroceryRow[]): AisleGroup[] {
  return AISLES.map((aisle) => ({ aisle, rows: rows.filter((row) => row.aisle === aisle) })).filter(
    (group) => group.rows.length > 0,
  );
}
