import { IconMinus, IconPlus } from "./icons";

type StepperProps = {
  value: number;
  min?: number;
  max?: number;
  onChange: (value: number) => void;
  label?: string;
};

export function Stepper({ value, min = 1, max = 8, onChange, label = "Servings" }: StepperProps) {
  return (
    <div className="inline-flex items-center gap-2 rounded-pill border border-line bg-surface pl-1 pr-1">
      <button
        type="button"
        aria-label={`Decrease ${label.toLowerCase()}`}
        disabled={value <= min}
        onClick={() => onChange(Math.max(min, value - 1))}
        className="flex size-11 items-center justify-center rounded-pill text-accent disabled:opacity-30"
      >
        <IconMinus className="size-[18px]" />
      </button>
      <p className="text-label w-5 text-center text-ink" aria-live="polite">
        {value}
      </p>
      <button
        type="button"
        aria-label={`Increase ${label.toLowerCase()}`}
        disabled={value >= max}
        onClick={() => onChange(Math.min(max, value + 1))}
        className="flex size-11 items-center justify-center rounded-pill text-accent disabled:opacity-30"
      >
        <IconPlus className="size-[18px]" />
      </button>
    </div>
  );
}
