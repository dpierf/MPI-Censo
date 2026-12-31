# ==============================================================================
# MPI-Censo: bases por região imediata (RIM) e região metropolitana (RM), e amostra para os modelos
#
# As bases por RIM e por RM só têm médias regionais e podem ficar no projeto. A amostra tem uma linha por
# domicílio, e a de 2022 fica na pasta controlada.
# ==============================================================================

.CORRESPONDENCIA <- 'config/municipio_rim.parquet'   # município x RIM em cada censo, gerado por 02_crosswalk.R (2022: como 2010, mais os cinco municípios novos)

# Todos os censos com a RIM e o estrato: área de ponderação em 2000, 2010 e 2022; em 1980 e
# 1991, que não a trazem, município x situação urbana ou rural, como aproximação
.com_rim <- function(anos = ANOS) {
  arquivos <- paste(sprintf("'%s'", arquivo_indice(anos)), collapse = ', ')
  sprintf("(SELECT m.*, c.rim, coalesce(area, code_muni || '-' || urbano) AS estrato
            FROM read_parquet([%s]) m LEFT JOIN '%s' c USING (code_muni, ano))", arquivos, .CORRESPONDENCIA)
}

# Médias ponderadas de cada região, em SQL
.medias_regiao <- function() {
  media <- function(x, nome = x) sprintf('sum(peso * (%1$s)) / sum(CASE WHEN (%1$s) IS NOT NULL THEN peso END) AS %2$s', x, nome)
  pobre <- paste0('pobre_', CORTE)
  indicadores <- c(names(DIMENSOES), names(PESOS))
  paste(c(media('score_c', 'MPI'), media(pobre, 'H'), media('score', 'score_med'),
            sub('^(.*) AS (.*)$', 'exp(\\1) - 1 AS \\2', media('log_rpcr', 'rpcr_medG')), media('rpcr', 'rpcr_medA'),
            media(indicadores, paste0(indicadores, '_med')),
            media('(urbano = 1)::int', 'pct_urb'), media('(sexo = 1)::int', 'pct_homem'),
            media('(raca = 1)::int', 'pct_branca'), media('(raca IN (2, 4))::int', 'pct_negra'),
            media("(arranjo2 = 'NS')::int", 'pct_mono'), media("(arranjo2 = 'SS')::int", 'pct_casal_com'), media("(arranjo2 = 'OU')::int", 'pct_outros')), collapse = ',\n')
}

base_rim <- function(con, anos = ANOS, minimo = 100) {
  sql <- sprintf("COPY (SELECT *, MPI / nullif(H, 0) AS A FROM (
      SELECT rim, ano, %s, count(*) AS n, sum(peso) AS n_exp
      FROM %s WHERE rim IS NOT NULL GROUP BY rim, ano) WHERE MPI IS NOT NULL AND n >= %d ORDER BY ano, rim)
    TO '%s/mpi_rims.parquet' (FORMAT parquet)", .medias_regiao(), .com_rim(anos), as.integer(minimo), PASTA_INDICE)
  invisible(DBI::dbExecute(con, sql))
}

# As nove regiões metropolitanas criadas pelas Leis Complementares 14/1973 e 20/1974, cada uma
# e o agregado. A composição é a de 2022 em todos os anos: "como evoluiu a pobreza no território
# que hoje forma cada metrópole". A lista fica em config/municipio_rm.csv, e não muda sozinha.
#   recorte: 'lista_2022' (oficial), 'leis_1973_74' ou 'lista_2022 + separado_fora' (sensibilidade)
AGREGADO_RM <- 'Nove RMs'
medias_rm <- function(con, anos = ANOS, recorte = 'lista_2022') {
  DBI::dbGetQuery(con, sprintf("
    SELECT *, MPI / nullif(H, 0) AS A FROM (
      SELECT coalesce(rm, '%s') AS rm, ano, %s, count(*) AS n, sum(peso) AS n_exp
      FROM read_parquet([%s]) m
      JOIN (SELECT rm, code_muni // 10 AS c6 FROM read_csv('config/municipio_rm.csv', header = true) WHERE %s > 0) r
        ON r.c6 = CASE WHEN m.ano = 1980 THEN m.code_muni ELSE m.code_muni // 10 END   -- 1980: código sem o dígito final
      WHERE score IS NOT NULL
      GROUP BY GROUPING SETS ((rm, ano), (ano)))
    ORDER BY ano, rm = '%s' DESC, rm", AGREGADO_RM, .medias_regiao(), paste(sprintf("'%s'", arquivo_indice(anos)), collapse = ', '), recorte, AGREGADO_RM))
}

base_rm <- function(con, anos = ANOS) {
  x <- medias_rm(con, anos)
  arrow::write_parquet(x, file.path(PASTA_INDICE, 'mpi_rms.parquet'))
  y <- x[c('rm', 'ano', 'H', 'A', 'MPI', 'n')]
  y[c('H', 'A', 'MPI')] <- lapply(y[c('H', 'A', 'MPI')], round, 4)
  utils::write.csv(y, 'output/01_descriptive/mpi_rms.csv', row.names = FALSE, fileEncoding = 'UTF-8')
  invisible(x)
}

# Até 'n' domicílios por grupo (ano x UF x situação x sexo x cor x arranjo), sorteados com
# a mesma chance dentro do grupo. O peso é corrigido: em cada grupo, os sorteados passam a
# representar todos, e médias e modelos ponderados voltam a valer para o Brasil.
amostra_modelos <- function(con, anos = ANOS, n = 250, semente = 20180101) {
  grupo <- 'ano, uf, urbano, sexo, raca, arranjo2'
  sql <- sprintf("COPY (
      SELECT * EXCLUDE (ordem, peso, total), peso AS peso_original, peso * total / sum(peso) OVER (PARTITION BY %1$s) AS peso
      FROM (SELECT *, row_number() OVER (PARTITION BY %1$s ORDER BY md5(V0300 || '-%2$d'), V0300) AS ordem, sum(peso) OVER (PARTITION BY %1$s) AS total
            FROM %3$s WHERE score IS NOT NULL AND sexo IS NOT NULL AND raca IS NOT NULL AND arranjo2 IS NOT NULL AND peso > 0)
      WHERE ordem <= %4$d)
    TO '%5$s' (FORMAT parquet)", grupo, as.integer(semente), '%s', as.integer(n), '%s')
  for (a in anos) DBI::dbExecute(con, sprintf(sql, .com_rim(a), arquivo_amostra(a)))   # um censo por vez, para poupar memória
  invisible(TRUE)
}
