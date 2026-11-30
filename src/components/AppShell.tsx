import { Outlet } from "react-router-dom";
import { BottomNav } from "./BottomNav";

/** Mobile-first shell: full height on phones, a centered 430px frame on desktop. */
export function AppShell() {
  return (
    <div className="flex min-h-dvh justify-center bg-bg sm:py-6">
      <div className="flex w-full max-w-[430px] flex-col bg-bg sm:min-h-[calc(100dvh-48px)] sm:overflow-hidden sm:rounded-card sm:shadow-card">
        <main className="flex flex-1 flex-col overflow-y-auto pb-6">
          <Outlet />
        </main>
        <BottomNav />
      </div>
    </div>
  );
}
