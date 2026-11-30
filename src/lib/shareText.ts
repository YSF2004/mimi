import type { GroceryList, Meal } from "../data/types";
import { groupByAisle } from "./buildList";

/** Plain-text grocery list for sharing, grouped by aisle, with the price disclosure kept. */
export function listShareText(meal: Meal, servings: number, list: GroceryList): string {
  const lines = [`${meal.name} · ${servings} serving${servings === 1 ? "" : "s"}`, ""];
  for (const group of groupByAisle(list.rows)) {
    lines.push(group.aisle);
    for (const row of group.rows) {
      lines.push(`☐ ${row.name}, ${row.quantity}${row.unit} · $${row.price.toFixed(2)}`);
    }
    lines.push("");
  }
  lines.push(`Estimated total: $${list.total.toFixed(2)}`, `${meal.priceSource}. Check labels for allergens.`);
  return lines.join("\n");
}
