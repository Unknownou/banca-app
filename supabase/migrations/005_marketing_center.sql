-- BANCA Marketing: administrative campaigns, banner media and analytics.
-- The Flutter app already reads live ads through get_sponsored_ads and writes ad_events.
create table if not exists public.ad_campaigns (
  id uuid primary key default gen_random_uuid(),
  seller_id uuid not null references public.profile(id) on delete restrict,
  ad_type text not null default 'banner' check (ad_type in ('product','store','banner')),
  title text not null,
  image_url text not null,
  media_type text not null default 'image' check (media_type in ('image','video')),
  link_url text,
  placement text not null default 'home_banner'
    check (placement in ('home_banner','category','checkout','popup')),
  priority integer not null default 0,
  status text not null default 'draft'
    check (status in ('draft','scheduled','active','paused','ended')),
  target_type text not null default 'all'
    check (target_type in ('all','category','product','seller')),
  target_value text,
  starts_at timestamptz not null default now(),
  ends_at timestamptz,
  created_by uuid references public.profile(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint ad_campaign_window check (ends_at is null or ends_at > starts_at)
);
create index if not exists ad_campaigns_live_idx
  on public.ad_campaigns(placement, status, starts_at, ends_at, priority desc);
create index if not exists ad_campaigns_created_idx on public.ad_campaigns(created_at desc);

create table if not exists public.ad_events (
  id uuid primary key default gen_random_uuid(),
  campaign_id uuid not null references public.ad_campaigns(id) on delete cascade,
  kind text not null check (kind in ('impression','click')),
  user_id uuid references public.profile(id) on delete set null,
  created_at timestamptz not null default now()
);
create index if not exists ad_events_campaign_kind_idx on public.ad_events(campaign_id, kind);
create index if not exists ad_events_created_idx on public.ad_events(created_at desc);

alter table public.ad_campaigns enable row level security;
alter table public.ad_events enable row level security;
drop policy if exists ad_campaigns_public_read on public.ad_campaigns;
create policy ad_campaigns_public_read on public.ad_campaigns
  for select to anon, authenticated using (
    status in ('active','scheduled') and starts_at <= now()
    and (ends_at is null or ends_at > now())
  );
drop policy if exists ad_events_app_insert on public.ad_events;
create policy ad_events_app_insert on public.ad_events
  for insert to anon, authenticated
  with check (user_id is null or user_id = auth.uid());
-- No direct reads or updates of campaign/event data from client roles.
revoke all on public.ad_campaigns from anon, authenticated;
grant select on public.ad_campaigns to anon, authenticated;
revoke all on public.ad_events from anon, authenticated;
grant insert on public.ad_events to anon, authenticated;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'marketing-assets','marketing-assets',true,52428800,
  array['image/jpeg','image/png','image/webp','image/avif','video/mp4','video/webm','video/quicktime']
)
on conflict (id) do update set
  public = true,
  file_size_limit = 52428800,
  allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "marketing assets public read" on storage.objects;
create policy "marketing assets public read" on storage.objects
  for select using (bucket_id = 'marketing-assets');
-- Uploads and deletion are performed server-side after requireAdmin(), using the service role.

create or replace function public.get_sponsored_ads(p_placement text, p_limit integer default 10)
returns table (
  id uuid, ad_type text, product_id uuid, seller_id uuid, title text,
  image_url text, link_url text, placement text, priority integer,
  media_type text
)
language sql stable security definer
set search_path = public
as $$
  select c.id, c.ad_type, null::uuid as product_id, c.seller_id, c.title,
         c.image_url, c.link_url, c.placement, c.priority, c.media_type
  from public.ad_campaigns c
  where c.placement = p_placement
    and c.status = 'active'
    and c.starts_at <= now()
    and (c.ends_at is null or c.ends_at > now())
  order by c.priority desc, c.created_at desc
  limit greatest(1, least(coalesce(p_limit,10),50));
$$;
revoke all on function public.get_sponsored_ads(text,integer) from public;
grant execute on function public.get_sponsored_ads(text,integer) to anon, authenticated;

-- Existing seller-created coupons are retained. Ensure the administration can
-- approve/suspend them without changing the seller-facing data contract.
alter table public.coupons
  add column if not exists approval_status text not null default 'pending';
alter table public.coupons
  add column if not exists max_discount numeric;
alter table public.coupons
  add column if not exists used_count integer not null default 0;
alter table public.coupons
  add column if not exists max_uses integer;
alter table public.coupons
  add column if not exists active boolean not null default true;
create index if not exists coupons_admin_status_idx
  on public.coupons(approval_status, created_at desc);

create or replace function public.touch_ad_campaign_updated_at()
returns trigger language plpgsql as $$
begin new.updated_at = now(); return new; end;
$$;
drop trigger if exists ad_campaigns_updated_at on public.ad_campaigns;
create trigger ad_campaigns_updated_at before update on public.ad_campaigns
for each row execute function public.touch_ad_campaign_updated_at();
