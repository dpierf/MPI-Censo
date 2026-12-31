# ==============================================================================
# MPI-Censo: as privações andam juntas? (análise de componentes principais)
#
# Se um só componente resumisse quase tudo, bastaria um indicador. Se cada um explicasse a mesma
# parte, as privações seriam independentes, e somá-las não faria sentido.
#
# Usa todos os domicílios de cada Censo: o banco soma os produtos entre os indicadores, e daí
# sai a matriz de correlações. São os 11 indicadores medidos nos cinco Censos.
# Saída: docs/dados/componentes.csv
# ==============================================================================

correlacao_indicadores <- function(con, ano, v = INDICADORES_COMUNS) {
  pares <- which(upper.tri(diag(length(v)), diag = TRUE), arr.ind = TRUE)
  s <- unlist(DBI::dbGetQuery(con, sprintf("SELECT sum(peso) AS w, %s, %s FROM '%s' WHERE score IS NOT NULL",
    paste(sprintf('sum(peso * %1$s) AS m_%1$s', v), collapse = ', '), paste(sprintf('sum(peso * %1$s * %2$s) AS p%3$d', v[pares[, 1]], v[pares[, 2]], seq_len(nrow(pares))), collapse = ', '), arquivo_indice(ano))))
  m <- s[paste0('m_', v)] / s[['w']]; P <- matrix(0, length(v), length(v), dimnames = list(v, v)); P[pares] <- s[paste0('p', seq_len(nrow(pares)))] / s[['w']]
  P <- P + t(P) - diag(diag(P)); stats::cov2cor(P - tcrossprod(m))
}

gerar_componentes <- function(con, anos = ANOS, pasta = PASTA_RESULTADOS) {
  x <- rbindlist(lapply(anos, function(a) {
    e <- eigen(correlacao_indicadores(con, a), symmetric = TRUE); v <- e$vectors * rep(sign(colSums(e$vectors)), each = nrow(e$vectors))
    d <- data.table(ano = a, componente = seq_along(e$values), parcela = e$values / sum(e$values))
    cbind(d, stats::setNames(as.data.table(t(v)), NOMES_INDICADORES[INDICADORES_COMUNS]))
  }))
  n <- setdiff(names(x), c('ano', 'componente')); x[, (n) := lapply(.SD, round, 5), .SDcols = n]
  fwrite(x, file.path(pasta, 'componentes.csv'), encoding = 'UTF-8')
  invisible(x)
}
