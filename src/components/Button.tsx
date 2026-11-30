import type { ButtonHTMLAttributes, ReactNode } from "react";

type ButtonProps = ButtonHTMLAttributes<HTMLButtonElement> & {
  tone?: "accent" | "ink";
  icon?: ReactNode;
  fullWidth?: boolean;
};

/** Button/Primary: pill-shaped, accent or ink fill, optional trailing icon. */
export function Button({
  tone = "accent",
  icon,
  fullWidth = true,
  className,
  children,
  ...rest
}: ButtonProps) {
  const toneClass =
    tone === "accent"
      ? "bg-accent text-on-dark hover:bg-[#1a6b43]"
      : "bg-surface-inverse text-on-dark hover:bg-[#0e1b14]";

  return (
    <button
      className={`inline-flex min-h-[48px] items-center justify-center gap-2 rounded-pill px-6 text-label font-semibold transition-colors disabled:opacity-50 disabled:pointer-events-none ${toneClass} ${fullWidth ? "w-full" : ""} ${className ?? ""}`}
      {...rest}
    >
      {children}
      {icon}
    </button>
  );
}
