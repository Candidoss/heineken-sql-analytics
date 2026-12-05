#!/usr/bin/env python3
"""
Gera o dataset ficticio do projeto Heineken Analytics.

Saidas:
  data/heineken_vendas.xlsx   (5 abas: vendas, produtos, clientes, canais, calendario)
  data/*.csv                  (uma aba = um CSV, para carga via SQL)
  sql/seed.sql                (INSERTs do dataset completo, independente de CSV)

Todos os dados sao ficticios e gerados com seed fixa (reproduzivel).
"""
from __future__ import annotations

import csv
import random
from datetime import date, timedelta
from pathlib import Path

from openpyxl import Workbook

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / "data"
SQL = ROOT / "sql"
DATA.mkdir(exist_ok=True)
SQL.mkdir(exist_ok=True)

rnd = random.Random(42)

# --------------------------------------------------------------------------
# Dimensoes
# --------------------------------------------------------------------------
PRODUTOS = [
    # nome, categoria, embalagem, preco_unitario
    ("Heineken Lager 330ml", "Cerveja Pilsen", "Long Neck", 4.49),
    ("Heineken Lager 600ml", "Cerveja Pilsen", "Garrafa", 8.99),
    ("Heineken Lager Lata 350ml", "Cerveja Pilsen", "Lata", 3.79),
    ("Heineken 0.0 Long Neck 330ml", "Sem Alcool", "Long Neck", 4.99),
    ("Heineken 0.0 Lata 350ml", "Sem Alcool", "Lata", 4.19),
    ("Heineken Draft 1L", "Chope", "Barril 1L", 14.90),
    ("Heineken Chope 50L", "Chope", "Barril 50L", 649.00),
    ("Heineken Pack 6x330ml", "Cerveja Pilsen", "Pack", 24.90),
]

CLIENTES = [
    ("Supermercado Bom Preco", "Sao Paulo", "SP", "Sudeste", "Varejo"),
    ("Distribuidora Norte Sul", "Belo Horizonte", "MG", "Sudeste", "Atacado"),
    ("Bar do Ze", "Rio de Janeiro", "RJ", "Sudeste", "Bar/Restaurante"),
    ("Rede Economia Brasil", "Curitiba", "PR", "Sul", "Varejo"),
    ("Atacadao Central", "Porto Alegre", "RS", "Sul", "Atacado"),
    ("Empório da Praia", "Florianopolis", "SC", "Sul", "Varejo"),
    ("Conveniencia 24h Salvador", "Salvador", "BA", "Nordeste", "Varejo"),
    ("Distribuidora Recife", "Recife", "PE", "Nordeste", "Atacado"),
    ("Boteco do Sol", "Fortaleza", "CE", "Nordeste", "Bar/Restaurante"),
    ("Mercado Amazonia", "Manaus", "AM", "Norte", "Varejo"),
    ("Supermercado Cerrado", "Goiania", "GO", "Centro-Oeste", "Varejo"),
    ("Bebidas Centro-Oeste", "Cuiaba", "MT", "Centro-Oeste", "Atacado"),
    ("Loja Online Heineken", "Sao Paulo", "SP", "Sudeste", "E-commerce"),
    ("Eventos Premium", "Sao Paulo", "SP", "Sudeste", "Eventos"),
    ("Adega do Bairro", "Campinas", "SP", "Sudeste", "Varejo"),
    ("Rede Super Sul", "Londrina", "PR", "Sul", "Varejo"),
]

CANAIS = ["Varejo", "Atacado", "Bar/Restaurante", "E-commerce", "Eventos"]

DATA_INICIO = date(2025, 1, 1)
DATA_FIM = date(2026, 11, 30)

MESES = [
    "Janeiro", "Fevereiro", "Marco", "Abril", "Maio", "Junho",
    "Julho", "Agosto", "Setembro", "Outubro", "Novembro", "Dezembro",
]

# Sazonalidade: verao/verao brasileiro vende mais.
SAZONALIDADE = [1.15, 1.10, 1.05, 0.95, 0.90, 0.85,
                0.80, 0.90, 1.00, 1.10, 1.20, 1.35]


def daterange(start: date, end: date):
    d = start
    while d <= end:
        yield d
        d += timedelta(days=1)


def main() -> None:
    dias = list(daterange(DATA_INICIO, DATA_FIM))

    calendario = [
        (
            int(d.strftime("%Y%m%d")),
            d.isoformat(),
            d.year,
            d.month,
            MESES[d.month - 1],
            (d.month - 1) // 3 + 1,
        )
        for d in dias
    ]

    # ~3 vendas por dia em media, mais no fim de semana.
    vendas = []
    vid = 0
    for d in dias:
        base = 3
        if d.weekday() >= 4:  # sexta, sabado, domingo
            base += 2
        fator_mes = SAZONALIDADE[d.month - 1]
        qtd_vendas = max(1, round(rnd.gauss(base * fator_mes, 1.5)))

        for _ in range(qtd_vendas):
            vid += 1
            id_produto = rnd.randrange(1, len(PRODUTOS) + 1)
            id_cliente = rnd.randrange(1, len(CLIENTES) + 1)
            # canal predominante segue o segmento do cliente na maioria dos casos
            segmento = CLIENTES[id_cliente - 1][4]
            if segmento in CANAIS and rnd.random() < 0.8:
                id_canal = CANAIS.index(segmento) + 1
            else:
                id_canal = rnd.randrange(1, len(CANAIS) + 1)

            produto = PRODUTOS[id_produto - 1]
            preco = produto[3]
            categoria = produto[1]

            if categoria == "Chope":
                quantidade = rnd.randint(1, 8)
            elif produto[2] == "Pack":
                quantidade = rnd.randint(1, 12)
            else:
                quantidade = rnd.randint(1, 60)

            # desconto por volume
            if quantidade >= 40:
                desconto = round(rnd.uniform(0.08, 0.18), 2)
            elif quantidade >= 15:
                desconto = round(rnd.uniform(0.03, 0.10), 2)
            else:
                desconto = round(rnd.uniform(0.00, 0.05), 2)

            receita = round(quantidade * preco * (1 - desconto), 2)
            vendas.append(
                (
                    vid,
                    int(d.strftime("%Y%m%d")),
                    id_cliente,
                    id_produto,
                    id_canal,
                    quantidade,
                    preco,
                    desconto,
                    receita,
                )
            )

    # ----------------------------------------------------------------------
    # XLSX (5 abas)
    # ----------------------------------------------------------------------
    wb = Workbook()
    abas = [
        (
            "vendas",
            ["id_venda", "id_data", "id_cliente", "id_produto", "id_canal",
             "quantidade", "preco_unitario", "desconto_pct", "receita"],
            vendas,
        ),
        (
            "produtos",
            ["id_produto", "nome", "categoria", "embalagem", "preco_unitario"],
            [(i + 1, *p) for i, p in enumerate(PRODUTOS)],
        ),
        (
            "clientes",
            ["id_cliente", "nome", "cidade", "estado", "regiao", "segmento"],
            [(i + 1, *c) for i, c in enumerate(CLIENTES)],
        ),
        (
            "canais",
            ["id_canal", "nome"],
            [(i + 1, c) for i, c in enumerate(CANAIS)],
        ),
        (
            "calendario",
            ["id_data", "data", "ano", "mes", "nome_mes", "trimestre"],
            calendario,
        ),
    ]

    first = True
    for nome, cabecalho, linhas in abas:
        ws = wb.active if first else wb.create_sheet()
        first = False
        ws.title = nome
        ws.append(cabecalho)
        for linha in linhas:
            ws.append(list(linha))
        ws.freeze_panes = "A2"

        with (DATA / f"{nome}.csv").open("w", newline="", encoding="utf-8") as f:
            w = csv.writer(f)
            w.writerow(cabecalho)
            w.writerows(linhas)

    wb.save(DATA / "heineken_vendas.xlsx")

    # ----------------------------------------------------------------------
    # seed.sql
    # ----------------------------------------------------------------------
    def valores(linhas) -> str:
        return ",\n".join(
            "(" + ", ".join(
                "'" + str(v).replace("'", "''") + "'" if isinstance(v, str) else str(v)
                for v in linha
            ) + ")"
            for linha in linhas
        )

    partes = [
        "-- Dataset ficticio gerado por scripts/gerar_dados.py (seed 42).",
        "-- Carregue depois de sql/schema.sql.",
        "",
        "BEGIN TRANSACTION;",
        "",
        "DELETE FROM fato_vendas;",
        "DELETE FROM dim_data;",
        "DELETE FROM dim_produto;",
        "DELETE FROM dim_cliente;",
        "DELETE FROM dim_canal;",
        "",
        "INSERT INTO dim_produto (id_produto, nome, categoria, embalagem, preco_unitario) VALUES",
        valores([(i + 1, *p) for i, p in enumerate(PRODUTOS)]) + ";",
        "",
        "INSERT INTO dim_cliente (id_cliente, nome, cidade, estado, regiao, segmento) VALUES",
        valores([(i + 1, *c) for i, c in enumerate(CLIENTES)]) + ";",
        "",
        "INSERT INTO dim_canal (id_canal, nome) VALUES",
        valores([(i + 1, c) for i, c in enumerate(CANAIS)]) + ";",
        "",
        "INSERT INTO dim_data (id_data, data, ano, mes, nome_mes, trimestre) VALUES",
        valores(calendario) + ";",
        "",
        "INSERT INTO fato_vendas (id_venda, id_data, id_cliente, id_produto, id_canal,"
        " quantidade, preco_unitario, desconto_pct, receita) VALUES",
        valores(vendas) + ";",
        "",
        "COMMIT;",
        "",
    ]
    (SQL / "seed.sql").write_text("\n".join(partes), encoding="utf-8")

    print(f"OK: {len(vendas)} vendas, {len(calendario)} dias, {len(PRODUTOS)} produtos")
    print(f"XLSX: {DATA / 'heineken_vendas.xlsx'}")
    print(f"SEED: {SQL / 'seed.sql'}")


if __name__ == "__main__":
    main()
