# Technical Requirements Document (TRD) — BANCA

**Produto:** BANCA — Abra a tua banca online  
**Versão:** 1.0  
**Data:** 21 de Dezembro de 2026  
**Documento relacionado:** `docs/PRD.md` e `docs/ARCHITECTURE.md`  
**Mercado inicial:** Moçambique  
**Plataformas cliente:** Android e iOS  
**Tecnologia cliente existente:** Flutter / Dart  
**Estado:** Especificação técnica proposta; não certifica que os componentes descritos estejam implementados.

---

## 1. Objectivo

Este TRD transforma os requisitos de produto da BANCA em requisitos técnicos verificáveis para desenvolvimento, integração, testes e operação.

A BANCA é um marketplace multi-vendedor B2C/B2B. Um comprador pode colocar produtos de várias lojas no mesmo carrinho; o backend deve validar a compra, criar uma encomenda principal e separar a execução em sub-encomendas por vendedor.

Este documento complementa o PRD e a arquitectura. Em caso de conflito, os requisitos de negócio aprovados no PRD prevalecem; decisões técnicas devem ser registadas neste documento ou em ADRs (Architecture Decision Records).

## 2. Estado actual e princípio de implementação

O repositório contém uma aplicação Flutter em evolução, organizada em `lib/core`, `lib/data` e `lib/features`, com navegação GoRouter e gestão de estado Riverpod. Existem ecrãs e repositórios de dados simulados (mocks).

**Não assumir como já implementados:** backend de produção, API remota completa, PostgreSQL, Redis, armazenamento de objectos, pagamentos PaySuite, reconciliação financeira, liquidação de vendedores ou integração logística.

A implementação deve substituir mocks por contratos e fontes remotas progressivamente, sem remover funcionalidades visuais que já estejam correctas. Não ligar dados reais a fluxos financeiros até existirem validação de servidor, autorização, auditoria e testes.

## 3. Arquitectura técnica alvo

### 3.1 Componentes

1. **Aplicação Flutter:** interface para compradores e vendedores, com rotas e funcionalidades condicionadas pelo papel e permissões.
2. **API Backend:** API REST versionada em `/api/v1`; proposta de implementação com NestJS/TypeScript.
3. **Base de dados transaccional:** PostgreSQL.
4. **Cache e tarefas:** Redis opcional para cache, rate limiting e filas; não é fonte de verdade financeira.
5. **Armazenamento de ficheiros:** object storage compatível com S3 para imagens e documentos.
6. **Workers:** processamento assíncrono de notificações, webhooks, reconciliação e tarefas demoradas.
7. **Integrações:** adaptadores isolados para pagamentos, logística e mensagens.
8. **Observabilidade:** logs estruturados, métricas, rastreio de erros e alertas.

Começar com um monólito modular. Não introduzir microserviços sem necessidade comprovada de escala, isolamento ou equipa independente.

### 3.2 Princípios obrigatórios

- O backend é a fonte de verdade para preços, stock, permissões, pagamentos, comissões e estados das encomendas.
- A aplicação móvel nunca decide que um pagamento foi concluído.
- Cada módulo expõe interfaces claras e não acede directamente às tabelas internas de outro módulo.
- Operações financeiras e de checkout devem ser transaccionais, idempotentes e auditáveis.
- Integrações externas devem ser substituíveis por adaptadores.
- Todas as rotas privadas exigem autenticação e autorização no servidor.

## 4. Requisitos técnicos do cliente Flutter

### 4.1 Stack

- Flutter e Dart conforme versões fixadas no repositório.
- Riverpod para estado e injecção de dependências.
- GoRouter para navegação e protecção de rotas.
- Cliente HTTP centralizado (Dio ou equivalente aprovado).
- Serialização tipada de DTOs; Freezed/json_serializable podem ser adoptados após decisão técnica.
- Armazenamento seguro para credenciais/tokens; nunca guardar segredos em texto simples.
- Cached Network Image para imagens remotas, com placeholders e tratamento de falhas.

As dependências devem ser mantidas no `pubspec.yaml`, com versões controladas e actualizações testadas.

### 4.2 Organização recomendada

```
lib/
  main.dart
  app.dart
  core/
    config/
    constants/
    errors/
    network/
    router/
    security/
    theme/
    utils/
    widgets/
  data/
    datasources/
      local/
      remote/
    repositories/
  features/
    auth/
    home/
    categories/
    product/
    cart/
    checkout/
    orders/
    tracking/
    addresses/
    profile/
    seller/
    admin/
  shared/
    models/
    components/
```

Cada funcionalidade deve separar apresentação, lógica e acesso a dados conforme a sua complexidade. Evitar criar camadas vazias apenas para cumprir uma estrutura.

### 4.3 Requisitos de interface e comportamento

- Todas as operações assíncronas devem apresentar estados de carregamento, sucesso, vazio e erro.
- Erros de rede devem permitir nova tentativa sem duplicar operações.
- Formulários devem validar os dados localmente e repetir a validação no backend.
- Listagens devem usar paginação/infinite scroll e filtros enviados à API.
- Imagens devem ser comprimidas no envio e carregadas com cache.
- A aplicação deve suportar dimensões de ecrã e densidades Android/iOS comuns.
- O idioma inicial é português; textos devem estar preparados para localização.
- Valores monetários devem ser apresentados em MZN/MT com formatação consistente.

### 4.4 Camada de rede

Criar um cliente HTTP único com:
- URL base configurada por ambiente.
- Timeout de ligação e resposta.
- Interceptor de autenticação e renovação de sessão.
- Tratamento uniforme de erros.
- Identificador de correlação por pedido, quando suportado.
- Cancelamento de pedidos quando o ecrã deixa de precisar deles.
- Redacção de tokens, palavras-passe e dados pessoais nos logs.

Não colocar chaves privadas de gateway ou segredos de backend na aplicação móvel.

## 5. Backend e módulos

### 5.1 Stack proposta

- NestJS com TypeScript.
- PostgreSQL.
- Redis para cache, rate limiting e filas quando necessário.
- Object storage compatível com S3.
- OpenAPI/Swagger para documentação dos contratos REST.
- Workers para tarefas assíncronas.

A escolha é uma arquitectura-alvo; deve ser validada antes de iniciar o backend.

### 5.2 Módulos obrigatórios do MVP

| Módulo | Responsabilidade técnica |
|---|---|
| Auth & Identity | Registo, login, recuperação, sessões e tokens |
| Users & Roles | Perfis, papéis e permissões |
| Stores | Lojas, membros, candidatura e aprovação |
| Catalog | Produtos, categorias, variantes, imagens e stock |
| Search | Pesquisa, filtros, ordenação e paginação |
| Cart | Itens do carrinho agrupáveis por loja |
| Checkout | Validação de preço/stock, totais e criação da compra |
| Orders | Encomenda principal, sub-encomendas e transições |
| Payments | Inicialização, confirmação, eventos e reconciliação |
| Commissions | Cálculo e registo da comissão |
| Logistics | Expedição, operador e tracking |
| Notifications | Notificações transaccionais |
| Admin & Audit | Moderação, operações administrativas e trilho de auditoria |

Reviews, cupões, fidelização, chat e recomendações ficam fora do núcleo técnico do MVP, salvo decisão formal em contrário.

## 6. Modelo de dados

### 6.1 Entidades mínimas

- `users`
- `roles`, `user_roles`
- `stores`, `store_members`
- `categories`
- `products`, `product_variants`, `product_images`
- `inventory`
- `carts`, `cart_items`
- `addresses`
- `orders`, `seller_orders`, `order_items`
- `payments`, `payment_events`
- `commission_entries`
- `seller_ledger_entries` ou estrutura equivalente de movimentos
- `shipments`, `tracking_events`
- `notifications`
- `audit_logs`
- `idempotency_keys` ou mecanismo equivalente

### 6.2 Regras de modelação

- Usar UUIDs ou identificadores não sequenciais expostos publicamente.
- Incluir `created_at` e `updated_at`; registar actor e motivo nas transições relevantes.
- Definir chaves estrangeiras, índices e restrições únicas.
- Não eliminar fisicamente registos financeiros; usar lançamentos compensatórios e estados.
- Guardar moeda e montantes explicitamente. Usar unidades monetárias inteiras ou NUMERIC/DECIMAL exacto; nunca FLOAT/DOUBLE para dinheiro.
- Guardar snapshots de preço, descrição relevante, taxa e base de comissão nos itens/encomendas confirmados.
- Guardar referências externas de pagamentos com unicidade para impedir processamento duplicado.
- Definir política de retenção para dados pessoais, logs e documentos.

### 6.3 Relações essenciais

- Um utilizador pode ter vários papéis.
- Um utilizador pode comprar e também pertencer a uma ou mais lojas.
- Cada produto pertence a uma loja.
- Uma encomenda principal pertence a um comprador e agrega uma ou mais sub-encomendas.
- Cada sub-encomenda pertence a exactamente uma loja.
- Cada item de encomenda mantém snapshot do produto, preço e quantidade.
- Pagamentos e eventos devem ser relacionados com a tentativa de checkout/encomenda.
- Cada lançamento de comissão deve apontar para a operação que o originou e guardar a regra aplicada.

## 7. Regras técnicas de negócio

### 7.1 Carrinho e checkout multi-vendedor

1. O carrinho pode conter itens de lojas diferentes.
2. O cliente envia apenas identificadores e quantidades; não é fonte fiável para preços, descontos, portes ou totais.
3. O backend consulta preços e stock actuais.
4. O backend valida que os produtos estão activos e que as lojas estão autorizadas a vender.
5. O backend calcula subtotal, descontos, entrega, taxas e total.
6. O backend cria uma encomenda principal e uma sub-encomenda por loja.
7. A operação deve ser atómica: não deixar encomendas incompletas se a transacção falhar.
8. A reserva/baixa de stock deve ser concorrente e protegida contra overselling.
9. Repetir o mesmo pedido com a mesma chave de idempotência não pode criar compras duplicadas.
10. A aplicação só apresenta confirmação de compra depois do estado devolvido pelo backend.

### 7.2 Stock

- Toda a alteração de stock deve ocorrer no servidor.
- Usar actualização atómica/controlo de concorrência.
- Definir reserva temporária durante checkout e libertação após expiração/falha, se o modelo de pagamento exigir.
- Registar movimentos de stock para auditoria.
- Impedir quantidades negativas, salvo regra explícita de pré-encomenda.

### 7.3 Comissão

A taxa indicada no PRD é 15%, mas a base de cálculo permanece por aprovar. Antes de activar comissões reais, definir formalmente:
- Incidência sobre produtos ou total da encomenda.
- Tratamento de portes, descontos e taxas do gateway.
- Tratamento de cancelamentos parciais, devoluções e reembolsos.
- Momento de reconhecimento da comissão.
- Regras de liquidação e saldo do vendedor.

Guardar taxa, base, valor, moeda e versão da regra no momento da operação. O exemplo de 15% sobre 1.000 MT não deve ser tratado como regra definitiva sem aprovação.

## 8. Pagamentos e segurança financeira

### 8.1 Integração

PaySuite é o gateway pretendido para avaliação, não uma integração confirmada. Antes de produção, validar documentação, credenciais, métodos disponíveis em Moçambique, ambiente de testes, webhooks, taxas, reembolsos e liquidação.

Criar uma interface de adaptador de pagamento para evitar dependência directa do domínio sobre o fornecedor.

### 8.2 Fluxo mínimo

1. Backend cria uma tentativa de pagamento associada à encomenda.
2. Backend solicita inicialização ao gateway.
3. Cliente recebe apenas os dados necessários para continuar o pagamento.
4. Gateway envia webhook ou o backend consulta o estado por canal autenticado.
5. Backend valida autenticidade, referência, valor, moeda e estado.
6. Evento é guardado de forma idempotente.
7. Encomenda muda de estado apenas após confirmação válida.
8. Reconciliação periódica compara operações internas com o gateway.

### 8.3 Controlos obrigatórios

- Não confiar no redirect, callback do cliente ou screenshot como prova de pagamento.
- Verificar assinatura do webhook, quando o fornecedor disponibilizar mecanismo de assinatura.
- Se não houver assinatura, usar verificação server-to-server documentada e controles adicionais.
- Validar valor, moeda, referência e estado esperado.
- Impedir replay e duplicação de eventos.
- Não armazenar PAN, CVV ou dados completos de cartões.
- Registar eventos de pagamento e alterações de estado.
- Implementar fluxo de falha, expiração, cancelamento e reembolso.
- Não permitir liquidação a vendedores sem reconciliação e política aprovada.

## 9. Autenticação, autorização e segurança

### 9.1 Autenticação

- Passwords devem ser armazenadas apenas com hash forte (Argon2id ou bcrypt com parâmetros seguros).
- Tokens de acesso devem ter duração limitada.
- Refresh tokens devem ser rotacionados, revogáveis e armazenados de forma segura.
- Recuperação de conta deve usar tokens de uso único, expiração curta e limitação de tentativas.
- Aplicar rate limiting a login, registo, OTP e recuperação.
- Não revelar se um email/telefone existe através de mensagens de erro desnecessariamente específicas.

### 9.2 Autorização

- Aplicar RBAC e, onde necessário, verificações de propriedade (ownership).
- Comprador só acede ao próprio perfil, endereços, carrinho e encomendas.
- Vendedor só acede às lojas de que é membro e às respectivas sub-encomendas.
- Administrador recebe permissões explícitas e diferenciadas por função.
- Verificar permissões no backend em cada endpoint; controlo visual na app não é suficiente.
- Operações privilegiadas devem exigir auditoria e, quando adequado, confirmação adicional.

### 9.3 Segurança de API e dados

- HTTPS obrigatório em todos os ambientes não locais.
- Validar e normalizar todos os inputs.
- Usar queries parametrizadas/ORM seguro.
- Proteger contra IDOR, SQL injection, XSS em conteúdos apresentados em webviews/portais e abuso de API.
- Validar MIME, extensão, tamanho e conteúdo dos ficheiros enviados.
- Aplicar limites de tamanho e quotas de upload.
- Segredos em secret manager/variáveis de ambiente; nunca no Git.
- Backups cifrados e testes regulares de restauro.
- Logs sem passwords, tokens, CVV ou dados pessoais desnecessários.
- Definir política de privacidade, retenção, acesso e eliminação de dados.

## 10. API REST

### 10.1 Convenções

- Prefixo: `/api/v1`.
- JSON UTF-8.
- Datas em ISO 8601 UTC.
- Montantes com moeda explícita e representação decimal/string ou unidades inteiras.
- Paginação consistente (`limit`, `cursor` ou `page`).
- Erros com código estável, mensagem segura e identificador de correlação.
- Contratos documentados em OpenAPI e versionados.

### 10.2 Endpoints iniciais propostos

| Método | Endpoint | Acesso |
|---|---|---|
| POST | `/api/v1/auth/register` | Público |
| POST | `/api/v1/auth/login` | Público |
| POST | `/api/v1/auth/refresh` | Refresh token |
| POST | `/api/v1/auth/recovery` | Público, rate limited |
| GET | `/api/v1/me` | Autenticado |
| GET | `/api/v1/categories` | Público |
| GET | `/api/v1/products` | Público |
| GET | `/api/v1/products/:id` | Público |
| GET | `/api/v1/stores/:id` | Público |
| GET/PUT | `/api/v1/cart` | Comprador |
| POST | `/api/v1/checkout` | Comprador |
| GET | `/api/v1/orders` | Comprador |
| GET | `/api/v1/seller/orders` | Vendedor |
| POST | `/api/v1/payments/initialize` | Comprador/checkout |
| POST | `/api/v1/webhooks/payments/:provider` | Gateway |
| GET | `/api/v1/shipments/:id/tracking` | Proprietário/autorizado |
| POST | `/api/v1/seller/products` | Vendedor aprovado |
| PATCH | `/api/v1/seller/products/:id` | Dono da loja |
| POST | `/api/v1/admin/stores/:id/decision` | Admin autorizado |

Os endpoints são uma base de trabalho. Payloads, códigos HTTP, validações e esquemas devem ser definidos em OpenAPI antes da integração cliente-servidor.

## 11. Integrações externas

### 11.1 Pagamentos

- Implementar adaptador independente do fornecedor.
- Separar ambiente sandbox e produção.
- Configurar timeouts, retries seguros e idempotência.
- Guardar IDs externos e estado de reconciliação.
- Não fazer retries cegos de operações de cobrança sem chave idempotente.

### 11.2 Logística

- Definir interface comum para cotação, criação de envio, cancelamento e tracking.
- Não assumir que existe API de operador até validação contratual e técnica.
- Permitir processo manual controlado no MVP, caso a integração automática ainda não esteja disponível.
- Registar operador, custo, referência, estado, timestamps e eventos de tracking.

### 11.3 Notificações

- Isolar email, SMS e push por adaptadores.
- Notificações transaccionais devem ser disparadas por eventos de domínio.
- Falhas de envio não podem reverter uma encomenda ou pagamento confirmado.
- Não incluir dados financeiros ou pessoais sensíveis no conteúdo das notificações.

## 12. Requisitos não funcionais

Os seguintes valores são metas iniciais para validação em staging e devem ser ajustados após testes de carga:

| Área | Meta inicial |
|---|---|
| API — leitura comum | p95 inferior a 500 ms, excluindo serviços externos |
| API — escrita comum | p95 inferior a 800 ms, excluindo serviços externos |
| Disponibilidade | Objectivo inicial de 99,5% mensal após lançamento |
| Paginação | Limite máximo configurável; evitar listagens sem limite |
| Erros | Registo de erros não tratados e alertas para falhas críticas |
| Recuperação | Backups automáticos e procedimento de restauro testado |
| Compatibilidade | Versões Android/iOS suportadas pela versão Flutter aprovada |
| Acessibilidade | Contraste, semântica, escalabilidade de texto e foco |
| Escala | Testes de carga para catálogo, autenticação e checkout |

As metas não são garantias de serviço até existir infraestrutura, monitorização e acordo operacional.

## 13. Testes e qualidade

### 13.1 Flutter

- Testes unitários de providers, validações e regras locais.
- Widget tests para login, catálogo, carrinho, checkout e encomendas.
- Testes de navegação e estados de erro/carregamento.
- Testes de integração com API de staging.
- Verificação de acessibilidade e layouts em tamanhos de ecrã distintos.

### 13.2 Backend

- Testes unitários por módulo.
- Testes de integração com PostgreSQL.
- Testes de autorização por papel e propriedade.
- Testes de concorrência e stock.
- Testes de idempotência no checkout e webhooks.
- Testes de reconciliação e reembolsos.
- Testes de contrato OpenAPI.
- Testes de carga e segurança antes do lançamento.

### 13.3 Cenários críticos obrigatórios

1. Um carrinho com produtos de duas ou mais lojas cria uma encomenda principal e uma sub-encomenda por loja.
2. Preço alterado depois de adicionar ao carrinho é recalculado no checkout.
3. Stock insuficiente impede a confirmação e apresenta erro compreensível.
4. Repetição do pedido de checkout não cria encomenda duplicada.
5. Um vendedor não consegue consultar ou alterar encomendas de outra loja.
6. Um utilizador não consegue aceder a encomendas de outro comprador.
7. Webhook repetido não duplica pagamento nem comissão.
8. Webhook com valor ou moeda divergente não confirma a encomenda.
9. Falha do serviço de notificações não altera o estado financeiro.
10. Cancelamento parcial actualiza apenas os itens/sub-encomendas elegíveis e gera movimentos compensatórios correctos.
11. Uma falha de rede durante o pagamento permite consultar o estado real sem iniciar cobrança duplicada.
12. Um administrador sem a permissão necessária não consegue executar acções privilegiadas.

## 14. Ambientes, CI/CD e configuração

### 14.1 Ambientes

- **Local/development:** dados fictícios, serviços locais ou mocks claramente identificados.
- **Staging:** integração completa, credenciais de teste e dados não reais.
- **Production:** dados reais, segredos isolados, acesso mínimo e monitorização activa.

Nunca copiar dados reais de produção para desenvolvimento sem anonimização e autorização.

### 14.2 CI recomendado

1. Instalar dependências com lockfiles.
2. Executar format e análise estática Flutter/Dart.
3. Executar testes Flutter.
4. Executar lint, testes e build do backend.
5. Validar migrações e contratos OpenAPI.
6. Construir artefactos Android/iOS.
7. Publicar em staging.
8. Executar testes smoke e fluxos críticos.
9. Exigir aprovação antes de produção.

### 14.3 Configuração

- Separar configuração por ambiente.
- Validar variáveis obrigatórias no arranque.
- Não guardar segredos em ficheiros versionados.
- Documentar rotação de credenciais e resposta a exposição acidental.
- Fixar versões de runtime e dependências.

## 15. Monitorização e operação

Monitorizar:
- Taxa de erros e latência por endpoint.
- Falhas de login e recuperação.
- Falhas de checkout.
- Pagamentos pendentes, recusados e divergentes.
- Webhooks inválidos, atrasados ou repetidos.
- Stock inconsistente.
- Encomendas sem actualização de estado.
- Falhas de notificações.
- Disponibilidade da base de dados e armazenamento.

Criar alertas para eventos financeiros críticos. Cada pedido deve ter correlation ID; cada operação financeira deve ter referência interna rastreável.

## 16. Critérios técnicos de conclusão do MVP

O MVP só pode ser considerado tecnicamente pronto quando:

- [ ] App Flutter usa API de staging para os fluxos incluídos no MVP; mocks estão identificados e não simulam sucesso financeiro.
- [ ] Autenticação, recuperação e autorização estão implementadas no servidor.
- [ ] Catálogo, lojas e stock persistem na base de dados.
- [ ] Carrinho e checkout multi-vendedor são validados no backend.
- [ ] Encomenda principal e sub-encomendas são criadas atomicamente.
- [ ] Regras de comissão e liquidação foram aprovadas e testadas.
- [ ] Pagamentos têm confirmação server-to-server e reconciliação, ou o lançamento está limitado a um método formalmente aprovado.
- [ ] Isolamento de dados entre compradores, vendedores e administradores foi testado.
- [ ] Logs, métricas, alertas e backups estão operacionais.
- [ ] Testes críticos automatizados passam em CI.
- [ ] Builds Android e iOS foram testadas em dispositivos reais.
- [ ] Termos, privacidade, devoluções, cancelamentos e suporte foram aprovados.

## 17. Decisões técnicas pendentes

| Decisão | Estado |
|---|---|
| Backend NestJS/TypeScript | Proposta; confirmar |
| PostgreSQL | Proposta; confirmar provisionamento |
| Redis | Opcional conforme necessidade |
| Object storage S3-compatible | Proposta; escolher fornecedor |
| Gateway PaySuite | Pretendido; validar API, contrato e cobertura |
| Modelo de autenticação/OTP | Definir fornecedor e fluxo |
| Parceiro logístico | Pendente |
| Comissão de 15% | Taxa indicada; base e liquidação por aprovar |
| Política de retenção e backups | Definir |
| Metas finais de disponibilidade/desempenho | Validar após testes |
| Portal administrativo | Definir se será web separado ou módulo dedicado |

## 18. Plano de execução técnica

**Etapa A — Auditoria e estabilização do Flutter**
- Mapear ecrãs, providers, rotas e mocks existentes.
- Corrigir erros de análise e testes.
- Definir modelos e contratos de repositório.
- Evitar reescrita visual sem necessidade.

**Etapa B — Fundação backend**
- Confirmar stack e ambientes.
- Criar API, PostgreSQL, migrações, autenticação e RBAC.
- Publicar OpenAPI e testes automatizados.

**Etapa C — Marketplace**
- Lojas, categorias, catálogo, pesquisa, imagens e stock.
- Ligar a app Flutter aos endpoints reais.

**Etapa D — Compra**
- Carrinho, checkout, encomenda principal e sub-encomendas.
- Concorrência de stock, idempotência e cálculo de totais.

**Etapa E — Operação financeira e logística**
- Integrar gateway após validação.
- Implementar eventos, reconciliação, comissões e reembolsos.
- Integrar operador logístico ou fluxo manual controlado.

**Etapa F — Preparação para produção**
- Testes de segurança e carga.
- Backups e recuperação.
- Observabilidade, políticas, suporte e publicação gradual.

---

**Nota final:** este TRD especifica como a BANCA deverá ser construída e validada. Não declara que os serviços, integrações, bases de dados ou requisitos de produção estejam já implementados. Toda a integração financeira deve permanecer desactivada até aprovação técnica, comercial e operacional.
