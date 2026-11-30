import type { SVGProps } from "react";

type IconProps = SVGProps<SVGSVGElement>;

const base = (viewBox: string, strokeWidth: number) => ({
  viewBox,
  fill: "none" as const,
  stroke: "currentColor",
  strokeWidth,
  strokeLinecap: "round" as const,
  strokeLinejoin: "round" as const,
});

export function IconSearch(props: IconProps) {
  return (
    <svg {...base("0 0 20 20", 1.5)} {...props}>
      <path d="M14.1667 8.75C14.1667 11.7415 11.7415 14.1667 8.75 14.1667C5.75846 14.1667 3.33333 11.7415 3.33333 8.75C3.33333 5.75846 5.75846 3.33333 8.75 3.33333C11.7415 3.33333 14.1667 5.75846 14.1667 8.75Z" />
      <path d="M13.3333 13.3333L17.0833 17.0833" />
    </svg>
  );
}

export function IconHome(props: IconProps) {
  return (
    <svg {...base("0 0 22 22", 1.65)} {...props}>
      <path d="M2.75 9.625L11 2.75L19.25 9.625" />
      <path d="M4.58333 8.70833V18.3333H17.4167V8.70833" />
      <path d="M9.16667 18.3333V12.8333H12.8333V18.3333" />
    </svg>
  );
}

export function IconCompare(props: IconProps) {
  return (
    <svg {...base("0 0 22 22", 1.65)} {...props}>
      <path d="M3.66667 7.33333H17.4167M13.75 11L17.4167 7.33333L13.75 3.66667" />
      <path d="M18.3333 14.6667H4.58333M8.25 18.3333L4.58333 14.6667L8.25 11" />
    </svg>
  );
}

export function IconList(props: IconProps) {
  return (
    <svg {...base("0 0 22 22", 1.65)} {...props}>
      <path d="M8.25 5.5H18.3333M8.25 11H18.3333M8.25 16.5H18.3333" />
      <path d="M3.66667 5.5H3.67583M3.66667 11H3.67583M3.66667 16.5H3.67583" />
    </svg>
  );
}

export function IconHeart(props: IconProps) {
  return (
    <svg {...base("0 0 22 22", 1.65)} {...props}>
      <path d="M19.0667 4.30833C18.5981 3.83717 18.0411 3.46326 17.4276 3.20812C16.814 2.95298 16.1561 2.82163 15.4917 2.82163C14.8272 2.82163 14.1693 2.95298 13.5558 3.20812C12.9422 3.46326 12.3852 3.83717 11.9167 4.30833L11 5.31667L9.99167 4.30833C9.04352 3.36018 7.75755 2.82752 6.41667 2.82752C5.07578 2.82752 3.78982 3.36018 2.84167 4.30833C1.89352 5.25648 1.36085 6.54245 1.36085 7.88333C1.36085 9.22422 1.89352 10.5102 2.84167 11.4583L11 19.25L19.0667 11.4583C19.5378 10.9898 19.9117 10.4328 20.1669 9.81924C20.422 9.20571 20.5534 8.5478 20.5534 7.88333C20.5534 7.21887 20.422 6.56096 20.1669 5.94743C19.9117 5.3339 19.5378 4.77686 19.0667 4.30833Z" />
    </svg>
  );
}

export function IconMinus(props: IconProps) {
  return (
    <svg {...base("0 0 18 18", 1.35)} {...props}>
      <path d="M3.75 9H14.25" />
    </svg>
  );
}

export function IconPlus(props: IconProps) {
  return (
    <svg {...base("0 0 18 18", 1.35)} {...props}>
      <path d="M9 3.75V14.25M3.75 9H14.25" />
    </svg>
  );
}

export function IconCircle(props: IconProps) {
  return (
    <svg {...base("0 0 22 22", 1.65)} {...props}>
      <path d="M18.3333 11C18.3333 15.0501 15.0501 18.3333 11 18.3333C6.94991 18.3333 3.66667 15.0501 3.66667 11C3.66667 6.94991 6.94991 3.66667 11 3.66667C15.0501 3.66667 18.3333 6.94991 18.3333 11Z" />
    </svg>
  );
}

export function IconCircleCheck(props: IconProps) {
  return (
    <svg viewBox="0 0 22 22" fill="none" {...props}>
      <circle cx="11" cy="11" r="9.17" fill="currentColor" />
      <path d="M7.33 11.2L9.7 13.5L14.7 8.5" stroke="var(--color-on-dark, #fff8ec)" strokeWidth={1.65} strokeLinecap="round" strokeLinejoin="round" />
    </svg>
  );
}

export function IconSparkle(props: IconProps) {
  return (
    <svg viewBox="0 0 12 12" fill="currentColor" {...props}>
      <path d="M6 1.5L7.2 4.8L10.5 6L7.2 7.2L6 10.5L4.8 7.2L1.5 6L4.8 4.8L6 1.5Z" />
    </svg>
  );
}

export function IconChevronRight(props: IconProps) {
  return (
    <svg {...base("0 0 18 18", 1.65)} {...props}>
      <path d="M6.75 3.75L12.25 9L6.75 14.25" />
    </svg>
  );
}

export function IconChevronLeft(props: IconProps) {
  return (
    <svg {...base("0 0 18 18", 1.65)} {...props}>
      <path d="M11.25 3.75L5.75 9L11.25 14.25" />
    </svg>
  );
}

export function IconShare(props: IconProps) {
  return (
    <svg {...base("0 0 20 20", 1.6)} {...props}>
      <path d="M10 12.5V3M6.5 6.5 10 3l3.5 3.5" />
      <path d="M6 9.5H5a1.5 1.5 0 0 0-1.5 1.5v5A1.5 1.5 0 0 0 5 17.5h10a1.5 1.5 0 0 0 1.5-1.5v-5A1.5 1.5 0 0 0 15 9.5h-1" />
    </svg>
  );
}

export function IconAlert(props: IconProps) {
  return (
    <svg {...base("0 0 22 22", 1.65)} {...props}>
      <path d="M11 7.33V11.92" />
      <path d="M11 15.13h.01" />
      <path d="M9.55 3.49 1.9 16.5a1.83 1.83 0 0 0 1.57 2.75h15.06a1.83 1.83 0 0 0 1.57-2.75L12.45 3.49a1.83 1.83 0 0 0-3.1 0Z" />
    </svg>
  );
}
