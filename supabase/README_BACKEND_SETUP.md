# Truemate Supabase Backend

Main migration:

- [20260419_truemate_schema.sql](/Users/anshsharma/Desktop/Demo4Truemate/supabase/migrations/20260419_truemate_schema.sql)

## What This Sets Up

- PostgreSQL schema for `profiles`, `listings`, `listing_images`, `match_requests`, `matches`, `messages`, `blocks`
- Strict Row Level Security on every app table
- `notification_events` outbox table for push notification workers or Supabase Edge Functions
- PostGIS-based radius search with `nearby_profiles()` and `nearby_listings()`
- Supabase Storage buckets:
  - `avatars` public
  - `listing_images` public
  - `chat_media` private
- Realtime publication for:
  - `messages`
  - `match_requests`

## Important Behavior

- Users can only message inside an existing `match`
- Accepting a request auto-creates a row in `matches`
- If either side has blocked the other:
  - new match requests are denied
  - new messages are denied
  - new chat media uploads are denied
- Duplicate pending requests are prevented with a partial unique index
- Self-requests and self-blocks are prevented with constraints

## Recommended Client Foldering For Storage

- `avatars/<auth.uid()>/<filename>`
- `listing_images/<listing_id>/<filename>`
- `chat_media/<match_id>/<filename>`

## Example Queries

### 1. Create or upsert your own profile

```sql
insert into public.profiles (
  id,
  name,
  age,
  bio,
  avatar_url,
  preference,
  latitude,
  longitude,
  radius_km
)
values (
  auth.uid(),
  'Aarav',
  24,
  'Looking for a clean, social flat.',
  'https://YOUR_PROJECT.supabase.co/storage/v1/object/public/avatars/...jpg',
  'both',
  28.6139,
  77.2090,
  10
)
on conflict (id)
do update set
  name = excluded.name,
  age = excluded.age,
  bio = excluded.bio,
  avatar_url = excluded.avatar_url,
  preference = excluded.preference,
  latitude = excluded.latitude,
  longitude = excluded.longitude,
  radius_km = excluded.radius_km;
```

### 2. Send a match request

```sql
insert into public.match_requests (
  sender_id,
  receiver_id,
  listing_id
)
values (
  auth.uid(),
  'RECEIVER_PROFILE_UUID',
  'OPTIONAL_LISTING_UUID'
);
```

### 3. Accept a request

Only the receiver can do this. The trigger will auto-create a `matches` row.

```sql
update public.match_requests
set status = 'accepted'
where id = 'MATCH_REQUEST_UUID';
```

### 4. Reject a request

```sql
update public.match_requests
set status = 'rejected'
where id = 'MATCH_REQUEST_UUID';
```

### 5. Fetch all matches for the signed-in user

```sql
select
  m.id,
  m.user_1,
  m.user_2,
  m.listing_id,
  m.created_at
from public.matches m
where auth.uid() in (m.user_1, m.user_2)
order by m.created_at desc;
```

### 6. Send a text message

```sql
insert into public.messages (
  match_id,
  sender_id,
  content
)
values (
  'MATCH_UUID',
  auth.uid(),
  'Hey, is the room still available?'
);
```

### 7. Send an image message

First upload to `chat_media/<match_id>/<filename>`, then insert:

```sql
insert into public.messages (
  match_id,
  sender_id,
  image_url
)
values (
  'MATCH_UUID',
  auth.uid(),
  'https://YOUR_PROJECT.supabase.co/storage/v1/object/sign/chat_media/...'
);
```

### 8. Fetch chat messages

```sql
select
  id,
  match_id,
  sender_id,
  content,
  image_url,
  created_at
from public.messages
where match_id = 'MATCH_UUID'
order by created_at asc;
```

### 9. Fetch requests you received

```sql
select
  id,
  sender_id,
  receiver_id,
  listing_id,
  status,
  created_at
from public.match_requests
where receiver_id = auth.uid()
order by created_at desc;
```

### 10. Search nearby profiles

Uses each profile's saved radius when `p_radius_km` is `null`.

```sql
select *
from public.nearby_profiles(
  28.6139,
  77.2090,
  null,
  50
);
```

### 11. Search nearby listings

```sql
select *
from public.nearby_listings(
  28.6139,
  77.2090,
  10,
  50
);
```

### 12. Block someone

```sql
insert into public.blocks (blocker_id, blocked_id)
values (auth.uid(), 'BLOCKED_PROFILE_UUID')
on conflict (blocker_id, blocked_id) do nothing;
```

## Realtime

Subscribe to:

- `public:messages`
- `public:match_requests`

Suggested filters:

- `match_id=eq.<match_uuid>` for message streams
- `receiver_id=eq.<auth.uid()>` for inbound requests
- `sender_id=eq.<auth.uid()>` for sent-request status updates

## Push Notifications

`notification_events` is an outbox table intended for a server-side worker or Supabase Edge Function.

Suggested flow:

1. Listen for new rows in `notification_events`
2. Resolve recipient device tokens from your private notification-token store
3. Send APNs push
4. Mark `delivered_at`

Keep any worker on the server side only. Do not expose `service_role` in the iOS app.
