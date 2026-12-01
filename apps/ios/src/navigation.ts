import type { ComponentProps } from 'react';
import type { Stack } from 'expo-router';
import { colors, fontFamilies } from './theme';

type StackScreenOptions = NonNullable<ComponentProps<typeof Stack>['screenOptions']>;

/** Native iOS large titles in the serif, over a transparent (glass) header. */
export const largeTitleScreenOptions: StackScreenOptions = {
  headerLargeTitle: true,
  headerTransparent: true,
  headerShadowVisible: false,
  headerLargeTitleShadowVisible: false,
  headerBlurEffect: 'systemChromeMaterialDark',
  headerTintColor: colors.accent,
  headerLargeTitleStyle: { fontFamily: fontFamilies.serif, color: colors.text },
  headerTitleStyle: { fontFamily: fontFamilies.serifBold, color: colors.text },
  contentStyle: { backgroundColor: colors.background },
};
