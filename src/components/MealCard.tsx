import type { Meal } from "../data/types";
import { MealPhoto } from "./MealPhoto";
import { IconHeart } from "./icons";

type MealCardProps = {
  meal: Meal;
  onSelect?: (meal: Meal) => void;
  saved?: boolean;
  onToggleSave?: (meal: Meal) => void;
};

/** Card/Meal: photo with price tag and save heart, then name, protein and time. */
export function MealCard({ meal, onSelect, saved = false, onToggleSave }: MealCardProps) {
  return (
    <div className="relative min-w-0">
      <button
        type="button"
        onClick={() => onSelect?.(meal)}
        className="flex w-full min-w-0 flex-col items-start gap-2.5 text-left"
      >
        <span className="relative block w-full">
          <MealPhoto photo={meal.photo} name={meal.name} className="h-28 w-full rounded-button" />
          <span className="text-label absolute bottom-2 left-2 rounded-pill bg-surface/95 px-2 py-0.5 tabular-nums text-ink">
            ${meal.pricePerServing.toFixed(2)}
          </span>
        </span>
        <span className="text-label w-full truncate text-ink">{meal.name}</span>
        <span className="text-body-sm w-full truncate text-ink-muted">
          {meal.proteinG}g protein · {meal.timeMinutes} min
        </span>
      </button>
      {onToggleSave && (
        <button
          type="button"
          aria-pressed={saved}
          aria-label={saved ? `Remove ${meal.name} from saved` : `Save ${meal.name}`}
          onClick={() => onToggleSave(meal)}
          className="absolute right-0.5 top-0.5 flex size-11 items-center justify-center"
        >
          <span className="flex size-8 items-center justify-center rounded-pill bg-surface/95 shadow-card">
            <IconHeart className={`size-[18px] ${saved ? "fill-accent text-accent" : "text-ink"}`} />
          </span>
        </button>
      )}
    </div>
  );
}
