import { useNavigate } from "react-router-dom";
import { MealCard } from "../components/MealCard";
import { EmptyView } from "../components/StateViews";
import { meals } from "../data/fixtures";
import { useAppState } from "../state/AppState";

export function Saved() {
  const navigate = useNavigate();
  const { savedMealIds, setCurrentMealId, toggleSaved } = useAppState();
  const savedMeals = meals.filter((meal) => savedMealIds.includes(meal.id));

  return (
    <div className="flex flex-col gap-5 px-5 pt-[max(16px,env(safe-area-inset-top))]">
      <h1 className="text-title text-ink">Saved</h1>

      {savedMeals.length === 0 ? (
        <EmptyView
          title="Nothing saved yet"
          description="Tap the heart on a meal you want to come back to."
        />
      ) : (
        <div className="grid grid-cols-2 gap-x-3.5 gap-y-5 pb-4">
          {savedMeals.map((meal) => (
            <MealCard
              key={meal.id}
              meal={meal}
              onSelect={(selected) => {
                setCurrentMealId(selected.id);
                navigate(`/meal/${selected.id}`);
              }}
              saved
              onToggleSave={(m) => toggleSaved(m.id)}
            />
          ))}
        </div>
      )}
    </div>
  );
}
