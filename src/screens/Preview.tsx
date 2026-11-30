import { useState } from "react";
import { Logo } from "../components/Logo";
import { Button } from "../components/Button";
import { Chip } from "../components/Chip";
import { FieldSearch } from "../components/FieldSearch";
import { ButtonIcon } from "../components/ButtonIcon";
import { Stat } from "../components/Stat";
import { Stepper } from "../components/Stepper";
import { MealCard } from "../components/MealCard";
import { GroceryRow } from "../components/GroceryRow";
import { InsightCard } from "../components/InsightCard";
import { ScoreboardCard, type CompareSide } from "../components/ScoreboardCard";
import { compareMeals } from "../lib/compareMeals";
import { SourceLabel } from "../components/SourceLabel";
import { AllergenNote } from "../components/AllergenNote";
import { IconSearch } from "../components/icons";
import { meals } from "../data/fixtures";

function Section({ title, children }: { title: string; children: React.ReactNode }) {
  return (
    <section className="flex flex-col gap-3 border-b border-line pb-8">
      <p className="text-title text-ink">{title}</p>
      <div className="flex flex-wrap items-start gap-4">{children}</div>
    </section>
  );
}

/** A single page showing every shared component, for quick visual QA against Figma. */
export function Preview() {
  const [servings, setServings] = useState(2);
  const [checked, setChecked] = useState(false);
  const [selected, setSelected] = useState<CompareSide>("swap");
  const [salmon, tofu] = meals;

  return (
    <div className="mx-auto flex max-w-[960px] flex-col gap-8 p-6">
      <p className="text-display text-ink">Components</p>

      <Section title="Logo">
        <Logo />
        <div className="rounded-sm bg-surface-inverse p-4">
          <Logo tone="dark" />
        </div>
      </Section>

      <Section title="Button/Primary">
        <Button className="max-w-xs">Continue</Button>
        <Button tone="ink" className="max-w-xs">
          Continue
        </Button>
      </Section>

      <Section title="Chip">
        <Chip selected>High protein</Chip>
        <Chip>Quick</Chip>
        <Chip>Under $8</Chip>
      </Section>

      <Section title="Field/Search &amp; Button/Icon">
        <FieldSearch placeholder="Search meals, ingredients or needs" className="max-w-xs" />
        <ButtonIcon icon={<IconSearch className="size-5" />} label="Search" />
      </Section>

      <Section title="Card/Meal">
        <div className="w-[168px]">
          <MealCard meal={salmon} />
        </div>
        <div className="w-[168px]">
          <MealCard meal={tofu} />
        </div>
      </Section>

      <Section title="Stat &amp; Stepper">
        <Stat value="528" label="kcal" />
        <Stat value="32g" label="protein" />
        <Stat value="$4.85" label="per serving" />
        <Stepper value={servings} onChange={setServings} />
      </Section>

      <Section title="Row/Grocery">
        <div className="w-80">
          <GroceryRow
            row={{ id: "1", name: "Salmon fillet", unit: "g", quantity: 300, price: 4.85, aisle: "Meat & fish" }}
            checked={checked}
            onToggle={() => setChecked((v) => !v)}
          />
        </div>
      </Section>

      <Section title="Card/Insight">
        <div className="w-80">
          <InsightCard
            tone="dark"
            eyebrow="Mimi pick · Save $1.90"
            title="Swap salmon for sesame tofu tonight"
            subtitle="Still 24g protein"
            onClick={() => {}}
          />
        </div>
        <div className="w-80">
          <InsightCard tone="mint" eyebrow="Mimi pick · Save $1.90" title="Swap salmon for sesame tofu tonight" subtitle="Still 24g protein" />
        </div>
      </Section>

      <Section title="Card/Scoreboard">
        <div className="w-full max-w-[358px]">
          <ScoreboardCard
            original={salmon}
            swap={tofu}
            comparison={compareMeals(salmon, tofu)}
            selected={selected}
            onSelect={setSelected}
          />
        </div>
      </Section>

      <Section title="Disclosures">
        <SourceLabel />
        <AllergenNote />
      </Section>
    </div>
  );
}
