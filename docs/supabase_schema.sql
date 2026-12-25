-- ============================================================================
-- TVK News — Supabase schema (free tier compatible)
--
-- How to apply:
--   Supabase Dashboard -> SQL Editor -> New query -> paste this file -> Run.
--   Safe to re-run (idempotent).
-- ============================================================================

-- ----------------------------------------------------------------------------
-- Table: news_cards (one row = one Tamil news card in the app feed)
-- ----------------------------------------------------------------------------
create table if not exists public.news_cards (
  id              uuid        primary key default gen_random_uuid(),
  original_url    text        not null unique,
  source_name     text        not null,
  category        text        not null,
  tamil_headline  text        not null,
  tamil_summary   text        not null,
  image_url       text,
  image_source    text,
  published_at    timestamptz not null,
  created_at      timestamptz not null default now(),

  -- Keeps the 8 pipeline categories in sync with what the app filters on.
  constraint news_cards_category_check check (
    category in (
      'Vijay – Political Updates',
      'TVK Party News',
      'TVK Office Bearers',
      'TVK Members',
      'Party Events and Meetings',
      'Political Reactions',
      'TVK Controversies',
      'Important Announcements'
    )
  )
);

comment on table  public.news_cards is
  'Tamil-only TVK political news cards. Written by the GitHub Actions pipeline (service_role); read by the Flutter app (anon).';
comment on column public.news_cards.original_url is
  'Canonical article URL. Unique — used for exact-URL deduplication and upsert conflict target.';
comment on column public.news_cards.category is
  'One of the 8 pipeline category keys (English). The app maps these to Tamil filter labels.';
comment on column public.news_cards.image_url is
  'Article og:image/twitter:image, or an authorized fallback image, or NULL when no valid image exists.';
comment on column public.news_cards.image_source is
  'Provenance of image_url, e.g. "og:image · thehindu.com" or "TVK News file image". NULL when image_url is NULL.';
comment on column public.news_cards.published_at is
  'Original article publish time (UTC). Rows older than 7 days are deleted by the pipeline.';

-- ----------------------------------------------------------------------------
-- Indexes
-- ----------------------------------------------------------------------------
-- Required: newest-first feed query (also serves the 50 recent headlines lookup).
create index if not exists news_cards_published_at_idx
  on public.news_cards (published_at desc);

-- Optional helper: category-filtered, newest-first feed query.
create index if not exists news_cards_category_published_at_idx
  on public.news_cards (category, published_at desc);

-- ----------------------------------------------------------------------------
-- Row Level Security
--   * anon / authenticated  -> SELECT only (Flutter app uses the anon key)
--   * service_role          -> full access, bypasses RLS (pipeline uses it)
--   No INSERT / UPDATE / DELETE policies are created, so nobody using the
--   anon key can write, even if a grant were ever loosened.
-- ----------------------------------------------------------------------------
alter table public.news_cards enable row level security;

drop policy if exists "Public can read news cards" on public.news_cards;

create policy "Public can read news cards"
  on public.news_cards
  for select
  to anon, authenticated
  using (true);

-- Defense in depth: remove write privileges from the public API roles.
revoke insert, update, delete, truncate, references, trigger
  on public.news_cards
  from anon, authenticated;

grant select on public.news_cards to anon, authenticated;
grant all on public.news_cards to service_role;

-- ----------------------------------------------------------------------------
-- Optional sanity checks after the first pipeline run:
--
--   select count(*) from public.news_cards;
--   select category, count(*) from public.news_cards group by 1 order by 2 desc;
--   select tamil_headline, published_at from public.news_cards
--     order by published_at desc limit 10;
-- ----------------------------------------------------------------------------
