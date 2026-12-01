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
    <>
      <div className="relative h-[300px] w-full shrink-0">
        <MealPhoto photo={meal.photo} name={meal.name} priority className="absolute inset-0 size-full" />
        <div className="absolute inset-x-0 top-0 h-28 bg-gradient-to-b from-surface-inverse/45 to-transparent" />
        <header className="absolute inset-x-0 top-0 flex items-center justify-between px-5 pt-[max(16px,env(safe-area-inset-top))]">
          <ButtonIcon icon={<IconChevronLeft className="size-5" />} label="Back" onClick={() => navigate(-1)} />
          <ButtonIcon
            icon={<IconHeart className={`size-5 ${isSaved(meal.id) ? "fill-accent text-accent" : ""}`} />}
            label={isSaved(meal.id) ? "Remove from saved" : "Save this meal"}
            onClick={() => toggleSaved(meal.id)}
          />
        </header>
      </div>

      <div className="relative -mt-6 flex flex-col gap-5 rounded-t-card bg-bg px-5 pt-6">
      <div className="flex flex-col gap-1.5">
        <h1 className="text-title text-ink">{meal.name}</h1>
        <p className="text-body text-ink-muted">{meal.description}</p>
      </div>

      <div className="rounded-card border border-line bg-surface px-4">
        <div className="grid grid-cols-3 py-4">
          <Stat value={String(scaled.kcal)} label="kcal" />
          <Stat value={`${scaled.proteinG}g`} label="protein" />
          <Stat value={`$${scaled.price.toFixed(2)}`} label={servings > 1 ? `${servings} servings` : "per serving"} />
        </div>
        <div className="flex items-center justify-between border-t border-line py-2">
          <span className="text-label text-ink">Servings</span>
          <Stepper value={servings} onChange={setServings} />
        </div>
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

      {swap && (
        <Button
          onClick={() => {
            setCurrentMealId(meal.id);
            navigate("/compare");
          }}
        >
          Compare both meals
        </Button>
      )}

      <section aria-labelledby="ingredients-heading" className="flex flex-col">
        <div className="flex items-baseline justify-between">
          <h2 id="ingredients-heading" className="text-heading text-ink">
            Ingredients
          </h2>
          <p className="text-body-sm text-ink-muted">
            For {servings} serving{servings === 1 ? "" : "s"}
          </p>
        </div>
        <ul className="mt-2 rounded-card border border-line bg-surface px-4">
          {scaled.ingredients.map((ingredient) => (
            <li key={ingredient.id} className="flex items-baseline justify-between gap-3 border-b border-line py-3 last:border-b-0">
              <span className="text-body min-w-0 truncate text-ink">{ingredient.name}</span>
              <span className="text-body-sm shrink-0 text-ink-muted">
                {ingredient.quantity}
                {ingredient.unit}
              </span>
            </li>
          ))}
        </ul>
      </section>

      <div className="flex flex-col gap-1 pb-2">
        <SourceLabel text={meal.priceSource} />
        <AllergenNote />
      </div>
      </div>
    </>
  );
}
