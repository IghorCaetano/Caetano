-- Construção da tabela de modelagem (abt_fraude): junta as 4 tabelas no grão de
-- transação (relação 1:1, validada antes via COUNT/DISTINCT), remove as 200
-- transações de teste (is_teste = 1) e seleciona apenas as 20 colunas do alvo,
-- na ordem especificada no enunciado do case.

CREATE OR REPLACE TABLE `unipdsaula-514200.CapstoneFraude.abt_fraude` AS (
  SELECT
    score_1,
    score_2,
    score_3,
    score_4,
    score_5,
    score_6,
    pais,
    score_7,
    produto,
    categoria_produto,
    score_8,
    score_9,
    score_10,
    entrega_doc_1,
    entrega_doc_2,
    entrega_doc_3,
    data_compra,
    valor_compra,
    score_fraude_modelo,
    fraude
  FROM `unipdsaula-514200.CapstoneFraude.transacoes` t
  INNER JOIN `unipdsaula-514200.CapstoneFraude.scores_comportamentais` sc ON t.id_transacao = sc.id_transacao
  INNER JOIN `unipdsaula-514200.CapstoneFraude.scores_financeiros` sf ON t.id_transacao = sf.id_transacao
  INNER JOIN `unipdsaula-514200.CapstoneFraude.scores_modelo` sm ON t.id_transacao = sm.id_transacao
  WHERE is_teste = 0
);

-----------------------------------------------------------------------------------------------------------------------

-- Critério de aceite: 150.000 linhas x 20 colunas.
SELECT COUNT(*) FROM `unipdsaula-514200.CapstoneFraude.abt_fraude`;
-- resultado esperado: 150000

SELECT * FROM `unipdsaula-514200.CapstoneFraude.abt_fraude` LIMIT 1;
-- conferir visualmente as 20 colunas, na ordem do enunciado
