import { useEffect, useState } from "react";
import { useNavigate } from "react-router-dom";
import { GroceryRow } from "../components/GroceryRow";
import { Button } from "../components/Button";
import { SourceLabel } from "../components/SourceLabel";
import { AllergenNote } from "../components/AllergenNote";
import { LoadingView, EmptyView, ErrorView } from "../components/StateViews";
import { mealRepository } from "../data/repository";
import { buildList, groupByAisle } from "../lib/buildList";
import { listShareText } from "../lib/shareText";
import { IconShare } from "../components/icons";
import { useAppState } from "../state/AppState";
import type { Meal } from "../data/types";

type Status = "loading" | "ready" | "empty" | "error";

export function GroceryList() {
  const navigate = useNavigate();
  const { servings, currentMealId, chosenMealId, checkedIds, toggleChecked } = useAppState();
  const [status, setStatus] = useState<Status>("loading");
  const [chosenMeal, setChosenMeal] = useState<Meal | null>(null);
  const [originalMeal, setOriginalMeal] = useState<Meal | null>(null);
  const [shareState, setShareState] = useState<"idle" | "copied">("idle");

  const activeMealId = chosenMealId ?? currentMealId;

  useEffect(() => {
    if (!activeMealId) {
      setStatus("empty");
      return;
    }
    let cancelled = false;
    setStatus("loading");

    Promise.all([
      mealRepository.getById(activeMealId),
      currentMealId ? mealRepository.getById(currentMealId) : Promise.resolve(null),
    ])
      .then(([chosen, original]) => {
        if (cancelled) return;
        if (!chosen) {
          setStatus("empty");
          return;
        }
        setChosenMeal(chosen);
        setOriginalMeal(original);
        setStatus("ready");
      })
      .catch(() => !cancelled && setStatus("error"));

    return () => {
      cancelled = true;
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [activeMealId]);

  if (status === "loading") return <LoadingView label="Building your list…" />;
  if (status === "error") return <ErrorView onRetry={() => setStatus("loading")} />;
  if (status === "empty" || !chosenMeal) {
    return (
      <EmptyView
        title="No list yet"
        description="Pick a meal and compare it to build tonight's grocery list."
        action={
          <Button fullWidth={false} className="mt-2 px-8" onClick={() => navigate("/browse")}>
            Browse meals
          </Button>
        }
      />
    );
  }

  const list = buildList([chosenMeal], servings);
  const hasSwap = originalMeal && originalMeal.id !== chosenMeal.id;
  const originalTotal = hasSwap ? buildList([originalMeal!], servings).total : null;
  const savings = originalTotal !== null ? originalTotal - list.total : null;
  const itemsLeft = list.rows.filter((row) => !checkedIds[row.id]).length;

  async function shareList() {
    const text = listShareText(chosenMeal!, servings, list);
    try {
      if (navigator.share) {
        await navigator.share({ title: `Mimi list: ${chosenMeal!.name}`, text });
        return;
      }
      await navigator.clipboard.writeText(text);
      setShareState("copied");
      setTimeout(() => setShareState("idle"), 2000);
    } catch {
      // The person closed the share sheet, or the clipboard is unavailable; nothing to do.
    }
  }

  return (
    <div className="flex flex-col gap-5 px-5 pt-[max(16px,env(safe-area-inset-top))]">
      <h1 className="text-title text-ink">Grocery list</h1>
      <p className="text-body-sm text-ink-muted">
        For {chosenMeal.name.toLowerCase()} · {servings} serving{servings > 1 ? "s" : ""}
      </p>

      <div className="rounded-card border border-line bg-surface px-4 py-4">
        <div className="flex items-baseline justify-between">
          <p className="text-body text-ink-muted">
            {hasSwap ? "With Mimi's pick" : "Estimated total"}
          </p>
          <p className="text-data text-ink">${list.total.toFixed(2)}</p>
        </div>
        {hasSwap && originalTotal !== null && savings !== null && (
          <div className="mt-2 flex items-baseline justify-between border-t border-line pt-2">
            <p className="text-body-sm text-ink-muted">Without the swap</p>
            <p className="text-label text-ink-muted line-through">${originalTotal.toFixed(2)}</p>
          </div>
        )}
        {hasSwap && savings !== null && savings > 0 && (
          <p className="text-label mt-1 text-savings">You're saving ${savings.toFixed(2)} tonight</p>
        )}
      </div>

      <div className="flex items-center justify-between">
        <p className="text-label text-ink" aria-live="polite">
          {itemsLeft === 0 ? "All items checked" : `${itemsLeft} of ${list.rows.length} items left`}
        </p>
        <button
          type="button"
          onClick={shareList}
          className="text-label inline-flex min-h-[44px] items-center gap-1.5 rounded-pill border border-line bg-surface px-4 text-ink hover:bg-surface-accent/40"
        >
          <IconShare className="size-4" />
          {shareState === "copied" ? "Copied" : "Share list"}
        </button>
      </div>

      {groupByAisle(list.rows).map((group) => {
        const left = group.rows.filter((row) => !checkedIds[row.id]).length;
        return (
          <section key={group.aisle} aria-label={group.aisle} className="rounded-card border border-line bg-surface px-4 py-1">
            <div className="flex items-center justify-between pb-1 pt-3">
              <h2 className="text-eyebrow text-ink">{group.aisle}</h2>
              <span
                className={`text-eyebrow rounded-pill px-2 py-0.5 ${left === 0 ? "bg-surface-accent text-accent" : "bg-highlight/15 text-savings"}`}
              >
                {left === 0 ? "Done" : `${left} left`}
              </span>
            </div>
            {group.rows.map((row) => (
              <GroceryRow key={row.id} row={row} checked={!!checkedIds[row.id]} onToggle={toggleChecked} />
            ))}
          </section>
        );
      })}

      <div className="flex flex-col gap-1 pb-2">
        <SourceLabel text={chosenMeal.priceSource} />
        <AllergenNote />
      </div>
    </div>
  );
}
