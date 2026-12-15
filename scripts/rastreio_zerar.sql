-- ZERAR o modulo de Rastreio de Palete: apaga OPs, roteiros, paletes, fichas e
-- movimentos. Usado na virada de testes para producao.
--
-- O QUE FICA: operadores com as matriculas e papeis, setores com a cura e as
-- palavras-chave, clientes ja batizados e unidades. Isso e cadastro, nao dado
-- de producao, e refazer na mao so daria trabalho.
--
-- O QUE SAI: tudo que veio de XML ou do chao de fabrica.
--
-- Depois de rodar: rode as migrations de 21/09 (numero_op e cliente_produto) e
-- importe os XMLs de novo. As OPs entram com o numero certo, 19866 e 20418.
--
-- CUIDADO: nao rode isto depois que a fabrica estiver usando de verdade. Palete
-- e ficha que ja andaram no chao viram historico, e historico nao se apaga.

BEGIN;

DELETE FROM rast_alocacoes;
DELETE FROM rast_etiquetas;
DELETE FROM rast_palete_eventos;
DELETE FROM rast_paletes;
DELETE FROM rast_op_roteiro;
DELETE FROM rast_op_produtos;
DELETE FROM rast_ops;

COMMIT;

-- Confere: as tres primeiras tem que vir zeradas, e o cadastro tem que continuar.
SELECT (SELECT count(*) FROM rast_ops)        AS ops,
       (SELECT count(*) FROM rast_paletes)    AS paletes,
       (SELECT count(*) FROM rast_etiquetas)  AS etiquetas,
       (SELECT count(*) FROM rast_operadores) AS operadores_mantidos,
       (SELECT count(*) FROM rast_setores)    AS setores_mantidos;
