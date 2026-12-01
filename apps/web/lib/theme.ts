import type { CSSProperties } from 'react';
import { palettes, type Palette, type ThemeName } from '@in/core/tokens';

const toKebab = (key: string) => key.replace(/[A-Z]/g, (c) => `-${c.toLowerCase()}`);

/** CSS custom properties (--in-background, --in-text, ...) for a theme. */
export function themeVariables(theme: ThemeName): CSSProperties {
  const palette: Palette = palettes[theme];
  return Object.fromEntries(
    Object.entries(palette).map(([key, value]) => [`--in-${toKebab(key)}`, value]),
  ) as CSSProperties;
}
