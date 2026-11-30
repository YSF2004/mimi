import type { ReactNode } from "react";
import { Button } from "./Button";

export function LoadingView({ label = "Loading…" }: { label?: string }) {
  return (
    <div className="flex flex-1 flex-col items-center justify-center gap-3 px-5 py-16" role="status" aria-live="polite">
      <span className="size-8 animate-spin rounded-pill border-2 border-line border-t-accent motion-reduce:animate-none" />
      <p className="text-body-sm text-ink-muted">{label}</p>
    </div>
  );
}

type EmptyViewProps = {
  title: string;
  description?: string;
  action?: ReactNode;
};

export function EmptyView({ title, description, action }: EmptyViewProps) {
  return (
    <div className="flex flex-1 flex-col items-center justify-center gap-2 px-6 py-16 text-center">
      <p className="text-heading text-ink">{title}</p>
      {description ? <p className="text-body text-ink-muted">{description}</p> : null}
      {action}
    </div>
  );
}

type ErrorViewProps = {
  title?: string;
  description?: string;
  onRetry?: () => void;
};

export function ErrorView({
  title = "Something went wrong",
  description = "That didn't load. Mind trying again?",
  onRetry,
}: ErrorViewProps) {
  return (
    <div className="flex flex-1 flex-col items-center justify-center gap-4 px-6 py-16 text-center">
      <p className="text-heading text-ink">{title}</p>
      <p className="text-body text-ink-muted">{description}</p>
      {onRetry ? (
        <Button tone="ink" fullWidth={false} onClick={onRetry} className="px-8">
          Try again
        </Button>
      ) : null}
    </div>
  );
}
