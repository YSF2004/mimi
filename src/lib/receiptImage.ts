import type { Meal } from "../data/types";
import type { Receipt } from "./receipt";

const W = 1080;
const H = 1350;
const C = {
  bg: "#14261e",
  paper: "#fffdf8",
  ink: "#14261e",
  muted: "#5a675f",
  onDark: "#fff8ec",
  accent: "#1f7a4d",
  savings: "#b4510f",
  highlight: "#f4b25f",
};
const MONO = '"IBM Plex Mono", ui-monospace, monospace';
const SERIF = 'Fraunces, Georgia, serif';
const toneColor = { accent: C.accent, ink: C.ink, savings: C.savings } as const;

async function loadFonts() {
  if (!("fonts" in document)) return;
  await Promise.all([
    document.fonts.load(`500 30px ${MONO}`),
    document.fonts.load(`600 30px ${MONO}`),
    document.fonts.load(`600 84px ${SERIF}`),
  ]);
}

async function loadImage(src: string): Promise<HTMLImageElement> {
  const img = new Image();
  img.src = src;
  await img.decode();
  return img;
}

function drawLogoMark(ctx: CanvasRenderingContext2D, x: number, y: number, size: number) {
  ctx.save();
  ctx.translate(x, y);
  ctx.scale(size / 32, size / 32);
  ctx.fillStyle = C.accent;
  ctx.fill(new Path2D("M22 0H10C4.47715 0 0 4.47715 0 10V22C0 27.5228 4.47715 32 10 32H22C27.5228 32 32 27.5228 32 22V10C32 4.47715 27.5228 0 22 0Z"));
  ctx.fillStyle = C.onDark;
  ctx.fill(new Path2D("M8.5 23.5C8.5 14.5 14 8.5 24 8.5C24 18.5 18.5 24.5 8.5 23.5Z"));
  ctx.strokeStyle = C.accent;
  ctx.lineWidth = 1.6;
  ctx.lineCap = "round";
  ctx.stroke(new Path2D("M9 23L18.5 13.5"));
  ctx.restore();
}

async function drawMealCircle(ctx: CanvasRenderingContext2D, meal: Meal, cx: number, cy: number, r: number) {
  ctx.save();
  ctx.beginPath();
  ctx.arc(cx, cy, r, 0, Math.PI * 2);
  ctx.clip();
  if (meal.photo.startsWith("gradient:")) {
    const [, from, to] = meal.photo.split(":");
    const g = ctx.createLinearGradient(cx - r, cy - r, cx + r, cy + r);
    g.addColorStop(0, from);
    g.addColorStop(1, to);
    ctx.fillStyle = g;
    ctx.fillRect(cx - r, cy - r, r * 2, r * 2);
    ctx.fillStyle = C.onDark;
    ctx.font = `600 ${Math.round(r * 0.9)}px ${SERIF}`;
    ctx.textAlign = "center";
    ctx.textBaseline = "middle";
    ctx.fillText(meal.name.charAt(0), cx, cy + 2);
  } else {
    const img = await loadImage(meal.photo);
    ctx.drawImage(img, cx - r, cy - r, r * 2, r * 2);
  }
  ctx.restore();
}

function fitText(ctx: CanvasRenderingContext2D, text: string, maxWidth: number) {
  if (ctx.measureText(text).width <= maxWidth) return text;
  let cut = text;
  while (cut.length > 1 && ctx.measureText(`${cut}…`).width > maxWidth) cut = cut.slice(0, -1);
  return `${cut}…`;
}

function rule(ctx: CanvasRenderingContext2D, x1: number, x2: number, y: number, kind: "dashed" | "double") {
  ctx.save();
  ctx.strokeStyle = kind === "double" ? C.ink : "rgba(20,38,30,0.35)";
  ctx.lineWidth = 2;
  if (kind === "dashed") ctx.setLineDash([10, 8]);
  ctx.beginPath();
  ctx.moveTo(x1, y);
  ctx.lineTo(x2, y);
  if (kind === "double") {
    ctx.moveTo(x1, y + 7);
    ctx.lineTo(x2, y + 7);
  }
  ctx.stroke();
  ctx.restore();
}

/** Draws the swap receipt as a 1080×1350 PNG, styled like the Tonight screen. */
export async function renderReceiptImage(receipt: Receipt, original: Meal, swap: Meal, footer: string): Promise<Blob> {
  await loadFonts();
  const canvas = document.createElement("canvas");
  canvas.width = W;
  canvas.height = H;
  const ctx = canvas.getContext("2d")!;

  ctx.fillStyle = C.bg;
  ctx.fillRect(0, 0, W, H);

  // Header: logo, date, headline
  drawLogoMark(ctx, 72, 64, 64);
  ctx.fillStyle = C.onDark;
  ctx.textBaseline = "alphabetic";
  ctx.font = `600 58px ${SERIF}`;
  ctx.fillText("mimi", 152, 114);
  ctx.font = `600 28px ${MONO}`;
  ctx.textAlign = "right";
  ctx.globalAlpha = 0.7;
  ctx.fillText(receipt.dateLabel, W - 72, 108);
  ctx.globalAlpha = 1;
  ctx.textAlign = "left";
  ctx.font = `600 84px ${SERIF}`;
  ctx.fillText("Tonight’s swap.", 72, 236);

  // Meal photos with an arrow between
  ctx.globalAlpha = 0.6;
  await drawMealCircle(ctx, original, 420, 352, 70);
  ctx.globalAlpha = 1;
  await drawMealCircle(ctx, swap, 680, 352, 86);
  ctx.strokeStyle = C.highlight;
  ctx.lineWidth = 10;
  ctx.beginPath();
  ctx.arc(680, 352, 91, 0, Math.PI * 2);
  ctx.stroke();
  ctx.fillStyle = C.highlight;
  ctx.font = `600 40px ${MONO}`;
  ctx.textAlign = "center";
  ctx.fillText("→", 550, 366);

  // Receipt paper with a zigzag bottom edge
  const px = 90;
  const pw = W - 180;
  const top = 474;
  const bottom = 1196;
  const tooth = 20;
  ctx.fillStyle = C.paper;
  ctx.beginPath();
  ctx.moveTo(px, top);
  ctx.lineTo(px + pw, top);
  ctx.lineTo(px + pw, bottom);
  for (let x = px + pw; x > px; x -= tooth * 2) {
    ctx.lineTo(x - tooth, bottom + tooth);
    ctx.lineTo(Math.max(px, x - tooth * 2), bottom);
  }
  ctx.closePath();
  ctx.fill();

  const left = px + 56;
  const right = px + pw - 56;
  const nameX = left + 150;
  let y = top + 70;

  ctx.textAlign = "center";
  ctx.fillStyle = C.ink;
  ctx.font = `600 30px ${MONO}`;
  ctx.fillText("MIMI · TONIGHT’S SWAP", W / 2, y);
  y += 42;
  ctx.fillStyle = C.muted;
  ctx.font = `500 26px ${MONO}`;
  ctx.fillText(`Per serving · ${receipt.dateLabel}`, W / 2, y);
  y += 30;
  rule(ctx, left, right, y, "dashed");
  y += 54;

  for (const item of receipt.items) {
    ctx.textAlign = "left";
    ctx.fillStyle = C.muted;
    ctx.font = `600 26px ${MONO}`;
    ctx.fillText(item.label.toUpperCase(), left, y);
    ctx.font = `500 30px ${MONO}`;
    ctx.fillStyle = item.struck ? C.muted : C.ink;
    const priceWidth = ctx.measureText(item.price).width;
    const name = fitText(ctx, item.name, right - nameX - priceWidth - 24);
    ctx.fillText(name, nameX, y);
    ctx.textAlign = "right";
    ctx.fillText(item.price, right, y);
    if (item.struck) {
      ctx.fillRect(nameX, y - 10, ctx.measureText(name).width, 2);
      ctx.fillRect(right - priceWidth, y - 10, priceWidth, 2);
    }
    y += 48;
  }
  y -= 14;
  rule(ctx, left, right, y, "dashed");
  y += 54;

  for (const row of receipt.rows) {
    ctx.textAlign = "left";
    ctx.fillStyle = C.muted;
    ctx.font = `600 26px ${MONO}`;
    ctx.fillText(row.label.toUpperCase(), left, y);
    ctx.fillStyle = C.ink;
    ctx.font = `500 30px ${MONO}`;
    ctx.fillText(row.change, nameX, y);
    ctx.textAlign = "right";
    ctx.fillStyle = toneColor[row.tone];
    ctx.font = `600 28px ${MONO}`;
    ctx.fillText(row.delta.toUpperCase(), right, y);
    y += 48;
  }
  y -= 14;
  rule(ctx, left, right, y, "double");
  y += 92;

  ctx.textAlign = "left";
  ctx.fillStyle = C.ink;
  ctx.font = `600 30px ${MONO}`;
  ctx.fillText("YOU SAVE", left, y - 8);
  ctx.textAlign = "right";
  ctx.fillStyle = C.savings;
  ctx.font = `600 88px ${MONO}`;
  ctx.fillText(receipt.savings, right, y);
  y += 34;
  rule(ctx, left, right, y, "dashed");
  y += 48;

  ctx.textAlign = "center";
  ctx.fillStyle = C.muted;
  ctx.font = `500 26px ${MONO}`;
  for (const line of receipt.finePrint) {
    ctx.fillText(line, W / 2, y);
    y += 38;
  }

  // Footer under the paper
  ctx.fillStyle = C.onDark;
  ctx.globalAlpha = 0.75;
  ctx.font = `500 28px ${MONO}`;
  ctx.fillText(footer, W / 2, H - 70);
  ctx.globalAlpha = 1;

  return new Promise((resolve, reject) =>
    canvas.toBlob((blob) => (blob ? resolve(blob) : reject(new Error("Could not create the image"))), "image/png"),
  );
}
