# Diagnóstico de Churn

## 📌 Visão geral

Este projeto analisa o perfil dos usuários que deixam de utilizar a plataforma de assinaturas e os motivos da saída.

📄 [Apresentação](./reports/figures/Apresentacao_Diagnostico_Churn_Onboarding.pptx)

📄 [Notebook](./notebooks/Estatistica%20I.ipynb)

## 💼 Entendimento do negócio

**Resultados da análise:**
- Confirmamos o NPS como sinalizador precoce robusto de insatisfação.
- Segmentamos os assinantes em 5 grupos estratégicos para orientar réguas de relacionamento.

**Principais indicadores:**
- Causas de churn (Pareto)
- NPS como farol

## 📊 Preparação dos dados

Analisamos as taxas de churn dos clientes, onde elas são mais altas e quais são os motivos.

_Consideração importante:_ os dados são anônimos para proteger a privacidade dos usuários.

_Etapas do pré-processamento:_
1. Padronização das categorias de plano e canal de aquisição
2. Tratamento de valores ausentes e inválidos (região preenchida com `?`)
3. Remoção de idades e datas inconsistentes
4. Correção de valores mensais com erro de escala

## 🤖 Métodos utilizados

Segmentação RFM da base ativa, cohort por safra, Pareto dos motivos de cancelamento e funil de conversão.

## 📈 Insights e conclusões

- **Funil:** identificamos o maior gargalo na etapa `assinou_plano`, em que perdemos 60,49% dos usuários que assistem à primeira aula.
- **Causas de churn (Pareto):** preço, falta de conteúdo novo e problemas técnicos explicam 75,45% dos cancelamentos.

## 📜 Estrutura do projeto

```
├── README.md
├── notebooks
│   └── Estatistica I.ipynb
└── reports
    └── figures
        └── Apresentacao_Diagnostico_Churn_Onboarding.pptx
```
