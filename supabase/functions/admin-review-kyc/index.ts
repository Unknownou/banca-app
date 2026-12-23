import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";
import { candidatosSlug } from "./slug.ts";

/**
 * Aprovação e rejeição de candidaturas de vendedor.
 *
 * Chamada pelo portal de administração com a sessão do administrador. Esta
 * função autentica quem chama e delega a decisão em
 * `rever_candidatura_kyc`, uma função SQL que faz tudo numa só transação.
 *
 * A versão anterior fazia quatro escritas separadas contra o PostgREST — loja,
 * papel, candidatura, auditoria — sem transação nenhuma. Qualquer falha a meio
 * deixava um estado inconsistente, e o pior deles era uma loja verificada e
 * visível aos compradores presa a uma candidatura que o portal ainda mostrava
 * por rever. Também não havia guarda de estado: rejeitar uma candidatura já
 * aprovada marcava-a como rejeitada sem revogar coisa nenhuma, por isso o
 * portal dizia "Rejeitada" enquanto o mercado continuava a mostrar a loja.
 *
 * Os candidatos a slug continuam a ser gerados aqui, em TypeScript, porque é
 * o código que está testado contra o CHECK da coluna. A escolha do primeiro
 * livre é que passou para dentro da transação, que é o único sítio onde pode
 * ser atómica.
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
 * O que dizer a quem está do outro lado, por cada recusa da função SQL.
 *
 * As mensagens são para um administrador ler no portal, por isso dizem o que
 * aconteceu e o que fazer a seguir — não devolvem o erro cru do Postgres, que
 * era o que a versão anterior fazia quando o nome da loja não cabia na coluna.
 */
const RECUSAS: Record<string, { estado: number; mensagem: string }> = {
  accao_invalida: { estado: 400, mensagem: "Acção inválida." },
  nao_autorizado: { estado: 403, mensagem: "Sem permissões de administrador." },
  nao_encontrada: { estado: 404, mensagem: "Candidatura não encontrada." },
  ja_decidida: {
    estado: 409,
    mensagem: "Esta candidatura já foi decidida. Recarregue a página para ver o estado actual.",
  },
  sem_perfil: {
    estado: 422,
    mensagem: "O utilizador desta candidatura não tem perfil na plataforma, por isso não pode ser aprovado.",
  },
  nome_loja_invalido: {
    estado: 422,
    mensagem: "O nome da loja tem de ter entre 2 e 80 caracteres. Peça ao vendedor para voltar a submeter a candidatura.",
  },
  motivo_invalido: {
    estado: 422,
    mensagem: "O motivo da rejeição tem de ter entre 5 e 1000 caracteres — é o que o vendedor vai ler.",
  },
  sem_slugs: { estado: 500, mensagem: "Não foram gerados endereços para a loja." },
  sem_slug_livre: {
    estado: 409,
    mensagem: "Não há endereço livre para este nome de loja. Peça ao vendedor um nome diferente.",
  },
};

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  // Sem isto, um GET chegava ao `req.json()` e saía como 500 com
  // "Unexpected end of JSON input", que não diz nada a ninguém.
  if (req.method !== "POST") {
    return responder({ error: "Método não permitido." }, 405);
  }

  try {
    const authHeader = req.headers.get("Authorization");
    if (!authHeader) {
      return responder({ error: "Sem autorização." }, 401);
    }

    const url = Deno.env.get("SUPABASE_URL")!;
    const admin = createClient(url, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);

    // Quem está a chamar, segundo o próprio JWT.
    const { data: { user }, error: erroUtilizador } = await createClient(
      url,
      Deno.env.get("SUPABASE_ANON_KEY")!,
      { global: { headers: { Authorization: authHeader } } },
    ).auth.getUser();

    if (erroUtilizador || !user) {
      return responder({ error: "Sem autorização." }, 401);
    }

    // A função SQL volta a verificar isto. Verifica-se também aqui para o
    // portal receber um 403 claro em vez de uma recusa genérica.
    const { data: perfil, error: erroPerfil } = await admin
      .from("profile")
      .select("is_admin")
      .eq("id", user.id)
      .maybeSingle();

    if (erroPerfil) {
      // Não conseguir ler não é o mesmo que não ter permissão: não se deixa
      // passar como se fosse.
      console.error("falha a ler o perfil do administrador", erroPerfil);
      return responder({ error: "Não foi possível verificar as permissões." }, 500);
    }
    if (perfil?.is_admin !== true) {
      return responder({ error: "Sem permissões de administrador." }, 403);
    }

    const corpo = await req.json().catch(() => null);
    if (!corpo || typeof corpo !== "object") {
      return responder({ error: "Corpo do pedido inválido." }, 400);
    }

    const { kyc_id, action, rejection_reason, forcar } = corpo as Record<string, unknown>;
    if (typeof kyc_id !== "string" || (action !== "approved" && action !== "rejected")) {
      return responder(
        { error: "kyc_id e action (approved/rejected) são obrigatórios." },
        400,
      );
    }

    // O nome da loja só é preciso para gerar os candidatos a slug. Lê-se antes
    // de decidir; a decisão em si é toda feita dentro da transação.
    const { data: candidatura, error: erroCandidatura } = await admin
      .from("seller_kyc")
      .select("store_name")
      .eq("id", kyc_id)
      .maybeSingle();

    if (erroCandidatura) {
      console.error("falha a ler a candidatura", erroCandidatura);
      return responder({ error: "Não foi possível ler a candidatura." }, 500);
    }
    if (!candidatura) {
      return responder({ error: "Candidatura não encontrada." }, 404);
    }

    const { data, error } = await admin.rpc("rever_candidatura_kyc", {
      p_kyc_id: kyc_id,
      p_admin_id: user.id,
      p_accao: action,
      p_motivo: typeof rejection_reason === "string" ? rejection_reason : null,
      p_slugs: candidatosSlug(String(candidatura.store_name ?? "")),
      p_forcar: forcar === true,
    });

    if (error) {
      console.error("rever_candidatura_kyc falhou", error);
      return responder({ error: "A decisão não foi gravada.", detalhe: error.message }, 500);
    }

    const resultado = data as { ok: boolean; codigo?: string } | null;
    if (!resultado?.ok) {
      const recusa = RECUSAS[resultado?.codigo ?? ""] ??
        { estado: 400, mensagem: "A decisão não foi aceite." };
      return responder({ error: recusa.mensagem, codigo: resultado?.codigo }, recusa.estado);
    }

    return responder({ success: true, ...resultado }, 200);
  } catch (err) {
    console.error("erro inesperado em admin-review-kyc", err);
    return responder({ error: "Erro inesperado ao gravar a decisão." }, 500);
  }
});
