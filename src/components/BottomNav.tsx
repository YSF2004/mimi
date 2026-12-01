import { NavLink } from "react-router-dom";
import { IconHeart, IconHome, IconList, IconSearch } from "./icons";
import type { ComponentType, SVGProps } from "react";

type Tab = {
  to: string;
  label: string;
  Icon: ComponentType<SVGProps<SVGSVGElement>>;
};

const tabs: Tab[] = [
  { to: "/", label: "Tonight", Icon: IconHome },
  { to: "/browse", label: "Browse", Icon: IconSearch },
  { to: "/list", label: "List", Icon: IconList },
  { to: "/saved", label: "Saved", Icon: IconHeart },
];

export function BottomNav() {
  return (
    <nav
      aria-label="Primary"
      className="sticky bottom-0 flex w-full items-start border-t border-line bg-surface px-3 pb-[max(10px,env(safe-area-inset-bottom))] pt-2.5"
      style={{ paddingBottom: "max(10px, env(safe-area-inset-bottom))" }}
    >
      {tabs.map(({ to, label, Icon }) => (
        <NavLink
          key={to}
          to={to}
          end={to === "/"}
          className="flex min-h-[44px] flex-1 flex-col items-center gap-1"
        >
          {({ isActive }) => (
            <>
              <span
                className={`flex h-[30px] w-14 items-center justify-center rounded-pill ${
                  isActive ? "bg-surface-accent" : ""
                }`}
              >
                <Icon className={`size-[22px] ${isActive ? "text-accent" : "text-ink-muted"}`} />
              </span>
              <span className={`text-nav ${isActive ? "text-accent" : "text-ink-muted"}`}>{label}</span>
            </>
          )}
        </NavLink>
      ))}
    </nav>
  );
}
