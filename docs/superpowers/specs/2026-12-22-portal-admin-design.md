# Portal de administração BANCA — documento de desenho

> **Nota de 2026-12-23 — parte deste desenho foi ultrapassada.**
>
> A sessão «Criação de conta e OTP» (commit `b8cab21`) mudou o KYC de
> `seller_private` para a tabela `seller_kyc`, criou `admin_audit_log` com a
> forma que a secção 7.5 pedia, e implantou a Edge Function
> `admin-review-kyc`. O que aqui se diz sobre `seller_private.kyc_*` e sobre
> a migração `002` deixou de valer: a migração não é precisa, porque
> `seller_kyc` já tem `reviewed_by` e `reviewed_at`.
>
> O portal passou a ler `seller_kyc` e a decidir através dessa função, em vez
> de escrever na base de dados. O desenho fica como está, por ser o registo
> do que se decidiu na altura.



**Data:** 22 de Dezembro de 2026
**Estado:** proposto, à espera de aprovação

---

## 1. Intenção

O módulo de administração sai por completo da aplicação móvel e passa a ser um
portal web dedicado, destinado apenas à equipa de operação da plataforma.

**Porquê.** O admin que existe hoje na app é uma fachada: quatro ecrãs
alimentados por listas fixas escritas no código (`lib/data/mock/mock_admin.dart`),
onde aprovar um vendedor altera uma lista em memória que se perde ao fechar a
app. Nunca houve ali um repositório, uma escrita, nem um registo. Mantê-lo
significaria construir de raiz, dentro da app móvel, trabalho que é por natureza
de ecrã grande: tabelas densas, filtros, e comparar documentos de identidade lado
a lado. A equipa de operação trabalha sentada a uma secretária, não com o polegar.

O critério de aceitação 7 do PRD — *«um administrador consegue aprovar uma loja e
moderar produtos»* — é o alvo. Hoje não se cumpre em lado nenhum.

---

## 2. Objectivos

1. Remover todo o vestígio de administração da aplicação Flutter.
2. Entregar um portal web onde a equipa de operação consiga, sobre dados reais:
   - aprovar ou rejeitar candidaturas de loja com base no KYC submetido;
   - moderar produtos (activar e desactivar);
   - consultar utilizadores e lojas;
   - acompanhar encomendas, pagamentos e comissões;
   - consultar o trilho de auditoria.
3. Registar toda a acção administrativa, conforme o PRD exige.
4. **Primeiro corte entregável:** a fila de aprovação de vendedores a funcionar de
   ponta a ponta. O resto vem depois, sobre a mesma fundação.

---

## 3. Não-objectivos

- Não é um portal para vendedores. A gestão de loja continua na app.
- Não reescreve a aplicação móvel para lá da remoção do admin.
- Não resolve a integração de pagamentos nem a Paysuite.
- Não migra a base de dados para o esquema da migração antiga do repositório.
- Não haverá versão móvel do portal. É responsivo o suficiente para ser legível
  num telemóvel, mas é desenhado para o ecrã grande.

---

## 4. Anti-objectivos

O que faria disto um falhanço, mesmo com tudo a funcionar:

- A chave `service_role` chegar ao browser, por descuido de uma variável de
  ambiente sem o prefixo correcto ou de um import num componente de cliente.
- Alguém sem `is_admin` conseguir ler dados da plataforma pelo portal.
- Um vendedor ser aprovado sem ficar registo de quem o aprovou e quando.
- O portal tornar-se uma segunda fonte de verdade do esquema, aprofundando a
  divergência que já existe entre a base de dados e o repositório.
- Documentos de KYC — bilhetes de identidade, selfies — acessíveis por URL
  público ou partilhável sem expirar.

---

## 5. Restrições — o terreno real

Verificado directamente na base de dados de produção em 22/12/2026, não inferido
do repositório.

**A base de dados não é a que está no repositório.** O projecto `banca-para`
(Postgres 17, eu-west-2) tem as tabelas `profile`, `seller_profile`,
`seller_private`, `product`, `purchase`, `purchase_item`, `payout`, `wallets`,
`wallet_transactions`, `escrow_payments`, `otp_codes` e `seller_kyc`. O ficheiro
`supabase/migrations/001_initial_schema.sql` descreve `profiles`, `products`,
`orders` e `order_items` — que não existem. **A migração do repositório é ficção;
a base de dados é a verdade.** Qualquer migração nova parte do que lá está.

**Nenhuma política RLS conhece administradores.** Das 23 políticas existentes,
nem uma menciona `is_admin`. São todas «só os teus dados». Um administrador
autenticado vê hoje o próprio perfil e nada mais, e não tem caminho de escrita
nenhum sobre perfis, lojas ou produtos de terceiros.

**O KYC está em dois sítios.** Os dados reais estão em `seller_private`:
`kyc_status` (`none`/`pending`/`approved`/`rejected`), `kyc_rejection_reason`,
`kyc_submitted_at`, `kyc_reviewed_at`, `bi_number`, `bi_photo_front_url`,
`bi_photo_back_url`, `selfie_url`, `establishment_photo_url`. É aqui que a app
escreve. A tabela `seller_kyc`, com 0 linhas, é órfã da migração velha.

**`seller_private` não regista quem reviu.** Tem `kyc_reviewed_at`, mas não tem
coluna para o revisor. Falta acrescentá-la.

**Os documentos de KYC estão num bucket privado.** `kyc-documents`, não público,
10 MB por ficheiro. Só é legível por URL assinado, gerado do lado do servidor. O
bucket `product-photos` é público.

**Ainda não existe nenhum administrador.** Há 2 utilizadores, ambos compradores,
ambos com email no `auth.users` e sem telefone — apesar de o fluxo da app ser por
telemóvel. O primeiro administrador tem de ser criado à mão.

**Vocabulário fixo da base de dados.** As categorias de produto são um CHECK
fechado: `moda`, `eletronicos`, `casa`, `beleza`, `outros`. Os estados de
encomenda são o enum `purchase_status`: `pending_payment`, `payment_failed`,
`paid`, `shipped`, `delivered`, `cancelled`. A lista de estados do PRD é mais
rica; **o portal mostra o que a base de dados tem, não o que o PRD aspira.**

**A comissão é por encomenda.** `purchase.commission` guarda o valor em cada
encomenda. Os 15% do README continuam por validar e não são recalculados pelo
portal: o portal lê o que lá está.

---

## 6. Abordagens consideradas

### 6.1 Onde vive a administração

| Abordagem | Compromisso |
|---|---|
| Módulo na app móvel (estado actual) | Reaproveita modelos e repositórios, uma só linguagem. Mas é trabalho de tabelas e documentos num ecrã de telemóvel, e arrasta permissões de admin para dentro do binário que o público instala. |
| **Portal web separado** ✅ | Ecrã grande para trabalho de ecrã grande. O código de administração deixa de ser distribuído a compradores. Custa um segundo projecto. |

**Escolhida: portal web separado.**

### 6.2 Tecnologia do portal

| Abordagem | Compromisso |
|---|---|
| **Next.js + React** ✅ | É o stack que o Anderson domina. SDK JS do Supabase de primeira linha. Tabelas, filtros e documentos lado a lado são terreno natural de HTML. Custa uma segunda linguagem no produto. |
| Flutter Web, no mesmo projecto | Reaproveita `User`, `Order`, `Product` e os repositórios Supabase; uma só linguagem. Mas renderiza em canvas: pesado a abrir, desconfortável em grelhas de dados e impressão, e punha a app móvel inteira como dependência do portal. |

**Escolhida: Next.js + React.**

### 6.3 Como o portal chega aos dados

| Abordagem | Compromisso |
|---|---|
| **Servidor com `service_role`** ✅ | Toda a leitura e escrita passa por código de servidor, com a chave que ignora o RLS. A chave nunca chega ao browser. A autorização fica num sítio só, e como toda a escrita atravessa essa camada, a auditoria passa a ser obrigatória por construção. Custa disciplina: um import errado expõe a chave. |
| Browser com chave pública e políticas RLS de admin | Mantém o modelo do Supabase. Mas exige políticas de admin em cada tabela; a política sobre a própria `profile` entra em recursão e precisa de uma função `SECURITY DEFINER`; e um erro numa política alarga também o que a app móvel vê. |

**Escolhida: servidor com `service_role`.** Neste caso é quase obrigatória — sem
ela o portal não lê absolutamente nada, porque nenhuma política existente
contempla administradores.

---

## 7. O desenho

### 7.1 A remoção, na app

Apagados por inteiro:

```
lib/features/admin/screens/admin_dashboard_screen.dart
lib/features/admin/screens/admin_management_screen.dart
lib/features/admin/screens/admin_reports_screen.dart
lib/features/admin/screens/admin_settings_screen.dart
lib/core/router/admin_shell.dart
lib/core/providers/admin_provider.dart
lib/data/mock/mock_admin.dart
test/data/admin_stats_test.dart
e2e/06-admin.spec.ts
```

Alterados:

- `lib/core/router/app_router.dart` — fora as 4 rotas `/admin/*`, o
  `_adminShellNavigatorKey`, o `AdminShell` e a guarda da linha 126.
- `lib/core/providers/auth_provider.dart` — fora o valor `admin` do `AppMode`, a
  atribuição automática desse modo no login e o ramo correspondente do
  `switchMode`.
- `lib/features/profile/screens/profile_screen.dart` e
  `lib/features/seller/screens/seller_profile_screen.dart` — fora os botões de
  entrada no admin.
- `lib/core/providers/order_provider.dart` e `product_provider.dart` — fora os
  atalhos `isAdmin` que permitiam a um administrador mexer em encomendas e
  produtos alheios a partir da app. Esse poder passa a existir só no portal.
- `test/helpers/fixtures.dart` e `test/core/order_actions_test.dart` — limpar as
  referências a admin.

O campo `is_admin` fica na base de dados e `User.isAdmin` fica no modelo: é deles
que o portal depende. O que desaparece da app é a capacidade de *agir* como
administrador.

### 7.2 Onde vive o portal

`admin-web/`, neste repositório. Next.js (App Router) com TypeScript e Tailwind.
Fica ao lado de `supabase/migrations/`, que é o que o portal altera — separar os
dois punha o esquema e quem o altera em repositórios diferentes. A Vercel publica
uma subpasta indicando o directório-raiz.

Há já um `package.json` na raiz, para os testes Playwright. O `admin-web/` traz o
seu, aninhado; não há conflito.

### 7.3 Autenticação e autorização

Entrada por **email e palavra-passe**, pela autenticação nativa do Supabase. Não
por OTP de telemóvel: o fluxo por SMS da app é caseiro (função edge com MozeSMS a
escrever em `otp_codes`) e replicá-lo no portal era trabalho sem retorno. Os dois
utilizadores existentes já têm email.

- Não há registo. Ninguém cria conta de administrador pelo portal.
- O primeiro administrador é criado à mão, por SQL, com o procedimento
  documentado em `admin-web/README.md`.
- **Cada pedido ao servidor verifica duas coisas:** que há sessão válida e que o
  `profile.is_admin` desse utilizador é `true`. A verificação vive numa função
  única; nenhuma página ou rota fala com a base de dados sem passar por ela. Não
  basta verificar no middleware — o middleware trata do redireccionamento, a
  função trata da autorização.
- Sem sessão ou sem `is_admin`: 403, e nada é lido.

### 7.4 A camada de dados

Todo o acesso ao Supabase acontece em código de servidor. A `service_role` vive
numa variável de ambiente **sem** o prefixo `NEXT_PUBLIC_`, e o módulo que a lê é
marcado como exclusivo de servidor, para que um import a partir de um componente
de cliente falhe na compilação em vez de falhar em produção.

Nenhum componente de browser recebe um cliente Supabase com privilégios.

### 7.5 Auditoria

Tabela nova, `admin_action`:

| Coluna | Tipo | Nota |
|---|---|---|
| `id` | uuid | |
| `actor_id` | uuid → `profile(id)` | quem agiu |
| `action` | text | `kyc_approve`, `kyc_reject`, `product_deactivate`, … |
| `entity_type` | text | `seller`, `product`, `purchase`, `profile` |
| `entity_id` | uuid | |
| `reason` | text | obrigatório nas acções negativas |
| `metadata` | jsonb | o antes e o depois |
| `created_at` | timestamptz | |

O SDK do Supabase não abre transações de várias instruções. Por isso, as acções
que têm de ser atómicas com o seu registo — aprovar e rejeitar vendedores, que
tocam em duas tabelas — passam por **funções Postgres (RPC)**, onde a alteração e
o registo acontecem na mesma transação. Ou acontece tudo, ou não acontece nada:
não há aprovação sem rasto.

### 7.6 O que muda no esquema

Uma migração, `002`, que:

1. **Reconcilia a linha de base.** Documenta o esquema que existe mesmo, e marca
   a `001` como substituída — para que ninguém a aplique a uma base de dados
   limpa e obtenha um produto diferente do que está em produção.
2. Apaga a tabela órfã `seller_kyc` (0 linhas) e o enum `kyc_status` que só ela
   usa, eliminando a ambiguidade sobre onde vive o KYC.
3. Cria `admin_action`.
4. Acrescenta `seller_private.kyc_reviewed_by` (uuid → `profile(id)`).
5. Cria as funções RPC de aprovação e rejeição.
6. Acrescenta os índices que as filas vão usar: `seller_private(kyc_status)`,
   `product(active)`, `purchase(status)`, `admin_action(created_at DESC)`.

### 7.7 Os ecrãs

**Primeiro corte:**

1. **Entrada** — email, palavra-passe, e uma mensagem clara para quem não é
   administrador.
2. **Fila de aprovação** — as candidaturas com `kyc_status = 'pending'`, mais
   antiga primeiro: nome da loja, proprietário, telefone, data de submissão.
3. **Detalhe da candidatura** — os quatro documentos (frente e verso do BI,
   selfie, estabelecimento) por URL assinado de curta duração, grandes o
   suficiente para se ler um BI, com o NUIT, o `bi_number`, o método e telefone
   de pagamento ao lado. Aprovar, ou rejeitar com motivo obrigatório.

**A seguir, sobre a mesma fundação:** utilizadores e lojas, moderação de
produtos, encomendas e comissões, e a consulta do trilho de auditoria.

### 7.8 Aprovar e rejeitar — o que acontece

**Aprovar:** `seller_private.kyc_status` passa a `approved`, `kyc_reviewed_at` e
`kyc_reviewed_by` são preenchidos, `seller_profile.verified` passa a `true`, e
nasce uma linha em `admin_action`. Tudo na mesma transação.

**Rejeitar:** `kyc_status` passa a `rejected` com `kyc_rejection_reason`
preenchido — **o motivo é obrigatório**, porque é o que o vendedor vai ler na app
para saber o que corrigir. `seller_profile.verified` fica `false`. Nasce a linha
de auditoria. Rejeitar não apaga nada: a candidatura fica, e pode ser
ressubmetida. (O admin actual da app *apagava* o vendedor da lista ao rejeitar.
Era um dos sintomas de ser fachada.)

### 7.9 Língua e aspecto

Português de Portugal, como o resto do produto. A paleta vem da app, para que
portal e aplicação se reconheçam: azul `#0756B8`, azul escuro `#001F3F`, verde
`#16A34A` para confirmações, vermelho `#DC2626` para rejeições e erros, âmbar
`#F59E0B` para pendentes, fundo `#F7F9FC`, texto `#172B4D`
(`lib/core/theme/app_colors.dart`).

Densidade acima de decoração: numa fila de aprovação, o que importa é quantas
candidaturas se vêem sem rolar.

---

## 8. O que fica ao critério de quem constrói

- A biblioteca de componentes — Tailwind simples ou algo por cima. Sem
  preferência, desde que não traga uma linguagem visual que choque com a paleta
  acima.
- A mecânica de tabelas: paginação, ordenação, estado na URL.
- A duração exacta dos URLs assinados dos documentos de KYC: minutos, não horas.
- A forma dos testes, desde que a autorização e as acções de aprovar e rejeitar
  fiquem cobertas — é aí que mora o risco.
- Se as funções RPC recebem o `actor_id` como argumento ou o lêem de `auth.uid()`
  — depende de como a sessão é propagada; ambas servem desde que o registo nunca
  fique vazio.
