-- =========================================================================
-- Heineken Analytics - modelo estrela (SQLite)
-- Execute: sqlite3 db/heineken.db < sql/schema.sql
-- =========================================================================

PRAGMA foreign_keys = ON;

DROP VIEW IF EXISTS vw_receita_mensal;
DROP VIEW IF EXISTS vw_resumo_produto;

DROP TABLE IF EXISTS fato_vendas;
DROP TABLE IF EXISTS dim_data;
DROP TABLE IF EXISTS dim_produto;
DROP TABLE IF EXISTS dim_cliente;
DROP TABLE IF EXISTS dim_canal;

-- -------------------------------------------------------------------------
-- Dimensao: produto
-- -------------------------------------------------------------------------
CREATE TABLE dim_produto (
    id_produto      INTEGER PRIMARY KEY,
    nome            TEXT    NOT NULL,
    categoria       TEXT    NOT NULL,
    embalagem       TEXT    NOT NULL,
    preco_unitario  REAL    NOT NULL CHECK (preco_unitario > 0)
);

-- -------------------------------------------------------------------------
-- Dimensao: cliente (ponto de venda / distribuidor)
-- -------------------------------------------------------------------------
CREATE TABLE dim_cliente (
    id_cliente  INTEGER PRIMARY KEY,
    nome        TEXT NOT NULL,
    cidade      TEXT NOT NULL,
    estado      TEXT NOT NULL CHECK (length(estado) = 2),
    regiao      TEXT NOT NULL,
    segmento    TEXT NOT NULL
);

-- -------------------------------------------------------------------------
-- Dimensao: canal de venda
-- -------------------------------------------------------------------------
CREATE TABLE dim_canal (
    id_canal INTEGER PRIMARY KEY,
    nome     TEXT NOT NULL UNIQUE
);

-- -------------------------------------------------------------------------
-- Dimensao: calendario
-- -------------------------------------------------------------------------
CREATE TABLE dim_data (
    id_data    INTEGER PRIMARY KEY,          -- YYYYMMDD
    data       TEXT    NOT NULL UNIQUE,      -- YYYY-MM-DD (ISO)
    ano        INTEGER NOT NULL,
    mes        INTEGER NOT NULL CHECK (mes BETWEEN 1 AND 12),
    nome_mes   TEXT    NOT NULL,
    trimestre  INTEGER NOT NULL CHECK (trimestre BETWEEN 1 AND 4)
);

-- -------------------------------------------------------------------------
-- Fato: vendas (grao = uma linha de pedido por produto)
-- -------------------------------------------------------------------------
CREATE TABLE fato_vendas (
    id_venda        INTEGER PRIMARY KEY,
    id_data         INTEGER NOT NULL,
    id_cliente      INTEGER NOT NULL,
    id_produto      INTEGER NOT NULL,
    id_canal        INTEGER NOT NULL,
    quantidade      INTEGER NOT NULL CHECK (quantidade > 0),
    preco_unitario  REAL    NOT NULL CHECK (preco_unitario > 0),
    desconto_pct    REAL    NOT NULL DEFAULT 0 CHECK (desconto_pct BETWEEN 0 AND 1),
    receita         REAL    NOT NULL CHECK (receita >= 0),
    FOREIGN KEY (id_data)    REFERENCES dim_data (id_data),
    FOREIGN KEY (id_cliente) REFERENCES dim_cliente (id_cliente),
    FOREIGN KEY (id_produto) REFERENCES dim_produto (id_produto),
    FOREIGN KEY (id_canal)   REFERENCES dim_canal (id_canal)
);

CREATE INDEX idx_vendas_data    ON fato_vendas (id_data);
CREATE INDEX idx_vendas_produto ON fato_vendas (id_produto);
CREATE INDEX idx_vendas_cliente ON fato_vendas (id_cliente);
CREATE INDEX idx_vendas_canal   ON fato_vendas (id_canal);
