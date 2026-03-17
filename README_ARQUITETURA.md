# Arquitetura do Sistema 🏗️

O **MercadoBot** baseia-se em uma arquitetura orientada a eventos (Event-driven) fortemente sustentada pela plataforma **n8n** (servindo como middleware e backend lógico), IA Generativa (**Google Gemini 1.5 Flash**) e **Supabase** (para a camada de persistência robusta em PostgreSQL).

## Diagrama Funcional / Componentes

1. **Telegram Bot API (Camada de Interface)**
   - Ponto único de contato com o usuário. Encaminha mensagens assíncronas de texto e imagem via Webhook para a infraestrutura do n8n.
2. **n8n (Motor Orquestrador e ETL)**
   - O coração do projeto. Roda em servidor hospedado, controlando todo o fluxo de requisições, retentivas, branches e integrações de API entre as pontas.
3. **Supabase (Data Layer)**
   - Banco de dados PostgreSQL rodando como BaaS (Backend as a Service).
   - Uso intensivo de PostgreSQL views nativas, procedures (`normalize_text`) e extensões (`unaccent`, `uuid-ossp`) para permitir full-text-search fuzzy superrápido de forma nativa.
4. **LLM via Google Gemini API (NLP & Visão)**
   - Substitui complexos parsers de sintaxe usando engenharia de prompts avançada (via instruções de sistema em `/prompts`).

## Abordagem do Agente baseada em Prompt-Chaining (LLM)

No lugar de um Dialogflow clássico engessado, o projeto aposta em Inteligência Artificial para orquestração natural:
- **`01_intent_router.txt` (Classificação)**: O LLM enxerga o texto livre e o classifica estritamente em um JSON indicando intenções do usuário (`buy_item`, `price_history`, etc) e extraindo entidades mencionadas (`product`, `market`, `cep`).
- **`02_receipt_extractor.txt` (Visão)**: Trabalha recebendo o blob de imagem da Nota Fiscal. Atua como OCR estruturado inteligente retornando um array tipado `Items { name, qty, price }`.
- **`03_response_generator.txt` (Humanização)**: Com base no retorno bruto de queries DB feitas pelo n8n, o Gemini condensa as arrays JSON em um relatório de linguagem natural, persuasivo, coeso e empático que é devolvido via Telegram.

## Os Fluxos de Automação (n8n JSONs)

- **Fluxo 1: `01_fluxo_principal` / `FLUXO_FINAL_PARA_IMPORTAR`**
  - Webhook de entrada -> Node de Parse (decifra IDs) -> Verifica máquina de estados do usuário (`users.registration_step`).
  - Lógica de switch: Se usuário novo -> Cai nas flags de criação de perfil. Se cadastrado -> Submete texto ao Intent Router do Gemini.
  - O Roteador aciona queries REST API direto do Supabase (`users` ou `price_records` ou `markets` e recupera o `chat_history`). Os dados resultantes se unem no Response Generator, que formata o output e via HTTP POST do Telegram responde no celular do cliente e salva a interação no histórico.
  - Caso seja imagem, delega para o Fluxo da Nota Fiscal.

- **Fluxo 2: `02_fluxo_nota_fiscal`**
  - Trata o upload e download binário da foto vinda do CDN do Telegram.
  - Assíncrono para aguentar o tempo maior de latência com o processamento multimodal de visão.
  - O Gemini parseia os N itens da nota.
  - O n8n itera os items, executando inserções atômicas em `purchases` e transacionando `purchase_items`, sincronisticamente atualizando `points_history`.

## Schema do Banco de Dados

O banco foi cuidadosamente desenhado para lidar com análises de série histórica de preços (`database/schema.sql`):
- `users`: Carteira dos usuários, controle de registro e saldo.
- `markets`: Dados de dimensão sobre estabelecimentos.
- `products`: Normalização do catálogo.
- `price_records`: Tabela em *star schema*, mantendo fatos (preços isolados) para gráficos logísticos.
- `purchases` / `purchase_items`: Tabela Master/Detail armazenando *ipsis litteris* os cupons fiscais batidos para auditoria de pontos.
- `points_history` / `points_config`: Sistema contábil para gerenciar créditos concedidos e parâmetros dinâmicos (quantos pontos equivalem a R$1 e taxas de cashback).
- `chat_history`: Armazena o histórico da conversação (`user` e `assistant`) para prover à IA contexto sobre perguntas passadas, propiciando diálogos contínuos.
