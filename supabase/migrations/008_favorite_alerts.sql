-- 008: alerta quando um FAVORITO baixa de preço ou volta a ter stock.
--
-- ESTADO: APLICADA à base de produção em 2026-12-24, com aprovação do
-- utilizador (migração 'favorite_alerts'). Testada antes em bloco com rollback
-- (13 casos) e validada depois em produção, também com rollback: o aviso chega
-- a quem tem o favorito, não chega ao vendedor nem a quem não o tem, e a função
-- não é executável por authenticated/anon. Não a voltar a aplicar: é idempotente,
-- mas não é preciso.
--
-- O que faz: quem tem um produto nos favoritos recebe uma notificação (e push,
-- se não a desligou nas preferências "system") quando
--   * o preço desce pelo menos 5%, ou
--   * o stock passa de 0 para mais de 0.
-- A notificação abre o produto (route_to = /product/<id>).
--
-- Regras:
--   * só produtos visíveis (activo e aprovado);
--   * o próprio vendedor não é avisado do seu produto;
--   * no máximo uma notificação igual, por pessoa e produto, em 24 horas (o
--     stock a oscilar 0 -> 1 -> 0 -> 1 não pode encher a caixa de alguém);
--   * no máximo 500 pessoas por evento;
--   * NUNCA bloqueia o vendedor: se o alerta falhar, o preço ou o stock mudam
--     na mesma (cada pessoa é avisada num bloco à parte).
--
-- Não cria tabelas nem dá permissões novas: usa `favorites` e `notifications`.

create index if not exists favorites_product on public.favorites (product_id);

create or replace function public.notify_favorite_change() returns trigger
language plpgsql security definer set search_path to 'public' as $f$
declare
  r record;
  titulo text;
  corpo text;
begin
  if new.active is not true or new.approval_status is distinct from 'approved' then
    return new;
  end if;

  if new.price is distinct from old.price and new.price <= old.price * 0.95 then
    titulo := 'Favorito mais barato';
    corpo  := new.name || ' baixou de ' || round(old.price)::bigint
              || ' para ' || round(new.price)::bigint || ' MT.';
  elsif coalesce(old.stock, 0) = 0 and coalesce(new.stock, 0) > 0 then
    titulo := 'Favorito de volta ao stock';
    corpo  := new.name || ' já está disponível.';
  else
    return new;
  end if;

  for r in
    select f.user_id
      from favorites f
     where f.product_id = new.id
       and f.user_id <> new.seller_id
       and not exists (
             select 1 from notifications n
              where n.user_id = f.user_id
                and n.title = titulo
                and n.route_to = '/product/' || new.id
                and n.created_at > now() - interval '24 hours')
     limit 500
  loop
    begin
      insert into notifications (user_id, title, body, type, route_to)
      values (r.user_id, titulo, corpo, 'system', '/product/' || new.id);

      if coalesce((select (push_prefs->>'system')::boolean
                     from profile where id = r.user_id), true) then
        perform net.http_post(
          url := 'https://vriizaonpvwbhhhypcac.supabase.co/functions/v1/send-push',
          headers := jsonb_build_object(
            'Content-Type', 'application/json',
            'x-push-secret',
            (select decrypted_secret from vault.decrypted_secrets
              where name = 'push_hook_secret')),
          body := jsonb_build_object(
            'user_id', r.user_id, 'title', titulo, 'body', corpo));
      end if;
    exception when others then
      raise warning 'notify_favorite_change: %', sqlerrm;
    end;
  end loop;

  return new;
exception when others then
  raise warning 'notify_favorite_change: %', sqlerrm;
  return new;
end $f$;

revoke all on function public.notify_favorite_change() from public, anon, authenticated;

-- Sem lista de colunas de propósito: as vendas por variante mudam o stock num
-- trigger anterior (product_variants_stock), e isso não conta como "update of
-- stock". A condição WHEN deixa passar só o que interessa.
drop trigger if exists favorites_alert on public.product;
create trigger favorites_alert
  after update on public.product
  for each row
  when (new.price is distinct from old.price or new.stock is distinct from old.stock)
  execute function public.notify_favorite_change();
