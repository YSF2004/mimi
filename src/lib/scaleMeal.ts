import type { Meal, ScaledMeal } from "../data/types";
import { round2 } from "./round";

/** Scales a meal's nutrition, price and ingredient quantities to a given number of servings. */
export function scaleMeal(meal: Meal, servings: number): ScaledMeal {
  const safeServings = Math.max(1, servings);

  return {
    ...meal,
    servings: safeServings,
    proteinG: round2(meal.proteinG * safeServings),
    kcal: Math.round(meal.kcal * safeServings),
    price: round2(meal.pricePerServing * safeServings),
    ingredients: meal.ingredients.map((ingredient) => ({
      ...ingredient,
      quantity: round2(ingredient.quantityPerServing * safeServings),
      price: round2(ingredient.pricePerServing * safeServings),
    })),
  };
}
