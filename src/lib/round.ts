/** Rounds to 2 decimal places, avoiding floating point artifacts like 1.9000000000000004. */
export function round2(value: number): number {
  return Math.round((value + Number.EPSILON) * 100) / 100;
}
