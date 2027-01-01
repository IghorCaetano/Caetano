# Diagnóstico de Fraude em Transações — Case SQL (Pós-graduação em Ciência de Dados)

Case prático da pós-graduação em Ciência de Dados, resolvido inteiramente em SQL (Google BigQuery). A partir de uma base fictícia de 150 mil transações de pagamento, o objetivo foi (1) construir uma tabela analítica única a partir de 4 fontes de dados e (2) investigar, de forma aberta, onde a fraude se concentra e se o modelo de score já existente consegue identificá-la.

## Dados

A base original é composta por 6 tabelas (diagrama completo em [`Assets/diagrama_er.png`](./Assets/diagrama_er.png)):

- **transacoes** — grão da análise: 1 linha por transação (valor, data, país, produto, documentos entregues, canal de venda, flag de teste).
- **scores_comportamentais**, **scores_financeiros**, **scores_modelo** — 1:1 com `transacoes`, cada uma com um subconjunto dos 10 scores do case, mais o score do modelo de fraude (`score_fraude_modelo`) e o rótulo real (`fraude`).
- **dim_paises** e **dim_categorias** — dimensões de apoio (região do país, nível de risco pré-cadastrado por categoria de produto).

Volume original: 150.200 transações, das quais 200 são linhas de teste (`is_teste = 1`), removidas antes da análise.

## Metodologia

### Parte 1 — Construção da ABT

- [`01_validacao_tabelas.sql`](./SQL/01_validacao_tabelas.sql): validação prévia — confirma relação 1:1 entre `transacoes` e as 3 tabelas de score (via `COUNT` vs. `COUNT DISTINCT`) e testa integridade referencial de `pais` contra `dim_paises`, identificando valores nulos antes de decidir o tipo de `JOIN`.
- [`02_construcao_abt.sql`](./SQL/02_construcao_abt.sql): une as 4 tabelas no grão de transação, remove as 200 linhas de teste e materializa `abt_fraude` com as 20 colunas-alvo do case. Critério de aceite validado: 150.000 linhas × 20 colunas.

### Parte 2 — Análise exploratória (método livre)

Sem um alvo fixo de antemão — a investigação segue 4 perguntas-guia do próprio enunciado do case: qual o tamanho do problema, onde ele se concentra, se o que já existe (modelo e classificação de risco) funciona, e o que fazer a partir disso. Os 7 itens estão documentados, com query e conclusão, em [`03_queries_analiticas.sql`](./SQL/03_queries_analiticas.sql).

## Principais achados

1. **Tamanho do problema** — 150.000 transações, 5% de fraude (7.500 casos), R$ 547 mil expostos.
2. **País e região** — Brasil concentra 74% do volume e também lidera em taxa de fraude (5,52%).
3. **Risco cadastrado vs. realidade** — a classificação de risco pré-cadastrada (baixo/médio/alto) praticamente não discrimina: todas as faixas ficam entre 4,74% e 5,21%.
4. **Faixa de valor** — transações acima de R$150 são minoria em volume, mas concentram 62% de todo o valor exposto à fraude.
5. **Evolução temporal** — pequena redução de março para abril/2020, mas a base cobre só 2 meses — dado insuficiente para falar em tendência.
6. **Entrega de documentos** — ausência total de documentos eleva o risco a mais de 3x a média; de forma contraintuitiva, entregar especificamente o documento 2 está associado a mais fraude, não menos.
7. **Avaliação do modelo (`score_fraude_modelo`)** — via decis: o modelo discrimina bem apenas na cauda mais alta de risco (decis 8 a 10); do decil 1 ao 7 o comportamento não é monotônico.

## Recomendação

Priorizar a revisão das transações acima de R$ 150, pelo impacto direto no caixa. Elas são 5,4% do volume e concentram 62% do valor exposto. Limite: cobrem 12% dos casos de fraude, então as de valor menor precisam de uma segunda etapa.

## Apresentação

Os achados da Parte 2 também estão resumidos em formato de slides, em português e inglês:

- [`Diagnostico_Fraude_PT.pptx`](./Reports/Diagnostico_Fraude_PT.pptx)
- [`Fraud_Diagnosis_EN.pptx`](./Reports/Fraud_Diagnosis_EN.pptx)
