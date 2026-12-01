import { Stack } from 'expo-router';
import { Placeholder } from '@/components/Placeholder';

function greeting(hour: number) {
  if (hour < 5) return 'Good evening';
  if (hour < 12) return 'Good morning';
  if (hour < 18) return 'Good afternoon';
  return 'Good evening';
}

export default function Home() {
  return (
    <>
      <Stack.Screen options={{ title: greeting(new Date().getHours()) }} />
      <Placeholder
        arrives="Milestone 6"
        title="Tonight, and what comes next."
        body="Your next trip, tonight's plans and your concierge will be here, with a way to message them."
      />
    </>
  );
}
