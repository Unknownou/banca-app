-- Variants (size/colour) with their own stock, buyer-seller chat,
-- weekly seller report and alerts for stuck money.

alter table product add column if not exists variants jsonb not null default '[]';
alter table purchase_item add column if not exists variant text;
grant select(variants), insert(variants), update(variants) on product to authenticated;
grant select(variants) on product to anon;

-- with variants, the product stock is always the sum of theirs
create or replace function product_variant_stock() returns trigger language plpgsql as $$
begin
  if jsonb_typeof(new.variants) <> 'array' or jsonb_array_length(new.variants) > 30 then
    raise exception 'Variantes inválidas';
  end if;
  if jsonb_array_length(new.variants) > 0 then
    if exists (select 1 from jsonb_array_elements(new.variants) v
                where length(trim(coalesce(v->>'name',''))) not between 1 and 40
                   or coalesce(v->>'stock','') !~ '^[0-9]{1,5}$')
       or (select count(distinct lower(trim(v->>'name'))) from jsonb_array_elements(new.variants) v)
          <> jsonb_array_length(new.variants) then
      raise exception 'Cada variante precisa de um nome diferente e da quantidade';
    end if;
    select sum((v->>'stock')::int) into new.stock from jsonb_array_elements(new.variants) v;
  end if;
  return new;
end $$;
drop trigger if exists product_variants_stock on product;
create trigger product_variants_stock before insert or update on product
  for each row execute function product_variant_stock();

create or replace function move_variant_stock(p_product uuid, p_variant text, p_delta int)
returns void language sql security definer set search_path to 'public' as $$
  update product set variants = (
    select jsonb_agg(case when v->>'name' = p_variant
             then jsonb_set(v, '{stock}', to_jsonb(greatest((v->>'stock')::int + p_delta, 0))) else v end order by n)
    from jsonb_array_elements(variants) with ordinality x(v, n))
  where id = p_product and exists (select 1 from jsonb_array_elements(variants) v where v->>'name' = p_variant);
$$;
revoke all on function move_variant_stock(uuid, text, int) from public, anon, authenticated;

create or replace function variant_on_sale() returns trigger language plpgsql security definer set search_path to 'public' as $$
begin
  if new.variant is not null then perform move_variant_stock(new.product_id, new.variant, -new.quantity); end if;
  return new;
end $$;
drop trigger if exists purchase_item_variant on purchase_item;
create trigger purchase_item_variant after insert on purchase_item
  for each row execute function variant_on_sale();

create or replace function variant_on_cancel() returns trigger language plpgsql security definer set search_path to 'public' as $$
declare i record;
begin
  if new.status = 'cancelled' and old.status <> 'cancelled' then
    for i in select product_id, variant, quantity from purchase_item where purchase_id = new.id and variant is not null loop
      perform move_variant_stock(i.product_id, i.variant, i.quantity);
    end loop;
  end if;
  return new;
end $$;
drop trigger if exists purchase_variant_cancel on purchase;
create trigger purchase_variant_cancel after update of status on purchase
  for each row execute function variant_on_cancel();

-- teach the existing order functions about the chosen variant
do $patch$
declare d text; n text;
begin
  d := pg_get_functiondef('public.order_plan(uuid,jsonb,text)'::regprocedure);
  n := replace(d, $a$'quantity',i.quantity)) items$a$, $a$'quantity',i.quantity,'variant',i.variant)) items$a$);
  n := replace(n,
    $a$select product_id, sum(quantity) quantity from jsonb_to_recordset(p_items) x(product_id uuid, quantity int) group by 1$a$,
    $a$select product_id, nullif(variant,'') variant, sum(quantity) quantity from jsonb_to_recordset(p_items) x(product_id uuid, quantity int, variant text) group by 1, 2$a$);
  n := replace(n, $a$  for g in select p.seller_id,$a$,
$a$  if exists (
    select 1 from (select product_id, nullif(variant,'') variant, sum(quantity) quantity
                     from jsonb_to_recordset(p_items) x(product_id uuid, quantity int, variant text) group by 1, 2) l
      join product p on p.id = l.product_id
     where jsonb_array_length(p.variants) > 0
       and not exists (select 1 from jsonb_array_elements(p.variants) v
                        where v->>'name' = l.variant and (v->>'stock')::int >= l.quantity))
  then raise exception 'Escolha um tamanho ou cor com stock suficiente'; end if;
  for g in select p.seller_id,$a$);
  if n = d or position('x(product_id uuid, quantity int, variant text) group by 1, 2) i' in n) = 0 then raise exception 'order_plan não alterado'; end if;
  execute n;

  d := pg_get_functiondef('public.place_order(jsonb,text,text,numeric,text,uuid)'::regprocedure);
  n := replace(d, 'insert into purchase_item(purchase_id,product_id,name,unit_price,quantity) values',
                  'insert into purchase_item(purchase_id,product_id,name,unit_price,quantity,variant) values');
  n := replace(n, $a$(it->>'quantity')::int);$a$, $a$(it->>'quantity')::int, it->>'variant');$a$);
  if n = d then raise exception 'place_order não alterado'; end if;
  execute n;

  d := pg_get_functiondef('public.notify_push(uuid,text,text)'::regprocedure);
  n := replace(d, $a$  r := case
$a$, $a$  r := case
    when p_title = 'Nova mensagem na loja' then '/chats'
    when p_title = 'Relatório semanal' then '/seller/stats'
$a$);
  if n = d then raise exception 'notify_push não alterado'; end if;
  execute n;
end $patch$;

-- chat: one conversation per product and buyer
create table if not exists chat_message (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null references product(id) on delete cascade,
  buyer_id uuid not null references profile(id) on delete cascade,
  seller_id uuid not null references profile(id) on delete cascade,
  sender_id uuid not null,
  body text not null check (length(body) between 1 and 1000),
  created_at timestamptz not null default now(),
  read_at timestamptz
);
create index if not exists chat_message_thread on chat_message(product_id, buyer_id, created_at);
alter table chat_message enable row level security;
drop policy if exists chat_parties_read on chat_message;
create policy chat_parties_read on chat_message for select using (auth.uid() in (buyer_id, seller_id));
revoke all on chat_message from anon, authenticated;
grant select on chat_message to authenticated;

create or replace function send_chat(p_product uuid, p_body text, p_buyer uuid default null)
returns void language plpgsql security definer set search_path to 'public' as $$
declare u uuid := auth.uid(); s uuid; b uuid; t text := trim(coalesce(p_body,''));
begin
  if u is null then raise exception 'Inicie sessão'; end if;
  if not account_active(u) then raise exception 'Conta suspensa'; end if;
  if length(t) not between 1 and 1000 then raise exception 'Escreva uma mensagem (até 1000 caracteres)'; end if;
  select seller_id into s from product where id = p_product;
  if s is null then raise exception 'Produto não encontrado'; end if;
  if u = s then
    b := p_buyer;
    if not exists (select 1 from chat_message where product_id = p_product and buyer_id = b and seller_id = s) then
      raise exception 'Só pode responder a quem lhe escreveu';
    end if;
  else
    b := u;
  end if;
  if (select count(*) from chat_message where sender_id = u and created_at > now() - interval '1 minute') >= 20 then
    raise exception 'Demasiadas mensagens. Aguarde um momento.';
  end if;
  insert into chat_message(product_id, buyer_id, seller_id, sender_id, body) values (p_product, b, s, u, t);
  perform notify_push(case when u = s then b else s end, 'Nova mensagem na loja', left(t, 120));
end $$;

create or replace function chat_threads() returns table(
  product_id uuid, buyer_id uuid, product_name text, other_name text, last_body text, last_at timestamptz, unread int)
language sql stable security definer set search_path to 'public' as $$
  select m.product_id, m.buyer_id, p.name,
    case when auth.uid() = m.seller_id
         then coalesce(nullif(split_part(trim(b.full_name),' ',1),''), 'Cliente')
         else coalesce(sp.store_name, 'Loja') end,
    (array_agg(m.body order by m.created_at desc))[1], max(m.created_at),
    count(*) filter (where m.read_at is null and m.sender_id <> auth.uid())::int
  from chat_message m
  join product p on p.id = m.product_id
  left join profile b on b.id = m.buyer_id
  left join seller_profile sp on sp.profile_id = m.seller_id
  where auth.uid() in (m.buyer_id, m.seller_id)
  group by m.product_id, m.buyer_id, m.seller_id, p.name, b.full_name, sp.store_name
  order by max(m.created_at) desc;
$$;

create or replace function read_chat(p_product uuid, p_buyer uuid) returns void
language sql security definer set search_path to 'public' as $$
  update chat_message set read_at = now()
  where product_id = p_product and buyer_id = p_buyer and read_at is null
    and sender_id <> auth.uid() and auth.uid() in (buyer_id, seller_id);
$$;
revoke all on function send_chat(uuid, text, uuid), chat_threads(), read_chat(uuid, uuid) from public, anon;
grant execute on function send_chat(uuid, text, uuid), chat_threads(), read_chat(uuid, uuid) to authenticated;
alter publication supabase_realtime add table chat_message;

-- Monday morning summary for every seller who sold something
create or replace function weekly_seller_report() returns int
language plpgsql security definer set search_path to 'public' as $$
declare r record; n int := 0; best text;
begin
  for r in select seller_id, count(*) orders, sum(seller_net) net from purchase
            where status <> 'cancelled' and created_at > now() - interval '7 days' group by 1 loop
    select i.name into best from purchase_item i join purchase p on p.id = i.purchase_id
     where p.seller_id = r.seller_id and p.status <> 'cancelled' and p.created_at > now() - interval '7 days'
     group by i.name order by sum(i.quantity) desc limit 1;
    perform notify_push(r.seller_id, 'Relatório semanal',
      format('Últimos 7 dias: %s venda(s), %s MT para si. Mais vendido: %s.', r.orders, round(r.net, 2), coalesce(best, '—')));
    n := n + 1;
  end loop;
  return n;
end $$;

-- deposits waiting too long and failed withdrawals reach the administrators once
create table if not exists money_alert (tx_id uuid primary key, alerted_at timestamptz not null default now());
alter table money_alert enable row level security;
revoke all on money_alert from anon, authenticated;
create or replace function flag_stuck_money() returns int
language plpgsql security definer set search_path to 'public' as $$
declare deps int; wds int;
begin
  with x as (
    insert into money_alert(tx_id)
    select id from wallet_transactions
     where created_at > now() - interval '7 days'
       and ((type = 'deposit' and status = 'pending' and created_at < now() - interval '1 hour')
         or (type = 'withdrawal' and (status = 'failed' or (status = 'pending' and created_at < now() - interval '1 hour'))))
    on conflict do nothing returning tx_id)
  select count(*) filter (where t.type = 'deposit'), count(*) filter (where t.type = 'withdrawal')
    into deps, wds from x join wallet_transactions t on t.id = x.tx_id;
  if deps + wds > 0 then
    perform notify_admins('Alerta financeiro', format('%s depósito(s) parado(s) e %s levantamento(s) com problema. Ver Finanças.', deps, wds));
  end if;
  return deps + wds;
end $$;
revoke all on function weekly_seller_report(), flag_stuck_money() from public, anon, authenticated;

select cron.schedule('banca-weekly-report', '0 6 * * 1', 'select public.weekly_seller_report()');
select cron.schedule('banca-money-alerts', '*/15 * * * *', 'select public.flag_stuck_money()');
