-- BANCA Marketing centre. Extend the existing ad lifecycle; do not duplicate
-- ad_campaigns/ad_events/coupons, which already power seller promotions.

alter table public.ad_campaigns
  add column if not exists media_type text not null default 'image',
  add column if not exists target_type text not null default 'all',
  add column if not exists target_value text;

alter table public.ad_campaigns drop constraint if exists ad_campaigns_media_type_check;
alter table public.ad_campaigns add constraint ad_campaigns_media_type_check check (media_type in ('image','video'));
alter table public.ad_campaigns drop constraint if exists ad_campaigns_target_type_check;
alter table public.ad_campaigns add constraint ad_campaigns_target_type_check check (target_type in ('all','category','product','seller'));
alter table public.ad_campaigns drop constraint if exists ad_campaigns_placement_check;
alter table public.ad_campaigns add constraint ad_campaigns_placement_check
  check (placement in ('home_banner','search','category','store_list','checkout','popup'));

-- Internal campaigns created by an admin do not represent paid seller ads.
-- Seller-requested campaigns retain the original payment-confirmation guard.
alter table public.ad_campaigns drop constraint if exists ad_campaigns_live_requires_payment;
alter table public.ad_campaigns add constraint ad_campaigns_live_requires_payment
  check (status not in ('scheduled','active') or payment_confirmed or (request_id is null and created_by is not null));

create index if not exists ad_campaigns_marketing_window_idx on public.ad_campaigns(placement,status,starts_at,ends_at,priority desc);
create index if not exists ad_campaigns_marketing_created_idx on public.ad_campaigns(created_at desc);

insert into storage.buckets (id,name,public,file_size_limit,allowed_mime_types)
values ('marketing-assets','marketing-assets',true,52428800,
  array['image/jpeg','image/png','image/webp','image/avif','video/mp4','video/webm','video/quicktime'])
on conflict (id) do update set public=true,file_size_limit=52428800,allowed_mime_types=excluded.allowed_mime_types;

-- The Flutter app already calls this RPC. Add media_type and preserve seller,
-- payment and promoted-product safety checks.
drop function if exists public.get_sponsored_ads(text,integer);
create function public.get_sponsored_ads(p_placement text,p_limit integer default 10,p_target_value text default null)
returns table (id uuid,ad_type text,product_id uuid,seller_id uuid,title text,image_url text,link_url text,placement text,priority integer,media_type text)
language sql stable security definer set search_path=public
as $function$
  select c.id,c.ad_type,c.product_id,c.seller_id,c.title,c.image_url,c.link_url,c.placement,c.priority,c.media_type
  from public.ad_campaigns c
  join public.profile pr on pr.id=c.seller_id
  left join public.product p on p.id=c.product_id
  where c.placement=p_placement
    and c.status='active'
    and (c.payment_confirmed or (c.request_id is null and c.created_by is not null))
    and (c.starts_at is null or c.starts_at<=now())
    and (c.ends_at is null or c.ends_at>now())
    and coalesce(pr.status,'active')='active'
    and (c.ad_type<>'product' or (p.id is not null and p.active and p.approval_status='approved'))
    and (c.target_type='all' or (p_target_value is not null and c.target_value=p_target_value))
  order by c.priority desc,c.created_at desc
  limit greatest(1,least(coalesce(p_limit,10),50));
$function$;
revoke all on function public.get_sponsored_ads(text,integer,text) from public;
grant execute on function public.get_sponsored_ads(text,integer,text) to anon,authenticated;

create index if not exists coupons_admin_status_idx on public.coupons(approval_status,created_at desc);
