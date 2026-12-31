# ==============================================================================
# Sensibilidade da regra de bens: H, A e MPI conforme o número máximo de bens de quem é
# considerado privado, de 0 a 4. A regra oficial é "até 1" (MAXIMO_BENS, em comum.R).
#
# Vai até 2010, porque o Censo de 2022 não mede esses bens. Grava só totais do Brasil em
# output/00_revisao/sensibilidade_bens.csv
#   Rscript tests/02_sensibilidade_bens.R
# ==============================================================================

source('R/carregar.R', encoding = 'UTF-8')
con <- conectar()

r <- do.call(rbind, lapply(ANOS[ANOS <= 2010], function(ano) do.call(rbind, lapply(0:4, function(x) {
  cbind(data.frame(ano = ano, privado_se_tem_ate = x), DBI::dbGetQuery(con, sprintf(
    "SELECT 100 * sum(peso * (n_bens <= %1$d)::int) / sum(peso) AS privados, 100 * sum(peso * p::int) / sum(peso) AS H,
            100 * sum(peso * s * p::int) / nullif(sum(peso * p::int), 0) AS A, 100 * sum(peso * s * p::int) / sum(peso) AS MPI
     FROM (SELECT *, s >= 0.25 - 1e-9 AS p FROM (SELECT peso, n_bens, (pontos + 2 * ((n_bens <= %1$d)::int - d32)) / 27 AS s FROM '%2$s' WHERE pontos IS NOT NULL))",
    x, arquivo_indice(ano))))
}))))

# A linha da regra oficial tem de repetir o índice
for (a in unique(r$ano)) {
  m <- medidas(con, sprintf("'%s'", arquivo_indice(a))); o <- r[r$ano == a & r$privado_se_tem_ate == MAXIMO_BENS, ]
  if (max(abs(100 * unlist(m[c('H', 'A', 'MPI')]) - unlist(o[c('H', 'A', 'MPI')]))) > 1e-6) stop('A regra oficial não repete o índice de ', a)
}
desconectar(con)

r[-(1:2)] <- lapply(r[-(1:2)], round, 2)
print(r, row.names = FALSE)
write.csv(r, file.path(PASTA_REVISAO, 'sensibilidade_bens.csv'), row.names = FALSE)
