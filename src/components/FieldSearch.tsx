import type { InputHTMLAttributes } from "react";
import { IconSearch } from "./icons";

type FieldSearchProps = InputHTMLAttributes<HTMLInputElement> & {
  label?: string;
};

export function FieldSearch({ label = "Search", className, ...rest }: FieldSearchProps) {
  return (
    <label className={`flex h-[52px] min-h-[44px] w-full items-center gap-2.5 rounded-pill bg-surface px-[18px] shadow-card ${className ?? ""}`}>
      <IconSearch className="size-5 shrink-0 text-ink-muted" />
      <span className="sr-only">{label}</span>
      <input
        type="search"
        className="text-body min-w-0 flex-1 bg-transparent text-ink placeholder:text-ink-muted focus:outline-none"
        {...rest}
      />
    </label>
  );
}
