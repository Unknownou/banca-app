-- =============================================================================
-- APLICADA EM PRODUÇÃO, tal como está neste ficheiro, com a aprovação do
-- utilizador (23/12/2026). Aplicada pela outra sessão (dona das migrações) e
-- verificada de forma independente:
--   * permissões e as 7 validações existem na base;
--   * numa transacção desfeita, como `authenticated`: vendedor e cliente gravam
--     nome, província e foto; o vendedor grava todos os campos da loja; e
--     continuam recusados a auto-verificação, mudar dono/slug, tornar-se admin,
--     alterar o telefone de registo, URLs de imagem externos, e (para um cliente
--     ou outro vendedor) editar a loja alheia.
--
-- O número 007 foi mantido porque a migração foi aplicada com este conteúdo.
-- =============================================================================
--
-- Definições da loja e foto de perfil: o que faltava para gravar.
--
-- Sintoma medido na base real, como utilizador `authenticated`:
--   * "Editar Perfil → Guardar" falha com "permission denied for table profile".
--     A app grava full_name + province + avatar_url numa só chamada e o
--     authenticated não tem UPDATE em province nem em avatar_url, por isso a
--     chamada inteira falha, mesmo para quem só muda o nome.
--   * O ecrã "Definições da Loja" não consegue gravar descrição, capa, WhatsApp,
--     email, endereço, categoria, horário, aberta/fechada nem a política de
--     devolução: o authenticated só pode escrever store_name, store_photo_url,
--     contact_phone, delivery_fee e delivery_note.
--
-- As colunas já existem; faltam as permissões de escrita e algumas validações.
-- Não se cria uma tabela `store_settings`: seria uma segunda fonte de verdade
-- para a mesma loja. Tudo fica em `seller_profile`, ligado ao vendedor que já
-- existe.
--
-- O que NÃO muda, e continua recusado ao cliente: seller_profile.verified,
-- .slug e .profile_id (o vendedor não se auto-verifica nem muda de dono);
-- profile.role, .phone e .is_admin (este último guardado pelo trigger
-- guard_profile).

-- 1. Permissões de escrita por coluna. As políticas RLS de linha
--    (profile_update_own, seller_update_own) já limitam cada um à sua linha.
grant update (avatar_url, province) on public.profile to authenticated;

grant update (
  store_description, cover_photo_url, whatsapp_phone, store_email, store_address,
  store_category, opening_hours, is_open, return_policy, returns_accepted,
  return_window_days
) on public.seller_profile to authenticated;

-- 2. Validações que faltavam. Já existem: descrição (<= 1500), email (formato),
--    política de devolução (10 a 3000), prazo de devolução (0 a 30), telefone
--    comercial (8[2-7]xxxxxxx).
alter table public.seller_profile
  add constraint seller_profile_whatsapp_phone_format
    check (whatsapp_phone is null or whatsapp_phone ~ '^8[2-7][0-9]{7}$'),
  add constraint seller_profile_store_address_length
    check (store_address is null or char_length(store_address) <= 200),
  add constraint seller_profile_store_category_length
    check (store_category is null or char_length(store_category) <= 60),
  add constraint seller_profile_opening_hours_shape
    check (jsonb_typeof(opening_hours) = 'object'
           and octet_length(opening_hours::text) <= 1000),
  -- As imagens só podem apontar para os nossos buckets públicos. Sem isto, um
  -- vendedor punha como logótipo ou capa qualquer endereço externo: imagem
  -- imprópria, ou um pixel de rastreio que corre no telemóvel de cada comprador.
  add constraint seller_profile_store_photo_url_origin
    check (store_photo_url is null or store_photo_url like
      'https://vriizaonpvwbhhhypcac.supabase.co/storage/v1/object/public/store-media/%'),
  add constraint seller_profile_cover_photo_url_origin
    check (cover_photo_url is null or cover_photo_url like
      'https://vriizaonpvwbhhhypcac.supabase.co/storage/v1/object/public/store-media/%');

alter table public.profile
  add constraint profile_avatar_url_origin
    check (avatar_url is null or avatar_url like
      'https://vriizaonpvwbhhhypcac.supabase.co/storage/v1/object/public/profile-photos/%');
