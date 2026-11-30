import { useMemo, useState } from "react";
import { useNavigate } from "react-router-dom";
import { Logo } from "../components/Logo";
import { ButtonIcon } from "../components/ButtonIcon";
import { FieldSearch } from "../components/FieldSearch";
import { Chip } from "../components/Chip";
import { MealCard } from "../components/MealCard";
import { MealPhoto } from "../components/MealPhoto";
import { IconSearch, IconSparkle } from "../components/icons";
import { meals, featuredMealId } from "../data/fixtures";
import { useAppState } from "../state/AppState";
import type { Meal } from "../data/types";

const FILTERS: Array<{ tag: Meal["tags"][number]; label: string }> = [
  { tag: "high-protein", label: "High protein" },
  { tag: "quick", label: "Quick" },
  { tag: "under-8", label: "Under $8" },
];

const INITIAL_VISIBLE = 6;

export function Discover() {
  const navigate = useNavigate();
  const { setCurrentMealId, isSaved, toggleSaved } = useAppState();
  const [query, setQuery] = useState("");
  const [activeTags, setActiveTags] = useState<Set<string>>(new Set());
  const [showAll, setShowAll] = useState(false);

  const featured = useMemo(() => meals.find((meal) => meal.id === featuredMealId)!, []);

  const filtered = useMemo(() => {
    const q = query.trim().toLowerCase();
    return meals.filter((meal) => {
      if (meal.id === featured.id) return false;
      const matchesQuery =
        q.length === 0 ||
        meal.name.toLowerCase().includes(q) ||
        meal.description.toLowerCase().includes(q) ||
        meal.ingredients.some((ingredient) => ingredient.name.toLowerCase().includes(q));
      const matchesTags = [...activeTags].every((tag) => meal.tags.includes(tag as Meal["tags"][number]));
      return matchesQuery && matchesTags;
    });
  }, [query, activeTags, featured.id]);

  const visible = showAll ? filtered : filtered.slice(0, INITIAL_VISIBLE);
  const isFiltering = activeTags.size > 0 || query.trim().length > 0;

  function toggleTag(tag: string) {
    setActiveTags((prev) => {
      const next = new Set(prev);
      if (next.has(tag)) next.delete(tag);
      else next.add(tag);
      return next;
    });
  }

  function openMeal(meal: Meal) {
    setCurrentMealId(meal.id);
    navigate(`/meal/${meal.id}`);
  }

  return (
    <div className="flex flex-col gap-5 px-5 pt-[max(16px,env(safe-area-inset-top))]">
      <div
        className="pointer-events-none fixed inset-x-0 top-0 -z-10 h-72 opacity-70"
        style={{
          background:
            "radial-gradient(60% 50% at 15% 0%, color-mix(in srgb, var(--color-surface-accent) 70%, transparent), transparent)",
        }}
        aria-hidden="true"
      />

      <header className="flex items-center justify-between">
        <Logo />
        <ButtonIcon icon={<IconSearch className="size-5" />} label="Search" />
      </header>

      <h1 className="text-display text-ink">What sounds good tonight?</h1>

      <FieldSearch
        placeholder="Search meals, ingredients or needs"
        value={query}
        onChange={(event) => setQuery(event.target.value)}
      />

      <button
        type="button"
        onClick={() => openMeal(featured)}
        className="group relative flex h-[200px] w-full flex-col justify-between overflow-hidden rounded-card p-[18px] pb-[18px] pt-4 text-left shadow-card"
      >
        <MealPhoto
          photo={featured.photo}
          name={featured.name}
          priority
          className="absolute inset-0 size-full transition-transform duration-300 group-hover:scale-105 motion-reduce:transform-none"
        />
        <div
          className="absolute inset-0"
          style={{
            background:
              "linear-gradient(to bottom, rgba(20,38,28,0) 38%, rgba(20,38,28,0.88) 100%)",
          }}
        />
        <span className="relative flex w-fit items-center gap-1.5 rounded-pill bg-surface px-2.5 py-1.5">
          <IconSparkle className="size-3 text-accent" />
          <span className="text-eyebrow text-accent">Tonight's pick</span>
        </span>
        <span className="relative flex flex-col gap-1 text-on-dark">
          <span className="text-heading">{featured.name}</span>
          <span className="text-body-sm opacity-90">
            {featured.proteinG}g protein · {featured.timeMinutes} min · ${featured.pricePerServing.toFixed(2)}
          </span>
        </span>
      </button>

      <div className="flex gap-2 overflow-x-auto pb-1" role="group" aria-label="Filter meals">
        {FILTERS.map(({ tag, label }) => (
          <Chip key={tag} selected={activeTags.has(tag)} onClick={() => toggleTag(tag)}>
            {label}
          </Chip>
        ))}
      </div>

      <div className="flex flex-col">
        <div className="flex items-center justify-between">
          <h2 className="text-heading text-ink">For tonight</h2>
          {filtered.length > INITIAL_VISIBLE && (
            <button
              type="button"
              onClick={() => setShowAll((v) => !v)}
              className="text-label min-h-[44px] text-accent"
            >
              {showAll ? "Show less" : "See all"}
            </button>
          )}
        </div>
        {isFiltering && filtered.length > 0 && (
          <div className="flex items-center gap-2" aria-live="polite">
            <p className="text-body-sm text-ink-muted">
              {filtered.length} meal{filtered.length === 1 ? "" : "s"} match
            </p>
            {activeTags.size > 0 && (
              <button
                type="button"
                onClick={() => setActiveTags(new Set())}
                className="text-body-sm min-h-[44px] font-semibold text-accent"
              >
                Clear filters
              </button>
            )}
          </div>
        )}
      </div>

      {filtered.length === 0 ? (
        <div className="flex flex-col items-center gap-3 py-8 text-center">
          <p className="text-body text-ink-muted">Nothing matches yet — try another search or fewer filters.</p>
          {activeTags.size > 0 && (
            <button
              type="button"
              onClick={() => setActiveTags(new Set())}
              className="text-label min-h-[44px] px-4 text-accent"
            >
              Clear filters
            </button>
          )}
        </div>
      ) : (
        <div className="grid grid-cols-2 gap-x-3.5 gap-y-5 pb-4">
          {visible.map((meal) => (
            <MealCard
              key={meal.id}
              meal={meal}
              onSelect={openMeal}
              saved={isSaved(meal.id)}
              onToggleSave={(m) => toggleSaved(m.id)}
            />
          ))}
        </div>
      )}
    </div>
  );
}
