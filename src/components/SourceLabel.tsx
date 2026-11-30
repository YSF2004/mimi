type SourceLabelProps = {
  text?: string;
  className?: string;
};

/** The required "Sample prices · <date>" disclosure, never implying live prices. */
export function SourceLabel({ text = "Sample prices · Nov 2026", className }: SourceLabelProps) {
  return <p className={`text-body-sm text-ink-muted ${className ?? ""}`}>{text}</p>;
}
