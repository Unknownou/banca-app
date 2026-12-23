import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient, type SupabaseClient } from "jsr:@supabase/supabase-js@2";
import { slugBase, slugCandidato } from "./slug.ts";

/**
 * Aprovação e rejeição de candidaturas de vendedor.
 *
 * Chamada pelo portal de administração com a sessão do administrador. A
 * autorização é feita aqui: verifica-se o JWT de quem chama e confirma-se
 * `profile.is_admin` com a chave de serviço, que ignora o RLS.
 *
 * Corrige três defeitos da primeira versão, que faziam a aprovação deixar o
 * vendedor sem loja:
 *   - escrevia `is_verified` em `seller_profile`, e a coluna chama-se `verified`;
 *   - escrevia `store_category`, coluna que não existe nessa tabela;
 *   - não escrevia `slug`, que é NOT NULL, único, e tem de respeitar
 *     ^[a-z0-9]+(-[a-z0-9]+)*$ com 3 a 40 caracteres.
 * O resultado do upsert era ainda deitado fora sem verificação, por isso a
 * falha passava em silêncio: o vendedor ficava com papel de vendedor e sem
 * linha em `seller_profile` — e como `product.seller_id` aponta para
 * `seller_profile.profile_id`, não conseguia publicar nada.
 *
 * Por isso a loja é criada ANTES de mudar o papel e o estado da candidatura:
 * mais vale falhar antes de aprovar do que aprovar pela metade.
 */

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function responder(corpo: unknown, status: number): Response {
  return new Response(JSON.stringify(corpo), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

/**
 * Garante que o vendedor tem loja.
 *
 * Se já existir, o slug fica como está — mudá-lo partiria as ligações que já
 * andam por aí. Se não existir, procura um slug livre; o índice único resolve
 * a corrida entre dois pedidos ao mesmo tempo, e aí tenta-se o seguinte.
 */
async function garantirLoja(
  admin: SupabaseClient,
  profileId: string,
  storeName: string,
): Promise<{ erro?: string }> {
  const { data: existente, error: erroLeitura } = await admin
    .from("seller_profile")
    .select("profile_id")
    .eq("profile_id", profileId)
    .maybeSingle();

  if (erroLeitura) return { erro: `ao procurar a loja: ${erroLeitura.message}` };

  if (existente) {
    const { error } = await admin
      .from("seller_profile")
      .update({ store_name: storeName, verified: true })
      .eq("profile_id", profileId);
    return error ? { erro: `ao actualizar a loja: ${error.message}` } : {};
  }

  const base = slugBase(storeName);
  for (let n = 1; n <= 25; n++) {
    const { error } = await admin.from("seller_profile").insert({
      profile_id: profileId,
      store_name: storeName,
      slug: slugCandidato(base, n),
      verified: true,
    });

    if (!error) return {};
    // 23505 = o slug já está tomado. Qualquer outro erro é para reportar.
    if (error.code !== "23505") {
      return { erro: `ao criar a loja: ${error.message}` };
    }
  }

  return { erro: "não foi possível encontrar um endereço livre para a loja." };
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const authHeader = req.headers.get("Authorization");
    if (!authHeader) {
      return responder({ error: "No authorization header" }, 401);
    }

    const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;

    const userClient = createClient(
      supabaseUrl,
      Deno.env.get("SUPABASE_ANON_KEY")!,
      { global: { headers: { Authorization: authHeader } } },
    );
    const { data: { user }, error: userError } = await userClient.auth.getUser();
    if (userError || !user) {
      return responder({ error: "Unauthorized" }, 401);
    }

    const admin = createClient(supabaseUrl, serviceRoleKey);

    const { data: profile, error: erroPerfil } = await admin
      .from("profile")
      .select("is_admin")
      .eq("id", user.id)
      .maybeSingle();

    // Um erro de leitura não pode valer por autorização.
    if (erroPerfil) {
      return responder({ error: `Could not verify admin: ${erroPerfil.message}` }, 500);
    }
    if (profile?.is_admin !== true) {
      return responder({ error: "Forbidden: admin only" }, 403);
    }

    const { kyc_id, action, rejection_reason } = await req.json();

    if (!kyc_id || !["approved", "rejected"].includes(action)) {
      return responder(
        { error: "kyc_id and action (approved/rejected) required" },
        400,
      );
    }
    if (action === "rejected" && !rejection_reason) {
      return responder({ error: "rejection_reason required when rejecting" }, 400);
    }

    // Lê a candidatura primeiro: é dela que vem o nome da loja, e é preciso
    // antes de mudar o que quer que seja.
    const { data: candidatura, error: erroCandidatura } = await admin
      .from("seller_kyc")
      .select("id, user_id, store_name, status")
      .eq("id", kyc_id)
      .maybeSingle();

    if (erroCandidatura) {
      return responder({ error: erroCandidatura.message }, 400);
    }
    if (!candidatura) {
      return responder({ error: "Candidatura não encontrada" }, 404);
    }

    if (action === "approved") {
      const { erro } = await garantirLoja(
        admin,
        candidatura.user_id as string,
        candidatura.store_name as string,
      );
      // Falha aqui e não se aprova nada: antes recusar do que deixar o
      // vendedor aprovado e sem loja.
      if (erro) return responder({ error: erro }, 400);

      const { error: erroPapel } = await admin
        .from("profile")
        .update({ role: "seller" })
        .eq("id", candidatura.user_id);
      if (erroPapel) {
        return responder({ error: `ao mudar o papel: ${erroPapel.message}` }, 400);
      }
    }

    const { data: kyc, error: kycError } = await admin
      .from("seller_kyc")
      .update({
        status: action,
        reviewed_by: user.id,
        reviewed_at: new Date().toISOString(),
        updated_at: new Date().toISOString(),
        rejection_reason: action === "rejected" ? rejection_reason : null,
      })
      .eq("id", kyc_id)
      .select("*")
      .single();

    if (kycError) {
      return responder({ error: kycError.message }, 400);
    }

    const { error: erroAuditoria } = await admin.from("admin_audit_log").insert({
      admin_id: user.id,
      action: `kyc_${action}`,
      target_type: "seller_kyc",
      target_id: kyc_id,
      details: action === "rejected" ? { reason: rejection_reason } : {},
    });

    // A decisão já está tomada e registada na candidatura; não se desfaz por
    // causa do registo de auditoria. Mas quem chamou fica a saber.
    return responder(
      {
        success: true,
        kyc,
        ...(erroAuditoria ? { audit_warning: erroAuditoria.message } : {}),
      },
      200,
    );
  } catch (err) {
    return responder({ error: (err as Error).message }, 500);
  }
});
