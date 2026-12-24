-- New features: review photos (buyers only), product views and most-viewed,
-- referral/invite program with personal reward coupons, first-purchase coupon.

-- 0. Bucket for review photos: anyone reads, a signed-in user writes to own folder.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
  values ('review-photos', 'review-photos', true, 5242880, array['image/jpeg','image/png','image/webp'])
  on conflict (id) do update set file_size_limit = excluded.file_size_limit, allowed_mime_types = excluded.allowed_mime_types;
drop policy if exists review_photos_read on storage.objects;
create policy review_photos_read on storage.objects for select using (bucket_id = 'review-photos');
drop policy if exists review_photos_write on storage.objects;
create policy review_photos_write on storage.objects for insert to authenticated
  with check (bucket_id = 'review-photos' and (storage.foldername(name))[1] = auth.uid()::text);
drop policy if exists review_photos_del on storage.objects;
create policy review_photos_del on storage.objects for delete to authenticated
  using (bucket_id = 'review-photos' and (storage.foldername(name))[1] = auth.uid()::text);

-- 1. Review photos, and only someone who received the product may review it.
alter table reviews add column if not exists photos jsonb not null default '[]';
grant select(photos), insert(photos), update(photos) on reviews to authenticated;

create or replace function stamp_review() returns trigger
language plpgsql security definer set search_path to 'public' as $$
begin
  if current_setting('role', true) = 'authenticated' and not is_admin() then
    if tg_op = 'UPDATE' then
      new.target_id := old.target_id; new.target_type := old.target_type; new.reported := old.reported;
    end if;
    new.removal_reason := null; new.removed_by := null;
  end if;
  -- photos: at most 4 short text paths
  if jsonb_typeof(new.photos) <> 'array' or jsonb_array_length(new.photos) > 4
     or exists (select 1 from jsonb_array_elements(new.photos) p
                 where jsonb_typeof(p) <> 'string' or length(p::text) > 400) then
    raise exception 'Fotografias inválidas (no máximo 4)';
  end if;
  new.comment := left(new.comment, 1000);
  new.author_name := (select coalesce(nullif(split_part(full_name,' ',1),''),'Utilizador') from profile where id = new.user_id);
  new.verified := exists (select 1 from purchase p join purchase_item i on i.purchase_id = p.id
    where p.buyer_id = new.user_id and p.status = 'delivered' and i.product_id::text = new.target_id::text);
  -- a product review requires a received purchase of that product
  if tg_op = 'INSERT' and current_setting('role', true) = 'authenticated' and not is_admin()
     and new.target_type = 'product' and not new.verified then
    raise exception 'Só pode avaliar um produto que recebeu.';
  end if;
  return new;
end $$;

-- 2. Product views and the seller's most-viewed products.
alter table product add column if not exists view_count bigint not null default 0;

create or replace function bump_product_view(p_product uuid) returns void
language sql security definer set search_path to 'public' as $$
  update product set view_count = view_count + 1
   where id = p_product and active and seller_id is distinct from auth.uid();
$$;
revoke all on function bump_product_view(uuid) from public;
grant execute on function bump_product_view(uuid) to anon, authenticated;

create or replace function seller_top_viewed()
returns table(product_id uuid, name text, views bigint, stock integer, sold bigint)
language sql stable security definer set search_path to 'public' as $$
  select p.id, p.name, p.view_count, p.stock,
    coalesce((select sum(i.quantity) from purchase_item i join purchase pu on pu.id = i.purchase_id
              where i.product_id = p.id and pu.status in ('paid','shipped','delivered')), 0)
  from product p
  where p.seller_id = auth.uid() and p.view_count > 0
  order by p.view_count desc limit 8;
$$;
revoke all on function seller_top_viewed() from public, anon;
grant execute on function seller_top_viewed() to authenticated;

-- 3. Referral / invite program. The reward is a unique personal coupon, so no
-- wallet money is created; the referrer finds it in the coupon centre.
create table if not exists referral (
  invitee_id uuid primary key references profile(id) on delete cascade,
  referrer_id uuid not null references profile(id) on delete cascade,
  created_at timestamptz not null default now(),
  rewarded_at timestamptz,
  constraint referral_not_self check (invitee_id <> referrer_id)
);
alter table referral enable row level security;
revoke all on referral from anon, authenticated;
grant select on referral to authenticated;
drop policy if exists referral_own on referral;
create policy referral_own on referral for select to authenticated using (auth.uid() in (invitee_id, referrer_id));

-- a new user says who invited them, using the inviter's public code
create or replace function set_referrer(p_code text) returns text
language plpgsql security definer set search_path to 'public' as $$
declare u uuid := auth.uid(); ref uuid; code text := upper(trim(coalesce(p_code,'')));
begin
  if u is null then return 'Inicie sessão'; end if;
  if not account_active(u) then return 'Conta suspensa'; end if;
  if exists (select 1 from referral where invitee_id = u) then return 'Já registou um convite'; end if;
  if exists (select 1 from purchase where buyer_id = u and status <> 'cancelled') then
    return 'O código de convite é só para a primeira compra';
  end if;
  select id into ref from profile where upper(public_id) = code;
  if ref is null then return 'Código de convite inválido'; end if;
  if ref = u then return 'Não pode convidar-se a si próprio'; end if;
  insert into referral(invitee_id, referrer_id) values (u, ref);
  return null;
end $$;
revoke all on function set_referrer(text) from public, anon;
grant execute on function set_referrer(text) to authenticated;

-- a coupon with an owner is seen and used by that person only
alter table coupons add column if not exists owner_id uuid references profile(id) on delete cascade;
drop policy if exists coupons_read on coupons;
create policy coupons_read on coupons for select
  using ((active and approval_status = 'approved' and (owner_id is null or owner_id = auth.uid()))
         or seller_id = auth.uid() or is_admin());
do $patch$
declare d text; n text;
begin
  d := pg_get_functiondef('public.order_plan(uuid,jsonb,text)'::regprocedure);
  if position('k.owner_id' in d) = 0 then
    n := replace(d, 'and (v_code is null or k.code = v_code)',
                    'and (v_code is null or k.code = v_code) and (k.owner_id is null or k.owner_id = p_user)');
    if n = d then raise exception 'order_plan não alterado'; end if;
    execute n;
  end if;
end $patch$;

-- when the invited person's first order is delivered, reward the inviter
create or replace function reward_referral() returns trigger
language plpgsql security definer set search_path to 'public' as $$
declare ref referral; cid uuid; code text;
begin
  if new.status = 'delivered' and old.status is distinct from 'delivered' then
    begin
      -- claiming the row first: two orders delivered at once reward only once
      update referral set rewarded_at = now() where invitee_id = new.buyer_id and rewarded_at is null returning * into ref;
      if found then
        code := 'AMIGO' || upper(substr(md5(gen_random_uuid()::text), 1, 8));
        insert into coupons(code, discount_type, discount_value, max_discount, max_uses, per_user_limit,
          active, approval_status, created_by, title, valid_until, owner_id)
        values (code, 'percentage', 7, 150, 1, 1, true, 'approved', ref.referrer_id,
          'Recompensa por convidar um amigo', now() + interval '90 days', ref.referrer_id)
        returning id into cid;
        insert into saved_coupons(user_id, coupon_id) values (ref.referrer_id, cid) on conflict do nothing;
        perform notify_push(ref.referrer_id, 'Ganhou um cupão de convite',
          'Um amigo que convidou fez a primeira compra. O seu código ' || code || ' dá 7% na próxima compra.');
      end if;
    exception when others then
      raise warning 'reward_referral: %', sqlerrm;
    end;
  end if;
  return new;
end $$;
drop trigger if exists purchase_zz_reward_referral on purchase;
create trigger purchase_zz_reward_referral after update of status on purchase
  for each row execute function reward_referral();

-- 3b. The live-courier card also carries the destination, for the map.
create or replace function courier_live(p_purchase uuid) returns jsonb
language sql stable security definer set search_path to 'public' as $$
  select jsonb_build_object(
    'rating', (select round(avg(rating), 1) from courier_review r where r.courier_id = j.courier_id),
    'ratings', (select count(*) from courier_review r where r.courier_id = j.courier_id),
    'code', c.code,
    'photo', pr.avatar_url,
    'location', case when j.status in ('accepted','picked_up','in_transit') then
       (select jsonb_build_object('lat', l.lat, 'lng', l.lng, 'at', l.at) from delivery_location l where l.job_id = j.id order by l.at desc limit 1) end,
    'destination', case when p.buyer_id = auth.uid() and p.dest_lat is not null then jsonb_build_object('lat', p.dest_lat, 'lng', p.dest_lng) end,
    'can_rate', p.buyer_id = auth.uid() and j.status = 'delivered' and not exists (select 1 from courier_review r where r.job_id = j.id))
  from delivery_job j join purchase p on p.id = j.purchase_id
  left join courier c on c.profile_id = j.courier_id left join profile pr on pr.id = j.courier_id
  where p.id = p_purchase and auth.uid() in (p.buyer_id, p.seller_id) and j.courier_id is not null
$$;

-- 4. First-purchase coupon everyone can use once.
insert into coupons(code, discount_type, discount_value, max_discount, per_user_limit, welcome_only, active, approval_status, title, created_by)
select 'BEMVINDO', 'percentage', 7, 100, 1, true, true, 'approved', 'Desconto de primeira compra',
  (select id from profile where is_admin order by created_at limit 1)
where not exists (select 1 from coupons where code = 'BEMVINDO');
