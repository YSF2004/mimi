type MealPhotoProps = {
  photo: string;
  name: string;
  className?: string;
  /** Set for the hero/featured image that is likely the LCP element, so it isn't lazy-loaded. */
  priority?: boolean;
};

/**
 * Renders a meal's photo. Fixture meals without a real stock photo carry a
 * `gradient:<from>:<to>` token instead of a URL, rendered as a tasteful
 * monogram tile rather than a fabricated photo.
 */
export function MealPhoto({ photo, name, className, priority = false }: MealPhotoProps) {
  if (photo.startsWith("gradient:")) {
    const [, from, to] = photo.split(":");
    return (
      <div
        className={`flex items-center justify-center overflow-hidden ${className ?? ""}`}
        style={{ background: `linear-gradient(135deg, ${from}, ${to})` }}
        role="img"
        aria-label={name}
      >
        <span className="font-display text-on-dark/90" style={{ fontSize: "clamp(28px, 30%, 56px)" }}>
          {name.charAt(0)}
        </span>
      </div>
    );
  }

  return (
    <img
      src={photo}
      alt={name}
      className={`object-cover ${className ?? ""}`}
      loading={priority ? "eager" : "lazy"}
      fetchPriority={priority ? "high" : "auto"}
    />
  );
}
