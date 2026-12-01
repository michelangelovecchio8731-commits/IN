// Design tokens shared by the iOS app and the website/dashboard.
// Understated luxury: near-black by default, a warm off-white light mode, one accent.
// Contrast is checked in test/tokens.test.ts (WCAG AA for every text colour).

export type ThemeName = 'dark' | 'light';

export interface Palette {
  /** Page background. */
  background: string;
  /** Cards, sheets, grouped rows. */
  surface: string;
  /** Sheets and popovers above a surface. */
  surfaceRaised: string;
  /** 1px dividers. */
  hairline: string;
  text: string;
  textSecondary: string;
  textTertiary: string;
  /** The one accent: muted brass. Used sparingly: links, selection, key actions. */
  accent: string;
  /** Text or icons placed on an accent fill. */
  onAccent: string;
  /** Errors and destructive actions only. */
  danger: string;
  /** Skeleton placeholders. */
  skeleton: string;
  skeletonHighlight: string;
  /** Scrim over photography so text stays legible. */
  scrim: string;
}

export const palettes: Record<ThemeName, Palette> = {
  dark: {
    background: '#0E0D0C',
    surface: '#171615',
    surfaceRaised: '#201E1C',
    hairline: '#2C2926',
    text: '#F2EDE4',
    textSecondary: '#BDB6AA',
    textTertiary: '#938C82',
    accent: '#B8965F',
    onAccent: '#0E0D0C',
    danger: '#D07A6E',
    skeleton: '#1C1A18',
    skeletonHighlight: '#262320',
    scrim: 'rgba(14, 13, 12, 0.55)',
  },
  light: {
    background: '#F2EDE4',
    surface: '#F8F5EF',
    surfaceRaised: '#FFFFFF',
    hairline: '#DCD4C7',
    text: '#1A1816',
    textSecondary: '#5C564E',
    textTertiary: '#6E675E',
    accent: '#7A5C30',
    onAccent: '#F8F5EF',
    danger: '#A1453B',
    skeleton: '#E7E1D6',
    skeletonHighlight: '#EFEAE1',
    scrim: 'rgba(14, 13, 12, 0.45)',
  },
};

/** The app and site open in dark; the dashboard follows the system. */
export const defaultTheme: ThemeName = 'dark';

export const fonts = {
  /** Headings and large titles. OFL licence; bundled in the app, loaded via next/font on the web. */
  serif: 'Cormorant Garamond',
  /** Body text: SF Pro on iOS (system font, scales with Dynamic Type), Inter on the web. */
  sansIOS: 'System',
  sansWeb: 'Inter',
} as const;

export interface TypeStyle {
  family: 'serif' | 'sans';
  size: number;
  lineHeight: number;
  weight: '400' | '500' | '600';
  letterSpacing: number;
}

// Sizes follow the iOS type ramp so Dynamic Type scaling feels native.
export const typography = {
  display: { family: 'serif', size: 40, lineHeight: 44, weight: '500', letterSpacing: -0.2 },
  title1: { family: 'serif', size: 32, lineHeight: 38, weight: '500', letterSpacing: -0.1 },
  title2: { family: 'serif', size: 26, lineHeight: 32, weight: '500', letterSpacing: 0 },
  title3: { family: 'serif', size: 21, lineHeight: 26, weight: '600', letterSpacing: 0 },
  headline: { family: 'sans', size: 17, lineHeight: 22, weight: '600', letterSpacing: -0.4 },
  body: { family: 'sans', size: 17, lineHeight: 24, weight: '400', letterSpacing: -0.4 },
  callout: { family: 'sans', size: 16, lineHeight: 22, weight: '400', letterSpacing: -0.3 },
  subhead: { family: 'sans', size: 15, lineHeight: 20, weight: '400', letterSpacing: -0.2 },
  footnote: { family: 'sans', size: 13, lineHeight: 18, weight: '400', letterSpacing: -0.1 },
  caption: { family: 'sans', size: 12, lineHeight: 16, weight: '500', letterSpacing: 0.4 },
} as const satisfies Record<string, TypeStyle>;

/** Generous whitespace: an 8pt rhythm with a few half steps. */
export const spacing = {
  xxs: 4,
  xs: 8,
  sm: 12,
  md: 16,
  lg: 24,
  xl: 32,
  xxl: 48,
  xxxl: 72,
  /** Side gutter on phones. */
  gutter: 20,
} as const;

export const radii = {
  sm: 8,
  md: 14,
  lg: 22,
  pill: 999,
} as const;

export const motion = {
  /** Taps, toggles. */
  fast: 160,
  /** Most transitions. */
  base: 260,
  /** Reveals, e.g. meeting your concierge. */
  slow: 420,
  /** cubic-bezier for ease-out that settles gently. */
  easing: [0.22, 1, 0.36, 1] as const,
} as const;

// ---------------------------------------------------------------------------
// Contrast (WCAG 2.x)
// ---------------------------------------------------------------------------
function channel(value: number): number {
  const c = value / 255;
  return c <= 0.04045 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4;
}

export function relativeLuminance(hex: string): number {
  const match = /^#?([0-9a-f]{2})([0-9a-f]{2})([0-9a-f]{2})$/i.exec(hex);
  if (!match) throw new Error(`Expected a #rrggbb colour, got ${hex}`);
  const [r, g, b] = [match[1], match[2], match[3]].map((h) => channel(parseInt(h as string, 16)));
  return 0.2126 * (r as number) + 0.7152 * (g as number) + 0.0722 * (b as number);
}

export function contrastRatio(foreground: string, background: string): number {
  const a = relativeLuminance(foreground);
  const b = relativeLuminance(background);
  return (Math.max(a, b) + 0.05) / (Math.min(a, b) + 0.05);
}
