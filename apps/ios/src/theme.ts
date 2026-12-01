import type { TextStyle } from 'react-native';
import { palettes, radii, spacing, typography, type ThemeName } from '@in/core/tokens';

// The app opens in dark. Milestone 4 adds the Profile setting (dark, light, system).
export const themeName: ThemeName = 'dark';
export const colors = palettes[themeName];
export { radii, spacing };

// PostScript names of the fonts embedded by the expo-font config plugin.
export const fontFamilies = {
  serif: 'CormorantGaramond-Medium',
  serifItalic: 'CormorantGaramond-MediumItalic',
  serifBold: 'CormorantGaramond-SemiBold',
} as const;

type TypographyKey = keyof typeof typography;

function toTextStyle(key: TypographyKey): TextStyle {
  const t = typography[key];
  const serif = t.family === 'serif';
  return {
    // Sans text uses the system font (SF Pro), which follows Dynamic Type.
    fontFamily: serif
      ? t.weight === '600'
        ? fontFamilies.serifBold
        : fontFamilies.serif
      : undefined,
    fontWeight: serif ? undefined : t.weight,
    fontSize: t.size,
    lineHeight: t.lineHeight,
    letterSpacing: t.letterSpacing,
    color: colors.text,
  };
}

export const type = Object.fromEntries(
  (Object.keys(typography) as TypographyKey[]).map((key) => [key, toTextStyle(key)]),
) as Record<TypographyKey, TextStyle>;
