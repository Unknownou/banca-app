-- Logistics: delivery or pickup, couriers, tracking and handover codes.

alter table purchase add column fulfilment text not null default 'delivery' check (fulfilment in ('delivery','pickup'));
alter table purchase add column courier_pay numeric not null default 0;
alter table product add column weight_kg numeric not null default 1 check (weight_kg > 0 and weight_kg <= 1000);

create table logistics_settings (
  id boolean primary key default true check (id),
  base_fee numeric not null default 100 check (base_fee >= 0),
  per_kg numeric not null default 15 check (per_kg >= 0),
  platform_percent numeric not null default 10 check (platform_percent between 0 and 50)
);
insert into logistics_settings default values;

create table courier (
  profile_id uuid primary key references profile(id) on delete cascade,
  kind text not null check (kind in ('estafeta','empresa')),
  display_name text not null,
  vehicle text not null check (vehicle in ('bicicleta','mota','carro','carrinha','camiao')),
  max_kg numeric not null check (max_kg > 0 and max_kg <= 20000),
  max_items int not null check (max_items > 0 and max_items <= 10000),
  province text not null,
  id_photo text not null,
  selfie text not null,
  vehicle_photo text not null,
  status text not null default 'pending' check (status in ('pending','approved','rejected','suspended')),
  rejection_reason text,
  created_at timestamptz not null default now()
);

create table delivery_job (
  id uuid primary key default gen_random_uuid(),
  purchase_id uuid not null unique references purchase(id) on delete cascade,
  courier_id uuid references courier(profile_id),
  status text not null default 'searching' check (status in ('searching','accepted','picked_up','in_transit','delivered','cancelled')),
  total_kg numeric not null,
  items int not null,
  province text,
  pay numeric not null,
  eta timestamptz,
  created_at timestamptz not null default now(),
  accepted_at timestamptz,
  picked_up_at timestamptz,
  delivered_at timestamptz
);

create table delivery_event (
  id bigint generated always as identity primary key,
  job_id uuid not null references delivery_job(id) on delete cascade,
  status text not null,
  note text,
  created_at timestamptz not null default now()
);

-- handover codes: no policies, only the functions below can read them
create table order_code (
  purchase_id uuid primary key references purchase(id) on delete cascade,
  buyer_code text not null,
  seller_code text not null,
  buyer_attempts int not null default 0,
  seller_attempts int not null default 0
);

alter table logistics_settings enable row level security;
alter table courier enable row level security;
alter table delivery_job enable row level security;
alter table delivery_event enable row level security;
alter table order_code enable row level security;
revoke all on logistics_settings, courier, delivery_job, delivery_event, order_code from anon, authenticated;
grant select on logistics_settings, courier, delivery_job, delivery_event to authenticated;
create policy settings_read on logistics_settings for select to authenticated using (true);
create policy courier_read on courier for select to authenticated using (profile_id = auth.uid() or is_admin());
create policy job_read on delivery_job for select to authenticated using
  (courier_id = auth.uid() or is_admin() or exists (select 1 from purchase p where p.id = purchase_id and (p.buyer_id = auth.uid() or p.seller_id = auth.uid())));
create policy event_read on delivery_event for select to authenticated using (exists (select 1 from delivery_job j where j.id = job_id));
alter publication supabase_realtime add table delivery_job, courier;

create or replace function courier_fee(p_kg numeric) returns numeric language sql stable security definer set search_path = public as $$
  select round(base_fee + per_kg * greatest(ceil(p_kg) - 1, 0), 2) from logistics_settings
$$;

create or replace function six_digits() returns text language sql volatile set search_path = public as $$
  select lpad(((('x' || substr(replace(gen_random_uuid()::text,'-',''),1,7))::bit(28)::int) % 1000000)::text, 6, '0')
$$;

create or replace function courier_can(p_courier uuid, p_job uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from courier c join delivery_job j on j.id = p_job join purchase p on p.id = j.purchase_id
    join profile me on me.id = c.profile_id
    where c.profile_id = p_courier and c.status = 'approved' and coalesce(me.status,'active') = 'active'
      and c.max_kg >= j.total_kg and c.max_items >= j.items
      and (j.province is null or lower(c.province) = lower(j.province))
      and p_courier not in (p.buyer_id, p.seller_id))
$$;

create or replace function job_event(p_job uuid, p_status text, p_note text default null) returns void
language sql security definer set search_path = public as $$
  insert into delivery_event(job_id, status, note) values (p_job, p_status, left(p_note, 200))
$$;

create or replace function offer_job(p_job uuid) returns void language plpgsql security definer set search_path = public as $$
declare r record;
begin
  for r in select profile_id from courier where status = 'approved' and courier_can(profile_id, p_job) loop
    perform notify_push(r.profile_id, 'Nova entrega disponível', 'O primeiro a aceitar fica com ela.');
  end loop;
end $$;

-- the fee depends on the chosen fulfilment; only the fee line of order_plan changes
do $$ declare d text; n text;
begin
  d := pg_get_functiondef('order_plan(uuid,jsonb,text)'::regprocedure);
  n := replace(d, 'coalesce(max(s.delivery_fee),0) fee',
    'case when current_setting(''banca.fulfilment'', true) = ''pickup'' then 0 else courier_fee(sum(p.weight_kg*i.quantity)) end fee');
  if n = d then raise exception 'order_plan changed, fee line not found'; end if;
  execute n;
end $$;

drop function quote_order(jsonb, text);
create function quote_order(p_items jsonb, p_code text default null, p_fulfilment text default 'delivery')
returns jsonb language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'Inicie sessão'; end if;
  perform set_config('banca.fulfilment', p_fulfilment, true);
  return order_plan(auth.uid(), p_items, p_code);
end $$;

drop function place_order(jsonb, text, text, numeric);
create function place_order(p_items jsonb, p_address text, p_code text default null, p_expected_total numeric default null, p_fulfilment text default 'delivery')
returns uuid[] language plpgsql security definer set search_path = public as $$
declare u uuid := auth.uid(); me profile; w wallets; plan jsonb; g jsonb; it jsonb; oid uuid; ids uuid[] := '{}'; cents bigint;
  v_fee numeric; v_comm numeric; v_total numeric; v_pay numeric; v_job uuid; s logistics_settings;
begin
  if u is null then raise exception 'Inicie sessão'; end if;
  if p_fulfilment not in ('delivery','pickup') then raise exception 'Escolha entrega ou recolha'; end if;
  if p_fulfilment = 'delivery' and length(trim(coalesce(p_address,''))) < 5 then raise exception 'Indique o endereço de entrega'; end if;
  select * into me from profile where id = u;
  if coalesce(me.status,'active') <> 'active' then raise exception 'Conta suspensa'; end if;
  select * into w from wallets where user_id = u for update;
  select * into s from logistics_settings;
  perform 1 from product where id in (select (x->>'product_id')::uuid from jsonb_array_elements(p_items) x) order by id for update;
  perform set_config('banca.fulfilment', p_fulfilment, true);
  plan := order_plan(u, p_items, p_code);
  if p_expected_total is not null and abs((plan->>'total')::numeric - p_expected_total) > 0.01 then
    raise exception 'Os preços mudaram. Reveja o carrinho.'; end if;
  cents := round((plan->>'total')::numeric*100);
  if w.id is null or w.balance_cents < cents then raise exception 'Saldo insuficiente. Deposite na sua carteira.'; end if;
  for g in select * from jsonb_array_elements(plan->'groups') loop
    v_fee := (g->>'fee')::numeric; v_total := (g->>'total')::numeric;
    v_pay := v_fee - round(v_fee * s.platform_percent/100, 2);
    -- the delivery fee belongs to the courier, less the platform share; the seller pays no commission on it
    v_comm := greatest((g->>'commission')::numeric - round(v_fee*0.15,2) + (v_fee - v_pay), 0);
    if v_total - v_comm - v_pay < 0 then raise exception 'Este cupão não pode ser usado nesta encomenda'; end if;
    insert into purchase(seller_id,buyer_id,buyer_name,buyer_phone,delivery_address,items_subtotal,delivery_fee,discount,total,commission,seller_net,courier_pay,fulfilment,coupon_id,paid_with,status,paid_at)
    values ((g->>'seller_id')::uuid, u, coalesce(nullif(trim(me.full_name),''),'Cliente'), regexp_replace(regexp_replace(me.phone,'[^0-9]','','g'),'^258',''),
      case when p_fulfilment = 'pickup' then 'Recolha no local' else p_address end,
      (g->>'subtotal')::numeric, v_fee, (g->>'discount')::numeric, v_total, v_comm, v_total - v_comm - v_pay, v_pay, p_fulfilment,
      case when (g->>'discount')::numeric > 0 then (plan->>'coupon_id')::uuid end, 'wallet', 'paid', now())
    returning id into oid;
    ids := ids || oid;
    for it in select * from jsonb_array_elements(g->'items') loop
      insert into purchase_item(purchase_id,product_id,name,unit_price,quantity)
      values (oid,(it->>'product_id')::uuid,it->>'name',(it->>'unit_price')::numeric,(it->>'quantity')::int);
      update product set stock = stock - (it->>'quantity')::int where id = (it->>'product_id')::uuid;
    end loop;
    insert into wallet_transactions(wallet_id,type,amount_cents,fee_cents,net_amount_cents,status,order_id,description,completed_at)
    values (w.id,'purchase',round(v_total*100),0,round(v_total*100),'completed',oid,'Compra na BANCA',now());
    insert into order_code(purchase_id, buyer_code, seller_code) values (oid, six_digits(), six_digits());
    if p_fulfilment = 'delivery' then
      insert into delivery_job(purchase_id, total_kg, items, province, pay)
      select oid, sum(pr.weight_kg * i.quantity), sum(i.quantity),
             (select province from profile where id = (g->>'seller_id')::uuid), v_pay
        from purchase_item i join product pr on pr.id = i.product_id where i.purchase_id = oid
      returning id into v_job;
      perform job_event(v_job, 'searching');
      perform offer_job(v_job);
    end if;
  end loop;
  perform adjust_wallet_balance(w.id, -cents);
  if plan->>'coupon_id' is not null then update coupons set used_count = used_count+1 where id = (plan->>'coupon_id')::uuid; end if;
  return ids;
end $$;

-- the old shortcuts would skip the codes
create or replace function mark_shipped(p_id uuid, p_note text default null) returns void language plpgsql security definer set search_path = '' as $$
begin raise exception 'Actualize a aplicação: o envio é confirmado com o código de entrega.'; end $$;
create or replace function confirm_delivery(p_id uuid) returns void language plpgsql security definer set search_path = public as $$
begin raise exception 'Actualize a aplicação: a entrega é confirmada com o código.'; end $$;

-- wrong codes return a message (not an error) so the attempt stays counted
create or replace function use_code(p_purchase uuid, p_code text, p_which text) returns text
language plpgsql security definer set search_path = public as $$
declare c order_code; tries int; good text;
begin
  select * into c from order_code where purchase_id = p_purchase for update;
  if c.purchase_id is null then return 'Encomenda sem código'; end if;
  tries := case when p_which = 'buyer' then c.buyer_attempts else c.seller_attempts end;
  good := case when p_which = 'buyer' then c.buyer_code else c.seller_code end;
  if tries >= 5 then return 'Demasiadas tentativas. Contacte o suporte.'; end if;
  if trim(coalesce(p_code,'')) <> good then
    update order_code set buyer_attempts = buyer_attempts + (p_which = 'buyer')::int,
                          seller_attempts = seller_attempts + (p_which <> 'buyer')::int where purchase_id = p_purchase;
    return 'Código errado';
  end if;
  return null;
end $$;

create or replace function confirm_pickup(p_purchase uuid, p_code text) returns text
language plpgsql security definer set search_path = public as $$
declare p purchase; err text;
begin
  select * into p from purchase where id = p_purchase for update;
  if p.id is null or p.seller_id <> auth.uid() or p.fulfilment <> 'pickup' or p.status <> 'paid' then
    return 'Esta encomenda não está à espera de recolha';
  end if;
  err := use_code(p_purchase, p_code, 'buyer');
  if err is not null then return err; end if;
  update purchase set status = 'delivered', delivered_at = now() where id = p_purchase;
  return null;
end $$;

create or replace function accept_job(p_job uuid, p_eta_minutes int) returns void
language plpgsql security definer set search_path = public as $$
declare j delivery_job; p purchase;
begin
  if p_eta_minutes is null or p_eta_minutes not between 10 and 20160 then raise exception 'Indique um prazo válido'; end if;
  if not courier_can(auth.uid(), p_job) then raise exception 'Esta entrega não está disponível para si'; end if;
  perform 1 from courier where profile_id = auth.uid() for update;
  if (select count(*) from delivery_job where courier_id = auth.uid() and status in ('accepted','picked_up','in_transit')) >= 3 then
    raise exception 'Conclua as entregas em curso primeiro';
  end if;
  -- the condition makes the first courier win
  update delivery_job set courier_id = auth.uid(), status = 'accepted', accepted_at = now(), eta = now() + make_interval(mins => p_eta_minutes)
   where id = p_job and status = 'searching' and courier_id is null returning * into j;
  if j.id is null then raise exception 'Outro estafeta já aceitou esta entrega'; end if;
  select * into p from purchase where id = j.purchase_id;
  if p.status <> 'paid' then raise exception 'A encomenda já não está activa'; end if;
  perform job_event(j.id, 'accepted');
  perform notify_push(p.buyer_id, 'Estafeta encontrado', 'A sua encomenda já tem quem a entregue.');
  perform notify_push(p.seller_id, 'Estafeta a caminho', 'Prepare a encomenda e dê o código ao estafeta.');
end $$;

create or replace function release_job(p_job uuid) returns void language plpgsql security definer set search_path = public as $$
begin
  update delivery_job set courier_id = null, status = 'searching', eta = null, accepted_at = null
   where id = p_job and courier_id = auth.uid() and status = 'accepted';
  if not found then raise exception 'Já não pode desistir desta entrega'; end if;
  perform job_event(p_job, 'searching', 'O estafeta desistiu. A procurar outro.');
  perform offer_job(p_job);
end $$;

create or replace function courier_pickup(p_job uuid, p_code text) returns text
language plpgsql security definer set search_path = public as $$
declare j delivery_job; err text;
begin
  select * into j from delivery_job where id = p_job for update;
  if j.id is null or j.courier_id is distinct from auth.uid() or j.status <> 'accepted' then return 'Entrega indisponível'; end if;
  err := use_code(j.purchase_id, p_code, 'seller');
  if err is not null then return err; end if;
  update delivery_job set status = 'picked_up', picked_up_at = now() where id = p_job;
  update purchase set status = 'shipped', shipped_at = now() where id = j.purchase_id and status = 'paid';
  perform job_event(p_job, 'picked_up');
  return null;
end $$;

create or replace function courier_update(p_job uuid, p_note text default null, p_eta_minutes int default null) returns void
language plpgsql security definer set search_path = public as $$
declare v_buyer uuid;
begin
  if p_eta_minutes is not null and p_eta_minutes not between 5 and 20160 then raise exception 'Indique um prazo válido'; end if;
  update delivery_job set status = 'in_transit', eta = coalesce(now() + make_interval(mins => p_eta_minutes), eta)
   where id = p_job and courier_id = auth.uid() and status in ('picked_up','in_transit');
  if not found then raise exception 'Entrega indisponível'; end if;
  perform job_event(p_job, 'in_transit', nullif(trim(p_note),''));
  select p.buyer_id into v_buyer from delivery_job j join purchase p on p.id = j.purchase_id where j.id = p_job;
  perform notify_push(v_buyer, 'Encomenda em trânsito', coalesce(nullif(trim(p_note),''), 'Veja o acompanhamento na aplicação.'));
end $$;

create or replace function complete_delivery(p_job uuid, p_code text) returns text
language plpgsql security definer set search_path = public as $$
declare j delivery_job; err text; w uuid; cents bigint;
begin
  select * into j from delivery_job where id = p_job for update;
  if j.id is null or j.courier_id is distinct from auth.uid() or j.status not in ('picked_up','in_transit') then return 'Entrega indisponível'; end if;
  err := use_code(j.purchase_id, p_code, 'buyer');
  if err is not null then return err; end if;
  update purchase set status = 'delivered', delivered_at = now() where id = j.purchase_id and status = 'shipped';
  if not found then return 'A encomenda já não está activa'; end if;
  update delivery_job set status = 'delivered', delivered_at = now() where id = p_job;
  perform job_event(p_job, 'delivered');
  cents := round(j.pay*100);
  select id into w from wallets where user_id = j.courier_id;
  if cents > 0 then
    insert into wallet_transactions(wallet_id,type,amount_cents,fee_cents,net_amount_cents,status,order_id,description,completed_at)
    values (w,'sale',cents,0,cents,'completed',j.purchase_id,'Pagamento de entrega',now());
    perform adjust_wallet_balance(w, cents);
  end if;
  return null;
end $$;

-- the buyer is not stuck if nobody takes the delivery
create or replace function cancel_unassigned_order(p_purchase uuid) returns void language plpgsql security definer set search_path = public as $$
declare p purchase;
begin
  select * into p from purchase where id = p_purchase and buyer_id = auth.uid() for update;
  perform 1 from delivery_job where purchase_id = p_purchase and status = 'searching' for update;
  if p.id is null or not found then raise exception 'Já não é possível cancelar esta encomenda'; end if;
  if (select id from cancel_purchase(p_purchase, p.seller_id)) is null then raise exception 'Já não é possível cancelar esta encomenda'; end if;
end $$;

create or replace function job_follows_order() returns trigger language plpgsql security definer set search_path = public as $$
declare j delivery_job;
begin
  if new.status = 'cancelled' and old.status is distinct from new.status then
    update delivery_job set status = 'cancelled' where purchase_id = new.id and status <> 'delivered' returning * into j;
    if j.id is not null then
      perform job_event(j.id, 'cancelled');
      if j.courier_id is not null then perform notify_push(j.courier_id, 'Entrega cancelada', 'A encomenda foi cancelada.'); end if;
    end if;
  end if;
  return new;
end $$;
create trigger purchase_job_cancel after update of status on purchase for each row execute function job_follows_order();

create or replace function order_tracking(p_purchase uuid) returns jsonb language plpgsql security definer set search_path = public as $$
declare p purchase; j delivery_job; c order_code; buyer boolean;
begin
  select * into p from purchase where id = p_purchase;
  if p.id is null or auth.uid() not in (p.buyer_id, p.seller_id) then raise exception 'Sem permissão'; end if;
  buyer := p.buyer_id = auth.uid();
  select * into j from delivery_job where purchase_id = p_purchase;
  select * into c from order_code where purchase_id = p_purchase;
  return jsonb_build_object(
    'fulfilment', p.fulfilment, 'order_status', p.status, 'is_buyer', buyer,
    'code', case when p.status in ('delivered','cancelled') then null
                 when buyer then c.buyer_code when p.fulfilment = 'delivery' then c.seller_code end,
    'store', (select jsonb_build_object('name', store_name, 'address', store_address, 'phone', contact_phone) from seller_profile where profile_id = p.seller_id),
    'job', case when j.id is null then null else jsonb_build_object('id', j.id, 'status', j.status, 'eta', j.eta) end,
    'courier', (select jsonb_build_object('name', k.display_name, 'vehicle', k.vehicle, 'phone', pr.phone)
                  from courier k join profile pr on pr.id = k.profile_id where k.profile_id = j.courier_id),
    'events', (select coalesce(jsonb_agg(jsonb_build_object('status', status, 'note', note, 'at', created_at) order by id), '[]') from delivery_event where job_id = j.id));
end $$;

-- before accepting, a courier sees no name, phone or street of the buyer
create or replace function courier_jobs() returns jsonb language plpgsql security definer set search_path = public as $$
begin
  if not exists (select 1 from courier where profile_id = auth.uid() and status = 'approved') then return '{"open":[],"mine":[]}'; end if;
  return jsonb_build_object(
    'open', (select coalesce(jsonb_agg(x order by x.created_at), '[]') from (
      select j.id, j.total_kg, j.items, j.province, j.pay, j.created_at, s.store_name, s.store_address
        from delivery_job j join purchase p on p.id = j.purchase_id left join seller_profile s on s.profile_id = p.seller_id
       where j.status = 'searching' and courier_can(auth.uid(), j.id)) x),
    'mine', (select coalesce(jsonb_agg(x order by x.created_at desc), '[]') from (
      select j.id, j.status, j.total_kg, j.items, j.pay, j.eta, j.created_at, s.store_name, s.store_address, s.contact_phone as store_phone,
             case when j.status in ('delivered','cancelled') then null else p.buyer_name end as buyer_name,
             case when j.status in ('delivered','cancelled') then null else p.buyer_phone end as buyer_phone,
             case when j.status in ('delivered','cancelled') then null else p.delivery_address end as address
        from delivery_job j join purchase p on p.id = j.purchase_id left join seller_profile s on s.profile_id = p.seller_id
       where j.courier_id = auth.uid() order by j.created_at desc limit 30) x));
end $$;

create or replace function apply_courier(p_kind text, p_name text, p_vehicle text, p_max_kg numeric, p_max_items int, p_province text,
  p_id_photo text, p_selfie text, p_vehicle_photo text) returns void language plpgsql security definer set search_path = public as $$
declare mine text := auth.uid()::text || '/';
begin
  if auth.uid() is null then raise exception 'Inicie sessão'; end if;
  if length(trim(coalesce(p_name,''))) < 3 then raise exception 'Indique o nome'; end if;
  if not (starts_with(p_id_photo, mine) and starts_with(p_selfie, mine) and starts_with(p_vehicle_photo, mine)) then raise exception 'Fotografias inválidas'; end if;
  if exists (select 1 from courier where profile_id = auth.uid() and status <> 'rejected') then raise exception 'Já tem um pedido registado'; end if;
  insert into courier(profile_id,kind,display_name,vehicle,max_kg,max_items,province,id_photo,selfie,vehicle_photo)
  values (auth.uid(),p_kind,trim(p_name),p_vehicle,p_max_kg,p_max_items,trim(p_province),p_id_photo,p_selfie,p_vehicle_photo)
  on conflict (profile_id) do update set kind=excluded.kind, display_name=excluded.display_name, vehicle=excluded.vehicle,
    max_kg=excluded.max_kg, max_items=excluded.max_items, province=excluded.province, id_photo=excluded.id_photo,
    selfie=excluded.selfie, vehicle_photo=excluded.vehicle_photo, status='pending', rejection_reason=null;
  perform notify_admins('Novo estafeta', trim(p_name) || ' aguarda aprovação.');
end $$;

create or replace function review_courier(p_id uuid, p_status text, p_reason text default null) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'Sem permissão'; end if;
  if p_status not in ('approved','rejected','suspended') then raise exception 'Estado inválido'; end if;
  if p_status <> 'approved' and length(trim(coalesce(p_reason,''))) < 3 then raise exception 'Indique o motivo'; end if;
  update courier set status = p_status, rejection_reason = case when p_status = 'approved' then null else trim(p_reason) end where profile_id = p_id;
  if not found then raise exception 'Estafeta não encontrado'; end if;
  insert into admin_audit_log(admin_id, action, target_type, target_id, details)
  values (auth.uid(), 'courier_' || p_status, 'courier', p_id, jsonb_build_object('reason', p_reason));
  perform notify_push(p_id, case when p_status = 'approved' then 'Já pode fazer entregas' else 'Pedido de estafeta' end,
    case when p_status = 'approved' then 'A sua conta de estafeta foi aprovada.' else trim(p_reason) end);
end $$;

create or replace function set_logistics_settings(p_base numeric, p_per_kg numeric, p_percent numeric) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_super_admin() then raise exception 'Só os Super Admins mudam os preços de entrega'; end if;
  update logistics_settings set base_fee = p_base, per_kg = p_per_kg, platform_percent = p_percent where id;
  insert into admin_audit_log(admin_id, action, target_type, details)
  values (auth.uid(), 'logistics_settings', 'settings', jsonb_build_object('base',p_base,'per_kg',p_per_kg,'percent',p_percent));
end $$;

create or replace function admin_deliveries() returns jsonb language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'Sem permissão'; end if;
  return (select coalesce(jsonb_agg(x order by x.created_at desc), '[]') from (
    select j.id, j.status, j.total_kg, j.items, j.province, j.pay, j.eta, j.created_at, s.store_name, p.buyer_name, p.delivery_address, k.display_name as courier
      from delivery_job j join purchase p on p.id = j.purchase_id
      left join seller_profile s on s.profile_id = p.seller_id left join courier k on k.profile_id = j.courier_id
     order by j.created_at desc limit 100) x);
end $$;

-- commission reaches the treasury once the sale is complete (it never fired before: orders are born 'paid')
create or replace function banca_record_purchase_commission() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if new.status = 'delivered' and old.status is distinct from new.status and coalesce(new.commission,0) > 0 then
    insert into public.commission_ledger(source_app, source_operation, source_reference, gross_cents, commission_cents, status, settled_at, metadata)
    values ('BANCA Market', 'purchase_commission', new.id::text, greatest(round(coalesce(new.total,0)*100)::bigint,0),
      round(new.commission*100)::bigint, 'settled', now(),
      jsonb_build_object('purchase_id',new.id,'seller_id',new.seller_id,'paid_with',new.paid_with))
    on conflict (source_app, source_operation, source_reference) do nothing;
  end if;
  return new;
end $$;

revoke execute on function courier_fee(numeric), courier_can(uuid,uuid), job_event(uuid,text,text), offer_job(uuid), use_code(uuid,text,text), six_digits()
  from public, anon, authenticated;
revoke execute on function quote_order(jsonb,text,text), place_order(jsonb,text,text,numeric,text), confirm_pickup(uuid,text), accept_job(uuid,int),
  release_job(uuid), courier_pickup(uuid,text), courier_update(uuid,text,int), complete_delivery(uuid,text), cancel_unassigned_order(uuid),
  order_tracking(uuid), courier_jobs(), apply_courier(text,text,text,numeric,int,text,text,text,text), review_courier(uuid,text,text),
  set_logistics_settings(numeric,numeric,numeric), admin_deliveries() from public, anon;
grant execute on function quote_order(jsonb,text,text), place_order(jsonb,text,text,numeric,text), confirm_pickup(uuid,text), accept_job(uuid,int),
  release_job(uuid), courier_pickup(uuid,text), courier_update(uuid,text,int), complete_delivery(uuid,text), cancel_unassigned_order(uuid),
  order_tracking(uuid), courier_jobs(), apply_courier(text,text,text,numeric,int,text,text,text,text), review_courier(uuid,text,text),
  set_logistics_settings(numeric,numeric,numeric), admin_deliveries() to authenticated;
