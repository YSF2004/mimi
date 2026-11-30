import { createContext, useCallback, useContext, useEffect, useMemo, useState } from "react";
import type { ReactNode } from "react";

const STORAGE_KEY = "mimi:app-state:v1";

interface PersistedState {
  servings: number;
  currentMealId: string | null;
  chosenMealId: string | null;
  checkedIds: Record<string, boolean>;
  savedMealIds: string[];
}

const defaultState: PersistedState = {
  servings: 1,
  currentMealId: null,
  chosenMealId: null,
  checkedIds: {},
  savedMealIds: [],
};

function loadState(): PersistedState {
  if (typeof window === "undefined") return defaultState;
  try {
    const raw = window.localStorage.getItem(STORAGE_KEY);
    if (!raw) return defaultState;
    return { ...defaultState, ...JSON.parse(raw) };
  } catch {
    return defaultState;
  }
}

interface AppStateValue {
  servings: number;
  setServings: (value: number) => void;
  currentMealId: string | null;
  setCurrentMealId: (id: string) => void;
  chosenMealId: string | null;
  setChosenMealId: (id: string) => void;
  checkedIds: Record<string, boolean>;
  toggleChecked: (id: string) => void;
  savedMealIds: string[];
  toggleSaved: (id: string) => void;
  isSaved: (id: string) => boolean;
}

const AppStateContext = createContext<AppStateValue | null>(null);

export function AppStateProvider({ children }: { children: ReactNode }) {
  const [state, setState] = useState<PersistedState>(loadState);

  useEffect(() => {
    try {
      window.localStorage.setItem(STORAGE_KEY, JSON.stringify(state));
    } catch {
      // storage can be unavailable (private mode, quota); state still works in-memory
    }
  }, [state]);

  const setServings = useCallback(
    (value: number) => setState((prev) => ({ ...prev, servings: value })),
    [],
  );
  const setCurrentMealId = useCallback(
    (id: string) => setState((prev) => ({ ...prev, currentMealId: id })),
    [],
  );
  const setChosenMealId = useCallback(
    (id: string) => setState((prev) => ({ ...prev, chosenMealId: id })),
    [],
  );
  const toggleChecked = useCallback(
    (id: string) =>
      setState((prev) => ({ ...prev, checkedIds: { ...prev.checkedIds, [id]: !prev.checkedIds[id] } })),
    [],
  );
  const toggleSaved = useCallback(
    (id: string) =>
      setState((prev) => ({
        ...prev,
        savedMealIds: prev.savedMealIds.includes(id)
          ? prev.savedMealIds.filter((savedId) => savedId !== id)
          : [...prev.savedMealIds, id],
      })),
    [],
  );
  const isSaved = useCallback((id: string) => state.savedMealIds.includes(id), [state.savedMealIds]);

  const value = useMemo<AppStateValue>(
    () => ({
      servings: state.servings,
      setServings,
      currentMealId: state.currentMealId,
      setCurrentMealId,
      chosenMealId: state.chosenMealId,
      setChosenMealId,
      checkedIds: state.checkedIds,
      toggleChecked,
      savedMealIds: state.savedMealIds,
      toggleSaved,
      isSaved,
    }),
    [state, setServings, setCurrentMealId, setChosenMealId, toggleChecked, toggleSaved, isSaved],
  );

  return <AppStateContext.Provider value={value}>{children}</AppStateContext.Provider>;
}

export function useAppState(): AppStateValue {
  const ctx = useContext(AppStateContext);
  if (!ctx) throw new Error("useAppState must be used within AppStateProvider");
  return ctx;
}
