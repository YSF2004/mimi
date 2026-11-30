import { useEffect, useState } from "react";
import { useNavigate } from "react-router-dom";
import { GroceryRow } from "../components/GroceryRow";
import { Button } from "../components/Button";
import { SourceLabel } from "../components/SourceLabel";
import { AllergenNote } from "../components/AllergenNote";
import { LoadingView, EmptyView, ErrorView } from "../components/StateViews";
import { mealRepository } from "../data/repository";
import { buildList } from "../lib/buildList";
import { useAppState } from "../state/AppState";
import type { Meal } from "../data/types";

type Status = "loading" | "ready" | "empty" | "error";

export function GroceryList() {
  const navigate = useNavigate();
  const { servings, currentMealId, chosenMealId, checkedIds, toggleChecked } = useAppState();
  const [status, setStatus] = useState<Status>("loading");
  const [chosenMeal, setChosenMeal] = useState<Meal | null>(null);
  const [originalMeal, setOriginalMeal] = useState<Meal | null>(null);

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
          <Button fullWidth={false} className="mt-2 px-8" onClick={() => navigate("/")}>
            Go to Discover
          </Button>
        }
      />
    );
  }

  const list = buildList([chosenMeal], servings);
  const hasSwap = originalMeal && originalMeal.id !== chosenMeal.id;
  const originalTotal = hasSwap ? buildList([originalMeal!], servings).total : null;
  const savings = originalTotal !== null ? originalTotal - list.total : null;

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

      <div className="flex flex-col">
        {list.rows.map((row) => (
          <GroceryRow key={row.id} row={row} checked={!!checkedIds[row.id]} onToggle={toggleChecked} />
        ))}
      </div>

      <div className="flex flex-col gap-1 pb-2">
        <SourceLabel text={chosenMeal.priceSource} />
        <AllergenNote />
      </div>
    </div>
  );
}
