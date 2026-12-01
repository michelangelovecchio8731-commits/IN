-- Reference data every environment needs (production included): launch cities,
-- the tag vocabulary, the membership tier and its prices, algorithm weights and
-- operational settings. Demo content lives in supabase/seed.sql instead.

-- ---------------------------------------------------------------------------
-- Launch cities
-- ---------------------------------------------------------------------------
insert into public.cities
  (slug, name, country_code, timezone, currency, active_months, launch_status, lat, lng, sort_order)
values
  ('milan', 'Milan', 'IT', 'Europe/Rome', 'EUR', '{1,2,3,4,5,6,7,8,9,10,11,12}', 'full_concierge', 45.4642, 9.1900, 1),
  ('rome', 'Rome', 'IT', 'Europe/Rome', 'EUR', '{1,2,3,4,5,6,7,8,9,10,11,12}', 'full_concierge', 41.9028, 12.4964, 2),
  ('venice', 'Venice', 'IT', 'Europe/Rome', 'EUR', '{1,2,3,4,5,6,7,8,9,10,11,12}', 'full_concierge', 45.4408, 12.3155, 3),
  ('paris', 'Paris', 'FR', 'Europe/Paris', 'EUR', '{1,2,3,4,5,6,7,8,9,10,11,12}', 'full_concierge', 48.8566, 2.3522, 4),
  ('saint-tropez', 'Saint-Tropez', 'FR', 'Europe/Paris', 'EUR', '{5,6,7,8,9}', 'full_concierge', 43.2727, 6.6406, 5),
  ('london', 'London', 'GB', 'Europe/London', 'GBP', '{1,2,3,4,5,6,7,8,9,10,11,12}', 'full_concierge', 51.5072, -0.1276, 6),
  ('madrid', 'Madrid', 'ES', 'Europe/Madrid', 'EUR', '{1,2,3,4,5,6,7,8,9,10,11,12}', 'full_concierge', 40.4168, -3.7038, 7),
  ('new-york', 'New York', 'US', 'America/New_York', 'USD', '{1,2,3,4,5,6,7,8,9,10,11,12}', 'full_concierge', 40.7128, -74.0060, 8);

-- ---------------------------------------------------------------------------
-- Tag vocabulary (slugs are referenced by packages/core; rename with care)
-- ---------------------------------------------------------------------------
insert into public.tags (slug, label, dimension, sort_order)
select v.slug, v.label, split_part(v.slug, '.', 1)::public.tag_dimension, v.ord
from (values
  ('cuisine.italian', 'Italian', 1),
  ('cuisine.french', 'French', 2),
  ('cuisine.japanese', 'Japanese', 3),
  ('cuisine.spanish', 'Spanish', 4),
  ('cuisine.mediterranean', 'Mediterranean', 5),
  ('cuisine.seafood', 'Seafood', 6),
  ('cuisine.grill', 'Steak and grill', 7),
  ('cuisine.modern-european', 'Modern European', 8),
  ('cuisine.american', 'American', 9),
  ('cuisine.middle-eastern', 'Middle Eastern', 10),
  ('cuisine.south-asian', 'Indian and South Asian', 11),
  ('cuisine.east-asian', 'Chinese and East Asian', 12),
  ('cuisine.latin-american', 'Latin American', 13),
  ('cuisine.plant-led', 'Plant-led', 14),

  ('dining_style.scene', 'A room with a buzz', 1),
  ('dining_style.quiet', 'Quiet and intimate', 2),
  ('dining_style.tasting-menu', 'Tasting menus', 3),
  ('dining_style.local-favourite', 'Where locals go', 4),
  ('dining_style.chefs-counter', 'At the counter', 5),
  ('dining_style.al-fresco', 'Outdoors and terraces', 6),
  ('dining_style.late-night', 'Late suppers', 7),
  ('dining_style.classic', 'Grand old dining rooms', 8),

  ('nightlife.none', 'An early night', 1),
  ('nightlife.cocktail-bar', 'Cocktail bars', 2),
  ('nightlife.wine-bar', 'Wine bars', 3),
  ('nightlife.lounge', 'Lounges', 4),
  ('nightlife.supper-club', 'Supper clubs', 5),
  ('nightlife.club', 'Clubs', 6),
  ('nightlife.techno', 'Techno', 7),
  ('nightlife.live-music', 'Live music', 8),

  ('music.jazz', 'Jazz', 1),
  ('music.soul', 'Soul and funk', 2),
  ('music.house', 'House', 3),
  ('music.techno', 'Techno', 4),
  ('music.disco', 'Disco', 5),
  ('music.hip-hop', 'Hip-hop', 6),
  ('music.latin', 'Latin', 7),
  ('music.classical', 'Classical and opera', 8),
  ('music.indie', 'Indie and rock', 9),

  ('spend.1', 'Up to $150 a night', 1),
  ('spend.2', '$150 to $400 a night', 2),
  ('spend.3', '$400 to $1,000 a night', 3),
  ('spend.4', 'More than $1,000 a night', 4),

  ('pace.relaxed', 'Unhurried', 1),
  ('pace.balanced', 'A bit of everything', 2),
  ('pace.packed', 'Full days, full nights', 3),

  ('interest.art', 'Art', 1),
  ('interest.design', 'Design', 2),
  ('interest.architecture', 'Architecture', 3),
  ('interest.fashion', 'Fashion', 4),
  ('interest.wellness', 'Wellness', 5),
  ('interest.sport', 'Sport', 6),
  ('interest.history', 'History', 7),
  ('interest.wine', 'Wine', 8),
  ('interest.shopping', 'Shopping', 9),
  ('interest.nature', 'The outdoors', 10),

  ('dietary.vegetarian', 'Vegetarian', 1),
  ('dietary.vegan', 'Vegan', 2),
  ('dietary.pescatarian', 'Pescatarian', 3),
  ('dietary.gluten-free', 'Gluten-free', 4),
  ('dietary.dairy-free', 'Dairy-free', 5),
  ('dietary.nut-allergy', 'Nut allergy', 6),
  ('dietary.shellfish-allergy', 'Shellfish allergy', 7),
  ('dietary.halal', 'Halal', 8),
  ('dietary.kosher', 'Kosher', 9),
  ('dietary.no-alcohol', 'No alcohol', 10),

  ('vibe.discreet', 'Discreet', 1),
  ('vibe.glamorous', 'Glamorous', 2),
  ('vibe.historic', 'Historic', 3),
  ('vibe.contemporary', 'Contemporary', 4),
  ('vibe.romantic', 'Romantic', 5),
  ('vibe.lively', 'Lively', 6),
  ('vibe.hidden', 'Hidden away', 7),
  ('vibe.waterside', 'By the water', 8),
  ('vibe.rooftop', 'Rooftop', 9),
  ('vibe.family', 'Good with children', 10)
) as v (slug, label, ord);

-- ---------------------------------------------------------------------------
-- Membership: one tier, two plans, USD at launch
-- ---------------------------------------------------------------------------
with tier as (
  insert into public.membership_tiers (slug, name, description, sort_order)
  values ('core', 'Membership',
          'Recommendations from our insiders, and a concierge who plans and books everything.', 1)
  returning id
)
insert into public.tier_prices (tier_id, lookup_key, currency, interval, interval_count, unit_amount, sort_order)
select tier.id, v.lookup_key, 'usd', 'month', v.interval_count, v.unit_amount, v.ord
from tier, (values
  ('core_1m_usd', 1, 33300, 1),
  ('core_6m_usd', 6, 99900, 2)
) as v (lookup_key, interval_count, unit_amount, ord);

-- ---------------------------------------------------------------------------
-- Algorithm weights (v1). Tuned later by inserting a new version and activating it.
-- ---------------------------------------------------------------------------
insert into public.algorithm_configs (kind, version, active, note, weights) values
  ('matching', 1, true, 'Initial weighted scorer', jsonb_build_object(
    'specialty', 0.35, 'language', 0.20, 'load', 0.15, 'availability', 0.10,
    'rating', 0.10, 'history', 0.10,
    'rating_prior_mean', 4.5, 'rating_prior_weight', 5)),
  ('ranking', 1, true, 'Initial weighted ranking', jsonb_build_object(
    'taste', 0.45, 'quality', 0.20, 'price_fit', 0.15, 'access', 0.10, 'freshness', 0.10,
    'access_values', jsonb_build_object('open', 0.3, 'priority', 0.6, 'guaranteed', 1.0))),
  ('learning', 1, true, 'Taste nudge after each rating', jsonb_build_object('rate', 0.08));

-- ---------------------------------------------------------------------------
-- Operational settings
-- ---------------------------------------------------------------------------
insert into public.app_settings (key, value) values
  ('sla', jsonb_build_object(
    'first_response_minutes', 10,
    'resolution_minutes', 120,
    'urgent_window_hours', 6,
    'urgent_first_response_minutes', 5,
    'urgent_resolution_minutes', 45)),
  -- Staff must sign in with an authenticator app. Only ever off in local development.
  ('staff_mfa_required', 'true'::jsonb),
  ('reminders', jsonb_build_object('lead_minutes', jsonb_build_array(1440, 120))),
  ('app_links', jsonb_build_object('app_store', null, 'testflight', null));
