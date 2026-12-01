import { describe, expect, it } from "vitest";
import { buildReceipt } from "./receipt";
import { meals } from "../data/fixtures";

const salmon = meals.find((m) => m.id === "miso-salmon-bowl")!;
const tofu = meals.find((m) => m.id === "sesame-tofu-bowl")!;

describe("buildReceipt", () => {
  const receipt = buildReceipt(salmon, tofu, "TUE, DEC 01");

  it("prints the craving struck through and the swap, with their prices", () => {
    expect(receipt.items).toEqual([
      { label: "Craving", name: "Miso salmon bowl", price: "$4.85", struck: true },
      { label: "Swap", name: "Sesame tofu bowl", price: "$2.95", struck: false },
    ]);
  });

  it("derives every row and the total from the meal data", () => {
    expect(receipt.rows.map((r) => [r.label, r.change, r.delta])).toEqual([
      ["Protein", "32g → 24g", "75% kept"],
      ["Time", "25 min → 30 min", "+5 min"],
      ["Price", "$4.85 → $2.95", "39% less"],
    ]);
    expect(receipt.savings).toBe("$1.90");
  });

  it("keeps the price disclosure in both the fine print and the share text", () => {
    expect(receipt.finePrint).toContain("Sample prices · Nov 2026");
    expect(receipt.shareText).toContain("kept 75% of the protein and saved $1.90 (39% less)");
    expect(receipt.shareText).toContain("Sample prices · Nov 2026");
  });
});
