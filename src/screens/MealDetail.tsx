import { useEffect, useState } from "react";
import { useNavigate, useParams } from "react-router-dom";
import { MealPhoto } from "../components/MealPhoto";
import { Stat } from "../components/Stat";
import { Stepper } from "../components/Stepper";
import { Button } from "../components/Button";
import { InsightCard } from "../components/InsightCard";
import { ButtonIcon } from "../components/ButtonIcon";
import { SourceLabel } from "../components/SourceLabel";
import { AllergenNote } from "../components/AllergenNote";
import { IconChevronLeft, IconHeart } from "../components/icons";
import { LoadingView, ErrorView, EmptyView } from "../components/StateViews";
import { mealRepository } from "../data/repository";
import { scaleMeal } from "../lib/scaleMeal";
import { compareMeals } from "../lib/compareMeals";
import { useAppState } from "../state/AppState";
import type { Meal } from "../data/types";

type Status = "loading" | "ready" | "error" | "not-found";

export function MealDetail() {
  const { mealId } = useParams<{ mealId: string }>();
  const navigate = useNavigate();
  const { servings, setServings, setCurrentMealId, toggleSaved, isSaved } = useAppState();

  const [status, setStatus] = useState<Status>("loading");
  const [meal, setMeal] = useState<Meal | null>(null);
  const [swap, setSwap] = useState<Meal | null>(null);

  useEffect(() => {
    if (!mealId) return;
    let cancelled = false;
    setStatus("loading");

    mealRepository
      .getById(mealId)
      .then(async (found) => {
        if (cancelled) return;
        if (!found) {
          setStatus("not-found");
          return;
        }
        setMeal(found);
        const bestSwap = await mealRepository.getBestSwap(found);
        if (cancelled) return;
        setSwap(bestSwap);
        setStatus("ready");
      })
      .catch(() => {
        if (!cancelled) setStatus("error");
      });

    return () => {
      cancelled = true;
    };
  }, [mealId]);

  if (status === "loading") return <LoadingView label="Finding tonight's meal…" />;
  if (status === "error") {
    return <ErrorView onRetry={() => mealId && setStatus("loading")} />;
  }
  if (status === "not-found" || !meal) {
    return <EmptyView title="Meal not found" description="That one isn't on the menu tonight." />;
  }

  const scaled = scaleMeal(meal, servings);
  const comparison = swap ? compareMeals(meal, swap) : null;

  return (
    <div className="flex flex-col gap-5 px-5 pt-[max(16px,env(safe-area-inset-top))]">
      <header className="flex items-center justify-between">
        <ButtonIcon icon={<IconChevronLeft className="size-5" />} label="Back" onClick={() => navigate(-1)} />
        <ButtonIcon
          icon={<IconHeart className={`size-5 ${isSaved(meal.id) ? "fill-accent text-accent" : ""}`} />}
          label={isSaved(meal.id) ? "Remove from saved" : "Save this meal"}
          onClick={() => toggleSaved(meal.id)}
        />
      </header>

      <MealPhoto photo={meal.photo} name={meal.name} priority className="h-56 w-full rounded-card shadow-card" />

      <div className="flex flex-col gap-1.5">
        <h1 className="text-title text-ink">{meal.name}</h1>
        <p className="text-body text-ink-muted">{meal.description}</p>
      </div>

      <div className="flex items-center justify-between rounded-card border border-line bg-surface px-4 py-4">
        <Stat value={String(scaled.kcal)} label="kcal" />
        <Stat value={`${scaled.proteinG}g`} label="protein" />
        <Stat value={`$${scaled.price.toFixed(2)}`} label={servings > 1 ? `${servings} servings` : "per serving"} />
        <Stepper value={servings} onChange={setServings} />
      </div>

      {swap && comparison ? (
        <InsightCard
          tone="dark"
          eyebrow={`Mimi pick · Save $${comparison.priceSavingsUsd.toFixed(2)}`}
          title={`Swap for ${swap.name.toLowerCase()} tonight`}
          subtitle={`Keep ${comparison.proteinRetainedPct}% of the protein · ${swap.timeMinutes} min`}
          onClick={() => {
            setCurrentMealId(meal.id);
            navigate("/compare");
          }}
        />
      ) : (
        <InsightCard
          tone="mint"
          eyebrow="Mimi tip"
          title="This is already a strong pick"
          subtitle="No cheaper swap keeps enough protein tonight."
        />
      )}

      <Button
        onClick={() => {
          setCurrentMealId(meal.id);
          navigate("/compare");
        }}
      >
        Compare both meals
      </Button>

      <div className="flex flex-col gap-1 pb-2">
        <SourceLabel text={meal.priceSource} />
        <AllergenNote />
      </div>
    </div>
  );
}
