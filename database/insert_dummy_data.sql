-- Limpa os dados de teste (caso rode duas vezes)
DELETE FROM price_records WHERE id IN ('d9129bf4-1234-5678-90ab-cdef12345671', 'd9129bf4-1234-5678-90ab-cdef12345672', 'd9129bf4-1234-5678-90ab-cdef12345673', 'd9129bf4-1234-5678-90ab-cdef12345674', 'd9129bf4-1234-5678-90ab-cdef12345675');
DELETE FROM products WHERE id IN ('c9129bf4-1234-5678-90ab-cdef12345671', 'c9129bf4-1234-5678-90ab-cdef12345672', 'c9129bf4-1234-5678-90ab-cdef12345673');
DELETE FROM markets WHERE id IN ('b9129bf4-1234-5678-90ab-cdef12345671', 'b9129bf4-1234-5678-90ab-cdef12345672', 'b9129bf4-1234-5678-90ab-cdef12345673');

-- 1. Inserir Mercados Fictícios
INSERT INTO markets (id, name, city, address, cep)
VALUES
  ('b9129bf4-1234-5678-90ab-cdef12345671', 'Supermercado BigBom', 'São Paulo', 'Rua das Flores, 123', '01000-000'),
  ('b9129bf4-1234-5678-90ab-cdef12345672', 'Mercadinho do Zé', 'São Paulo', 'Av. Paulista, 900', '01310-100'),
  ('b9129bf4-1234-5678-90ab-cdef12345673', 'Hipermercado Preço Baixo', 'São Paulo', 'Rua Augusta, 500', '01304-001');

-- 2. Inserir Produtos de Teste
INSERT INTO products (id, name, name_normalized, category)
VALUES
  ('c9129bf4-1234-5678-90ab-cdef12345671', 'Arroz Agulhinha Tipo 1 5kg', 'arroz agulhinha tipo 1 5kg', 'alimentos_basicos'),
  ('c9129bf4-1234-5678-90ab-cdef12345672', 'Feijão Carioca 1kg', 'feijao carioca 1kg', 'alimentos_basicos'),
  ('c9129bf4-1234-5678-90ab-cdef12345673', 'Leite Integral 1L', 'leite integral 1l', 'laticinios');

-- 3. Inserir Registros de Preço Encontrados pela Comunidade (O que o bot lerá)
INSERT INTO price_records (id, product_id, market_id, price, recorded_at)
VALUES
  -- Arroz (Mais barato no Hipermercado Preço Baixo)
  ('d9129bf4-1234-5678-90ab-cdef12345671', 'c9129bf4-1234-5678-90ab-cdef12345671', 'b9129bf4-1234-5678-90ab-cdef12345671', 25.90, NOW() - INTERVAL '2 days'),
  ('d9129bf4-1234-5678-90ab-cdef12345672', 'c9129bf4-1234-5678-90ab-cdef12345671', 'b9129bf4-1234-5678-90ab-cdef12345672', 26.50, NOW() - INTERVAL '1 days'),
  ('d9129bf4-1234-5678-90ab-cdef12345673', 'c9129bf4-1234-5678-90ab-cdef12345671', 'b9129bf4-1234-5678-90ab-cdef12345673', 23.99, NOW()),
  
  -- Feijão
  ('d9129bf4-1234-5678-90ab-cdef12345674', 'c9129bf4-1234-5678-90ab-cdef12345672', 'b9129bf4-1234-5678-90ab-cdef12345671', 8.50, NOW()),
  
  -- Leite
  ('d9129bf4-1234-5678-90ab-cdef12345675', 'c9129bf4-1234-5678-90ab-cdef12345673', 'b9129bf4-1234-5678-90ab-cdef12345672', 4.99, NOW());
