# BANCA — Portal de administração

Portal web da equipa de operação da BANCA. **Não faz parte da aplicação
móvel**: a administração foi removida da app e vive aqui.

Desenho e decisões: [`docs/superpowers/specs/2026-12-22-portal-admin-design.md`](../docs/superpowers/specs/2026-12-22-portal-admin-design.md).

## Estado actual: só de leitura

O portal mostra o que existe na plataforma, mas **não altera nada**. Aprovar,
rejeitar e moderar escrevem em mais do que uma tabela e têm de deixar registo
de auditoria na mesma transação. Isso precisa da migração `002`, ainda por
aplicar.

| Ecrã | Estado |
|---|---|
| Entrada por email e palavra-passe | Funciona |
| Painel com métricas da plataforma | Funciona, lê dados reais |
| Fila de candidaturas de loja | Lista e detalhe; **decidir não** |
| Utilizadores | Lista |
| Produtos | Lista; **moderar não** |
| Encomendas | Lista, com comissão e líquido |

## Como correr

```bash
cd admin-web
npm install
cp .env.example .env.local   # e preencher
npm run dev
```

Abre em `http://localhost:3000`.

### Variáveis de ambiente

| Variável | O que é |
|---|---|
| `NEXT_PUBLIC_SUPABASE_URL` | URL do projecto Supabase |
| `NEXT_PUBLIC_SUPABASE_ANON_KEY` | Chave publicável. Serve só para autenticar a sessão |
| `SUPABASE_SERVICE_ROLE_KEY` | Chave de serviço. **Segredo.** É com ela que o portal lê a plataforma |

A chave de serviço está em *Supabase → Project Settings → API → service_role*.
**Nunca lhe ponhas o prefixo `NEXT_PUBLIC_`** e nunca a comites: ignora o RLS e
dá acesso total à base de dados.

## Como se autoriza um acesso

Não há registo no portal. Um administrador é criado em dois passos.

**1. Criar a conta** em *Supabase → Authentication → Users → Add user*, com
email e palavra-passe. Isto cria a linha em `auth.users` e, por gatilho, o
perfil em `profile`.

**2. Marcar como administrador:**

```sql
update profile set is_admin = true
where id = (select id from auth.users where email = 'pessoa@exemplo.mz');
```

Para retirar o acesso, põe `is_admin = false`. A sessão que estiver aberta
deixa de passar na verificação ao pedido seguinte.

## Como está feito

```
src/
  lib/
    supabase-admin.ts    chave de serviço, exclusiva do servidor
    supabase-session.ts  sessão do administrador, chave pública
    auth.ts              requireAdmin() — o único portão
    types.ts             as tabelas como existem mesmo
    format.ts            meticais, datas, telefones (pt-PT)
  data/                  as consultas, todas do lado do servidor
  app/
    entrar/              entrada e saída
    (painel)/            tudo o que exige ser administrador
  middleware.ts          mantém a sessão e encaminha quem não a tem
```

Três regras que não se quebram:

1. **A chave de serviço nunca chega ao browser.** `supabase-admin.ts` importa
   `server-only`: se alguém o importar de um componente de cliente, a
   compilação falha em vez de a chave ir parar ao pacote enviado ao browser.
2. **Cada página chama `requireAdmin()`.** A autorização não se herda de um
   layout. O middleware trata do encaminhamento, não da autorização: um
   utilizador pode ter sessão válida e não ser administrador.
3. **Os documentos de KYC só se abrem por ligação assinada**, gerada no
   servidor e válida 5 minutos. O bucket `kyc-documents` é privado.

## O que a base de dados tem mesmo

As tabelas estão no **singular** — `profile`, `seller_profile`,
`seller_private`, `product`, `purchase` —, que é o que existe em produção. A
migração `001` deste repositório descreve tabelas no plural que **não
existem**; não a apliques.

O KYC vive em `seller_private` (`kyc_status`, `bi_photo_front_url`, …). A
tabela `seller_kyc` está vazia e é órfã.

## Por resolver

- **As fotografias de KYC não existem.** A app grava `mock_path_bi_frente` em
  vez de carregar o ficheiro, por isso uma candidatura chega aqui sem
  documentos. O portal di-lo em vez de mostrar uma moldura vazia.
- **Não há base de dados de desenvolvimento.** Só produção.
- **`is_admin` é um booleano.** O TRD pede permissões diferenciadas por função.
