import { useEffect, useState } from "react";
import { useNavigate } from "react-router-dom";
import { OptionCard } from "../components/OptionCard";
import { Button } from "../components/Button";
import { SourceLabel } from "../components/SourceLabel";
import { LoadingView, EmptyView, ErrorView } from "../components/StateViews";
import { IconSparkle } from "../components/icons";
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
  const [selected, setSelected] = useState<"original" | "pick">("pick");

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
        description="Open a meal from Discover to compare it with Mimi's pick."
        action={
          <Button fullWidth={false} className="mt-2 px-8" onClick={() => navigate("/")}>
            Go to Discover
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
    <div className="flex flex-col gap-5 px-5 pt-[max(16px,env(safe-area-inset-top))]">
      <span className="w-fit rounded-pill bg-surface-accent px-3 py-1.5 text-eyebrow text-accent">
        Goal · Keep protein high
      </span>

      <h1 className="text-title text-ink">Two good ways to eat</h1>

      <div className="flex flex-col gap-3">
        <OptionCard
          meal={original}
          eyebrow="The original · Highest protein"
          selected={selected === "original"}
          onSelect={() => setSelected("original")}
        />
        <OptionCard
          meal={swap}
          eyebrow={`Mimi pick · Save $${comparison.priceSavingsUsd.toFixed(2)}`}
          selected={selected === "pick"}
          onSelect={() => setSelected("pick")}
        />
      </div>

      <div className="rounded-card border border-accent/15 bg-surface-accent px-4 py-5 shadow-card">
        <p className="flex items-center gap-1.5 text-eyebrow text-accent">
          <IconSparkle className="size-3" />
          Why Mimi chose this
        </p>
        <p className="text-heading mt-2 text-ink">
          Swap {original.name.toLowerCase()} for {swap.name.toLowerCase()} and keep{" "}
          <span className="text-accent">{comparison.proteinRetainedPct}% of the protein</span>, for{" "}
          <span className="text-savings">{comparison.priceSavingsPct}% less</span>
        </p>
        <p className="text-body-sm mt-1.5 text-ink-muted">
          ${comparison.priceSavingsUsd.toFixed(2)} saved
          {comparison.extraMinutes !== 0
            ? `, at ${comparison.extraMinutes > 0 ? "+" : ""}${comparison.extraMinutes} min`
            : ", in the same time"}
          .
        </p>
      </div>

      <Button
        onClick={() => {
          setChosenMealId(chosen.id);
          navigate("/list");
        }}
      >
        Choose {chosen.name}
      </Button>

      <SourceLabel text={original.priceSource} className="pb-2" />
    </div>
  );
}
