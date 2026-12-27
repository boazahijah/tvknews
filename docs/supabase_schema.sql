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
-- Table: story_reports (anonymous in-app "தவறு தெரிவிக்க" submissions)
--   * anon / authenticated  -> INSERT only (no SELECT / UPDATE / DELETE)
--   * service_role          -> full access (review reports in the dashboard)
--   No personal data is sent: just the story snapshot, the reason key and an
--   optional free-text note (max 500 characters).
-- ----------------------------------------------------------------------------
create table if not exists public.story_reports (
  id               uuid        primary key default gen_random_uuid(),
  article_id       uuid        references public.news_cards (id) on delete set null,
  article_headline text        not null,
  article_url      text        not null,
  reason           text        not null,
  details          text,
  created_at       timestamptz not null default now(),

  constraint story_reports_reason_check check (
    reason in ('summary_error', 'wrong_media', 'offensive', 'other')
  ),
  constraint story_reports_details_length_check check (
    details is null or char_length(details) <= 500
  ),
  constraint story_reports_headline_length_check check (
    char_length(article_headline) <= 500
  )
);

comment on table public.story_reports is
  'Anonymous user reports about AI-assisted Tamil headlines/summaries or story content. Insert-only for anon; read via the Supabase dashboard / service_role.';
comment on column public.story_reports.article_id is
  'Reported news card; set to NULL when the card is removed by the 7-day cleanup.';
comment on column public.story_reports.article_headline is
  'Headline snapshot so the report stays readable after the card expires.';
comment on column public.story_reports.reason is
  'One of: summary_error, wrong_media, offensive, other.';
comment on column public.story_reports.details is
  'Optional free-text note from the reader (no contact details requested).';

create index if not exists story_reports_created_at_idx
  on public.story_reports (created_at desc);

alter table public.story_reports enable row level security;

drop policy if exists "Anyone can report a story" on public.story_reports;

create policy "Anyone can report a story"
  on public.story_reports
  for insert
  to anon, authenticated
  with check (true);

-- Defense in depth: the public API roles may only insert the report columns.
revoke all on public.story_reports from anon, authenticated;

grant insert (article_id, article_headline, article_url, reason, details)
  on public.story_reports
  to anon, authenticated;

grant all on public.story_reports to service_role;

-- ----------------------------------------------------------------------------
-- Optional sanity checks after the first pipeline run:
--
--   select count(*) from public.news_cards;
--   select category, count(*) from public.news_cards group by 1 order by 2 desc;
--   select tamil_headline, published_at from public.news_cards
--     order by published_at desc limit 10;
--   select created_at, reason, article_headline, details from public.story_reports
--     order by created_at desc limit 20;
-- ----------------------------------------------------------------------------
