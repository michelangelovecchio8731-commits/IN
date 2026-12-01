import { Stack } from 'expo-router';
import { largeTitleScreenOptions } from '@/navigation';

export default function TripsStack() {
  return (
    <Stack screenOptions={largeTitleScreenOptions}>
      <Stack.Screen name="index" options={{ title: 'Trips' }} />
    </Stack>
  );
}
