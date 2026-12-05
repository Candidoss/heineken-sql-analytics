# Heineken Analytics — Análise de Vendas com SQL

Projeto de portfólio do bootcamp **DIO — Coding The Future Heineken: IA para Análise de Dados**.
Modelo estrela em SQL, dataset fictício em Excel + CSV e um conjunto de consultas analíticas
que respondem perguntas de negócio (receita, canais, produtos, regiões, descontos e crescimento).

> **Dados 100% fictícios**, gerados com seed fixa (`scripts/gerar_dados.py`) para fins de estudo.
> Não representam resultados reais da Heineken.

---

## Objetivo

Simular a base de vendas de uma distribuidora de bebidas e responder, com SQL:

- Qual é a receita, o volume e o ticket médio?
- Quais produtos, canais e regiões puxam o resultado?
- O desconto ajuda ou canibaliza a receita?
- Qual o crescimento ano a ano e a sazonalidade?

---

## Modelo de dados

Modelo estrela: 4 dimensões + 1 tabela fato.

```mermaid
erDiagram
    dim_data ||--o{ fato_vendas : data
    dim_produto ||--o{ fato_vendas : produto
    dim_cliente ||--o{ fato_vendas : cliente
    dim_canal ||--o{ fato_vendas : canal

    dim_data {
        INTEGER id_data PK
        TEXT data
        INTEGER ano
        INTEGER mes
        TEXT nome_mes
        INTEGER trimestre
    }
    dim_produto {
        INTEGER id_produto PK
        TEXT nome
        TEXT categoria
        TEXT embalagem
        REAL preco_unitario
    }
    dim_cliente {
        INTEGER id_cliente PK
        TEXT nome
        TEXT cidade
        TEXT estado
        TEXT regiao
        TEXT segmento
    }
    dim_canal {
        INTEGER id_canal PK
        TEXT nome
    }
    fato_vendas {
        INTEGER id_venda PK
        INTEGER id_data FK
        INTEGER id_cliente FK
        INTEGER id_produto FK
        INTEGER id_canal FK
        INTEGER quantidade
        REAL preco_unitario
        REAL desconto_pct
        REAL receita
    }
```

Detalhes em [`diagrams/modelo.md`](diagrams/modelo.md).

---

## Estrutura do repositório

```
heineken-sql-analytics/
├── data/
│   ├── heineken_vendas.xlsx   # 5 abas: vendas, produtos, clientes, canais, calendario
│   └── *.csv                  # mesmas abas em CSV
├── sql/
│   ├── schema.sql             # DDL (PK, FK, checks, índices)
│   ├── seed.sql               # carga do dataset (gerado)
│   ├── views.sql              # views de apoio
│   └── queries.sql            # 12 consultas analíticas comentadas
├── db/
│   └── heineken.db            # SQLite pronto (gerado)
├── diagrams/
│   └── modelo.md              # descrição do modelo estrela
├── scripts/
│   ├── gerar_dados.py         # gera XLSX/CSV/seed
│   └── validar.sh             # reconstrói o banco e valida
├── RESUMO.txt
└── README.md
```

---

## Como executar

Pré-requisitos: `sqlite3` e `uv` (ou Python 3 com `openpyxl`).

```bash
# 1. dependências (só para regenerar o Excel)
uv venv .venv && uv pip install --python .venv/bin/python openpyxl

# 2. reconstruir o banco e validar
./scripts/validar.sh

# 3. rodar as consultas
sqlite3 -header -column db/heineken.db < sql/queries.sql
```

Sem regenerar nada, o banco já versionado (`db/heineken.db`) roda direto no passo 3.

---

## Resultados principais

Base: **2.732 vendas**, **699 dias** (jan/2025 a nov/2026), 8 produtos, 16 clientes, 5 canais.

| Indicador | Valor |
|---|---|
| Receita total | R$ 1.405.268,11 |
| Volume total | 55.931 unidades |
| Pedidos | 2.732 |
| Ticket médio | R$ 514,37 |

**Receita por canal**

| Canal | Receita | Participação |
|---|---:|---:|
| Varejo | R$ 619.831,35 | 44,11% |
| Atacado | R$ 306.497,75 | 21,81% |
| Bar/Restaurante | R$ 208.783,31 | 14,86% |
| E-commerce | R$ 143.184,39 | 10,19% |
| Eventos | R$ 126.971,31 | 9,04% |

**Top 5 produtos por receita**

| Produto | Receita |
|---|---:|
| Heineken Chope 50L | R$ 1.083.219,94 |
| Heineken Lager 600ml | R$ 90.862,73 |
| Heineken Pack 6x330ml | R$ 55.779,59 |
| Heineken 0.0 Long Neck 330ml | R$ 42.889,24 |
| Heineken Lager 330ml | R$ 39.278,00 |

---

## Insights

1. **Chope 50L concentra 77,1% da receita** com apenas 3,2 mil unidades — produto de alto valor
   unitário; qualquer ruptura nele derruba o resultado.
2. **Varejo + Atacado = 65,9% da receita.** E-commerce tem o maior ticket médio (R$ 594,13),
   mas ainda só 10,2% da receita: espaço para crescer.
3. **Sudeste (SP) lidera com R$ 377.270,04** (26,8% do total); Sul vem em seguida com PR + RS + SC.
4. **Sazonalidade clara:** dez/2025 (R$ 78.198,33), nov/2025 e out/2026 são os picos;
   jun–ago são os vales (inverno).
5. **Descontos ≥ 10% não se pagam:** a faixa 0–5% gera 79,3% da receita com ticket médio de
   R$ 697,58, enquanto pedidos com desconto acima de 15% têm receita média de R$ 223,29.
6. **Crescimento jan–nov: +3,48%** (R$ 652.172,40 → R$ 674.897,38). Pilsen cresce +7,56%,
   Chope +3,01% e Sem Álcool recua −1,03%.

---

## Stack

`SQL (SQLite)` · `Excel/CSV` · `Python (openpyxl, apenas para gerar o dataset)` · `Bash`

## Autor

Candidoss — bootcamp DIO *Coding The Future Heineken: IA para Análise de Dados*.
