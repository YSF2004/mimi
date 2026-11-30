import type { Meal } from "../data/types";
import { MealPhoto } from "./MealPhoto";
import { IconCircle, IconCircleCheck } from "./icons";

type OptionCardProps = {
  meal: Meal;
  eyebrow: string;
  selected: boolean;
  onSelect: () => void;
};

/** Card/Option: original vs. Mimi's pick, used on the Compare screen. */
export function OptionCard({ meal, eyebrow, selected, onSelect }: OptionCardProps) {
  return (
    <button
      type="button"
      aria-pressed={selected}
      onClick={onSelect}
      className={`flex w-full flex-col gap-3 rounded-card border p-4 text-left transition-colors ${
        selected
          ? "border-surface-inverse bg-surface-inverse text-on-dark"
          : "border-line bg-surface text-ink"
      }`}
    >
      <div className="flex items-start gap-3">
        <MealPhoto photo={meal.photo} name={meal.name} className="size-12 shrink-0 rounded-sm" />
        <div className="min-w-0 flex-1">
          <p className={`text-eyebrow ${selected ? "text-highlight" : "text-accent"}`}>{eyebrow}</p>
          <p className="text-heading truncate">{meal.name}</p>
        </div>
        {selected ? (
          <IconCircleCheck className="size-[22px] shrink-0 text-highlight" />
        ) : (
          <IconCircle className="size-[22px] shrink-0 text-ink-muted/40" />
        )}
      </div>
      <div className="flex items-baseline justify-between gap-2">
        <p className={`text-body-sm ${selected ? "text-on-dark/80" : "text-ink-muted"}`}>
          {meal.proteinG}g protein · {meal.timeMinutes} min
        </p>
        <p className="text-label shrink-0">${meal.pricePerServing.toFixed(2)}</p>
      </div>
      <p className={`text-body-sm ${selected ? "text-on-dark/80" : "text-ink-muted"}`}>{meal.note}</p>
    </button>
  );
}
