import { describe, expect, it } from "vitest";
import { buildList, groupByAisle } from "./buildList";
import { listShareText } from "./shareText";
import { aisleFor } from "../data/aisles";
import { meals } from "../data/fixtures";

const tofuBowl = meals.find((m) => m.id === "sesame-tofu-bowl")!;

describe("aisles", () => {
  it("knows the aisle of every seeded ingredient", () => {
    const unknown = meals.flatMap((m) => m.ingredients).filter((i) => aisleFor(i.name) === "Other");
    expect(unknown.map((i) => i.name)).toEqual([]);
  });

  it("groups rows in store order and keeps every row", () => {
    const list = buildList([tofuBowl], 1);
    const groups = groupByAisle(list.rows);

    expect(groups.map((g) => g.aisle)).toEqual(["Produce", "Dairy & eggs", "Grains & pasta", "Pantry"]);
    expect(groups.flatMap((g) => g.rows)).toHaveLength(list.rows.length);
  });
});

describe("listShareText", () => {
  it("lists every row with its price and the total from the same data", () => {
    const list = buildList([tofuBowl], 2);
    const text = listShareText(tofuBowl, 2, list);

    expect(text).toContain("Sesame tofu bowl · 2 servings");
    expect(text).toContain("Firm tofu, 400g · $2.40");
    expect(text).toContain(`Estimated total: $${list.total.toFixed(2)}`);
    expect(text).toContain("Sample prices · Nov 2026");
    expect(text.split("\n").filter((l) => l.startsWith("☐ "))).toHaveLength(list.rows.length);
  });
});
