import { ScrollView, StyleSheet, Text, View } from 'react-native';
import { colors, spacing, type } from '@/theme';

interface PlaceholderProps {
  /** Which milestone fills this screen. */
  arrives: string;
  title: string;
  body: string;
}

/** Milestone 1 stand-in for a tab: shows the shell, fonts and colours on a real device. */
export function Placeholder({ arrives, title, body }: PlaceholderProps) {
  return (
    <ScrollView
      contentInsetAdjustmentBehavior="automatic"
      style={styles.scroll}
      contentContainerStyle={styles.content}
    >
      <View style={styles.rule} />
      <Text style={styles.eyebrow}>{arrives}</Text>
      <Text style={styles.title}>{title}</Text>
      <Text style={styles.body}>{body}</Text>
    </ScrollView>
  );
}

const styles = StyleSheet.create({
  scroll: { flex: 1, backgroundColor: colors.background },
  content: { paddingHorizontal: spacing.gutter, paddingTop: spacing.lg, gap: spacing.sm },
  rule: {
    height: StyleSheet.hairlineWidth,
    backgroundColor: colors.hairline,
    marginBottom: spacing.lg,
  },
  eyebrow: {
    ...type.caption,
    color: colors.accent,
    textTransform: 'uppercase',
    letterSpacing: 1.6,
  },
  title: { ...type.title2 },
  body: { ...type.body, color: colors.textSecondary },
});
