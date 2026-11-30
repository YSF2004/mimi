type LogoMarkProps = {
  size?: number;
  className?: string;
};

export function LogoMark({ size = 32, className }: LogoMarkProps) {
  return (
    <svg
      width={size}
      height={size}
      viewBox="0 0 32 32"
      fill="none"
      className={className}
      aria-hidden="true"
    >
      <path
        d="M22 0H10C4.47715 0 0 4.47715 0 10V22C0 27.5228 4.47715 32 10 32H22C27.5228 32 32 27.5228 32 22V10C32 4.47715 27.5228 0 22 0Z"
        fill="#1F7A4D"
      />
      <path d="M8.5 23.5C8.5 14.5 14 8.5 24 8.5C24 18.5 18.5 24.5 8.5 23.5Z" fill="#FFF8EC" />
      <path d="M9 23L18.5 13.5" strokeWidth={1.6} strokeLinecap="round" stroke="#1F7A4D" />
    </svg>
  );
}

type LogoProps = {
  size?: number;
  tone?: "light" | "dark";
  className?: string;
};

/** The "mimi" lockup: leaf mark + lowercase Fraunces wordmark. */
export function Logo({ size = 32, tone = "light", className }: LogoProps) {
  const textColor = tone === "dark" ? "text-on-dark" : "text-ink";

  return (
    <div className={`flex items-center gap-2 ${className ?? ""}`}>
      <LogoMark size={size} />
      <span
        className={`font-display ${textColor}`}
        style={{ fontSize: size, lineHeight: 1, letterSpacing: -size * 0.03 }}
      >
        mimi
      </span>
    </div>
  );
}
