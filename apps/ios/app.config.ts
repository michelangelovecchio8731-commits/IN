import type { ConfigContext, ExpoConfig } from 'expo/config';

// The app's permanent identifier with Apple. Members never see it, but it can't change
// once the app is on TestFlight, so change it before the first build if you want a
// different one (any reverse-domain string you control, e.g. com.yourcompany.in).
const BASE_BUNDLE_ID = process.env.APP_BUNDLE_ID ?? 'com.inmembers.app';

// development: the dev client for local work; preview: internal test builds;
// production: TestFlight and the App Store. Each installs side by side.
const variant = process.env.APP_VARIANT ?? 'development';
const suffix = variant === 'production' ? '' : `.${variant}`;
const displayName =
  variant === 'production' ? 'In' : variant === 'preview' ? 'In (Preview)' : 'In (Dev)';

const background = '#0E0D0C';

// `config` holds app.json, where `eas init` saves the Expo project ID (and owner).
// Everything below merges with it rather than replacing it.
export default ({ config }: ConfigContext): ExpoConfig => ({
  ...config,
  name: displayName,
  slug: 'in',
  scheme: variant === 'production' ? 'in' : `in-${variant}`,
  version: '0.1.0',
  orientation: 'portrait',
  icon: './assets/icon.png',
  userInterfaceStyle: 'automatic',
  backgroundColor: background,
  ios: {
    ...config.ios,
    bundleIdentifier: `${BASE_BUNDLE_ID}${suffix}`,
    supportsTablet: false,
    config: { ...config.ios?.config, usesNonExemptEncryption: false },
  },
  plugins: [
    'expo-router',
    [
      'expo-font',
      {
        fonts: [
          './assets/fonts/CormorantGaramond-Medium.ttf',
          './assets/fonts/CormorantGaramond-MediumItalic.ttf',
          './assets/fonts/CormorantGaramond-SemiBold.ttf',
        ],
      },
    ],
    [
      'expo-splash-screen',
      {
        backgroundColor: background,
        image: './assets/splash-icon.png',
        imageWidth: 112,
      },
    ],
  ],
  extra: {
    ...config.extra,
    eas: {
      ...config.extra?.eas,
      ...(process.env.EAS_PROJECT_ID ? { projectId: process.env.EAS_PROJECT_ID } : {}),
    },
  },
});
