# Arquitectura Técnica — BANCA

**Produto:** BANCA — Abra a tua banca online  
**Mercado inicial:** Moçambique  
**Plataformas:** Android e iOS  
**Aplicação móvel:** Flutter / Dart  
**Estado:** Arquitectura-alvo proposta. Os componentes de backend descritos ainda não foram confirmados como implementados.

## 1. Objectivo e princípios

A BANCA é um marketplace multi-vendedor B2C e B2B. Um comprador pode adquirir produtos de várias lojas num único checkout. O sistema deve dividir a compra em encomendas por vendedor, calcular comissões, coordenar pagamentos e acompanhar entregas.

Princípios:
- Mobile-first, com experiência consistente em Android e iOS.
- Separação entre apresentação, regras de negócio e acesso a dados.
- Organização por domínio/funcionalidade (feature-first).
- Segurança por defeito: autorização no servidor, validação de entradas e auditoria.
- O backend é a fonte de verdade para dinheiro, stock e estados de encomenda.
- Integrações externas isoladas em adaptadores.
- Começar com um monólito modular e separar serviços apenas quando existir necessidade operacional.

## 2. Arquitectura de alto nível

    App Flutter - Comprador ─┐
    App Flutter - Vendedor ──┼── API Backend
    Portal/App Admin ────────┘       │
                                    ├── Identidade e permissões
                                    ├── Lojas e catálogo
                                    ├── Carrinho, checkout e encomendas
                                    ├── Pagamentos e comissões
                                    ├── Logística e tracking
                                    ├── Chat e notificações
                                    │
                                    ├── PostgreSQL (dados transaccionais)
                                    ├── Redis (cache, rate limiting e filas)
                                    ├── Object Storage (imagens/documentos)
                                    ├── Paysuite (adaptador de pagamentos)
                                    ├── Parceiros de entrega
                                    └── Email / SMS / Push

Este é o desenho-alvo. As integrações dependem de credenciais, contratos e documentação técnica dos respectivos fornecedores.

## 3. Stack tecnológica recomendada

### Aplicação móvel
- Flutter e Dart.
- Riverpod para estado e injecção de dependências.
- GoRouter para navegação e rotas protegidas.
- Dio (ou cliente HTTP equivalente) para comunicação com a API.
- Freezed e json_serializable para modelos imutáveis e serialização, se adoptados.
- Secure Storage para tokens e dados sensíveis locais.
- Cached Network Image para imagens de produtos.

### Backend
- API REST versionada em /api/v1.
- Recomendação: NestJS com TypeScript, para módulos bem definidos e integração com serviços externos.
- PostgreSQL como base de dados relacional.
- Redis para cache, limitação de pedidos e tarefas temporárias.
- Object storage compatível com S3 para imagens e documentos.
- Worker/fila para notificações, processamento de pagamentos e tarefas demoradas.

A tecnologia do backend é uma proposta e não deve ser considerada existente no repositório actual.

## 4. Módulos de negócio

| Módulo | Responsabilidade |
|---|---|
| Identity & Access | Registo, login, sessões, recuperação e permissões |
| Users & Profiles | Dados e preferências do comprador |
| Stores & Sellers | Lojas, vendedores, aprovação e configuração |
| Catalog | Produtos, categorias, variantes, imagens e stock |
| Search & Discovery | Pesquisa, filtros e ordenação |
| Cart | Carrinho e agrupamento por loja |
| Checkout | Endereços, resumo, taxas e confirmação |
| Orders | Encomenda principal e sub-encomendas por vendedor |
| Payments | Paysuite, estados, reconciliação e reembolsos |
| Commissions | Cálculo e registo da comissão da plataforma |
| Logistics | Entrega, expedição e tracking |
| Reviews | Avaliações de produtos e vendedores |
| Coupons & Loyalty | Cupões, campanhas e fidelização |
| Chat & Notifications | Comunicação e notificações |
| Admin | Gestão, moderação, relatórios e auditoria |

## 5. Organização recomendada do Flutter

O repositório já apresenta lib/core, lib/data e lib/features. A proposta aprofunda esse padrão sem exigir uma reescrita imediata.

    lib/
    ├── main.dart
    ├── app.dart
    ├── core/
    │   ├── config/
    │   ├── constants/
    │   ├── errors/
    │   ├── network/
    │   ├── router/
    │   ├── security/
    │   ├── theme/
    │   ├── utils/
    │   └── widgets/
    ├── data/
    │   ├── datasources/
    │   │   ├── local/
    │   │   └── remote/
    │   └── repositories/
    ├── features/
    │   ├── auth/
    │   ├── home/
    │   ├── categories/
    │   ├── product/
    │   ├── cart/
    │   ├── checkout/
    │   ├── orders/
    │   ├── tracking/
    │   ├── addresses/
    │   ├── profile/
    │   ├── seller/
    │   ├── admin/
    │   ├── reviews/
    │   ├── coupons/
    │   ├── loyalty/
    │   └── chat/
    └── shared/
        ├── models/
        └── components/

Cada feature deve, quando fizer sentido, conter:
- presentation/: páginas, widgets e controladores/providers.
- domain/: entidades, contratos de repositório e casos de uso.
- data/: DTOs, implementação de repositórios e fontes de dados.

Não criar camadas vazias em todas as features. Aplicar a separação de acordo com a complexidade real.

## 6. Organização recomendada do backend

    backend/
    ├── src/
    │   ├── main.ts
    │   ├── app.module.ts
    │   ├── common/
    │   │   ├── guards/
    │   │   ├── filters/
    │   │   ├── interceptors/
    │   │   ├── decorators/
    │   │   └── utils/
    │   ├── config/
    │   ├── database/
    │   ├── modules/
    │   │   ├── auth/
    │   │   ├── users/
    │   │   ├── stores/
    │   │   ├── catalog/
    │   │   ├── categories/
    │   │   ├── search/
    │   │   ├── cart/
    │   │   ├── checkout/
    │   │   ├── orders/
    │   │   ├── payments/
    │   │   ├── commissions/
    │   │   ├── logistics/
    │   │   ├── reviews/
    │   │   ├── coupons/
    │   │   ├── chat/
    │   │   ├── notifications/
    │   │   └── admin/
    │   └── integrations/
    │       ├── paysuite/
    │       ├── delivery/
    │       └── messaging/
    ├── migrations/
    ├── test/
    └── docs/

Cada módulo deve expor uma interface clara e evitar acesso directo às tabelas internas de outros módulos.

## 7. Fluxo crítico: compra multi-vendedor

1. O comprador adiciona produtos de diferentes lojas ao carrinho.
2. O backend valida preços, disponibilidade e stock actual.
3. O checkout calcula subtotal, entrega, descontos e total.
4. O backend cria uma encomenda principal e uma sub-encomenda por vendedor.
5. O pagamento é iniciado através do adaptador Paysuite.
6. O backend confirma o pagamento por webhook validado ou consulta segura ao gateway.
7. Após confirmação, as sub-encomendas seguem para preparação e expedição.
8. Cada vendedor actualiza apenas a sua sub-encomenda.
9. A logística actualiza o tracking até à entrega.
10. A plataforma regista a comissão e os valores devidos a cada vendedor.

**Regra essencial:** nunca considerar um pagamento concluído apenas porque a aplicação móvel recebeu uma resposta de sucesso. A confirmação final deve ser validada no servidor.

## 8. Pagamentos e comissão

A taxa de comissão definida para o projecto é de **15% sobre as transferências elegíveis**. A base exacta de cálculo deve ser formalizada antes da implementação: valor do produto, inclusão/exclusão da entrega, descontos, reembolsos e taxas do gateway.

Exemplo ilustrativo, se a comissão incidir sobre o valor elegível do produto:
- Valor elegível: 1.000 MT
- Comissão BANCA (15%): 150 MT
- Valor do vendedor antes de outras taxas: 850 MT

Requisitos:
- Guardar valores monetários em unidades inteiras mínimas ou tipo decimal exacto; nunca usar ponto flutuante para cálculos financeiros.
- Guardar a taxa aplicada e a base de cálculo no momento da transacção.
- Usar identificadores idempotentes para iniciar e processar pagamentos.
- Validar assinatura/autenticidade dos webhooks, quando suportado pelo gateway.
- Manter histórico imutável de movimentos financeiros.
- Implementar reconciliação, cancelamentos e reembolsos.
- Não armazenar dados completos de cartões na BANCA; delegar o processamento ao prestador certificado.

## 9. Modelo de dados inicial

Entidades principais:
- users
- roles e user_roles
- stores
- store_members
- categories
- products
- product_variants
- product_images
- inventory
- carts e cart_items
- addresses
- orders
- seller_orders (sub-encomendas)
- order_items
- payments
- payment_events
- commission_entries
- seller_balances
- shipments
- tracking_events
- reviews
- coupons
- notifications
- audit_logs

Relações importantes:
- Um utilizador pode comprar e, mediante aprovação, gerir uma ou mais lojas.
- Uma loja tem vários produtos.
- Uma encomenda principal pode conter várias sub-encomendas, uma por loja.
- Cada sub-encomenda contém os seus itens, vendedor e estado logístico.
- Um pagamento pode ter vários eventos, mas cada evento externo deve ser processado de forma idempotente.
- Os movimentos de comissão devem referenciar a encomenda/sub-encomenda e a regra aplicada.

## 10. Segurança e permissões

Perfis funcionais:
- **Comprador:** gerir o próprio perfil, carrinho, endereços, compras e avaliações.
- **Vendedor:** gerir lojas autorizadas, catálogo, stock e sub-encomendas da própria loja.
- **Administrador:** gerir utilizadores, lojas, catálogo, encomendas, pagamentos, comissões e auditoria, conforme permissões atribuídas.

Controlos obrigatórios:
- Autorização no backend em cada operação; esconder botões na interface não é controlo de segurança.
- Verificação de propriedade da loja e da encomenda em todas as rotas de vendedor.
- Tokens de curta duração e renovação segura de sessão.
- Hash de palavras-passe com algoritmo apropriado.
- Rate limiting em login, recuperação de conta e endpoints sensíveis.
- Validação de ficheiros enviados e limites de tamanho.
- Segredos apenas em variáveis de ambiente/secret manager.
- Registo de acções administrativas e eventos financeiros.
- HTTPS e backups testados.

## 11. API inicial proposta

| Método | Endpoint | Finalidade |
|---|---|---|
| POST | /api/v1/auth/register | Registo |
| POST | /api/v1/auth/login | Autenticação |
| GET | /api/v1/categories | Listar categorias |
| GET | /api/v1/products | Pesquisar/listar produtos |
| GET | /api/v1/products/:id | Detalhe de produto |
| GET | /api/v1/stores/:id | Detalhe de loja |
| GET/POST | /api/v1/cart | Consultar/actualizar carrinho |
| POST | /api/v1/checkout | Validar e criar checkout |
| GET | /api/v1/orders | Histórico do comprador |
| GET | /api/v1/seller/orders | Encomendas do vendedor |
| POST | /api/v1/payments/initialize | Iniciar pagamento |
| POST | /api/v1/webhooks/paysuite | Receber evento do gateway |
| GET | /api/v1/shipments/:id/tracking | Consultar tracking |

Os endpoints são uma proposta inicial. Contratos, payloads, autenticação e códigos de erro devem ser definidos em OpenAPI antes da integração.

## 12. Ambientes, testes e entrega

Ambientes:
- development: desenvolvimento local e dados fictícios.
- staging: validação integrada com credenciais de teste.
- production: dados reais, acesso restrito e monitorização.

Pipeline recomendado:
1. Formatação e análise estática Dart/Flutter.
2. Testes unitários e de widgets.
3. Testes de integração da API.
4. Testes end-to-end dos fluxos críticos.
5. Build Android/iOS.
6. Aprovação e publicação controlada.

Observabilidade:
- Logs estruturados sem palavras-passe, tokens ou dados de cartão.
- Monitorização de erros da aplicação e API.
- Métricas de checkout, pagamentos falhados e entregas atrasadas.
- Alertas para falhas de webhooks e divergências de reconciliação.

## 13. Estratégia de implementação

**Fase 1 — Fundação**
- Consolidar navegação, tema, estado e estrutura Flutter.
- Definir contratos OpenAPI e modelo de dados.
- Criar backend, PostgreSQL, migrações e autenticação.

**Fase 2 — Marketplace**
- Lojas, vendedores, categorias, catálogo, pesquisa e stock.
- Perfis e permissões.

**Fase 3 — Compra**
- Carrinho multi-loja, checkout, encomenda principal e sub-encomendas.
- Cálculo de taxas e comissão.

**Fase 4 — Pagamentos e logística**
- Adaptador Paysuite, webhooks e reconciliação.
- Integração logística e tracking.

**Fase 5 — Operação**
- Painel administrativo, moderação, relatórios e auditoria.
- Testes de segurança, desempenho, backups e publicação.

## 14. Decisões que precisam de validação

Antes de fechar a arquitectura de produção, confirmar:
1. Documentação e capacidades exactas da integração Paysuite.
2. Se a comissão de 15% incide sobre produtos, total da encomenda ou outra base.
3. Modelo de liquidação aos vendedores e responsabilidade por reembolsos.
4. Parceiros logísticos, cálculo de portes e cobertura geográfica.
5. Métodos de pagamento disponíveis no lançamento.
6. Requisitos legais, fiscais, de privacidade e retenção de dados aplicáveis em Moçambique.

---

**Nota:** o repositório actual contém uma aplicação Flutter com estrutura inicial por funcionalidades e dependências de estado/navegação. Este documento define a arquitectura-alvo; não afirma que backend, PostgreSQL, Redis, Paysuite ou serviços logísticos já estejam implementados.
