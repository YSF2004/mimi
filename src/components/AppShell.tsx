import { useEffect, useRef } from "react";
import { Outlet, useLocation } from "react-router-dom";
import { BottomNav } from "./BottomNav";

/**
 * Mobile-first shell: a fixed-height frame where only <main> scrolls, so the
 * nav stays put and sticky elements inside screens pin to main's visible edge.
 * Full height on phones, a centered 430px frame on desktop.
 */
export function AppShell() {
  const mainRef = useRef<HTMLElement>(null);
  const { pathname } = useLocation();

  useEffect(() => {
    mainRef.current?.scrollTo(0, 0);
  }, [pathname]);

  return (
    <div className="flex h-dvh justify-center bg-bg sm:py-6">
      <div className="flex h-full w-full max-w-[430px] flex-col bg-bg sm:overflow-hidden sm:rounded-card sm:shadow-card">
        <main ref={mainRef} className="flex min-h-0 flex-1 flex-col overflow-y-auto pb-6">
          <Outlet />
        </main>
        <BottomNav />
      </div>
    </div>
  );
}
