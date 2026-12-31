# ==============================================================================
# MPI-Censo: índice por domicílio, um arquivo por censo em data/05_indice
# (2022: só na pasta controlada)
# ==============================================================================

calcular_indice <- function(ano, con) {
  conferir_codigos(con, ano)
  dir.create(PASTA_INDICE, recursive = TRUE, showWarnings = FALSE)
  destino    <- arquivo_indice(ano)
  provisorio <- file.path(dirname(destino), paste0('provisorio_', basename(destino)))
  DBI::dbExecute(con, sprintf("COPY (%s) TO '%s' (FORMAT parquet, COMPRESSION zstd)", sql_indice(ano), provisorio))

  # Só substitui o resultado anterior se o cálculo terminou e está íntegro
  x <- DBI::dbGetQuery(con, sprintf("SELECT count(*) n, count(DISTINCT V0300) ids, max(pontos) maior, min(pontos) menor FROM '%s'", provisorio))
  if (x$n == 0 || x$n != x$ids || x$maior > 27 || x$menor < 0) stop('Resultado inválido em ', ano, ': ', paste(names(x), x, collapse = ', '))
  if (!file.rename(provisorio, destino)) stop('Não foi possível gravar ', destino)
  message('Censo ', ano, ': ', format(x$n, big.mark = '.', decimal.mark = ','), ' domicílios')
  invisible(destino)
}
