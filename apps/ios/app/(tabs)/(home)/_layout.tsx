import { Stack } from 'expo-router';
import { largeTitleScreenOptions } from '@/navigation';

export default function HomeStack() {
  return (
    <Stack screenOptions={largeTitleScreenOptions}>
      <Stack.Screen name="index" options={{ title: 'Home' }} />
    </Stack>
  );
}
