import { useEffect, useState } from "react";
import { useNavigate } from "react-router-dom";
import { ScoreboardCard, type CompareSide } from "../components/ScoreboardCard";
import { Button } from "../components/Button";
import { LoadingView, EmptyView, ErrorView } from "../components/StateViews";
import { mealRepository } from "../data/repository";
import { compareMeals } from "../lib/compareMeals";
import { useAppState } from "../state/AppState";
import type { Meal } from "../data/types";

type Status = "loading" | "ready" | "no-meal" | "no-swap" | "error";

export function Compare() {
  const navigate = useNavigate();
  const { currentMealId, setChosenMealId } = useAppState();
  const [status, setStatus] = useState<Status>("loading");
  const [original, setOriginal] = useState<Meal | null>(null);
  const [swap, setSwap] = useState<Meal | null>(null);
  const [selected, setSelected] = useState<CompareSide>("swap");

  useEffect(() => {
    if (!currentMealId) {
      setStatus("no-meal");
      return;
    }
    let cancelled = false;
    setStatus("loading");

    mealRepository
      .getById(currentMealId)
      .then(async (meal) => {
        if (cancelled) return;
        if (!meal) {
          setStatus("no-meal");
          return;
        }
        setOriginal(meal);
        const bestSwap = await mealRepository.getBestSwap(meal);
        if (cancelled) return;
        if (!bestSwap) {
          setStatus("no-swap");
          return;
        }
        setSwap(bestSwap);
        setStatus("ready");
      })
      .catch(() => !cancelled && setStatus("error"));

    return () => {
      cancelled = true;
    };
  }, [currentMealId]);

  if (status === "loading") return <LoadingView label="Comparing tonight's options…" />;
  if (status === "error") return <ErrorView onRetry={() => setStatus("loading")} />;
  if (status === "no-meal") {
    return (
      <EmptyView
        title="Pick a meal first"
        description="Open a meal from Browse to compare it with Mimi's pick."
        action={
          <Button fullWidth={false} className="mt-2 px-8" onClick={() => navigate("/browse")}>
            Browse meals
          </Button>
        }
      />
    );
  }
  if (status === "no-swap" || !original || !swap) {
    return (
      <EmptyView
        title="Nothing to compare tonight"
        description={`No swap for ${original?.name ?? "this meal"} keeps enough protein for less. It's already a strong pick.`}
      />
    );
  }

  const comparison = compareMeals(original, swap);
  const chosen = selected === "original" ? original : swap;

  return (
    <div className="flex flex-col gap-4 px-4 pt-[max(16px,env(safe-area-inset-top))]">
      <div className="flex flex-col gap-1.5 px-1">
        <span className="w-fit rounded-pill bg-surface-accent px-3 py-1.5 text-eyebrow text-accent">
          Goal · Keep protein high
        </span>
        <h1 className="text-title mt-1.5 text-ink">Here’s the math.</h1>
      </div>

      <ScoreboardCard
        original={original}
        swap={swap}
        comparison={comparison}
        selected={selected}
        onSelect={setSelected}
      />

      <div className="grid grid-cols-2 gap-3 px-1">
        <p className="border-l-2 border-line pl-2.5 text-body-sm text-ink-muted">{original.note}</p>
        <p className="border-l-2 border-accent pl-2.5 text-body-sm text-ink">{swap.note}</p>
      </div>

      <div className="sticky -bottom-6 z-10 -mx-4 -mb-6 bg-gradient-to-t from-bg from-70% to-bg/0 px-4 pb-4 pt-6">
        <Button
          onClick={() => {
            setChosenMealId(chosen.id);
            navigate("/list");
          }}
        >
          Choose {chosen.name}
        </Button>
      </div>
    </div>
  );
}
