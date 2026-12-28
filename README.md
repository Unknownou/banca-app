# BANCA — Abra a tua banca online

Marketplace digital multi-vendedor para Moçambique, concebido para aproximar compradores e comerciantes numa única plataforma.

> **Estado do projecto:** aplicação Flutter em desenvolvimento. A arquitectura e os requisitos do produto estão documentados; backend de produção, pagamentos e integrações logísticas ainda não estão confirmados como implementados.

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
| Comissão | 12% sobre os produtos (a PaySuite cobra 3% em cada depósito) |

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

### Aplicação móvel — presente no projecto
- Flutter / Dart
- Riverpod — gestão de estado
- GoRouter — navegação
- Google Fonts
- Cached Network Image
- Shimmer
- Intl

### Backend — arquitectura proposta, não confirmada como implementada
- API REST versionada
- NestJS / TypeScript (recomendação)
- PostgreSQL
- Redis
- Object Storage
- Filas/Workers para tarefas assíncronas

### Integrações previstas
- Paysuite para pagamentos, sujeito a validação técnica e comercial.
- Parceiros logísticos a seleccionar.
- Serviços de email, SMS e notificações push a definir.

## Estrutura do repositório

A organização abaixo resume as áreas principais identificadas no projecto Flutter. A estrutura exacta pode evoluir durante o desenvolvimento.

```text
banca-app/
├── docs/
│   ├── ARCHITECTURE.md
│   └── PRD.md
├── e2e/
│   └── testes end-to-end (Playwright)
├── lib/
│   ├── core/
│   ├── data/
│   └── features/
├── test/
├── pubspec.yaml
└── README.md
```

- `lib/core/`: componentes e serviços transversais da aplicação.
- `lib/data/`: fontes de dados, dados de demonstração e repositórios.
- `lib/features/`: funcionalidades organizadas por domínio.
- `test/`: testes Flutter.
- `e2e/`: cenários end-to-end existentes no repositório.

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

- A comissão é de 12% sobre o valor dos produtos; a PaySuite cobra 3% em cada depósito na carteira.
- A moeda inicial de apresentação é MZN/MT.
- Paysuite é a opção de gateway pretendida, mas a integração depende da documentação, credenciais e validação do fornecedor.
- Parceiros logísticos, cobertura, custos e prazos ainda precisam de definição.
- O backend e a persistência central são necessários antes de considerar a plataforma pronta para produção.
- Não guardar dados completos de cartões na aplicação ou na base de dados da BANCA.

## Estado e próximos passos

O repositório já contém uma aplicação Flutter com estrutura por funcionalidades, gestão de estado e navegação, bem como documentação de arquitectura e produto.

Próximos passos recomendados:

1. Auditar os ecrãs e separar fluxos funcionais de dados mock.
2. Fechar as decisões comerciais e operacionais pendentes no [PRD](docs/PRD.md).
3. Definir contratos da API e modelo de dados.
4. Implementar backend, autenticação e persistência.
5. Ligar progressivamente a aplicação Flutter à API.
6. Integrar pagamentos, comissões e logística após validação.
7. Executar testes funcionais, segurança e preparação para publicação.

## Contribuição

1. Cria uma branch para a alteração.
2. Mantém a organização por funcionalidades.
3. Evita colocar credenciais, tokens ou dados pessoais no código.
4. Executa formatação, análise e testes relevantes.
5. Descreve claramente o que foi alterado e o que ainda está pendente no pull request.

## Repositório

[github.com/Unknownou/banca-app](https://github.com/Unknownou/banca-app)
