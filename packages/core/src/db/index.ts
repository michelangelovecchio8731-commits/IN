// Generated from the database by `pnpm db:types`. Never edit database.types.ts by hand.
export type {
  Database,
  Json,
  Tables,
  TablesInsert,
  TablesUpdate,
  Enums,
  CompositeTypes,
} from './database.types';
export { Constants } from './database.types';

import type { Database, Enums, Tables } from './database.types';

type PublicFunctions = Database['public']['Functions'];

// Row types, named the way the apps talk about them.
export type City = Tables<'cities'>;
export type Tag = Tables<'tags'>;
export type Profile = Tables<'profiles'>;
export type Member = Tables<'members'>;
export type Staff = Tables<'staff'>;
export type Venue = Tables<'venues'>;
export type VenueTag = Tables<'venue_tags'>;
export type VenuePhoto = Tables<'venue_photos'>;
export type Trip = Tables<'trips'>;
export type ConciergeAssignment = Tables<'concierge_assignments'>;
export type Request = Tables<'requests'>;
export type Message = Tables<'messages'>;
export type RequestOption = Tables<'request_options'>;
export type Booking = Tables<'bookings'>;
export type Membership = Tables<'memberships'>;
export type MemberTaste = Tables<'member_taste'>;
export type RequestQueueRow = Database['public']['Views']['request_queue']['Row'];

export type StaffRole = Enums<'staff_role'>;
export type RequestStatus = Enums<'request_status'>;
export type RequestType = Enums<'request_type'>;
export type TagDimension = Enums<'tag_dimension'>;
export type VenueCategory = Enums<'venue_category'>;
export type AccessLevel = Enums<'access_level'>;
export type MembershipStatus = Enums<'membership_status'>;
export type CityLaunchStatus = Enums<'city_launch_status'>;

export type MyTeamMember = PublicFunctions['my_team']['Returns'][number];
