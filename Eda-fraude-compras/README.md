# Capstone de Fraudes

[Uma frase curta descrevendo o projeto: análise exploratória de compras e fraudes.]

## O problema

[Que problema esse projeto tenta resolver? Ex.: entender onde e como as fraudes se concentram na base de compras.]

## Os dados

- `compras_marco.xlsx` — [descrição: período, nº de linhas, origem]
- `compras_abril.csv` — [descrição]
- `documentos.json` — [descrição]

Colunas principais: [preencher conforme a limpeza avançar — ex.: data, hora, dia da semana, valor, país, produto, documento entregue, marcação de fraude, scores do modelo...]

> Os arquivos de dados não estão neste repositório (veja `.gitignore`). Para rodar o projeto, coloque os arquivos originais em `1.data/raw/`.

## Etapas (notebooks)

| # | Notebook | O que faz |
|---|----------|-----------|
| 1 | `2.notebooks/1_carregamento.ipynb` | [carregar e unificar as três bases] |
| 2 | `2.notebooks/2_limpeza.ipynb` | [inconsistências, nulos, formatação] |
| 3 | `2.notebooks/3_analise_univariada.ipynb` | [histogramas, box plot, barras] |
| 4 | `2.notebooks/4_analise_bivariada.ipynb` | [groupby, pivot table, correlação] |

*(ajuste os nomes/quantidade de notebooks conforme o que você for criando)*

## Principais descobertas

[Preencher ao final, com números — "X% vs Y%", não "fraude é mais comum em tal situação". Vale puxar aqui os gráficos mais importantes de `3.reports/figures/`.]

## Como rodar

Este projeto usa [uv](https://docs.astral.sh/uv/) para gerenciar o ambiente.

```bash
# clonar o repositório
git clone <url-do-seu-repo>
cd capstone-fraude

# instalar as dependências na versão exata usada no projeto
uv sync

# abrir os notebooks (VS Code: selecionar o kernel do .venv criado pelo uv)
```

## Limitações e próximos passos

[O que ficou de fora, o que daria pra aprofundar depois.]
