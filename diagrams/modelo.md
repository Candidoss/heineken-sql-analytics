# Modelo de dados — Heineken Analytics

Modelo **estrela** (star schema): uma tabela fato central e quatro dimensões.

## Tabela fato

### `fato_vendas`
Granularidade: **uma linha por item de pedido** (produto vendido para um cliente, em um dia, por um canal).

| Coluna | Tipo | Regra |
|---|---|---|
| `id_venda` | INTEGER PK | surrogate key |
| `id_data` | INTEGER FK → `dim_data` | YYYYMMDD |
| `id_cliente` | INTEGER FK → `dim_cliente` | |
| `id_produto` | INTEGER FK → `dim_produto` | |
| `id_canal` | INTEGER FK → `dim_canal` | |
| `quantidade` | INTEGER | > 0 |
| `preco_unitario` | REAL | > 0 (snapshot do preço na venda) |
| `desconto_pct` | REAL | 0 a 1 |
| `receita` | REAL | `quantidade * preco_unitario * (1 - desconto_pct)` |

## Dimensões

- **`dim_produto`** — nome, categoria (Chope / Cerveja Pilsen / Sem Álcool), embalagem, preço de lista.
- **`dim_cliente`** — ponto de venda ou distribuidor: cidade, estado (UF), região, segmento.
- **`dim_canal`** — Varejo, Atacado, Bar/Restaurante, E-commerce, Eventos.
- **`dim_data`** — calendário: data ISO, ano, mês, nome do mês, trimestre.
  Permite agrupar sem funções de data do banco e mantém o mesmo SQL em qualquer SGBD.

## Decisões de modelagem

1. **`receita` é persistida**, não só calculada, para consultas rápidas e para congelar o
   preço praticado na venda (o preço de lista pode mudar depois).
2. **`preco_unitario` na fato** é um snapshot; `dim_produto.preco_unitario` é o preço atual de tabela.
3. **Índices nas FKs** da fato para acelerar os joins e agregações.
4. **`CHECK` constraints** garantem quantidade/preço positivos e desconto entre 0 e 1.
5. **`dim_data`** é pré-preenchida (699 dias), evitando "buracos" em séries temporais.

## Relacionamentos

```
dim_data    (1) ──── (N) fato_vendas
dim_produto (1) ──── (N) fato_vendas
dim_cliente (1) ──── (N) fato_vendas
dim_canal   (1) ──── (N) fato_vendas
```

## Views de apoio

- **`vw_receita_mensal`** — receita, volume, pedidos e ticket médio por ano/mês.
- **`vw_resumo_produto`** — volume, receita e desconto médio por produto.
