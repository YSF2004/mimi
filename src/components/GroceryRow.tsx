import type { GroceryRow as GroceryRowType } from "../data/types";
import { IconCircle, IconCircleCheck } from "./icons";

type GroceryRowProps = {
  row: GroceryRowType;
  checked: boolean;
  onToggle: (id: string) => void;
};

export function GroceryRow({ row, checked, onToggle }: GroceryRowProps) {
  return (
    <label className="flex min-h-[44px] w-full cursor-pointer items-center gap-3 border-b border-line py-2 last:border-b-0">
      <input
        type="checkbox"
        checked={checked}
        onChange={() => onToggle(row.id)}
        className="sr-only"
      />
      {checked ? (
        <IconCircleCheck className="size-[22px] shrink-0 text-accent" />
      ) : (
        <IconCircle className="size-[22px] shrink-0 text-ink-muted" />
      )}
      <span className={`text-body min-w-0 flex-1 truncate ${checked ? "text-ink-muted line-through" : "text-ink"}`}>
        {row.name}
      </span>
      <span className="text-body-sm w-12 shrink-0 text-right text-ink-muted">
        {row.quantity}
        {row.unit}
      </span>
      <span className="text-label w-14 shrink-0 text-right text-ink">${row.price.toFixed(2)}</span>
    </label>
  );
}
