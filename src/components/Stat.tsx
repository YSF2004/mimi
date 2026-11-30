type StatProps = {
  value: string;
  label: string;
  className?: string;
};

export function Stat({ value, label, className }: StatProps) {
  return (
    <div className={`flex flex-col items-center gap-0.5 ${className ?? ""}`}>
      <p className="text-data text-ink">{value}</p>
      <p className="text-body-sm text-ink-muted">{label}</p>
    </div>
  );
}
