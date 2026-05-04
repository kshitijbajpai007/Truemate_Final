-- Truemate Supabase backend schema
-- Safe for client-side access through Supabase with RLS enabled everywhere.

create extension if not exists postgis;
create extension if not exists pgcrypto;

create type public.preference_type as enum ('flat', 'flatmate', 'both');
create type public.match_request_status as enum ('pending', 'accepted', 'rejected');
create type public.notification_event_type as enum (
  'match_request_created',
  'match_request_accepted',
  'message_created'
);

create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  name text not null check (char_length(name) between 1 and 100),
  age integer check (age is null or age between 18 and 100),
  bio text,
  avatar_url text,
  preference public.preference_type not null default 'both',
  is_verified boolean not null default false,
  is_active boolean not null default true,
  latitude double precision not null,
  longitude double precision not null,
  radius_km integer not null default 10 check (radius_km between 5 and 20),
  location geography(point, 4326) generated always as (
    st_setsrid(st_makepoint(longitude, latitude), 4326)::geography
  ) stored,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now()),
  constraint profiles_latitude_check check (latitude between -90 and 90),
  constraint profiles_longitude_check check (longitude between -180 and 180)
);

create table if not exists public.listings (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.profiles (id) on delete cascade,
  title text not null check (char_length(title) between 1 and 140),
  description text,
  rent integer not null check (rent >= 0),
  latitude double precision not null,
  longitude double precision not null,
  is_active boolean not null default true,
  location geography(point, 4326) generated always as (
    st_setsrid(st_makepoint(longitude, latitude), 4326)::geography
  ) stored,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now()),
  constraint listings_latitude_check check (latitude between -90 and 90),
  constraint listings_longitude_check check (longitude between -180 and 180)
);

create table if not exists public.listing_images (
  id uuid primary key default gen_random_uuid(),
  listing_id uuid not null references public.listings (id) on delete cascade,
  image_url text not null,
  created_at timestamptz not null default timezone('utc', now())
);

create table if not exists public.match_requests (
  id uuid primary key default gen_random_uuid(),
  sender_id uuid not null references public.profiles (id) on delete cascade,
  receiver_id uuid not null references public.profiles (id) on delete cascade,
  listing_id uuid references public.listings (id) on delete set null,
  status public.match_request_status not null default 'pending',
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now()),
  constraint match_requests_no_self_request check (sender_id <> receiver_id)
);

create table if not exists public.matches (
  id uuid primary key default gen_random_uuid(),
  user_1 uuid not null references public.profiles (id) on delete cascade,
  user_2 uuid not null references public.profiles (id) on delete cascade,
  listing_id uuid references public.listings (id) on delete set null,
  created_at timestamptz not null default timezone('utc', now()),
  constraint matches_no_self_match check (user_1 <> user_2),
  constraint matches_user_order check (user_1 < user_2)
);

create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  match_id uuid not null references public.matches (id) on delete cascade,
  sender_id uuid not null references public.profiles (id) on delete cascade,
  content text,
  image_url text,
  created_at timestamptz not null default timezone('utc', now()),
  constraint messages_payload_check check (
    nullif(trim(coalesce(content, '')), '') is not null
    or image_url is not null
  )
);

create table if not exists public.blocks (
  id uuid primary key default gen_random_uuid(),
  blocker_id uuid not null references public.profiles (id) on delete cascade,
  blocked_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default timezone('utc', now()),
  constraint blocks_no_self_block check (blocker_id <> blocked_id),
  constraint blocks_unique_pair unique (blocker_id, blocked_id)
);

create table if not exists public.notification_events (
  id bigserial primary key,
  event_type public.notification_event_type not null,
  actor_id uuid references public.profiles (id) on delete set null,
  user_id uuid not null references public.profiles (id) on delete cascade,
  match_request_id uuid references public.match_requests (id) on delete cascade,
  match_id uuid references public.matches (id) on delete cascade,
  message_id uuid references public.messages (id) on delete cascade,
  payload jsonb not null default '{}'::jsonb,
  delivered_at timestamptz,
  created_at timestamptz not null default timezone('utc', now())
);

create unique index if not exists match_requests_unique_pending_idx
  on public.match_requests (sender_id, receiver_id, coalesce(listing_id, '00000000-0000-0000-0000-000000000000'::uuid))
  where status = 'pending';

create unique index if not exists matches_unique_pair_listing_idx
  on public.matches (user_1, user_2, coalesce(listing_id, '00000000-0000-0000-0000-000000000000'::uuid));

create index if not exists profiles_preference_idx on public.profiles (preference);
create index if not exists profiles_is_active_idx on public.profiles (is_active);
create index if not exists profiles_created_at_idx on public.profiles (created_at desc);
create index if not exists profiles_location_gist_idx on public.profiles using gist (location);

create index if not exists listings_owner_id_idx on public.listings (owner_id);
create index if not exists listings_is_active_idx on public.listings (is_active);
create index if not exists listings_created_at_idx on public.listings (created_at desc);
create index if not exists listings_location_gist_idx on public.listings using gist (location);

create index if not exists listing_images_listing_id_idx on public.listing_images (listing_id);

create index if not exists match_requests_sender_id_idx on public.match_requests (sender_id, created_at desc);
create index if not exists match_requests_receiver_id_idx on public.match_requests (receiver_id, created_at desc);
create index if not exists match_requests_listing_id_idx on public.match_requests (listing_id);
create index if not exists match_requests_status_idx on public.match_requests (status);

create index if not exists matches_user_1_idx on public.matches (user_1, created_at desc);
create index if not exists matches_user_2_idx on public.matches (user_2, created_at desc);
create index if not exists matches_listing_id_idx on public.matches (listing_id);

create index if not exists messages_match_id_idx on public.messages (match_id, created_at asc);
create index if not exists messages_sender_id_idx on public.messages (sender_id, created_at desc);

create index if not exists blocks_blocker_id_idx on public.blocks (blocker_id, created_at desc);
create index if not exists blocks_blocked_id_idx on public.blocks (blocked_id);
create index if not exists notification_events_user_id_idx on public.notification_events (user_id, delivered_at, created_at desc);
create index if not exists notification_events_event_type_idx on public.notification_events (event_type, created_at desc);

create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = timezone('utc', now());
  return new;
end;
$$;

create or replace function public.are_users_blocked(a uuid, b uuid)
returns boolean
language sql
stable
as $$
  select exists (
    select 1
    from public.blocks bl
    where (bl.blocker_id = a and bl.blocked_id = b)
       or (bl.blocker_id = b and bl.blocked_id = a)
  );
$$;

create or replace function public.match_participant(match_row public.matches, user_id uuid)
returns boolean
language sql
stable
as $$
  select user_id in (match_row.user_1, match_row.user_2);
$$;

create or replace function public.create_match_from_request()
returns trigger
language plpgsql
as $$
declare
  left_user uuid;
  right_user uuid;
begin
  if new.status = 'accepted' and old.status is distinct from 'accepted' then
    left_user := least(new.sender_id, new.receiver_id);
    right_user := greatest(new.sender_id, new.receiver_id);

    insert into public.matches (user_1, user_2, listing_id)
    select left_user, right_user, new.listing_id
    where not exists (
      select 1
      from public.matches m
      where m.user_1 = left_user
        and m.user_2 = right_user
        and m.listing_id is not distinct from new.listing_id
    );

    insert into public.notification_events (
      event_type,
      actor_id,
      user_id,
      match_request_id,
      payload
    )
    values (
      'match_request_accepted',
      new.receiver_id,
      new.sender_id,
      new.id,
      jsonb_build_object(
        'listing_id', new.listing_id,
        'sender_id', new.sender_id,
        'receiver_id', new.receiver_id
      )
    );
  end if;

  return new;
end;
$$;

create or replace function public.enqueue_match_request_notification()
returns trigger
language plpgsql
as $$
begin
  insert into public.notification_events (
    event_type,
    actor_id,
    user_id,
    match_request_id,
    payload
  )
  values (
    'match_request_created',
    new.sender_id,
    new.receiver_id,
    new.id,
    jsonb_build_object(
      'listing_id', new.listing_id,
      'sender_id', new.sender_id,
      'receiver_id', new.receiver_id
    )
  );

  return new;
end;
$$;

create or replace function public.enqueue_message_notification()
returns trigger
language plpgsql
as $$
declare
  recipient_id uuid;
begin
  select case
    when m.user_1 = new.sender_id then m.user_2
    else m.user_1
  end
  into recipient_id
  from public.matches m
  where m.id = new.match_id;

  insert into public.notification_events (
    event_type,
    actor_id,
    user_id,
    match_id,
    message_id,
    payload
  )
  values (
    'message_created',
    new.sender_id,
    recipient_id,
    new.match_id,
    new.id,
    jsonb_build_object('match_id', new.match_id)
  );

  return new;
end;
$$;

create or replace function public.nearby_profiles(
  p_latitude double precision,
  p_longitude double precision,
  p_radius_km integer default null,
  p_limit integer default 50
)
returns table (
  id uuid,
  name text,
  age integer,
  bio text,
  avatar_url text,
  preference public.preference_type,
  is_verified boolean,
  is_active boolean,
  latitude double precision,
  longitude double precision,
  radius_km integer,
  created_at timestamptz,
  distance_meters double precision
)
language sql
stable
security invoker
as $$
  select
    p.id,
    p.name,
    p.age,
    p.bio,
    p.avatar_url,
    p.preference,
    p.is_verified,
    p.is_active,
    p.latitude,
    p.longitude,
    p.radius_km,
    p.created_at,
    st_distance(
      p.location,
      st_setsrid(st_makepoint(p_longitude, p_latitude), 4326)::geography
    ) as distance_meters
  from public.profiles p
  where p.is_active
    and st_dwithin(
      p.location,
      st_setsrid(st_makepoint(p_longitude, p_latitude), 4326)::geography,
      coalesce(p_radius_km, p.radius_km) * 1000
    )
    and (
      auth.uid() is null
      or not public.are_users_blocked(auth.uid(), p.id)
    )
  order by p.location <-> st_setsrid(st_makepoint(p_longitude, p_latitude), 4326)::geography
  limit greatest(p_limit, 1);
$$;

create or replace function public.nearby_listings(
  p_latitude double precision,
  p_longitude double precision,
  p_radius_km integer default 10,
  p_limit integer default 50
)
returns table (
  id uuid,
  owner_id uuid,
  title text,
  description text,
  rent integer,
  latitude double precision,
  longitude double precision,
  is_active boolean,
  created_at timestamptz,
  distance_meters double precision
)
language sql
stable
security invoker
as $$
  select
    l.id,
    l.owner_id,
    l.title,
    l.description,
    l.rent,
    l.latitude,
    l.longitude,
    l.is_active,
    l.created_at,
    st_distance(
      l.location,
      st_setsrid(st_makepoint(p_longitude, p_latitude), 4326)::geography
    ) as distance_meters
  from public.listings l
  where l.is_active
    and st_dwithin(
      l.location,
      st_setsrid(st_makepoint(p_longitude, p_latitude), 4326)::geography,
      p_radius_km * 1000
    )
    and (
      auth.uid() is null
      or not public.are_users_blocked(auth.uid(), l.owner_id)
    )
  order by l.location <-> st_setsrid(st_makepoint(p_longitude, p_latitude), 4326)::geography
  limit greatest(p_limit, 1);
$$;

drop trigger if exists profiles_set_updated_at on public.profiles;
create trigger profiles_set_updated_at
before update on public.profiles
for each row
execute function public.set_updated_at();

drop trigger if exists listings_set_updated_at on public.listings;
create trigger listings_set_updated_at
before update on public.listings
for each row
execute function public.set_updated_at();

drop trigger if exists match_requests_set_updated_at on public.match_requests;
create trigger match_requests_set_updated_at
before update on public.match_requests
for each row
execute function public.set_updated_at();

drop trigger if exists match_requests_after_insert_notification on public.match_requests;
create trigger match_requests_after_insert_notification
after insert on public.match_requests
for each row
execute function public.enqueue_match_request_notification();

drop trigger if exists match_requests_after_update_create_match on public.match_requests;
create trigger match_requests_after_update_create_match
after update on public.match_requests
for each row
execute function public.create_match_from_request();

drop trigger if exists messages_after_insert_notification on public.messages;
create trigger messages_after_insert_notification
after insert on public.messages
for each row
execute function public.enqueue_message_notification();

alter table public.profiles enable row level security;
alter table public.listings enable row level security;
alter table public.listing_images enable row level security;
alter table public.match_requests enable row level security;
alter table public.matches enable row level security;
alter table public.messages enable row level security;
alter table public.blocks enable row level security;
alter table public.notification_events enable row level security;

drop policy if exists "profiles are publicly readable" on public.profiles;
create policy "profiles are publicly readable"
on public.profiles
for select
using (true);

drop policy if exists "users insert their own profile" on public.profiles;
create policy "users insert their own profile"
on public.profiles
for insert
with check (auth.uid() = id);

drop policy if exists "users update their own profile" on public.profiles;
create policy "users update their own profile"
on public.profiles
for update
using (auth.uid() = id)
with check (auth.uid() = id);

drop policy if exists "listings are publicly readable" on public.listings;
create policy "listings are publicly readable"
on public.listings
for select
using (true);

drop policy if exists "owners insert their own listings" on public.listings;
create policy "owners insert their own listings"
on public.listings
for insert
with check (auth.uid() = owner_id);

drop policy if exists "owners update their own listings" on public.listings;
create policy "owners update their own listings"
on public.listings
for update
using (auth.uid() = owner_id)
with check (auth.uid() = owner_id);

drop policy if exists "owners delete their own listings" on public.listings;
create policy "owners delete their own listings"
on public.listings
for delete
using (auth.uid() = owner_id);

drop policy if exists "listing images are publicly readable" on public.listing_images;
create policy "listing images are publicly readable"
on public.listing_images
for select
using (true);

drop policy if exists "owners add listing images" on public.listing_images;
create policy "owners add listing images"
on public.listing_images
for insert
with check (
  exists (
    select 1
    from public.listings l
    where l.id = listing_id
      and l.owner_id = auth.uid()
  )
);

drop policy if exists "owners delete listing images" on public.listing_images;
create policy "owners delete listing images"
on public.listing_images
for delete
using (
  exists (
    select 1
    from public.listings l
    where l.id = listing_id
      and l.owner_id = auth.uid()
  )
);

drop policy if exists "participants view their requests" on public.match_requests;
create policy "participants view their requests"
on public.match_requests
for select
using (auth.uid() in (sender_id, receiver_id));

drop policy if exists "senders create their own requests" on public.match_requests;
create policy "senders create their own requests"
on public.match_requests
for insert
with check (
  auth.uid() = sender_id
  and not public.are_users_blocked(sender_id, receiver_id)
  and (
    listing_id is null
    or exists (
      select 1
      from public.listings l
      where l.id = listing_id
        and l.owner_id = receiver_id
    )
  )
);

drop policy if exists "receivers update request status" on public.match_requests;
create policy "receivers update request status"
on public.match_requests
for update
using (auth.uid() = receiver_id)
with check (
  auth.uid() = receiver_id
  and sender_id <> receiver_id
  and not public.are_users_blocked(sender_id, receiver_id)
  and status in ('accepted', 'rejected')
);

drop policy if exists "participants view their matches" on public.matches;
create policy "participants view their matches"
on public.matches
for select
using (auth.uid() in (user_1, user_2));

drop policy if exists "participants view messages" on public.messages;
create policy "participants view messages"
on public.messages
for select
using (
  exists (
    select 1
    from public.matches m
    where m.id = match_id
      and auth.uid() in (m.user_1, m.user_2)
  )
);

drop policy if exists "participants send messages in own matches" on public.messages;
create policy "participants send messages in own matches"
on public.messages
for insert
with check (
  auth.uid() = sender_id
  and exists (
    select 1
    from public.matches m
    where m.id = match_id
      and auth.uid() in (m.user_1, m.user_2)
      and not public.are_users_blocked(m.user_1, m.user_2)
  )
);

drop policy if exists "blockers view their blocks" on public.blocks;
create policy "blockers view their blocks"
on public.blocks
for select
using (auth.uid() = blocker_id);

drop policy if exists "blockers create their own blocks" on public.blocks;
create policy "blockers create their own blocks"
on public.blocks
for insert
with check (auth.uid() = blocker_id and blocker_id <> blocked_id);

drop policy if exists "blockers delete their own blocks" on public.blocks;
create policy "blockers delete their own blocks"
on public.blocks
for delete
using (auth.uid() = blocker_id);

drop policy if exists "no client access to notification_events" on public.notification_events;
create policy "no client access to notification_events"
on public.notification_events
for all
using (false)
with check (false);

do $$
begin
  begin
    alter publication supabase_realtime add table public.messages;
  exception
    when duplicate_object then null;
  end;

  begin
    alter publication supabase_realtime add table public.match_requests;
  exception
    when duplicate_object then null;
  end;
end;
$$;

insert into storage.buckets (id, name, public)
values
  ('avatars', 'avatars', true),
  ('listing_images', 'listing_images', true),
  ('chat_media', 'chat_media', false)
on conflict (id) do nothing;

drop policy if exists "avatars are publicly readable" on storage.objects;
create policy "avatars are publicly readable"
on storage.objects
for select
using (bucket_id = 'avatars');

drop policy if exists "users upload own avatar" on storage.objects;
create policy "users upload own avatar"
on storage.objects
for insert
with check (
  bucket_id = 'avatars'
  and auth.uid() is not null
  and (storage.foldername(name))[1] = auth.uid()::text
);

drop policy if exists "users update own avatar" on storage.objects;
create policy "users update own avatar"
on storage.objects
for update
using (
  bucket_id = 'avatars'
  and auth.uid() is not null
  and (storage.foldername(name))[1] = auth.uid()::text
)
with check (
  bucket_id = 'avatars'
  and auth.uid() is not null
  and (storage.foldername(name))[1] = auth.uid()::text
);

drop policy if exists "users delete own avatar" on storage.objects;
create policy "users delete own avatar"
on storage.objects
for delete
using (
  bucket_id = 'avatars'
  and auth.uid() is not null
  and (storage.foldername(name))[1] = auth.uid()::text
);

drop policy if exists "listing images are publicly readable in storage" on storage.objects;
create policy "listing images are publicly readable in storage"
on storage.objects
for select
using (bucket_id = 'listing_images');

drop policy if exists "listing owners upload listing media" on storage.objects;
create policy "listing owners upload listing media"
on storage.objects
for insert
with check (
  bucket_id = 'listing_images'
  and auth.uid() is not null
  and exists (
    select 1
    from public.listings l
    where l.id::text = (storage.foldername(name))[1]
      and l.owner_id = auth.uid()
  )
);

drop policy if exists "listing owners update listing media" on storage.objects;
create policy "listing owners update listing media"
on storage.objects
for update
using (
  bucket_id = 'listing_images'
  and auth.uid() is not null
  and exists (
    select 1
    from public.listings l
    where l.id::text = (storage.foldername(name))[1]
      and l.owner_id = auth.uid()
  )
)
with check (
  bucket_id = 'listing_images'
  and auth.uid() is not null
  and exists (
    select 1
    from public.listings l
    where l.id::text = (storage.foldername(name))[1]
      and l.owner_id = auth.uid()
  )
);

drop policy if exists "listing owners delete listing media" on storage.objects;
create policy "listing owners delete listing media"
on storage.objects
for delete
using (
  bucket_id = 'listing_images'
  and auth.uid() is not null
  and exists (
    select 1
    from public.listings l
    where l.id::text = (storage.foldername(name))[1]
      and l.owner_id = auth.uid()
  )
);

drop policy if exists "match participants read chat media" on storage.objects;
create policy "match participants read chat media"
on storage.objects
for select
using (
  bucket_id = 'chat_media'
  and auth.uid() is not null
  and exists (
    select 1
    from public.matches m
    where m.id::text = (storage.foldername(name))[1]
      and auth.uid() in (m.user_1, m.user_2)
  )
);

drop policy if exists "match participants upload chat media" on storage.objects;
create policy "match participants upload chat media"
on storage.objects
for insert
with check (
  bucket_id = 'chat_media'
  and auth.uid() is not null
  and exists (
    select 1
    from public.matches m
    where m.id::text = (storage.foldername(name))[1]
      and auth.uid() in (m.user_1, m.user_2)
      and not public.are_users_blocked(m.user_1, m.user_2)
  )
);

drop policy if exists "match participants delete own chat media access" on storage.objects;
create policy "match participants delete own chat media access"
on storage.objects
for delete
using (
  bucket_id = 'chat_media'
  and auth.uid() is not null
  and exists (
    select 1
    from public.matches m
    where m.id::text = (storage.foldername(name))[1]
      and auth.uid() in (m.user_1, m.user_2)
  )
);

comment on table public.notification_events is
'Outbox table for Edge Functions or server workers to send push notifications. Keep service_role usage server-side only.';
