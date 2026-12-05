-- =========================================================================
-- Consultas analiticas - Heineken Analytics
-- Execute: sqlite3 -header -column db/heineken.db < sql/queries.sql
-- =========================================================================

-- 1) KPIs gerais: receita, volume, pedidos e ticket medio
SELECT
    ROUND(SUM(receita), 2)        AS receita_total,
    SUM(quantidade)               AS volume_total,
    COUNT(*)                      AS pedidos,
    ROUND(AVG(receita), 2)        AS ticket_medio
FROM fato_vendas;

-- 2) Receita por ano (comparacao direta)
SELECT
    d.ano,
    ROUND(SUM(f.receita), 2) AS receita,
    SUM(f.quantidade)        AS volume
FROM fato_vendas f
JOIN dim_data d ON d.id_data = f.id_data
GROUP BY d.ano
ORDER BY d.ano;

-- 3) Serie mensal com variacao mes a mes (%)
WITH mensal AS (
    SELECT
        d.ano,
        d.mes,
        ROUND(SUM(f.receita), 2) AS receita
    FROM fato_vendas f
    JOIN dim_data d ON d.id_data = f.id_data
    GROUP BY d.ano, d.mes
)
SELECT
    ano,
    mes,
    receita,
    ROUND(
        100.0 * (receita - LAG(receita) OVER (ORDER BY ano, mes))
        / LAG(receita) OVER (ORDER BY ano, mes),
        2
    ) AS variacao_mes_pct
FROM mensal
ORDER BY ano, mes;

-- 4) Top 10 produtos por receita
SELECT
    p.nome,
    p.categoria,
    SUM(f.quantidade)        AS volume,
    ROUND(SUM(f.receita), 2) AS receita
FROM fato_vendas f
JOIN dim_produto p ON p.id_produto = f.id_produto
GROUP BY p.id_produto, p.nome, p.categoria
ORDER BY receita DESC
LIMIT 10;

-- 5) Receita e participacao por canal
SELECT
    c.nome AS canal,
    ROUND(SUM(f.receita), 2) AS receita,
    ROUND(100.0 * SUM(f.receita) /
          (SELECT SUM(receita) FROM fato_vendas), 2) AS participacao_pct,
    COUNT(*) AS pedidos
FROM fato_vendas f
JOIN dim_canal c ON c.id_canal = f.id_canal
GROUP BY c.id_canal, c.nome
ORDER BY receita DESC;

-- 6) Receita por regiao e estado
SELECT
    cl.regiao,
    cl.estado,
    ROUND(SUM(f.receita), 2) AS receita,
    SUM(f.quantidade)        AS volume
FROM fato_vendas f
JOIN dim_cliente cl ON cl.id_cliente = f.id_cliente
GROUP BY cl.regiao, cl.estado
ORDER BY receita DESC;

-- 7) Ticket medio por canal
SELECT
    c.nome AS canal,
    COUNT(*)                        AS pedidos,
    ROUND(AVG(f.receita), 2)        AS ticket_medio,
    ROUND(MAX(f.receita), 2)        AS maior_pedido
FROM fato_vendas f
JOIN dim_canal c ON c.id_canal = f.id_canal
GROUP BY c.id_canal, c.nome
ORDER BY ticket_medio DESC;

-- 8) Impacto do desconto: receita media por faixa de desconto
SELECT
    CASE
        WHEN desconto_pct = 0                THEN '0%'
        WHEN desconto_pct <= 0.05            THEN '0-5%'
        WHEN desconto_pct <= 0.10            THEN '5-10%'
        WHEN desconto_pct <= 0.15            THEN '10-15%'
        ELSE 'acima de 15%'
    END AS faixa_desconto,
    COUNT(*)                     AS pedidos,
    ROUND(AVG(desconto_pct)*100, 2) AS desconto_medio_pct,
    ROUND(AVG(receita), 2)       AS receita_media,
    ROUND(SUM(receita), 2)       AS receita_total
FROM fato_vendas
GROUP BY faixa_desconto
ORDER BY receita_total DESC;

-- 9) Top 10 clientes por receita
SELECT
    cl.nome,
    cl.estado,
    cl.segmento,
    ROUND(SUM(f.receita), 2) AS receita,
    COUNT(*)                 AS pedidos
FROM fato_vendas f
JOIN dim_cliente cl ON cl.id_cliente = f.id_cliente
GROUP BY cl.id_cliente, cl.nome, cl.estado, cl.segmento
ORDER BY receita DESC
LIMIT 10;

-- 10) Participacao por categoria de produto
SELECT
    p.categoria,
    ROUND(SUM(f.receita), 2) AS receita,
    ROUND(100.0 * SUM(f.receita) /
          (SELECT SUM(receita) FROM fato_vendas), 2) AS participacao_pct,
    SUM(f.quantidade) AS volume
FROM fato_vendas f
JOIN dim_produto p ON p.id_produto = f.id_produto
GROUP BY p.categoria
ORDER BY receita DESC;

-- 11) Crescimento por categoria, 2025 vs 2026 (jan-nov: base comparavel,
--     porque 2026 ainda nao tem dezembro)
SELECT
    p.categoria,
    ROUND(SUM(CASE WHEN d.ano = 2025 THEN f.receita ELSE 0 END), 2) AS receita_2025,
    ROUND(SUM(CASE WHEN d.ano = 2026 THEN f.receita ELSE 0 END), 2) AS receita_2026,
    ROUND(
        100.0 * (SUM(CASE WHEN d.ano = 2026 THEN f.receita ELSE 0 END)
               - SUM(CASE WHEN d.ano = 2025 THEN f.receita ELSE 0 END))
        / NULLIF(SUM(CASE WHEN d.ano = 2025 THEN f.receita ELSE 0 END), 0),
        2
    ) AS variacao_pct
FROM fato_vendas f
JOIN dim_produto p ON p.id_produto = f.id_produto
JOIN dim_data d    ON d.id_data = f.id_data
WHERE d.mes <= 11
GROUP BY p.categoria
ORDER BY receita_2026 DESC;

-- 12) Melhor mes de cada ano (ranking com RANK)
WITH mensal AS (
    SELECT d.ano, d.nome_mes, d.mes, SUM(f.receita) AS receita
    FROM fato_vendas f
    JOIN dim_data d ON d.id_data = f.id_data
    GROUP BY d.ano, d.mes, d.nome_mes
)
SELECT ano, nome_mes, ROUND(receita, 2) AS receita, posicao
FROM (
    SELECT *, RANK() OVER (PARTITION BY ano ORDER BY receita DESC) AS posicao
    FROM mensal
)
WHERE posicao <= 3
ORDER BY ano, posicao;
