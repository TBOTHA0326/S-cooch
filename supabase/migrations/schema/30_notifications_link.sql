-- Add link column to notifications — used in app to navigate on tap.
-- This column is referenced throughout the Flutter codebase but was missing from the schema.
alter table public.notifications
  add column if not exists link text;   -- in-app route e.g. '/groups/abc-123'

comment on column public.notifications.link is 'Optional in-app deep-link route shown as "Tap to view" on the notification.';
