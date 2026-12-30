# ==============================================================================
# Regras da versão anterior (01_tratamento.R), inclusive com os erros dela.
#
# Só servem aos testes: com estas regras, o cálculo novo tem de repetir exatamente os
# resultados antigos. É a prova de que a reorganização, sozinha, não mudou nenhum número.
# ==============================================================================

# Anos de estudo em 1980 como o script antigo contava: a série em curso valia como concluída
.estudo_1980_anterior <- local({
  s <- "CASE WHEN V520 BETWEEN '1' AND '8' THEN V520::int ELSE 0 END"
  u <- "CASE WHEN V523 BETWEEN '1' AND '8' THEN V523::int ELSE 0 END"
  gsub('#s', s, gsub('#u', u, "(CASE
    WHEN V521 = '1' THEN least(#s, 4) WHEN V521 = '2' THEN least(4 + #s, 8) WHEN V521 = '3' THEN least(#s, 8)
    WHEN V521 IN ('4', '5') THEN least(8 + #s, 11) WHEN V521 IN ('6', '7') THEN 8 WHEN V521 = '8' THEN least(11 + #s, 15)
    WHEN V522 = '1' THEN 0 WHEN V522 = '2' THEN 1 WHEN V522 IN ('3', '5') THEN 8 WHEN V522 IN ('4', '6', '7') THEN 11 WHEN V522 = '8' THEN 15
    WHEN V524 IS NULL OR V524 IN ('0', '9') THEN 0 WHEN V524 = '1' THEN 1
    WHEN V524 = '2' THEN least(#u, 4) WHEN V524 = '3' THEN least(4 + #u, 8) WHEN V524 = '4' THEN least(#u, 8)
    WHEN V524 IN ('5', '6') THEN least(8 + #u, 11) WHEN V524 = '7' THEN least(11 + #u, 15) WHEN V524 = '8' THEN 15 END)"))
}) |> gsub(pattern = '(least\\(|\\+ )(CASE WHEN V52[03][^#]*?END)', replacement = '\\1(\\2)', perl = TRUE)

# O que era diferente: conceitos trocados no dicionário e regras trocadas no cálculo
anterior <- function(ano) {
  dic <- dicionario(ano)
  trocar <- function(x, novos) { x[names(novos)] <- novos; x }

  bens <- list(
    '1980' = c(d32a = "(coalesce(V218 <> '1', true) AND coalesce(V220 NOT IN ('1','3','5'), true)) OR coalesce(V214 <> '1', true)
                       OR coalesce(V219 <> '1', true) OR coalesce(V216 <> '1', true)"),
    '1991' = c(d32a = "(coalesce(V0220 <> '1', true) AND coalesce(V0223 <> '1', true) AND coalesce(V0224 NOT IN ('1','2','3'), true))
                       OR coalesce(V0226 <> '1', true) OR coalesce(V0222 NOT IN ('1','2'), true) OR coalesce(V0217 NOT IN ('1','2'), true)"),
    '2000' = c(d32a = "(coalesce(V0214 <> '1', true) AND coalesce(V0221 = 0, true)) OR coalesce(V0217 <> '1', true)
                       OR coalesce(V0215 <> '1', true) OR (coalesce(V0219 <> '1', true) AND coalesce(V0220 <> '1', true))"),
    '2010' = c(d32a = "(coalesce(V0213 <> '1', true) AND coalesce(V0214 <> '1', true)) OR coalesce(V0215 <> '1', true)
                       OR coalesce(V0216 <> '1', true) OR (coalesce(V0217 <> '1', true) AND coalesce(V0218 <> '1', true))"))

  dic$dom <- c(dic$dom, bens[[as.character(ano)]])
  if (ano == 2010) dic$dom <- trocar(dic$dom, c(
    precario = "V0202 > '3' OR V0202 IS NULL",
    agua = "CASE WHEN V0208 = '01' THEN 1 WHEN V0208 IN ('02', '03') THEN 2 ELSE 4 END"))   # sem poço em aldeia (09, 10)
  if (ano == 2000) dic$dom <- trocar(dic$dom, c(banheiro_exclusivo = "V0210 = '1' OR (V0210 IS NULL AND V0209 IS NOT NULL)"))

  dic$pes <- switch(as.character(ano),
    '1980' = trocar(dic$pes, c(
      idade = 'V606', baixa_escolaridade = .abaixo_do_minimo(.estudo_1980_anterior, 'V606'),
      atrasado = sprintf("NOT (V606 - %s < 9 AND V524 NOT IN ('1', '9') AND V522 NOT IN ('2', '9'))", .estudo_1980_anterior),
      protegido = "coalesce(V534 IN ('2', '4', '6'), false) OR coalesce(V529 = '3', false)",
      sem_trabalho = "coalesce(V528 NOT IN ('1','5'), true) OR coalesce(V533 IN ('0','1','2','5','8','9'), true)")),
    '1991' = trocar(dic$pes, c(
      posicao = "CASE WHEN V0302 = 1 THEN 'responsavel' WHEN V0302 = 2 THEN 'conjuge' WHEN V0302 = 3 THEN 'filho' ELSE 'outro' END",
      atrasado = 'NOT (V3072 - V3241 < 9 AND V3241 NOT IN (20, 30))',
      baixa_escolaridade = paste('V3241 IN (20, 30) OR', .abaixo_do_minimo('V3241', 'V3072')),
      sem_trabalho = 'coalesce(V0345 NOT IN (1,2), true) OR coalesce(V0349 IN (1,3,5,9,11), true)',
      protegido = 'CASE WHEN V0353 = 2 OR V0353 IS NULL OR V0359 IS NULL THEN NULL ELSE V0359 IN (1,2,3) OR V0353 = 1 END')),
    '2000' = trocar(dic$pes, c(
      sem_trabalho = '(V0439 <> 1 AND V0440 <> 1) OR ((V0447 IN (2,4,6,8,9) OR V0447 IS NULL) AND V0448 <> 1)',
      sem_remuneracao = 'false',
      atrasado = 'NOT (V4752 - V4300 < 9 AND V4300 NOT IN (20, 30))',
      baixa_escolaridade = paste('V4300 IN (20, 30) OR', .abaixo_do_minimo('V4300', 'V4752')),
      protegido = 'CASE WHEN V0450 = 1 OR V0456 = 1 OR V4573 > 0 OR V4593 > 0 OR V4603 > 0 THEN true
                   WHEN coalesce(V0450, V0456, V4573, V4593, V4603) IS NULL THEN NULL ELSE false END')),
    '2010' = trocar(dic$pes, c(
      atrasado = 'NOT coalesce(V6036 < 15 AND V6036 - V0630::int < 9, false)',
      baixa_escolaridade = "CASE WHEN V6036 >= 60 THEN false ELSE coalesce(V6400 < '2', false) END",
      sem_trabalho = "(V0641 <> '1' AND V0642 <> '1') OR V0648 IN ('4','5','7') OR V0648 IS NULL",
      protegido = "CASE WHEN V0650 < '3' OR V0656 = '1' OR V0657 = '1' OR V0658 = '1' THEN true
                   WHEN V0650 IS NULL AND coalesce(V0656, '9') = '9' AND coalesce(V0657, '9') = '9' AND coalesce(V0658, '9') = '9'
                   THEN NULL ELSE false END")))

  # Pensionistas e empregados domésticos contavam na renda por pessoa
  dic$pes[['posicao']] <- gsub("'externo'", "'outro'", dic$pes[['posicao']], fixed = TRUE)
  if (ano == 1980) dic$dom[['renda_domicilio']] <- 'V002'

  # Fatores escritos à mão no script antigo, para a linha de R$ 418,92
  fator <- c('1980' = 4370.12 / 0.0000000121913 / 2.75e12, '1991' = 4370.12 / 0.1709 / 2.75e6,
             '2000' = 4370.12 / 1662.11, '2010' = 4370.12 / 3112.29)[[as.character(ano)]]

  domicilio <- trocar(regras_domicilio(poco_canalizado = ano <= 1991), c(
    d22 = 'NOT coalesce(esgoto <= CASE WHEN urbano = 1 THEN 2 ELSE 3 END AND banheiro_exclusivo, false)',
    d31 = sprintf('rpc * %.17g < 418.92', fator),
    d32 = 'd32a'))
  moradores <- trocar(REGRAS_MORADORES, c(
    d42 = 'coalesce(max(CASE WHEN idade BETWEEN 6 AND 17 THEN coalesce(atrasado, true)::int END), 0)',
    d43 = 'coalesce(max(CASE WHEN idade >= 20 THEN coalesce(baixa_escolaridade, false)::int END), 0)',
    d51 = 'coalesce(max(CASE WHEN idade BETWEEN 15 AND 65 THEN coalesce(sem_trabalho, false)::int END), 0)'))
  list(dic = dic, domicilio = domicilio, moradores = moradores)
}
