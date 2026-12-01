import { Stack } from 'expo-router';
import { largeTitleScreenOptions } from '@/navigation';

export default function RequestsStack() {
  return (
    <Stack screenOptions={largeTitleScreenOptions}>
      <Stack.Screen name="index" options={{ title: 'Requests' }} />
    </Stack>
  );
}
