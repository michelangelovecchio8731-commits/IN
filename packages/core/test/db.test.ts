import { describe, expect, it } from 'vitest';
import { Constants } from '../src/db';

// Guards against the generated types drifting from what the apps assume.
describe('generated database types', () => {
  it('know every request status in the agreed order', () => {
    expect(Constants.public.Enums.request_status).toEqual([
      'new',
      'in_progress',
      'options_sent',
      'confirmed',
      'completed',
      'unfulfilled',
      'cancelled',
    ]);
  });

  it('know the three roles that sign in to the dashboard', () => {
    expect(Constants.public.Enums.staff_role).toEqual([
      'city_concierge',
      'lifestyle_manager',
      'admin',
    ]);
  });

  it('know both city launch states plus hidden', () => {
    expect(Constants.public.Enums.city_launch_status).toEqual([
      'hidden',
      'guides_only',
      'full_concierge',
    ]);
  });
});
