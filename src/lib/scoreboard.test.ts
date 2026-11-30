import { describe, expect, it } from "vitest";
import { scoreboardRows } from "./scoreboard";
import type { Meal } from "../data/types";

function meal(overrides: Partial<Meal>): Meal {
  return {
    id: "m",
    name: "Meal",
    description: "",
    photo: "",
    tags: [],
    timeMinutes: 20,
    proteinG: 30,
    kcal: 500,
    pricePerServing: 5,
    note: "",
    priceSource: "",
    ingredients: [],
    ...overrides,
  };
}

describe("scoreboardRows", () => {
  const salmon = meal({ id: "salmon", proteinG: 32, timeMinutes: 25, pricePerServing: 4.85 });
  const tofu = meal({ id: "tofu", proteinG: 24, timeMinutes: 30, pricePerServing: 2.95 });

  it("derives every figure on the sample comparison from the data", () => {
    const [protein, time, price] = scoreboardRows(salmon, tofu);

    expect(protein).toMatchObject({
      better: "original",
      originalBarPct: 100,
      swapBarPct: 75,
      delta: "75%",
      deltaCaption: "protein kept",
    });
    expect(time).toMatchObject({
      better: "original",
      originalBarPct: 83.3,
      swapBarPct: 100,
      delta: "+5 min",
      deltaCaption: "extra time",
    });
    expect(price).toMatchObject({
      better: "swap",
      originalBarPct: 100,
      swapBarPct: 60.8,
      delta: "39%",
      deltaCaption: "cheaper",
    });
  });

  it("calls a faster swap faster, not extra time", () => {
    const quick = meal({ timeMinutes: 15 });
    const slow = meal({ timeMinutes: 20 });
    const time = scoreboardRows(slow, quick)[1];

    expect(time).toMatchObject({ better: "swap", delta: "−5 min", deltaCaption: "faster" });
  });

  it("marks equal values as a tie", () => {
    const time = scoreboardRows(meal({ timeMinutes: 20 }), meal({ timeMinutes: 20 }))[1];
    expect(time).toMatchObject({ better: "tie", delta: "Same", deltaCaption: "same time" });
  });
});
