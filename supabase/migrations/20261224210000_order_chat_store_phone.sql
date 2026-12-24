-- A store with no contact number is reached on the owner's account number.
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
        select 'seller', coalesce(s.store_name, o.full_name), coalesce(nullif(trim(s.contact_phone), ''), o.phone)
          from profile o left join seller_profile s on s.profile_id = o.id where o.id = p.seller_id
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
