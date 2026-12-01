import type { ConfigContext, ExpoConfig } from 'expo/config';

// 1. Your reverse-domain identifier (e.g. club.yourdomain.in). Change it before the
//    first build: Apple ties the app to it.
const BASE_BUNDLE_ID = process.env.APP_BUNDLE_ID ?? 'com.example.inclub';
// 2. Paste the ID that `eas init` prints. It isn't a secret.
const EAS_PROJECT_ID = process.env.EAS_PROJECT_ID ?? '';

// development: the dev client you install on your phone; preview: internal test builds;
// production: TestFlight and the App Store. Each installs side by side.
const variant = process.env.APP_VARIANT ?? 'development';
const suffix = variant === 'production' ? '' : `.${variant}`;
const displayName =
  variant === 'production' ? 'In' : variant === 'preview' ? 'In (Preview)' : 'In (Dev)';

const background = '#0E0D0C';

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
    bundleIdentifier: `${BASE_BUNDLE_ID}${suffix}`,
    supportsTablet: false,
    config: { usesNonExemptEncryption: false },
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
    eas: EAS_PROJECT_ID ? { projectId: EAS_PROJECT_ID } : {},
  },
});
