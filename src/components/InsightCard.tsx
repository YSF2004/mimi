import type { ReactNode } from "react";
import { IconChevronRight } from "./icons";

type InsightCardProps = {
  tone?: "dark" | "mint";
  eyebrow: string;
  title: ReactNode;
  subtitle?: ReactNode;
  onClick?: () => void;
};

/** Card/Insight: the "Mimi pick" callout, in dark or mint tone. */
export function InsightCard({ tone = "dark", eyebrow, title, subtitle, onClick }: InsightCardProps) {
  const toneClass = tone === "dark" ? "bg-surface-inverse text-on-dark" : "bg-surface-accent text-ink";
  const eyebrowClass = tone === "dark" ? "text-highlight" : "text-accent";
  const subtitleClass = tone === "dark" ? "text-on-dark/75" : "text-ink-muted";

  const Element = onClick ? "button" : "div";

  return (
    <Element
      type={onClick ? "button" : undefined}
      onClick={onClick}
      className={`flex w-full min-h-[44px] items-center gap-3 rounded-card px-4 py-3.5 text-left ${toneClass} ${onClick ? "cursor-pointer" : ""}`}
    >
      <div className="min-w-0 flex-1">
        <p className={`text-eyebrow ${eyebrowClass}`}>{eyebrow}</p>
        <p className="text-label mt-0.5">{title}</p>
        {subtitle ? <p className={`text-body-sm mt-0.5 ${subtitleClass}`}>{subtitle}</p> : null}
      </div>
      {onClick ? <IconChevronRight className="size-[18px] shrink-0 opacity-70" /> : null}
    </Element>
  );
}
