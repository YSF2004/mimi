import type { ButtonHTMLAttributes, ReactNode } from "react";

type ButtonIconProps = ButtonHTMLAttributes<HTMLButtonElement> & {
  icon: ReactNode;
  label: string;
};

/** Button/Icon: 44px circular icon button. `label` is required for screen readers. */
export function ButtonIcon({ icon, label, className, ...rest }: ButtonIconProps) {
  return (
    <button
      type="button"
      aria-label={label}
      className={`flex size-11 shrink-0 items-center justify-center rounded-pill border border-line bg-surface text-ink transition-colors hover:bg-surface-accent/40 ${className ?? ""}`}
      {...rest}
    >
      {icon}
    </button>
  );
}
