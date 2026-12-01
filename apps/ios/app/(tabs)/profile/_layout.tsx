import { Stack } from 'expo-router';
import { largeTitleScreenOptions } from '@/navigation';

export default function ProfileStack() {
  return (
    <Stack screenOptions={largeTitleScreenOptions}>
      <Stack.Screen name="index" options={{ title: 'Profile' }} />
    </Stack>
  );
}
