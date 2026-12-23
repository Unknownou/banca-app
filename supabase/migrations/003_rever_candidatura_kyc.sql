-- Decide uma candidatura de vendedor numa só transação.
--
-- Antes, a Edge Function fazia quatro escritas separadas (loja, papel,
-- candidatura, auditoria) contra o PostgREST. Sem transação, cada falha a meio
-- deixava um estado diferente e nenhum deles bom: o pior era uma loja
-- verificada e visível aos compradores presa a uma candidatura que o portal
-- ainda mostrava por rever. Aqui é tudo ou nada.
--
-- Resolve também, pela mesma via:
--   * rejeitar uma candidatura já aprovada não revogava nada — o vendedor
--     ficava com loja verificada e a vender, com o portal a dizer "Rejeitada";
--   * reaprovar reescrevia o nome da loja com o valor antigo do KYC;
--   * o 23505 era lido como "slug ocupado", mas `profile_id` é chave primária,
--     por isso uma segunda aprovação em simultâneo dava "não foi possível
--     encontrar um endereço livre", que era falso;
--   * os UPDATE não verificavam se alguma linha fora tocada: um KYC cujo
--     utilizador não tem `profile` era dado como aprovado sem mudar o papel.
--
-- Os candidatos a slug vêm de fora, em `p_slugs`, gerados pelo TypeScript que
-- já está testado contra o CHECK da coluna. Aqui só se escolhe o primeiro
-- livre, e isso tem de ser feito cá dentro para a escolha ser atómica.

create or replace function public.rever_candidatura_kyc(
  p_kyc_id   uuid,
  p_admin_id uuid,
  p_accao    text,
  p_motivo   text    default null,
  p_slugs    text[]  default null,
  p_forcar   boolean default false
) returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_kyc        seller_kyc%rowtype;
  v_nome       text;
  v_motivo     text;
  v_slug       text;
  v_candidato  text;
  v_tinha_loja boolean;
  v_revogou    boolean := false;
  v_linhas     integer;
begin
  if p_accao not in ('approved', 'rejected') then
    return jsonb_build_object('ok', false, 'codigo', 'accao_invalida');
  end if;

  -- Quem decide tem de ser administrador. A Edge Function já verifica, mas
  -- esta função escreve com privilégios elevados: não depende de quem chama.
  if not exists (
    select 1 from profile where id = p_admin_id and is_admin is true
  ) then
    return jsonb_build_object('ok', false, 'codigo', 'nao_autorizado');
  end if;

  -- `for update` segura a linha: dois cliques ao mesmo tempo passam a ser
  -- duas decisões em fila, e a segunda vê o estado que a primeira deixou.
  select * into v_kyc from seller_kyc where id = p_kyc_id for update;
  if not found then
    return jsonb_build_object('ok', false, 'codigo', 'nao_encontrada');
  end if;

  if v_kyc.status <> 'pending' and not p_forcar then
    return jsonb_build_object(
      'ok', false, 'codigo', 'ja_decidida', 'estado', v_kyc.status
    );
  end if;

  if not exists (select 1 from profile where id = v_kyc.user_id) then
    return jsonb_build_object('ok', false, 'codigo', 'sem_perfil');
  end if;

  ------------------------------------------------------------------ aprovar
  if p_accao = 'approved' then
    -- O `seller_kyc` não limita o comprimento do nome, o `seller_profile`
    -- exige entre 2 e 80. Sem esta verificação, a aprovação rebentava com uma
    -- mensagem de CHECK do Postgres e a candidatura ficava por aprovar para
    -- sempre, sem ninguém perceber porquê.
    v_nome := trim(v_kyc.store_name);
    if length(v_nome) < 2 or length(v_nome) > 80 then
      return jsonb_build_object(
        'ok', false, 'codigo', 'nome_loja_invalido', 'comprimento', length(v_nome)
      );
    end if;

    select slug into v_slug from seller_profile where profile_id = v_kyc.user_id;
    v_tinha_loja := found;

    if v_tinha_loja then
      -- Não se reescreve o `store_name`: o vendedor pode tê-lo mudado na app
      -- desde que se candidatou, e o valor do KYC está velho.
      update seller_profile set verified = true where profile_id = v_kyc.user_id;
    else
      if p_slugs is null or array_length(p_slugs, 1) is null then
        return jsonb_build_object('ok', false, 'codigo', 'sem_slugs');
      end if;

      foreach v_candidato in array p_slugs loop
        begin
          insert into seller_profile (profile_id, store_name, slug, verified)
          values (v_kyc.user_id, v_nome, v_candidato, true);
          v_slug := v_candidato;
          exit;
        exception when unique_violation then
          -- Só o slug ocupado faz sentido repetir. A chave primária seria a
          -- loja já existir, e isso já foi tratado acima dentro desta mesma
          -- transação, por isso aqui só pode ser o slug.
          v_slug := null;
        end;
      end loop;

      if v_slug is null then
        return jsonb_build_object('ok', false, 'codigo', 'sem_slug_livre');
      end if;
    end if;

    update profile set role = 'seller' where id = v_kyc.user_id;
    get diagnostics v_linhas = row_count;
    if v_linhas <> 1 then
      -- Um UPDATE que não acerta em nada não devolve erro no PostgREST. Aqui
      -- desfaz-se tudo em vez de dar a candidatura por aprovada em falso.
      raise exception 'o papel do utilizador % não foi actualizado', v_kyc.user_id;
    end if;

  ----------------------------------------------------------------- rejeitar
  else
    v_motivo := trim(coalesce(p_motivo, ''));
    if length(v_motivo) < 5 or length(v_motivo) > 1000 then
      return jsonb_build_object(
        'ok', false, 'codigo', 'motivo_invalido', 'comprimento', length(v_motivo)
      );
    end if;

    -- Rejeitar uma candidatura já aprovada tem de desfazer a aprovação. Sem
    -- isto, o portal dizia "Rejeitada" e o mercado continuava a mostrar uma
    -- loja verificada a publicar produtos.
    if v_kyc.status = 'approved' then
      update profile set role = 'buyer' where id = v_kyc.user_id;
      -- A linha da loja não se apaga: `product.seller_id` aponta para ela.
      update seller_profile set verified = false where profile_id = v_kyc.user_id;
      v_revogou := true;
    end if;
  end if;

  --------------------------------------------------------------- candidatura
  update seller_kyc
     set status           = p_accao::kyc_status,
         reviewed_by      = p_admin_id,
         reviewed_at      = now(),
         updated_at       = now(),
         rejection_reason = case when p_accao = 'rejected' then v_motivo else null end
   where id = p_kyc_id;

  -- A auditoria deixa de ser opcional: está na mesma transação que a decisão,
  -- por isso ou ficam as duas ou não fica nenhuma.
  insert into admin_audit_log (admin_id, action, target_type, target_id, details)
  values (
    p_admin_id,
    'kyc_' || p_accao,
    'seller_kyc',
    p_kyc_id::text,
    jsonb_strip_nulls(jsonb_build_object(
      'user_id',        v_kyc.user_id,
      'estado_anterior', v_kyc.status,
      'store_name',     v_nome,
      'slug',           v_slug,
      'revogou_acesso', case when v_revogou then true else null end,
      'forcado',        case when p_forcar then true else null end,
      'reason',         case when p_accao = 'rejected' then v_motivo else null end
    ))
  );

  return jsonb_build_object(
    'ok', true,
    'estado_anterior', v_kyc.status,
    'slug', v_slug,
    'revogou_acesso', v_revogou
  );
end;
$$;

-- Só o service_role, que é quem a Edge Function usa. Nenhum cliente da app
-- pode chamar isto directamente.
revoke all on function public.rever_candidatura_kyc(uuid, uuid, text, text, text[], boolean) from public;
revoke all on function public.rever_candidatura_kyc(uuid, uuid, text, text, text[], boolean) from anon, authenticated;
grant execute on function public.rever_candidatura_kyc(uuid, uuid, text, text, text[], boolean) to service_role;
