import type { Aisle } from "./aisles";

export type Goal = "protein" | "budget" | "speed";

export interface Ingredient {
  id: string;
  name: string;
  /** Quantity for one serving of the meal. */
  quantityPerServing: number;
  unit: string;
  /** Price contribution for one serving, in USD. */
  pricePerServing: number;
}

export interface Meal {
  id: string;
  name: string;
  description: string;
  photo: string;
  tags: Array<"high-protein" | "quick" | "under-8">;
  timeMinutes: number;
  proteinG: number;
  kcal: number;
  pricePerServing: number;
  ingredients: Ingredient[];
  /** Short note shown on the option card, e.g. "Best when recovery is the priority". */
  note: string;
  priceSource: string;
}

export interface ScaledMeal extends Omit<Meal, "ingredients"> {
  servings: number;
  price: number;
  ingredients: Array<Ingredient & { quantity: number; price: number }>;
}

export interface GroceryRow {
  id: string;
  name: string;
  unit: string;
  quantity: number;
  price: number;
  aisle: Aisle;
}

export interface GroceryList {
  rows: GroceryRow[];
  total: number;
}

export interface MealComparison {
  proteinRetainedPct: number;
  priceSavingsPct: number;
  priceSavingsUsd: number;
  extraMinutes: number;
}
