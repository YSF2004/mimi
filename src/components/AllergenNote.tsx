import { IconAlert } from "./icons";

/** Required disclosure: Mimi never claims anything about allergens or health outcomes. */
export function AllergenNote({ className }: { className?: string }) {
  return (
    <p className={`flex items-start gap-2 text-body-sm text-ink-muted ${className ?? ""}`}>
      <IconAlert className="mt-0.5 size-4 shrink-0" />
      Check labels for allergens.
    </p>
  );
}
