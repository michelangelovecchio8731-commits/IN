import { useEffect } from 'react';
import { Appearance } from 'react-native';
import { Stack } from 'expo-router';
import * as SplashScreen from 'expo-splash-screen';
import { StatusBar } from 'expo-status-bar';
import { colors, themeName } from '@/theme';

// Fonts are embedded at build time (expo-font plugin), so there's nothing to wait for.
void SplashScreen.preventAutoHideAsync();

// Native chrome (tab bar, headers, sheets) follows our theme, not the phone's setting.
Appearance.setColorScheme(themeName);

export default function RootLayout() {
  useEffect(() => {
    void SplashScreen.hideAsync();
  }, []);

  return (
    <>
      <StatusBar style={themeName === 'dark' ? 'light' : 'dark'} />
      <Stack
        screenOptions={{ headerShown: false, contentStyle: { backgroundColor: colors.background } }}
      />
    </>
  );
}
