-- ============================================================
-- MERCADO CHAT — Schema do Banco de Dados (Supabase/PostgreSQL)
-- ============================================================
-- Execute este arquivo no SQL Editor do Supabase

-- Habilitar extensões necessárias
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "unaccent";

-- ============================================================
-- TABELA: users
-- Usuários registrados pelo bot
-- ============================================================
CREATE TABLE IF NOT EXISTS users (
    id              UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    telegram_id     BIGINT UNIQUE NOT NULL,
    telegram_username TEXT,
    full_name       TEXT,
    cpf             TEXT UNIQUE,
    birth_date      DATE,
    cep             TEXT,                 -- CEP para localização
    city            TEXT,
    state           TEXT,
    points          INTEGER DEFAULT 0,
    registration_step TEXT DEFAULT 'start', -- estado da conversa de cadastro
    is_registered   BOOLEAN DEFAULT FALSE,
    created_at      TIMESTAMPTZ DEFAULT NOW(),
    updated_at      TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================================
-- TABELA: markets
-- Mercados/estabelecimentos
-- ============================================================
CREATE TABLE IF NOT EXISTS markets (
    id              UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    name            TEXT NOT NULL,
    name_normalized TEXT,               -- nome sem acentos, lowercase
    cnpj            TEXT,
    address         TEXT,
    cep             TEXT,
    city            TEXT,
    state           TEXT,
    latitude        DOUBLE PRECISION,
    longitude       DOUBLE PRECISION,
    created_at      TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================================
-- TABELA: products
-- Produtos normalizados
-- ============================================================
CREATE TABLE IF NOT EXISTS products (
    id              UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    name            TEXT NOT NULL,
    name_normalized TEXT,               -- nome sem acentos, lowercase
    category        TEXT,               -- ex: "laticínios", "hortifruti", "limpeza"
    unit            TEXT,               -- ex: "kg", "L", "un"
    created_at      TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================================
-- TABELA: price_records
-- Histórico de preços por produto/mercado
-- ============================================================
CREATE TABLE IF NOT EXISTS price_records (
    id              UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    product_id      UUID NOT NULL REFERENCES products(id),
    market_id       UUID NOT NULL REFERENCES markets(id),
    price           DECIMAL(10,2) NOT NULL,
    quantity        DECIMAL(10,3) DEFAULT 1,
    unit            TEXT,
    recorded_at     TIMESTAMPTZ NOT NULL,
    source          TEXT DEFAULT 'receipt', -- 'receipt' ou 'manual'
    created_at      TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================================
-- TABELA: purchases
-- Compras realizadas (cabeçalho)
-- ============================================================
CREATE TABLE IF NOT EXISTS purchases (
    id                  UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_id             UUID NOT NULL REFERENCES users(id),
    market_id           UUID REFERENCES markets(id),
    total               DECIMAL(10,2),
    purchase_date       DATE,
    receipt_image_url   TEXT,           -- URL no Supabase Storage
    receipt_raw_text    TEXT,           -- texto extraído pelo Gemini
    points_earned       INTEGER DEFAULT 0,
    status              TEXT DEFAULT 'processed', -- 'pending', 'processed', 'rejected'
    created_at          TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================================
-- TABELA: purchase_items
-- Itens de cada compra
-- ============================================================
CREATE TABLE IF NOT EXISTS purchase_items (
    id              UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    purchase_id     UUID NOT NULL REFERENCES purchases(id) ON DELETE CASCADE,
    product_id      UUID REFERENCES products(id),
    product_name_raw TEXT,              -- nome original da NF
    quantity        DECIMAL(10,3),
    unit_price      DECIMAL(10,2),
    total_price     DECIMAL(10,2),
    created_at      TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================================
-- TABELA: points_history
-- Histórico de pontos do usuário
-- ============================================================
CREATE TABLE IF NOT EXISTS points_history (
    id              UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_id         UUID NOT NULL REFERENCES users(id),
    points          INTEGER NOT NULL,   -- positivo = ganho, negativo = gasto
    description     TEXT,
    purchase_id     UUID REFERENCES purchases(id),
    created_at      TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================================
-- TABELA: points_config
-- Configuração do sistema de pontos (editável)
-- ============================================================
CREATE TABLE IF NOT EXISTS points_config (
    id              UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    key             TEXT UNIQUE NOT NULL,
    value           TEXT NOT NULL,
    description     TEXT,
    updated_at      TIMESTAMPTZ DEFAULT NOW()
);

-- Valores padrão do sistema de pontos
INSERT INTO points_config (key, value, description) VALUES
    ('points_per_receipt', '10', 'Pontos ganhos por envio de nota fiscal'),
    ('points_per_real_spent', '1', 'Pontos ganhos por real gasto (ex: R$50 = 50 pontos)'),
    ('min_purchase_for_points', '0', 'Valor mínimo de compra para ganhar pontos (0 = sem mínimo)'),
    ('cashback_rate', '0.02', 'Taxa de cashback (2% do total em pontos)'),
    ('points_per_cashback_unit', '100', 'Pontos necessários para R$1,00 de cashback'),
    ('raffle_ticket_points', '500', 'Pontos necessários para ganhar 1 cupom de sorteio'),
    ('raffle_frequency', 'monthly', 'Frequência dos sorteios: weekly ou monthly')
ON CONFLICT (key) DO NOTHING;

-- ============================================================
-- TABELA: chat_history
-- Histórico de conversas para memória da IA
-- ============================================================
CREATE TABLE IF NOT EXISTS chat_history (
    id              UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_id         UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    role            TEXT NOT NULL CHECK (role IN ('user', 'assistant')),
    content         TEXT NOT NULL,
    created_at      TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================================
-- ÍNDICES para performance
-- ============================================================
CREATE INDEX IF NOT EXISTS idx_users_telegram_id ON users(telegram_id);
CREATE INDEX IF NOT EXISTS idx_chat_history_user ON chat_history(user_id, created_at ASC);
CREATE INDEX IF NOT EXISTS idx_price_records_product ON price_records(product_id, recorded_at DESC);
CREATE INDEX IF NOT EXISTS idx_price_records_market ON price_records(market_id);
CREATE INDEX IF NOT EXISTS idx_purchases_user ON purchases(user_id, purchase_date DESC);
CREATE INDEX IF NOT EXISTS idx_purchase_items_purchase ON purchase_items(purchase_id);
CREATE INDEX IF NOT EXISTS idx_markets_city ON markets(city);
CREATE INDEX IF NOT EXISTS idx_products_name_normalized ON products(name_normalized);

-- ============================================================
-- FUNÇÕES AUXILIARES
-- ============================================================

-- Função para normalizar texto (remove acentos, lowercase)
CREATE OR REPLACE FUNCTION normalize_text(input_text TEXT)
RETURNS TEXT AS $$
BEGIN
    RETURN LOWER(unaccent(TRIM(input_text)));
END;
$$ LANGUAGE plpgsql IMMUTABLE;

-- Função para atualizar updated_at automaticamente
CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Trigger para users
CREATE TRIGGER trigger_users_updated_at
    BEFORE UPDATE ON users
    FOR EACH ROW EXECUTE FUNCTION update_updated_at();

-- ============================================================
-- ROW LEVEL SECURITY (RLS) - Segurança básica
-- ============================================================
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE purchases ENABLE ROW LEVEL SECURITY;
ALTER TABLE purchase_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE points_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE chat_history ENABLE ROW LEVEL SECURITY;

-- Policy: service_role tem acesso total (N8N vai usar a service_role key)
CREATE POLICY "service_role_all" ON users FOR ALL TO service_role USING (true);
CREATE POLICY "service_role_all" ON purchases FOR ALL TO service_role USING (true);
CREATE POLICY "service_role_all" ON purchase_items FOR ALL TO service_role USING (true);
CREATE POLICY "service_role_all" ON points_history FOR ALL TO service_role USING (true);
CREATE POLICY "service_role_all" ON chat_history FOR ALL TO service_role USING (true);
CREATE POLICY "service_role_all" ON markets FOR ALL TO service_role USING (true);
CREATE POLICY "service_role_all" ON products FOR ALL TO service_role USING (true);
CREATE POLICY "service_role_all" ON price_records FOR ALL TO service_role USING (true);
CREATE POLICY "service_role_all" ON points_config FOR ALL TO service_role USING (true);
