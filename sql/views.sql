-- =========================================================================
-- Views de apoio (execute depois de schema + seed)
-- =========================================================================

DROP VIEW IF EXISTS vw_receita_mensal;
CREATE VIEW vw_receita_mensal AS
SELECT
    d.ano,
    d.mes,
    d.nome_mes,
    ROUND(SUM(f.receita), 2)          AS receita,
    SUM(f.quantidade)                 AS volume,
    COUNT(*)                          AS pedidos,
    ROUND(SUM(f.receita) / COUNT(*), 2) AS ticket_medio
FROM fato_vendas f
JOIN dim_data d ON d.id_data = f.id_data
GROUP BY d.ano, d.mes, d.nome_mes;

DROP VIEW IF EXISTS vw_resumo_produto;
CREATE VIEW vw_resumo_produto AS
SELECT
    p.id_produto,
    p.nome,
    p.categoria,
    SUM(f.quantidade)                 AS volume,
    ROUND(SUM(f.receita), 2)          AS receita,
    ROUND(AVG(f.desconto_pct) * 100, 2) AS desconto_medio_pct
FROM fato_vendas f
JOIN dim_produto p ON p.id_produto = f.id_produto
GROUP BY p.id_produto, p.nome, p.categoria;
