import { describe, expect, it } from 'vitest';
import { contrastRatio, palettes, type ThemeName } from '../src/tokens';

const themes: ThemeName[] = ['dark', 'light'];
const AA_TEXT = 4.5;

describe('design tokens', () => {
  it.each(themes)('%s: every text colour meets WCAG AA on every background', (theme) => {
    const p = palettes[theme];
    for (const bg of [p.background, p.surface, p.surfaceRaised]) {
      for (const fg of [p.text, p.textSecondary, p.textTertiary, p.accent]) {
        expect(contrastRatio(fg, bg), `${fg} on ${bg}`).toBeGreaterThanOrEqual(AA_TEXT);
      }
    }
  });

  it.each(themes)('%s: text on the accent colour is legible', (theme) => {
    const p = palettes[theme];
    expect(contrastRatio(p.onAccent, p.accent)).toBeGreaterThanOrEqual(AA_TEXT);
  });

  it.each(themes)('%s: destructive actions are readable', (theme) => {
    const p = palettes[theme];
    expect(contrastRatio(p.danger, p.background)).toBeGreaterThanOrEqual(AA_TEXT);
  });

  it('computes known contrast ratios', () => {
    expect(contrastRatio('#000000', '#FFFFFF')).toBeCloseTo(21, 5);
    expect(contrastRatio('#777777', '#777777')).toBe(1);
  });
});
