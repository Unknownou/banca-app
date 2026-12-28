-- One conversation per order: buyer, seller, assigned courier and BANCA staff.
create table if not exists order_message (
  id uuid primary key default gen_random_uuid(),
  purchase_id uuid not null references purchase(id) on delete cascade,
  sender_id uuid not null,
  sender_role text not null,
  body text not null check (length(body) between 1 and 1000),
  created_at timestamptz not null default now()
);
create index if not exists order_message_thread on order_message(purchase_id, created_at);

-- The part a user plays in an order, or null for a stranger. A courier belongs
-- only while the delivery is theirs and still open.
create or replace function order_role(p_purchase uuid, p_user uuid) returns text
language sql stable security definer set search_path = public as $$
  select case
    when p.buyer_id = p_user then 'buyer'
    when p.seller_id = p_user then 'seller'
    when exists (select 1 from delivery_job j where j.purchase_id = p.id and j.courier_id = p_user
                  and j.status not in ('delivered','cancelled')) then 'courier'
    when exists (select 1 from profile a where a.id = p_user and a.is_admin and a.status = 'active') then 'admin'
  end
  from purchase p where p.id = p_purchase;
$$;

-- used by the read policy: only ever answers about the signed-in user
create or replace function order_member(p_purchase uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select order_role(p_purchase, auth.uid()) is not null;
$$;

alter table order_message enable row level security;
drop policy if exists order_members_read on order_message;
create policy order_members_read on order_message for select to authenticated
  using (order_member(purchase_id));
revoke all on order_message from anon, authenticated;
grant select on order_message to authenticated;

-- couriers only know the delivery id, so both ids are accepted
create or replace function order_of(p_ref uuid) returns uuid
language sql stable security definer set search_path = public as $$
  select coalesce((select purchase_id from delivery_job where id = p_ref), p_ref);
$$;

create or replace function send_order_message(p_ref uuid, p_body text) returns void
language plpgsql security definer set search_path = public as $$
declare u uuid := auth.uid(); v uuid := order_of(p_ref); r text; t text := trim(coalesce(p_body,'')); other uuid;
begin
  if u is null then raise exception 'Inicie sessão'; end if;
  if not account_active(u) then raise exception 'Conta suspensa'; end if;
  r := order_role(v, u);
  if r is null then raise exception 'Sem permissão'; end if;
  if length(t) not between 1 and 1000 then raise exception 'Escreva uma mensagem (até 1000 caracteres)'; end if;
  if (select count(*) from order_message where sender_id = u and created_at > now() - interval '1 minute') >= 20 then
    raise exception 'Demasiadas mensagens. Aguarde um momento.';
  end if;
  insert into order_message(purchase_id, sender_id, sender_role, body) values (v, u, r, t);
  for other in
    select x from (
      select buyer_id x from purchase where id = v
      union select seller_id from purchase where id = v
      union select courier_id from delivery_job where purchase_id = v and status not in ('delivered','cancelled')
    ) m where x is not null and x <> u
  loop
    perform notify_push(other, 'Mensagem sobre a encomenda', left(t, 120));
  end loop;
end $$;

-- Who to call about an order. Staff also see whether the money reached the wallets.
create or replace function order_contacts(p_ref uuid) returns jsonb
language plpgsql security definer set search_path = public as $$
declare v uuid := order_of(p_ref); r text := order_role(v, auth.uid()); p purchase; open boolean;
begin
  if r is null then raise exception 'Sem permissão'; end if;
  select * into p from purchase where id = v;
  -- phones stop being shared once the order is closed; staff always see them
  open := r = 'admin' or p.status not in ('delivered','cancelled');
  return jsonb_build_object(
    'purchase_id', v,
    'role', r,
    'people', (select coalesce(jsonb_agg(jsonb_build_object('role', m.role, 'name', m.name,
                  'phone', case when open then m.phone end)), '[]')
      from (
        select 'buyer' as role, p.buyer_name as name, p.buyer_phone as phone
        union all
        select 'seller', s.store_name, s.contact_phone from seller_profile s where s.profile_id = p.seller_id
        union all
        select 'courier', k.display_name, pr.phone from delivery_job j
          join courier k on k.profile_id = j.courier_id join profile pr on pr.id = j.courier_id
         where j.purchase_id = v and j.status <> 'cancelled'
      ) m where m.role <> r),
    'money', case when r = 'admin' then (select coalesce(jsonb_agg(jsonb_build_object(
                  'type', t.type, 'mt', t.amount_cents / 100.0, 'status', t.status,
                  'who', coalesce(pr.full_name, 'Utilizador')) order by t.created_at), '[]')
      from wallet_transactions t join wallets w on w.id = t.wallet_id left join profile pr on pr.id = w.user_id
     where t.order_id = v) end);
end $$;

revoke all on function order_role(uuid, uuid), order_of(uuid), send_order_message(uuid, text), order_contacts(uuid) from public, anon;
grant execute on function send_order_message(uuid, text), order_contacts(uuid) to authenticated;
revoke all on function order_member(uuid) from public, anon;
grant execute on function order_member(uuid) to authenticated;

do $$ begin
  alter publication supabase_realtime add table order_message;
exception when duplicate_object then null; end $$;
