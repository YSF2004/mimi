import { Route, Routes } from "react-router-dom";
import { AppShell } from "./components/AppShell";
import { Preview } from "./screens/Preview";
import { Discover } from "./screens/Discover";
import { Tonight } from "./screens/Tonight";
import { MealDetail } from "./screens/MealDetail";
import { Compare } from "./screens/Compare";
import { GroceryList } from "./screens/GroceryList";
import { Saved } from "./screens/Saved";
import { AppStateProvider } from "./state/AppState";

export default function App() {
  return (
    <AppStateProvider>
      <Routes>
        <Route path="/preview" element={<Preview />} />
        <Route element={<AppShell />}>
          <Route path="/" element={<Tonight />} />
          <Route path="/browse" element={<Discover />} />
          <Route path="/meal/:mealId" element={<MealDetail />} />
          <Route path="/compare" element={<Compare />} />
          <Route path="/list" element={<GroceryList />} />
          <Route path="/saved" element={<Saved />} />
        </Route>
      </Routes>
    </AppStateProvider>
  );
}
