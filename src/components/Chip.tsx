import type { ButtonHTMLAttributes } from "react";

type ChipProps = ButtonHTMLAttributes<HTMLButtonElement> & {
  selected?: boolean;
};

export function Chip({ selected = false, className, children, ...rest }: ChipProps) {
  return (
    <button
      type="button"
      aria-pressed={selected}
      className={`inline-flex h-10 min-h-[44px] items-center justify-center whitespace-nowrap rounded-pill px-4 text-label font-semibold transition-colors ${
        selected
          ? "bg-accent text-on-dark"
          : "border border-line bg-surface text-ink hover:bg-surface-accent/40"
      } ${className ?? ""}`}
      {...rest}
    >
      {children}
    </button>
  );
}
