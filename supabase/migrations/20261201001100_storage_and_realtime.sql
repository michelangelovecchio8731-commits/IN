-- Storage buckets and their policies; tables published to Realtime.
--
-- Paths:
--   venue-photos/<city_id>/<venue_id>/<file>   public, editorial photography
--   city-images/<city_id>/<file>                public
--   staff-photos/<staff_id>/<file>              public (concierge portraits)
--   request-media/<request_id>/<file>           private, same access as the request

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types) values
  ('venue-photos', 'venue-photos', true, 15728640, array['image/jpeg', 'image/png', 'image/webp', 'image/heic']),
  ('city-images', 'city-images', true, 15728640, array['image/jpeg', 'image/png', 'image/webp', 'image/heic']),
  ('staff-photos', 'staff-photos', true, 5242880, array['image/jpeg', 'image/png', 'image/webp', 'image/heic']),
  ('request-media', 'request-media', false, 15728640, array['image/jpeg', 'image/png', 'image/webp', 'image/heic', 'application/pdf'])
on conflict (id) do nothing;

create policy "venue-photos: anyone signed in can list" on storage.objects for select to authenticated
  using (bucket_id in ('venue-photos', 'city-images', 'staff-photos'));

create policy "venue-photos: staff for their cities upload" on storage.objects for insert to authenticated
  with check (bucket_id = 'venue-photos'
              and app.can_edit_city_content(app.try_uuid((storage.foldername(name))[1])));
create policy "venue-photos: staff for their cities replace" on storage.objects for update to authenticated
  using (bucket_id = 'venue-photos'
         and app.can_edit_city_content(app.try_uuid((storage.foldername(name))[1])))
  with check (bucket_id = 'venue-photos'
              and app.can_edit_city_content(app.try_uuid((storage.foldername(name))[1])));
create policy "venue-photos: staff for their cities remove" on storage.objects for delete to authenticated
  using (bucket_id = 'venue-photos'
         and app.can_edit_city_content(app.try_uuid((storage.foldername(name))[1])));

create policy "city-images: admin writes" on storage.objects for all to authenticated
  using (bucket_id = 'city-images' and (select app.is_admin()))
  with check (bucket_id = 'city-images' and (select app.is_admin()));

create policy "staff-photos: own or admin" on storage.objects for all to authenticated
  using (bucket_id = 'staff-photos'
         and ((select app.is_admin())
              or (app.try_uuid((storage.foldername(name))[1]) = (select auth.uid()) and (select app.is_staff()))))
  with check (bucket_id = 'staff-photos'
              and ((select app.is_admin())
                   or (app.try_uuid((storage.foldername(name))[1]) = (select auth.uid()) and (select app.is_staff()))));

create policy "request-media: whoever sees the request reads" on storage.objects for select to authenticated
  using (bucket_id = 'request-media'
         and app.can_see_request(app.try_uuid((storage.foldername(name))[1])));
create policy "request-media: staff with access upload" on storage.objects for insert to authenticated
  with check (bucket_id = 'request-media'
              and app.staff_can_see_request_id(app.try_uuid((storage.foldername(name))[1])));
create policy "request-media: staff with access remove" on storage.objects for delete to authenticated
  using (bucket_id = 'request-media'
         and app.staff_can_see_request_id(app.try_uuid((storage.foldername(name))[1])));

-- Realtime (Postgres Changes respects RLS for each subscriber).
alter publication supabase_realtime add table
  public.messages, public.requests, public.request_options, public.bookings;
