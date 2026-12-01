import { useMemo, useState } from "react";
import { useNavigate } from "react-router-dom";
import { Logo } from "../components/Logo";
import { MealPhoto } from "../components/MealPhoto";
import { EmptyView } from "../components/StateViews";
import { meals, featuredMealId } from "../data/fixtures";
import { compareMeals } from "../lib/compareMeals";
import { scoreboardRows, type ScoreRow } from "../lib/scoreboard";
import { swapPairs } from "../lib/swapPairs";
import { useAppState } from "../state/AppState";
import type { Meal } from "../data/types";

const toneClass: Record<ScoreRow["tone"], string> = {
  accent: "text-accent",
  ink: "text-ink",
  savings: "text-savings",
};

function formatValue(row: ScoreRow, value: number) {
  if (row.key === "price") return `$${value.toFixed(2)}`;
  return row.key === "protein" ? `${value}g` : `${value} min`;
}

function Rule({ variant = "dashed" }: { variant?: "dashed" | "double" }) {
  return (
    <hr
      className={
        variant === "double"
          ? "my-3 border-0 border-t-[3px] border-double border-ink"
          : "my-3 border-0 border-t border-dashed border-ink/35"
      }
    />
  );
}

function LineItem({ label, meal, struck }: { label: string; meal: Meal; struck?: boolean }) {
  return (
    <div className="grid grid-cols-[64px_1fr_auto] items-baseline gap-2 py-1">
      <span className="text-receipt-caps text-ink-muted">{label}</span>
      <span className={`text-receipt truncate ${struck ? "text-ink-muted line-through" : "text-ink"}`}>{meal.name}</span>
      <span className={`text-receipt ${struck ? "text-ink-muted line-through" : "text-ink"}`}>
        ${meal.pricePerServing.toFixed(2)}
      </span>
    </div>
  );
}

/** Home: tonight's swap, printed as a receipt. Every figure comes from compareMeals/scoreboardRows. */
export function Tonight() {
  const navigate = useNavigate();
  const { setCurrentMealId, setChosenMealId } = useAppState();
  const pairs = useMemo(() => swapPairs(meals, featuredMealId), []);
  const [index, setIndex] = useState(0);

  if (pairs.length === 0) {
    return <EmptyView title="No swaps tonight" description="Every meal is already its best version." />;
  }

  const { original, swap } = pairs[index % pairs.length];
  const comparison = compareMeals(original, swap);
  const rows = scoreboardRows(original, swap);
  const date = new Date()
    .toLocaleDateString("en-US", { weekday: "short", day: "2-digit", month: "short" })
    .toUpperCase();

  function choose(meal: Meal) {
    setCurrentMealId(original.id);
    setChosenMealId(meal.id);
    navigate("/list");
  }

  return (
    <div className="-mb-6 flex flex-1 flex-col bg-surface-inverse px-5 pb-8 pt-[max(20px,env(safe-area-inset-top))] text-on-dark">
      <header className="flex items-center justify-between">
        <Logo tone="dark" size={28} />
        <span className="text-receipt-caps text-on-dark/70">{date}</span>
      </header>

      <h1 className="text-display mt-6 text-on-dark">Tonight’s swap.</h1>
      <p className="text-body mt-1 text-on-dark/75">Same craving, a smarter version.</p>

      <div className="mt-6 flex items-center justify-center gap-4" aria-hidden="true">
        <MealPhoto photo={original.photo} name={original.name} className="size-20 rounded-pill opacity-60 grayscale-[40%]" />
        <span className="text-receipt-caps text-highlight">→</span>
        <MealPhoto photo={swap.photo} name={swap.name} className="size-24 rounded-pill ring-4 ring-highlight" />
      </div>

      <section
        key={original.id}
        aria-label="Swap receipt"
        className="receipt-edge receipt-print mt-6 bg-[#fffdf8] px-5 pb-9 pt-5 text-ink"
      >
        <p className="text-receipt-caps text-center text-ink">Mimi · Tonight’s swap</p>
        <p className="text-receipt mt-0.5 text-center text-ink-muted">Per serving · {date}</p>

        <Rule />
        <LineItem label="Craving" meal={original} struck />
        <LineItem label="Swap" meal={swap} />
        <Rule />

        <dl className="flex flex-col gap-2">
          {rows.map((row) => (
            <div key={row.key} className="grid grid-cols-[64px_1fr_auto] items-baseline gap-2">
              <dt className="text-receipt-caps text-ink-muted">{row.label}</dt>
              <dd className="text-receipt text-ink">
                {formatValue(row, row.original)} → {formatValue(row, row.swap)}
              </dd>
              <dd className={`text-receipt-caps ${toneClass[row.tone]}`}>
                {row.delta} {row.key === "protein" ? "kept" : row.key === "price" ? "less" : ""}
              </dd>
            </div>
          ))}
        </dl>

        <Rule variant="double" />
        <div className="flex items-baseline justify-between">
          <span className="text-receipt-caps text-ink">You save</span>
          <span className="font-mono text-[34px] font-semibold leading-10 tracking-tight text-savings tabular-nums">
            ${comparison.priceSavingsUsd.toFixed(2)}
          </span>
        </div>
        <Rule />

        <p className="text-receipt text-center text-ink-muted">{original.priceSource}</p>
        <p className="text-receipt text-center text-ink-muted">Check labels for allergens.</p>
        <p className="text-receipt mt-2 text-center text-ink-muted">
          Swap {(index % pairs.length) + 1} of {pairs.length}
        </p>
      </section>

      <div className="mt-6 flex flex-col gap-3">
        <button
          type="button"
          onClick={() => choose(swap)}
          className="text-label min-h-[52px] rounded-pill bg-highlight px-6 text-ink transition-opacity hover:opacity-90"
        >
          Swap it · build my list
        </button>
        <div className="grid grid-cols-2 gap-3">
          <button
            type="button"
            onClick={() => choose(original)}
            className="text-label min-h-[48px] rounded-pill border border-on-dark/30 px-4 text-on-dark hover:bg-on-dark/10"
          >
            Keep original
          </button>
          <button
            type="button"
            onClick={() => setIndex((i) => i + 1)}
            className="text-label min-h-[48px] rounded-pill border border-on-dark/30 px-4 text-on-dark hover:bg-on-dark/10"
          >
            Another swap →
          </button>
        </div>
        <button
          type="button"
          onClick={() => {
            setCurrentMealId(original.id);
            navigate("/compare");
          }}
          className="text-label min-h-[44px] text-on-dark/80 underline underline-offset-4"
        >
          See the full comparison
        </button>
      </div>
    </div>
  );
}
