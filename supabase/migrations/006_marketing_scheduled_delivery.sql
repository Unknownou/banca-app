-- Scheduled house campaigns become visible automatically when their window opens.
create or replace function public.get_sponsored_ads_v2(
  p_placement text,
  p_limit integer default 10,
  p_target_value text default null
)
returns table (
  id uuid, ad_type text, product_id uuid, seller_id uuid, title text,
  image_url text, link_url text, placement text, priority integer, media_type text
)
language sql stable security definer set search_path=public
as $function$
  select c.id,c.ad_type,c.product_id,c.seller_id,c.title,c.image_url,c.link_url,c.placement,c.priority,c.media_type
  from public.ad_campaigns c
  join public.profile pr on pr.id=c.seller_id
  left join public.product p on p.id=c.product_id
  where c.placement=p_placement
    and c.status in ('active','scheduled')
    and (c.payment_confirmed or (c.request_id is null and c.created_by is not null))
    and (c.starts_at is null or c.starts_at<=now())
    and (c.ends_at is null or c.ends_at>now())
    and coalesce(pr.status,'active')='active'
    and (c.ad_type<>'product' or (p.id is not null and p.active and p.approval_status='approved'))
    and (c.target_type='all' or (p_target_value is not null and c.target_value=p_target_value))
  order by c.priority desc,c.created_at desc
  limit greatest(1,least(coalesce(p_limit,10),50));
$function$;
revoke all on function public.get_sponsored_ads_v2(text,integer,text) from public;
grant execute on function public.get_sponsored_ads_v2(text,integer,text) to anon,authenticated;
