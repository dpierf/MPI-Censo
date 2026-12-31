# ==============================================================================
# Efeito de cada mudança e sensibilidade da regra de bens
#
# Parte dos resultados antigos (data/04_output/mpi.parquet) e troca um indicador por vez
# pelo novo, na ordem abaixo, até chegar ao índice atual. Grava em output/00_revisao.
#   Rscript tests/02_efeito_das_mudancas.R [ano]   e, no fim,   ... juntar
# ==============================================================================

source('R/carregar.R', encoding = 'UTF-8')
ANOS <- ANOS[ANOS <= 2010]   # a versão anterior não tinha 2022

ETAPAS <- c('Atraso escolar: mais de 2 anos' = 'd42', 'Proteção: contribuição, aposentadoria ou pensão' = 'd52',
            'Escolaridade: ninguém atingiu' = 'd43', 'Emprego: igual ao MPI-PNAD' = 'd51',
            'Moradia: taipa revestida'      = 'd11', 'Renda: linha 2012-2019 e divisão por pessoa' = 'd31',
            'Bens: no máximo um de quatro'  = 'd32', 'Água: poço canalizado'      = 'd21',
            'Saneamento: Quadro 3'          = 'd22')

efeito <- function(con, ano) {
  usar <- names(PESOS)                      # d12, d13, d23 e d41 não mudaram
  pontos <- function(novos) {
    partes <- vapply(usar, function(i) {
      if (i == 'd32' && !'d32' %in% novos) return('1.5 * v.d32 + 0.5 * v.d33')
      sprintf('%g * %s.%s', PESOS[[i]], if (i %in% novos) 'n' else 'v', i)
    }, '')
    paste(partes, collapse = ' + ')
  }
  privado <- function(i) sprintf('100 * sum(n.peso * %s) / sum(n.peso)', i)
  h <- function(novos, corte) sprintf('100 * sum(n.peso * (%s >= %g)::int) / sum(n.peso)', pontos(novos), corte)

  novos <- character(0); campos <- c(h(novos, 6.75), h(novos, 9), 'NULL', 'NULL')
  for (e in ETAPAS) { novos <- c(novos, e); campos <- c(campos, h(novos, 6.75), h(novos, 9), privado(paste0('v.', e)), privado(paste0('n.', e))) }
  r <- DBI::dbGetQuery(con, sprintf(
    "SELECT %s FROM '%s' n JOIN (SELECT try_cast(V0300 AS DOUBLE)::BIGINT AS id, d11, d12, d13, d21, d22, d23, d31, d32, d33, d41, d42, d43, d51, d52, score
       FROM 'data/04_output/mpi.parquet' WHERE ano = '%d') v ON n.V0300 = v.id WHERE v.score IS NOT NULL AND n.score IS NOT NULL",
    paste(sprintf('%s AS c%d', campos, seq_along(campos)), collapse = ', '), arquivo_indice(ano), ano))
  m <- matrix(as.numeric(r), ncol = 4, byrow = TRUE)

  # A última etapa tem de coincidir com o índice gravado
  final <- 100 * medidas(con, sprintf("'%s'", arquivo_indice(ano)))$H
  if (abs(final - m[nrow(m), 1]) > 1e-6) stop('A soma das etapas não chega ao índice de ', ano)
  data.frame(ano = ano, etapa = c('Versão anterior', names(ETAPAS)), indicador = c('', ETAPAS),
             privados_antes = m[, 3], privados_depois = m[, 4], H_k25 = m[, 1], H_k33 = m[, 2])
}

sensibilidade_bens <- function(con, ano) {
  do.call(rbind, lapply(0:4, function(x) {
    r <- DBI::dbGetQuery(con, sprintf(
      "SELECT 100 * sum(peso * (n_bens <= %1$d)::int) / sum(peso) AS privados, 100 * sum(peso * p::int) / sum(peso) AS H,
              100 * sum(peso * s * p::int) / nullif(sum(peso * p::int), 0) AS A, 100 * sum(peso * s * p::int) / sum(peso) AS MPI
       FROM (SELECT *, s >= 0.25 - 1e-9 AS p FROM (SELECT peso, n_bens, (pontos + 2 * ((n_bens <= %1$d)::int - d32)) / 27 AS s FROM '%2$s' WHERE pontos IS NOT NULL))",
      x, arquivo_indice(ano)))
    cbind(data.frame(ano = ano, privado_se_tem_ate = x), r)
  }))
}

args <- commandArgs(TRUE)
dir.create(PASTA_REVISAO, recursive = TRUE, showWarnings = FALSE)
parcial <- function(tipo, ano) file.path(PASTA_INDICE, sprintf('revisao_%s_%s.csv', tipo, ano))
if (!identical(args, 'juntar')) {
  con <- conectar()
  for (a in if (length(args) > 0) as.numeric(args) else ANOS) {
    write.csv(efeito(con, a), parcial('efeito', a), row.names = FALSE, fileEncoding = 'UTF-8')
    write.csv(sensibilidade_bens(con, a), parcial('bens', a), row.names = FALSE)
  }
  desconectar(con)
}
if (length(args) == 0 || identical(args, 'juntar')) {
  juntar <- function(tipo) do.call(rbind, lapply(ANOS, function(a) read.csv(parcial(tipo, a), fileEncoding = 'UTF-8')))
  arredondar <- function(d) { n <- vapply(d, is.double, TRUE); d[n] <- lapply(d[n], round, 2); d }
  write.csv(arredondar(juntar('efeito')), file.path(PASTA_REVISAO, 'efeito_das_mudancas.csv'), row.names = FALSE, fileEncoding = 'UTF-8', na = '')
  write.csv(arredondar(juntar('bens')), file.path(PASTA_REVISAO, 'sensibilidade_bens.csv'), row.names = FALSE)
  unlink(c(parcial('efeito', ANOS), parcial('bens', ANOS)))
}
