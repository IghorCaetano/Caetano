/* ---------------------------------------------------------------------
   1) PANORAMA GERAL
   Tamanho do problema: total de transações, quantas são fraude, taxa de
   fraude e o valor financeiro exposto nas transações fraudulentas.
   --------------------------------------------------------------------- */
SELECT
  COUNT(*)                                                   AS total_transacoes,
  SUM(fraude)                                                AS total_fraudes,
  ROUND(100.0 * AVG(fraude), 2)                              AS taxa_fraude_pct,
  ROUND(SUM(CASE WHEN fraude = 1 THEN valor_compra END), 2)  AS valor_exposto_fraude
FROM `unipdsaula-514200.CapstoneFraude.abt_fraude`;
-- resultado: 150000 | 7500 | 5.0% | R$547.271,12


/* ---------------------------------------------------------------------
   2) FRAUDE POR PAÍS E REGIÃO
   Segmenta a taxa de fraude por país, trazendo a região de dim_paises.
   LEFT JOIN (não INNER) para não perder silenciosamente as transações
   com pais = NULL — elas aparecem como seu próprio grupo no resultado.
   HAVING descarta países com menos de 1.000 transações, pra evitar taxa
   calculada em cima de amostra pequena demais pra ser confiável.
   perda_media_por_fraude usa SAFE_DIVIDE porque um país poderia, em
   tese, ter transações suficientes pra passar do HAVING mas zero
   fraudes, o que quebraria uma divisão normal por zero.
   --------------------------------------------------------------------- */
SELECT
  ab.pais,
  dp.regiao,
  COUNT(*)                                                   AS total_transacoes,
  SUM(fraude)                                                AS total_fraudes,
  ROUND(100.0 * AVG(fraude), 2)                              AS taxa_fraude_pct,
  ROUND(SUM(CASE WHEN fraude = 1 THEN valor_compra END), 2)  AS valor_exposto_fraude,
  ROUND(SAFE_DIVIDE(
          SUM(CASE WHEN fraude = 1 THEN valor_compra ELSE 0 END),
          SUM(fraude)
        ), 2)                                                AS perda_media_por_fraude
FROM `unipdsaula-514200.CapstoneFraude.abt_fraude` ab
LEFT JOIN `unipdsaula-514200.CapstoneFraude.dim_paises` dp ON ab.pais = dp.sigla_pais
GROUP BY ab.pais, dp.regiao
HAVING COUNT(*) >= 1000
ORDER BY total_transacoes DESC;
/* resultado:
   BR | América do Sul  | 111628 | 6162 | 5.52 | 424820.81 | 68.94
   AR | América do Sul  |  31964 | 1179 | 3.69 | 110264.58 | 93.52
   UY | América do Sul  |   2967 |   29 | 0.98 |   1364.72 | 47.06
   US | América do Norte|   2273 |   70 | 3.08 |   6775.67 | 96.80
*/


/* ---------------------------------------------------------------------
   3) RISCO CADASTRADO (dim_categorias) vs. TAXA OBSERVADA
   Confronta o nivel_risco_categoria pré-cadastrado em dim_categorias com
   a taxa de fraude observada de fato nos dados, pra ver se a classificação
   de risco já existente bate com a realidade.
   LEFT JOIN pelo mesmo motivo do item 2 (não perder categoria sem match).
   --------------------------------------------------------------------- */
SELECT
  dc.nivel_risco_categoria,
  COUNT(*)                         AS transacoes,
  ROUND(100.0 * AVG(ab.fraude), 2) AS taxa_fraude_pct
FROM `unipdsaula-514200.CapstoneFraude.abt_fraude` ab
LEFT JOIN `unipdsaula-514200.CapstoneFraude.dim_categorias` dc ON ab.categoria_produto = dc.id_categoria
GROUP BY dc.nivel_risco_categoria;
/* resultado:
   baixo | 49542 | 4.74
   médio | 47079 | 5.21
   alto  | 53379 | 5.06
*/


/* ---------------------------------------------------------------------
   4) FRAUDE POR FAIXA DE VALOR
   Faixas definidas a partir da distribuição real dos dados (dispersão
   analisada antes: ~90% dos casos até 200, cauda acima de 600
   insignificante), não em blocos arbitrários.
   taxa_fraude_pct   = risco dentro da própria faixa (fraudes/transações
                        da faixa) — "1 a cada quantas vendas é fraude aqui".
   pct_de_casos      = fatia que essa faixa representa do TOTAL de fraudes
                        do sistema (usa SUM(SUM(fraude)) OVER () como
                        denominador, pra somar o agregado de todas as
                        faixas sem precisar de subquery).
   valor_exposto /
   pct_do_valor      = impacto financeiro da faixa e sua fatia do total
                        exposto, pelo mesmo princípio de window function.
   --------------------------------------------------------------------- */
WITH base AS (
  SELECT
    CASE
      WHEN valor_compra < 75  THEN 'Ate 75'
      WHEN valor_compra < 150 THEN '76 a 150'
      WHEN valor_compra >= 150 THEN 'Acima de 150'
      ELSE 'NULO'
    END AS faixa_valor,
    fraude,
    valor_compra
  FROM `unipdsaula-514200.CapstoneFraude.abt_fraude`
)
SELECT
  faixa_valor,
  COUNT(*)                                                          AS transacoes,
  SUM(fraude)                                                       AS fraudes,
  ROUND(100.0 * AVG(fraude), 2)                                     AS taxa_fraude_pct,
  ROUND(100.0 * SUM(fraude) / SUM(SUM(fraude)) OVER (), 1)          AS pct_de_casos,
  ROUND(SUM(CASE WHEN fraude = 1 THEN valor_compra ELSE 0 END), 2)  AS valor_exposto,
  ROUND(100.0 * SUM(CASE WHEN fraude = 1 THEN valor_compra ELSE 0 END)
        / SUM(SUM(CASE WHEN fraude = 1 THEN valor_compra ELSE 0 END)) OVER (), 1) AS pct_do_valor
FROM base
GROUP BY faixa_valor
ORDER BY faixa_valor;
/* resultado:
   76 a 150     |   9870 |  627 |  6.35 |  8.4 |  65449.88 | 12.0
   Acima de 150 |   8066 |  883 | 10.95 | 11.8 | 339901.81 | 62.1
   Ate 75       | 132064 | 5990 |  4.54 | 79.9 | 141919.43 | 25.9

   Conclusão: a faixa "Acima de 150" concentra a maior taxa de risco
   proporcional (~1 em cada 9 vendas é fraude) e mais que o dobro do
   valor exposto da faixa "Ate 75" (62% do valor total), apesar de ter
   bem menos casos em número absoluto — prioridade de revisão deveria
   considerar esse trade-off entre volume de casos e R$ protegido.
*/


/* ---------------------------------------------------------------------
   5) EVOLUÇÃO TEMPORAL (ANO/MÊS)
   data_compra é TIMESTAMP (não DATE), por isso TIMESTAMP_TRUNC em vez de
   DATE_TRUNC. ano/mes são formatados como texto (FORMAT_TIMESTAMP) só
   pra leitura; o nome do mês sai em inglês porque o BigQuery não tem
   nomes de mês em português nativamente.
   GROUP BY/ORDER BY incluem o ano explicitamente — agrupar só pelo nome
   do mês juntaria o mesmo mês de anos diferentes num balde só (não é
   o caso aqui, mas seria um bug se a base tivesse mais de um ano).
   taxa_fraude_pct / pct_de_casos / valor_exposto seguem o mesmo padrão
   dos itens anteriores (risco dentro do grupo vs. fatia do total).
   --------------------------------------------------------------------- */
SELECT
  FORMAT_TIMESTAMP('%Y', data_compra) AS ano,
  FORMAT_TIMESTAMP('%B', data_compra) AS mes,
  COUNT(*)                                                   AS transacoes,
  SUM(fraude)                                                AS fraudes,
  ROUND(100.0 * AVG(fraude), 2)                              AS taxa_fraude_pct,
  ROUND(100.0 * SUM(fraude) / SUM(SUM(fraude)) OVER (), 1)   AS pct_de_casos,
  ROUND(SUM(CASE WHEN fraude = 1 THEN valor_compra END), 2)  AS valor_exposto
FROM `unipdsaula-514200.CapstoneFraude.abt_fraude`
GROUP BY ano, mes, EXTRACT(MONTH FROM data_compra)
ORDER BY ano, EXTRACT(MONTH FROM data_compra);
/* resultado:
   2020 | March | 76961 | 3877 | 5.04 | 51.7 | 282179.80
   2020 | April | 73039 | 3623 | 4.96 | 48.3 | 265091.32

   Conferência: 76961+73039 = 150000 transações, 3877+3623 = 7500
   fraudes, 282179.80+265091.32 = 547271.12 de valor exposto — bate
   exatamente com o panorama geral (item 1).

   Conclusão: os totais de abril são menores, mas os meses estão
   incompletos: março tem 24 dias (8 a 31) e abril tem 21 (1 a 21).
   Por dia, as transações subiram (de 3207 pra 3478) e as fraudes
   também (de 162 pra 173). Não há informação sobre os dias ausentes.
   A taxa de fraude caiu de 5.04% pra 4.96%, abaixo do limiar de 5%
   usado como referência. Porém, a base cobre apenas
   esses dois meses — não é viável extrair tendência ou sazonalidade
   de uma série temporal com só 2 pontos; o correto é reportar isso
   como uma comparação pontual entre os dois meses disponíveis, não
   como uma "evolução" no sentido de tendência.
*/


/* ---------------------------------------------------------------------
   6) ENTREGA DE DOCUMENTOS (entrega_doc_1/2/3) vs. FRAUDE
   As 3 colunas vinham em formatos diferentes (entrega_doc_1 é INT64
   0/1; entrega_doc_2 é BOOL com NULL; entrega_doc_3 é BOOL sem NULL).
   Padronizadas pra BOOL: CAST em entrega_doc_1, COALESCE(..., false)
   em entrega_doc_2 (decisão: NULL = não há confirmação de entrega,
   então conta como não entregue).
   Cuidado que já foi corrigido aqui: agrupar pela coluna ORIGINAL de
   entrega_doc_2 (com NULL) em vez do valor já tratado (via COALESCE)
   gerava linhas "duplicadas" no resultado — mesma combinação aparente,
   contagens diferentes, porque NULL e FALSE viravam grupos distintos
   antes do COALESCE mas pareciam iguais depois. Corrigido agrupando
   pelos apelidos já tratados (entrega1, entrega2), não pelas colunas
   originais.
   taxa_fraude_pct por AVG(fraude), igual ao item 3 (sem separar
   fraude/não-fraude em linhas diferentes).
   HAVING COUNT(*) >= 1000 — mesmo critério de piso de volume do item 2,
   pra não confiar em taxa calculada em cima de combinações com poucas
   dezenas de transações.
   --------------------------------------------------------------------- */
SELECT
  CAST(entrega_doc_1 AS BOOL)      AS entrega1,
  COALESCE(entrega_doc_2, false)   AS entrega2,
  entrega_doc_3,
  COUNT(*)                         AS transacoes,
  ROUND(100.0 * AVG(fraude), 2)    AS taxa_fraude_pct
FROM `unipdsaula-514200.CapstoneFraude.abt_fraude`
GROUP BY entrega1, entrega2, entrega_doc_3
HAVING COUNT(*) >= 1000
ORDER BY entrega1, entrega2, entrega_doc_3;
/* resultado:
   false | false | false |  14422 | 16.23
   true  | false | false |  44512 |  4.79
   true  | false | true  |  66795 |  2.18
   true  | true  | false |   7921 |  7.63
   true  | true  | true  |  16125 |  5.85

   (as combinações com entrega2 ou entrega_doc_3 = true e entrega1 =
   false ficaram abaixo de 1.000 transações e foram descartadas pelo
   HAVING — volume baixo demais pra confiar na taxa.)

   Conclusão: a maior taxa de fraude ocorre quando nenhum documento é
   entregue (16.23%, mais de 3x a taxa geral de 5%). Mas o fator que
   mais chama atenção não é a quantidade de documentos — é
   especificamente o entrega_doc_2: comparando pares de linhas com os
   mesmos entrega1/entrega_doc_3, a taxa sempre sobe quando entrega2
   passa de false pra true (4.79%→7.63% e 2.18%→5.85%). Ou seja,
   entregar esse documento específico está associado a MAIS risco, não
   menos — contraintuitivo, e por isso vale destacar pra liderança de
   risco investigar o que é esse documento 2 e por que ele se comporta
   assim, em vez de assumir que "mais documento entregue = mais seguro".
*/


/* ---------------------------------------------------------------------
   7) AVALIAÇÃO DO MODELO EXISTENTE (score_fraude_modelo) VIA DECIS
   NTILE(10) OVER (ORDER BY score_fraude_modelo) divide as 150.000
   transações em 10 grupos de tamanho igual (15.000 cada, já que
   150.000/10 é exato), ordenados pelo score — decil 1 = scores mais
   baixos, decil 10 = scores mais altos. O NTILE usa só o score pra
   decidir o decil; a coluna fraude vai junto no CTE apenas pra poder
   calcular a taxa de fraude de cada decil na query de fora (ela não
   influencia a divisão em si).
   --------------------------------------------------------------------- */
WITH faixas AS (
SELECT
    fraude,
    NTILE(10) OVER (ORDER BY score_fraude_modelo) AS decil
FROM `unipdsaula-514200.CapstoneFraude.abt_fraude`
)

SELECT
    decil,
    ROUND(100.0*AVG(fraude), 2) AS fraude_pct
FROM faixas
GROUP BY decil
ORDER BY decil;
/* resultado:
   decil  1 |  2.78
   decil  2 |  4.65
   decil  3 |  3.26
   decil  4 |  0.30
   decil  5 |  0.62
   decil  6 |  1.29
   decil  7 |  1.95
   decil  8 |  5.23
   decil  9 |  8.51
   decil 10 | 21.41

   (taxa de fraude geral da base, pro contexto: 5.0% — item 1)

   Conclusão: o modelo separa bem o topo (decis 8, 9 e 10 sobem de
   forma consistente: o 8 fica pouco acima da média geral, e o 9 e o
   10, muito acima) e apresenta
   resultados não monotônicos no meio (decis 1 a 7 não seguem um
   crescimento esperado — o decil 1, por exemplo, tem taxa maior que
   os decis 4 a 7).
*/
