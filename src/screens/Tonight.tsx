import { useMemo, useState } from "react";
import { useNavigate } from "react-router-dom";
import { Logo } from "../components/Logo";
import { MealPhoto } from "../components/MealPhoto";
import { EmptyView } from "../components/StateViews";
import { IconShare } from "../components/icons";
import { meals, featuredMealId } from "../data/fixtures";
import { buildReceipt, type Receipt } from "../lib/receipt";
import { renderReceiptImage } from "../lib/receiptImage";
import { swapPairs } from "../lib/swapPairs";
import { useAppState } from "../state/AppState";
import type { Meal } from "../data/types";

const toneClass: Record<Receipt["rows"][number]["tone"], string> = {
  accent: "text-accent",
  ink: "text-ink",
  savings: "text-savings",
};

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

type ShareState = "idle" | "working" | "saved" | "failed";

/** Home: tonight's swap, printed as a receipt. Screen and shared image both come from buildReceipt. */
export function Tonight() {
  const navigate = useNavigate();
  const { setCurrentMealId, setChosenMealId } = useAppState();
  const pairs = useMemo(() => swapPairs(meals, featuredMealId), []);
  const [index, setIndex] = useState(0);
  const [shareState, setShareState] = useState<ShareState>("idle");

  if (pairs.length === 0) {
    return <EmptyView title="No swaps tonight" description="Every meal is already its best version." />;
  }

  const { original, swap } = pairs[index % pairs.length];
  const date = new Date()
    .toLocaleDateString("en-US", { weekday: "short", day: "2-digit", month: "short" })
    .toUpperCase();
  const receipt = buildReceipt(original, swap, date);

  function choose(meal: Meal) {
    setCurrentMealId(original.id);
    setChosenMealId(meal.id);
    navigate("/list");
  }

  async function shareReceipt() {
    setShareState("working");
    try {
      const footer = `Made with mimi · ${window.location.host}${import.meta.env.BASE_URL}`.replace(/\/$/, "");
      const blob = await renderReceiptImage(receipt, original, swap, footer);
      const file = new File([blob], `mimi-swap-${swap.id}.png`, { type: "image/png" });
      if (navigator.canShare?.({ files: [file] })) {
        await navigator.share({ files: [file], text: receipt.shareText });
        setShareState("idle");
        return;
      }
      const url = URL.createObjectURL(blob);
      const link = document.createElement("a");
      link.href = url;
      link.download = file.name;
      link.click();
      setTimeout(() => URL.revokeObjectURL(url), 1000);
      setShareState("saved");
    } catch (error) {
      // Closing the share sheet is not a failure.
      setShareState(error instanceof DOMException && error.name === "AbortError" ? "idle" : "failed");
    }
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
        <p className="text-receipt mt-0.5 text-center text-ink-muted">Per serving · {receipt.dateLabel}</p>

        <Rule />
        {receipt.items.map((item) => (
          <div key={item.label} className="grid grid-cols-[64px_1fr_auto] items-baseline gap-2 py-1">
            <span className="text-receipt-caps text-ink-muted">{item.label}</span>
            <span className={`text-receipt truncate ${item.struck ? "text-ink-muted line-through" : "text-ink"}`}>{item.name}</span>
            <span className={`text-receipt ${item.struck ? "text-ink-muted line-through" : "text-ink"}`}>{item.price}</span>
          </div>
        ))}
        <Rule />

        <dl className="flex flex-col gap-2">
          {receipt.rows.map((row) => (
            <div key={row.label} className="grid grid-cols-[64px_1fr_auto] items-baseline gap-2">
              <dt className="text-receipt-caps text-ink-muted">{row.label}</dt>
              <dd className="text-receipt text-ink">{row.change}</dd>
              <dd className={`text-receipt-caps ${toneClass[row.tone]}`}>{row.delta}</dd>
            </div>
          ))}
        </dl>

        <Rule variant="double" />
        <div className="flex items-baseline justify-between">
          <span className="text-receipt-caps text-ink">You save</span>
          <span className="font-mono text-[34px] font-semibold leading-10 tracking-tight text-savings tabular-nums">
            {receipt.savings}
          </span>
        </div>
        <Rule />

        {receipt.finePrint.map((line) => (
          <p key={line} className="text-receipt text-center text-ink-muted">
            {line}
          </p>
        ))}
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
            onClick={() => {
              setShareState("idle");
              setIndex((i) => i + 1);
            }}
            className="text-label min-h-[48px] rounded-pill border border-on-dark/30 px-4 text-on-dark hover:bg-on-dark/10"
          >
            Another swap →
          </button>
        </div>
        <button
          type="button"
          onClick={shareReceipt}
          disabled={shareState === "working"}
          className="text-label inline-flex min-h-[48px] items-center justify-center gap-2 rounded-pill bg-on-dark/10 px-4 text-on-dark hover:bg-on-dark/15 disabled:opacity-60"
        >
          <IconShare className="size-4" />
          {shareState === "working"
            ? "Printing your receipt…"
            : shareState === "saved"
              ? "Saved to your downloads"
              : "Share this receipt"}
        </button>
        {shareState === "failed" && (
          <p className="text-body-sm text-center text-on-dark/80" role="alert">
            The image couldn’t be made on this device. Try again, or take a screenshot instead.
          </p>
        )}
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
