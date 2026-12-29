# Product Requirements Document (PRD) — BANCA

**Produto:** BANCA — Abra a tua banca online  
**Versão:** 1.0 (documento inicial)  
**Mercado inicial:** Moçambique  
**Plataformas:** Android e iOS  
**Aplicação:** Flutter / Dart  
**Estado do documento:** Requisitos propostos para validação; não representam funcionalidades já implementadas.

---

## 1. Visão do produto

A BANCA é uma plataforma de comércio electrónico multi-vendedor que permite a comerciantes criar e gerir lojas online e a clientes descobrir, comparar e comprar produtos num único espaço digital.

A experiência deve suportar compras B2C e B2B, com uma jornada simples para o comprador e ferramentas de operação para vendedores e administradores. Um carrinho pode conter produtos de várias lojas; o sistema deverá consolidar o checkout e separar a execução em sub-encomendas por vendedor.

**Proposta de valor:** facilitar a presença digital dos comerciantes moçambicanos e tornar a descoberta, compra e entrega de produtos mais simples e acessível.

## 2. Objectivos e resultados esperados

### 2.1 Objectivos
- Disponibilizar um marketplace móvel para compradores e vendedores em Moçambique.
- Permitir que vendedores apresentem lojas e catálogos próprios.
- Permitir pesquisa e descoberta de produtos por categoria, loja e critérios relevantes.
- Suportar carrinho e checkout multi-vendedor.
- Registar encomendas, pagamentos, comissões e estados de entrega de forma rastreável.
- Dar aos administradores ferramentas de controlo, suporte e moderação.

### 2.2 Indicadores de sucesso (a definir metas)
- Número de compradores registados e activos.
- Número de vendedores aprovados e lojas activas.
- Taxa de conversão: sessões com compra / sessões elegíveis.
- Taxa de checkout concluído.
- Volume bruto de vendas (GMV).
- Valor e percentagem de encomendas entregues.
- Taxa de cancelamentos, devoluções e reembolsos.
- Tempo médio entre compra e entrega.
- Taxa de falhas de pagamento e divergências de reconciliação.

As metas numéricas devem ser definidas após pesquisa de mercado e validação operacional.

## 3. Público-alvo e perfis

### 3.1 Comprador
Pessoa singular ou organização que procura produtos, compara ofertas e efectua compras. Necessidades: navegação clara, preços transparentes, confiança, pagamento acessível e informação de entrega.

### 3.2 Vendedor
Comerciante, loja ou fornecedor que pretende vender online. Necessidades: registo e aprovação, gestão de catálogo e stock, acompanhamento de encomendas, visibilidade das comissões e informação de liquidação.

### 3.3 Administrador
Equipa responsável pela operação da plataforma. Necessidades: gerir utilizadores e lojas, moderar conteúdos, acompanhar encomendas e pagamentos, resolver incidentes e consultar auditoria/relatórios.

Um utilizador poderá ter mais de um papel, sujeito a permissões e aprovação.

## 4. Âmbito do produto

### 4.1 MVP — primeira versão funcional

**Experiência do comprador**
- Registo, início de sessão e recuperação de acesso.
- Explorar página inicial, categorias, lojas e produtos.
- Pesquisa, filtros e ordenação básicos.
- Ver detalhe de produto, preço, imagens, disponibilidade e vendedor.
- Adicionar/remover produtos no carrinho e alterar quantidades.
- Guardar e gerir endereços.
- Checkout com resumo de produtos, entrega, descontos aplicáveis e total.
- Consultar encomendas e respectivos estados.
- Consultar informação de entrega/tracking quando disponível.
- Gerir perfil e terminar sessão.

**Experiência do vendedor**
- Submeter candidatura/registo de loja.
- Consultar estado de aprovação.
- Criar e editar produtos, imagens, preços e stock, após aprovação.
- Consultar e actualizar o estado operacional das suas sub-encomendas.
- Consultar vendas e movimentos/valores devidos, quando o módulo financeiro estiver activo.

**Experiência do administrador**
- Consultar e gerir utilizadores.
- Aprovar, suspender ou rejeitar lojas.
- Moderar produtos e categorias.
- Consultar encomendas e sub-encomendas.
- Consultar pagamentos, comissões e eventos relevantes.
- Registar acções administrativas para auditoria.

**Serviços de plataforma**
- API segura e persistência central.
- Separação de encomenda principal e sub-encomendas por vendedor.
- Registo auditável de estados financeiros e operacionais.
- Notificações transaccionais essenciais.
- Integração de pagamento e logística apenas após validação técnica e contratual.

### 4.2 Evolução pós-MVP
- Avaliações e comentários de produtos/lojas.
- Cupões, campanhas e programa de fidelização.
- Chat comprador-vendedor.
- Recomendações personalizadas e produtos recentemente vistos.
- Pesquisa avançada e ferramentas promocionais para vendedores.
- Relatórios analíticos e ferramentas B2B avançadas.
- Integrações logísticas adicionais e optimização de rotas.

A prioridade final destas funcionalidades depende de validação com utilizadores e capacidade operacional.

### 4.3 Fora do âmbito inicial
- Armazenar ou processar directamente dados completos de cartões bancários.
- Garantir entregas próprias da BANCA sem operador/logística contratada.
- Crédito, financiamento ou carteira electrónica própria sem análise regulatória e aprovação específica.
- Operação internacional antes de validar o mercado moçambicano.

## 5. Requisitos funcionais

| ID | Requisito | Prioridade |
|---|---|---|
| FR-001 | O sistema deve permitir registo e autenticação de utilizadores. | MVP |
| FR-002 | O sistema deve suportar papéis e permissões de comprador, vendedor e administrador. | MVP |
| FR-003 | O comprador deve poder explorar categorias, lojas e produtos publicados. | MVP |
| FR-004 | O comprador deve poder pesquisar, filtrar e ordenar produtos. | MVP |
| FR-005 | O detalhe do produto deve apresentar preço, imagens, vendedor e disponibilidade. | MVP |
| FR-006 | O carrinho deve aceitar artigos de várias lojas. | MVP |
| FR-007 | O servidor deve validar preço e stock antes de confirmar o checkout. | MVP |
| FR-008 | O checkout deve apresentar custos e total antes da confirmação. | MVP |
| FR-009 | Uma compra multi-loja deve gerar uma encomenda principal e sub-encomendas por vendedor. | MVP |
| FR-010 | O comprador deve consultar o histórico e estado das suas encomendas. | MVP |
| FR-011 | O vendedor só pode gerir a sua loja, produtos e sub-encomendas autorizadas. | MVP |
| FR-012 | O administrador deve poder aprovar e moderar lojas e conteúdos. | MVP |
| FR-013 | O sistema deve registar eventos de pagamento e permitir reconciliação. | MVP |
| FR-014 | O sistema deve calcular e registar a comissão aplicável por transacção. | MVP |
| FR-015 | O sistema deve suportar actualizações de expedição e tracking. | MVP |
| FR-016 | O sistema deve enviar notificações sobre eventos essenciais. | MVP |
| FR-017 | O comprador poderá avaliar produtos/lojas após compra elegível. | Pós-MVP |
| FR-018 | O sistema poderá disponibilizar cupões e fidelização. | Pós-MVP |
| FR-019 | Comprador e vendedor poderão comunicar por chat. | Pós-MVP |

## 6. Regras de negócio

### 6.1 Marketplace multi-vendedor
- Cada produto pertence a uma loja.
- Um carrinho pode conter produtos de várias lojas.
- O checkout deve validar todos os itens e calcular o total no servidor.
- A encomenda principal agrega a compra; cada vendedor recebe uma sub-encomenda apenas com os seus artigos.
- Cada vendedor só pode consultar e alterar a sub-encomenda da sua loja.
- Cancelamentos parciais devem ser suportados conforme o estado da encomenda e a política a aprovar.

### 6.2 Comissão
A taxa de comissão sobre vendas aprovada para o projecto é **15%**. A base exacta ainda carece de decisão formal: valor dos produtos, inclusão de portes, descontos, taxas do gateway, cancelamentos e reembolsos.

Até essa decisão, qualquer cálculo em protótipos deve ser identificado como ilustrativo. O sistema deverá guardar a taxa, a base de cálculo e o valor calculado no momento da operação.

### 6.3 Preços, stock e moeda
- Moeda inicial de apresentação: Metical moçambicano (MZN/MT).
- O preço e stock apresentados na aplicação são informativos até validação do servidor no checkout.
- Cálculos financeiros devem usar representação decimal exacta ou unidades monetárias inteiras; não usar ponto flutuante binário.
- Alterações de preço/stock não podem alterar retroactivamente encomendas confirmadas.

### 6.4 Pagamentos e liquidação
- Paysuite é a opção de gateway indicada para avaliação/integração; capacidades, métodos, custos e documentação devem ser confirmados com o fornecedor.
- A aplicação não deve declarar pagamento concluído apenas com base numa resposta visual do cliente.
- A confirmação deve ser validada no backend, com verificação de eventos/webhooks e reconciliação.
- O modelo de liquidação aos vendedores, prazos, taxas e responsabilidade por reembolsos carece de aprovação.

### 6.5 Logística
- A BANCA deve permitir associar cada sub-encomenda a um método/operador de entrega.
- Devem ser registados estado, referência de envio e eventos de tracking.
- Parceiros, cobertura geográfica, preços, prazos e responsabilidades ainda precisam de definição.

## 7. Requisitos não funcionais

- **Segurança:** autenticação segura, autorização no servidor, validação de dados, limitação de tentativas e gestão segura de segredos.
- **Privacidade:** recolher apenas dados necessários, controlar acesso e definir retenção e eliminação.
- **Disponibilidade:** definir objectivos de disponibilidade e recuperação antes do lançamento.
- **Desempenho:** navegação fluida, paginação de catálogos e carregamento optimizado de imagens.
- **Escalabilidade:** arquitectura modular que permita crescer sem introduzir microserviços prematuramente.
- **Compatibilidade:** Android e iOS suportados pelas versões Flutter aprovadas no projecto.
- **Acessibilidade:** contraste adequado, tamanhos legíveis, estados claros e suporte a leitores de ecrã nas jornadas essenciais.
- **Observabilidade:** logs estruturados, monitorização de erros, métricas e alertas.
- **Integridade financeira:** trilho de auditoria, idempotência, reconciliação e histórico de movimentos.
- **Resiliência:** tratamento de falhas de rede, repetição segura e estados de operação pendente.

## 8. Jornadas principais

### 8.1 Comprador — compra
1. Abre a aplicação e explora produtos.
2. Pesquisa ou selecciona uma categoria.
3. Consulta o detalhe e adiciona artigos ao carrinho.
4. Confirma quantidades e endereço.
5. Revê produtos, portes, descontos e total.
6. Confirma a compra e inicia o pagamento.
7. Recebe confirmação após validação no servidor.
8. Consulta a encomenda e acompanha a entrega.

### 8.2 Vendedor — processamento
1. Submete dados da loja.
2. Aguarda análise e aprovação.
3. Publica produtos e mantém stock actualizado.
4. Recebe sub-encomendas da sua loja.
5. Prepara e entrega os artigos ao operador logístico.
6. Actualiza estados permitidos e acompanha liquidação.

### 8.3 Administrador — operação
1. Analisa candidaturas de lojas.
2. Aprova/rejeita e regista motivo.
3. Modera catálogo e utilizadores.
4. Acompanha encomendas, pagamentos e incidentes.
5. Consulta auditoria e relatórios operacionais.

## 9. Estados de encomenda (proposta)

Estados possíveis para validação:
- Pendente de pagamento
- Pagamento em validação
- Paga
- Em preparação
- Pronta para expedição
- Em trânsito
- Entregue
- Cancelada
- Reembolso pendente
- Reembolsada

A encomenda principal e cada sub-encomenda podem ter estados distintos. As transições permitidas devem ser definidas no backend e registadas com data, actor e motivo.

## 10. Requisitos de dados e integrações

### Dados principais
- Utilizadores, papéis e sessões.
- Lojas, membros e estado de aprovação.
- Categorias, produtos, variantes, imagens e stock.
- Carrinhos, endereços e checkout.
- Encomendas, sub-encomendas e itens.
- Pagamentos, eventos, comissões e saldos.
- Envios, operadores e eventos de tracking.
- Notificações, avaliações e auditoria.

### Integrações previstas
- **Pagamentos:** Paysuite, sujeito a validação de API, ambiente de testes, webhooks e liquidação.
- **Logística:** operadores a seleccionar; API ou processo operacional a confirmar.
- **Mensagens:** SMS, email e push; fornecedores por seleccionar.

## 11. Métricas e eventos de produto

Eventos mínimos a considerar:
- account_registered
- seller_application_submitted
- store_approved
- product_viewed
- product_added_to_cart
- checkout_started
- checkout_completed
- payment_confirmed
- order_cancelled
- shipment_dispatched
- order_delivered

Os eventos não devem incluir palavras-passe, tokens, dados completos de pagamento ou informação pessoal desnecessária.

## 12. Critérios de aceitação do MVP

O MVP só deverá ser considerado funcional quando:
1. Um utilizador consegue registar-se, autenticar-se e terminar sessão.
2. Um comprador consegue explorar produtos reais fornecidos pela API.
3. O carrinho suporta artigos de pelo menos duas lojas.
4. O servidor valida stock e preços e calcula o total.
5. O checkout cria uma encomenda principal e sub-encomendas correctas.
6. Um vendedor não consegue aceder aos dados de outra loja.
7. Um administrador consegue aprovar uma loja e moderar produtos.
8. O pagamento tem confirmação segura no servidor e reconciliação testada, ou o lançamento é explicitamente limitado a um modo de pagamento aprovado.
9. A encomenda pode ser acompanhada através dos estados operacionais definidos.
10. Testes automatizados cobrem autenticação, permissões, checkout multi-vendedor e eventos de pagamento.
11. Políticas de privacidade, termos, cancelamentos, devoluções e suporte estão aprovadas.
12. Builds Android e iOS são validadas em dispositivos de teste.

## 13. Fases de entrega

| Fase | Entrega principal |
|---|---|
| 0 — Validação | Pesquisa com utilizadores, decisões comerciais, políticas e confirmação de integrações |
| 1 — Fundação | UX/UI, arquitectura, API, base de dados, autenticação e ambientes |
| 2 — Marketplace | Lojas, catálogo, categorias, pesquisa, stock e aprovação |
| 3 — Compra | Carrinho multi-loja, checkout, encomendas e estados |
| 4 — Operação | Pagamentos, comissões, reconciliação, logística e tracking |
| 5 — Lançamento | Segurança, testes, observabilidade, suporte e publicação |

## 14. Riscos e dependências

- A integração Paysuite depende de documentação, credenciais e aprovação comercial.
- A taxa de 15% está aprovada; a implementação financeira definitiva ainda depende da base de cálculo e das regras de reembolso.
- A logística depende de parceiros, cobertura e modelo de cobrança.
- A operação financeira depende de regras de liquidação e reconciliação.
- Requisitos legais, fiscais, de protecção de dados e de comércio electrónico devem ser revistos localmente.
- A experiência B2B poderá exigir preços por volume, quantidades mínimas, facturação e negociação; validar se entram no MVP.

## 15. Decisões pendentes

| Tema | Estado |
|---|---|
| Mercado inicial Moçambique | Definido |
| Android e iOS | Definido |
| Flutter/Dart | Definido |
| Marketplace B2C e B2B | Definido como visão do produto |
| Comissão de 15% | Taxa sobre vendas aprovada; base de cálculo por aprovar |
| Paysuite | Gateway pretendido; integração por validar |
| Parceiros e modelo logístico | Pendente |
| Métodos de pagamento no lançamento | Pendente |
| Liquidação aos vendedores | Pendente |
| Política de cancelamento/devolução | Pendente |
| Requisitos legais e fiscais | Pendente |
| Escopo B2B no MVP | Pendente |

---

**Nota de implementação:** o repositório contém actualmente uma aplicação Flutter em evolução e documentação de arquitectura. Este PRD descreve o produto pretendido e os critérios para o MVP; não certifica que as funcionalidades, backend, pagamentos ou logística já estejam implementados.
