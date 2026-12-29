# BANCA — Abra a tua banca online

Marketplace digital multi-vendedor para Moçambique, concebido para aproximar compradores e comerciantes numa única plataforma.

> **Estado do projecto:** aplicação Flutter ligada a um backend Supabase, com painéis de administração em Next.js. Os documentos em `docs/` descrevem em parte uma arquitectura-alvo (API NestJS) que não foi construída.

## Visão geral

A BANCA pretende permitir que pessoas e empresas descubram produtos, comprem a várias lojas num único checkout e acompanhem as respectivas encomendas. Os comerciantes poderão gerir lojas, produtos, stock e pedidos; a equipa de administração terá ferramentas de aprovação, moderação e acompanhamento operacional.

| Informação | Definição |
|---|---|
| Produto | BANCA |
| Slogan | Abra a tua banca online |
| Mercado inicial | Moçambique |
| Modelo | Marketplace multi-vendedor B2C e B2B |
| Plataformas | Android e iOS |
| Aplicação móvel | Flutter / Dart |
| Moeda inicial | Metical moçambicano (MZN / MT) |
| Comissão aprovada | 15% — base de cálculo por validar |

## Documentação

- [Product Requirements Document (PRD)](docs/PRD.md) — visão, utilizadores, âmbito do MVP, requisitos funcionais, regras de negócio, critérios de aceitação e decisões pendentes.
- [Arquitectura técnica](docs/ARCHITECTURE.md) — arquitectura actual/alvo, módulos, modelo de dados inicial, integrações e estratégia de implementação.

## Perfis da plataforma

- **Comprador:** explorar produtos, pesquisar, gerir carrinho e endereços, comprar e acompanhar encomendas.
- **Vendedor:** gerir loja, catálogo, stock e sub-encomendas, sujeito a aprovação e permissões.
- **Administrador:** gerir utilizadores, aprovar lojas, moderar catálogo e acompanhar a operação. **Não acede pela aplicação móvel** — a administração faz-se num portal web dedicado.

Um utilizador poderá ter mais de um papel, conforme as regras de acesso que forem implementadas.

## Funcionalidades previstas

### Comprador
- Página inicial e descoberta de produtos.
- Categorias, pesquisa e filtros.
- Detalhes de produto e loja.
- Carrinho multi-vendedor.
- Checkout, encomendas e acompanhamento de entrega.
- Perfil e endereços.

### Vendedor
- Candidatura e gestão da loja.
- Gestão de produtos, imagens, preços e stock.
- Gestão das encomendas da sua loja.
- Consulta de vendas e movimentos financeiros, quando disponíveis.

### Administração — portal web, fora desta aplicação
A administração foi removida da aplicação móvel e passa a viver num portal web
próprio, destinado apenas à equipa de operação. Ver
[desenho do portal de administração](docs/superpowers/specs/2026-12-22-portal-admin-design.md).

- Gestão de utilizadores e permissões.
- Aprovação e moderação de lojas, com base no KYC submetido.
- Gestão de categorias e produtos.
- Acompanhamento de encomendas, pagamentos e comissões.
- Auditoria e relatórios operacionais.

> A lista representa o âmbito pretendido. A existência de ecrãs ou dados de demonstração na aplicação não significa que o fluxo esteja ligado a serviços reais.

## Stack tecnológica

- **App (Android e web):** Flutter / Dart, Riverpod, GoRouter, `supabase_flutter`.
- **Backend:** Supabase (Postgres com RLS, funções SQL, Auth, Storage, Realtime e Edge Functions).
- **Pagamentos:** carteira BANCA carregada por PaySuite.
- **Notificações push:** Firebase Cloud Messaging (Android).
- **Painéis de administração:** Next.js.

## Estrutura do repositório

| Pasta | Conteúdo |
|---|---|
| `lib/core/` | Componentes e serviços transversais da app |
| `lib/data/` | Repositórios (Supabase e dados de demonstração) |
| `lib/features/` | Funcionalidades por domínio |
| `test/` | Testes Flutter |
| `supabase/` | Migrações e Edge Functions. **Incompleto:** parte do esquema só existe no projecto Supabase |
| `admin-web/` | Painel com autorização no servidor e testes. É a base a manter |
| `admin/` | Painel anterior, com mais secções. Sai quando `admin-web/` tiver as mesmas |
| `docs/` | Requisitos e arquitectura |
| `e2e/` | Testes Playwright (fora do CI) |

## Começar a desenvolver

### Requisitos
- Flutter SDK compatível com a restrição definida em `pubspec.yaml`.
- Dart SDK incluído na instalação do Flutter.
- Android Studio ou VS Code com extensões Flutter/Dart.
- Emulador Android ou dispositivo físico; para iOS, macOS e Xcode.

Verifica o ambiente:

```bash
flutter doctor
flutter --version
dart --version
```

### Instalação

Clona o repositório e instala as dependências:

```bash
git clone https://github.com/Unknownou/banca-app.git
cd banca-app
flutter pub get
```

### Executar

Lista os dispositivos disponíveis:

```bash
flutter devices
```

Executa a aplicação:

```bash
flutter run
```

### Verificações locais

Executa estas verificações antes de submeter alterações:

```bash
dart format .
flutter analyze
flutter test
```

Os testes end-to-end em `e2e/` têm configuração e dependências próprias; consulta os respectivos ficheiros antes de os executar. Não assumas que os testes passam sem os executar no ambiente local/CI.

## Fluxo de compra multi-vendedor

A regra central do produto é permitir que um comprador compre artigos de várias lojas num único checkout. O backend deverá:

1. Validar preços e stock.
2. Calcular subtotal, descontos, portes e total.
3. Criar uma encomenda principal.
4. Criar uma sub-encomenda por vendedor.
5. Iniciar e confirmar o pagamento de forma segura.
6. Registar comissão e valores devidos.
7. Permitir preparação, expedição e tracking de cada sub-encomenda.

A confirmação de pagamento deverá ser validada no servidor; a aplicação móvel não será a fonte de verdade financeira.

## Regras e decisões importantes

- A taxa de comissão aprovada é 15%; a base de cálculo ainda precisa de aprovação.
- A moeda inicial de apresentação é MZN/MT.
- Paysuite é a opção de gateway pretendida, mas a integração depende da documentação, credenciais e validação do fornecedor.
- Parceiros logísticos, cobertura, custos e prazos ainda precisam de definição.
- O backend e a persistência central são necessários antes de considerar a plataforma pronta para produção.
- Não guardar dados completos de cartões na aplicação ou na base de dados da BANCA.

## Próximos passos

1. Trazer para o repositório o esquema completo do Supabase e todas as Edge Functions.
2. Separar os projectos Supabase de desenvolvimento, teste e produção (hoje é um só).
3. Passar para `admin-web/` as secções que só existem em `admin/` e retirar `admin/`.

## Contribuição

1. Cria uma branch para a alteração.
2. Mantém a organização por funcionalidades.
3. Evita colocar credenciais, tokens ou dados pessoais no código.
4. Executa formatação, análise e testes relevantes.
5. Descreve claramente o que foi alterado e o que ainda está pendente no pull request.

## Repositório

[github.com/Unknownou/banca-app](https://github.com/Unknownou/banca-app)
