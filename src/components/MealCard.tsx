import type { Meal } from "../data/types";
import { MealPhoto } from "./MealPhoto";

type MealCardProps = {
  meal: Meal;
  onSelect?: (meal: Meal) => void;
};

export function MealCard({ meal, onSelect }: MealCardProps) {
  return (
    <button
      type="button"
      onClick={() => onSelect?.(meal)}
      className="flex w-full min-w-0 flex-col items-start gap-2.5 text-left"
    >
      <MealPhoto
        photo={meal.photo}
        name={meal.name}
        className="h-28 w-full rounded-button"
      />
      <p className="text-label w-full truncate text-ink">{meal.name}</p>
      <p className="text-body-sm w-full truncate text-ink-muted">
        {meal.proteinG}g protein · ${meal.pricePerServing.toFixed(2)}
      </p>
    </button>
  );
}
