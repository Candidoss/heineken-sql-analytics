#!/usr/bin/env bash
# Reconstroi o banco a partir do zero e roda as consultas de validacao.
set -euo pipefail

cd "$(dirname "$0")/.."

PY="$PWD/.venv/bin/python"
if [ ! -x "$PY" ]; then
  echo "venv ausente. Rode: uv venv .venv && uv pip install --python .venv/bin/python openpyxl"
  exit 1
fi

echo "== 1/3 gerando dataset =="
"$PY" scripts/gerar_dados.py

echo "== 2/3 criando schema =="
mkdir -p db
rm -f db/heineken.db
sqlite3 db/heineken.db < sql/schema.sql

echo "== 3/3 carregando seed + views =="
sqlite3 db/heineken.db < sql/seed.sql
sqlite3 db/heineken.db < sql/views.sql

echo
echo "== validacao =="
sqlite3 -header -column db/heineken.db <<'SQL'
SELECT 'produtos' AS tabela, COUNT(*) AS linhas FROM dim_produto
UNION ALL SELECT 'clientes', COUNT(*) FROM dim_cliente
UNION ALL SELECT 'canais',   COUNT(*) FROM dim_canal
UNION ALL SELECT 'dias',     COUNT(*) FROM dim_data
UNION ALL SELECT 'vendas',   COUNT(*) FROM fato_vendas;
SQL

echo
sqlite3 -header -column db/heineken.db "SELECT ROUND(SUM(receita),2) AS receita_total, SUM(quantidade) AS volume_total FROM fato_vendas;"
echo "Banco pronto: db/heineken.db"
