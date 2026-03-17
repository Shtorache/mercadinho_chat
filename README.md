# MercadoBot 🛒

O **MercadoBot** é um assistente inteligente de compras de supermercado integrado ao Telegram. Ele ajuda os usuários a economizar dinheiro registrando preços de notas fiscais, comparando valores entre mercados e oferecendo um sistema de pontuação com cashback e sorteios.

## Principais Funcionalidades
- **Leitura de Notas Fiscais via Imagem**: Extração de itens e preços automatizada usando Inteligência Artificial (Google Gemini).
- **Histórico de Preços**: Consulta rápida aos preços já pagos em produtos no passado.
- **Comparativo e Busca de Mercados**: Busca por mercados próximos baseada em CEP e comparativo de preços do mesmo produto em diferentes locais.
- **Sistema de Fidelidade e Gamificação**: Acúmulo de pontos ao enviar notas fiscais, que podem ser trocados por cashback e cupons para sorteios.

## Tecnologias e Stack
- **Telegram Bot API**: Interface amigável e conversacional para o usuário.
- **n8n**: Plataforma de automação e orquestração de fluxos para integrar os serviços de forma visual.
- **Supabase (PostgreSQL)**: Banco de dados relacional para armazenamento seguro com políticas de acesso (RLS).
- **Google Gemini 1.5 Flash**: Processamento de Linguagem Natural (NLP) para roteamento de intenções e IA Multimodal para extração de dados de imagens.

## Estrutura do Projeto
- `/database/`: `schema.sql` contendo o DDL (Data Definition Language) de criação das tabelas no Supabase, além do Controle de Permissões (RLS) e functions.
- `/n8n_workflows/` e arquivos na raiz (`FLUXO_FINAL_PARA_IMPORTAR.json` e `workflow1.json`): Arquivos JSON exportados do n8n contendo as automações de rotas e processamento de NF.
- `/prompts/`: Instruções de sistema (`system prompts`) utilizadas na comunicação com o LLM (Gemini).
- `/servidor_local_n8n/`: Configurações (`docker-compose.yml`) e mapeamentos para hospedar a instância do n8n localmente com Docker.

## Como Iniciar (Setup)

1. **Configurar o Banco de Dados (Supabase)**: 
   - Crie um projeto no [Supabase](https://supabase.com).
   - Acesse o SQL Editor e execute o conteúdo do arquivo `database/schema.sql` para criar as tabelas e functions.
2. **Configurar o Bot (Telegram)**: 
   - No Telegram, chame o `@BotFather`, crie um novo bot e obtenha o `Bot Token`.
3. **Configurar a Inteligência Artificial (Gemini)**: 
   - Crie uma API Key no [Google AI Studio](https://aistudio.google.com).
4. **Importar e Configurar os Fluxos no n8n**:
   - Inicie sua instância do n8n local (usando o docker-compose da pasta `servidor_local_n8n`) ou utilize o n8n Cloud.
   - Importe os arquivos `.json` exportados do n8n (ex: `FLUXO_FINAL_PARA_IMPORTAR.json` ou os arquivos na pasta `n8n_workflows`).
   - Configure as credenciais nas integrações: seu Token do Telegram, sua URL e API Key (`service_role`) do Supabase e sua API Key do Gemini.
   - Ative os fluxos!

Feito isso, seu bot estará online e pronto para receber mensagens e imagens de notas fiscais no Telegram.
