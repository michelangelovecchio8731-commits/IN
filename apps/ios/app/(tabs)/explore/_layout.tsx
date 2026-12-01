import { Stack } from 'expo-router';
import { largeTitleScreenOptions } from '@/navigation';

export default function ExploreStack() {
  return (
    <Stack screenOptions={largeTitleScreenOptions}>
      <Stack.Screen name="index" options={{ title: 'Explore' }} />
    </Stack>
  );
}
