# ==============================================================================
# Sensibilidade da regra de bens: H, A e MPI conforme o número máximo de bens de quem é
# considerado privado, de 0 a 4. A regra oficial é "até 1" (MAXIMO_BENS, em comum.R).
#
# Vai até 2010, porque o Censo de 2022 não mede esses bens. Em 1970 são três, sem telefone: a segunda
# tabela mede o efeito dessa falta, tirando o telefone também dos outros anos. Grava só totais do
# Brasil, em output/00_revisao/sensibilidade_bens.csv e bens_tres_itens.csv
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

# Três bens em todos os anos, sem telefone, contra a regra oficial
b <- do.call(rbind, lapply(ANOS[ANOS <= 2010], function(a) { d <- dicionario(a)$dom
  cbind(ano = a, DBI::dbGetQuery(con, sprintf("
    WITH b AS (SELECT i.peso, i.pontos, i.d32, (%s <= %d)::int AS n3 FROM '%s' i JOIN %s s ON s.V0300::BIGINT = i.V0300 WHERE i.pontos IS NOT NULL)
    SELECT 100 * sum(peso * n3) / sum(peso) AS privados_tres, 100 * sum(peso * d32) / sum(peso) AS privados_oficial,
      100 * sum(peso * ((pontos + 2 * (n3 - d32)) * 4 >= 27)::int) / sum(peso) AS H_tres, 100 * sum(peso * (pontos * 4 >= 27)::int) / sum(peso) AS H_oficial FROM b",
    paste(sprintf('coalesce(%s, false)::int', d[c('geladeira', 'locomocao', 'televisao')]), collapse = ' + '), as.integer(MAXIMO_BENS), arquivo_indice(a), .fonte('dom', a)))) }))
if (any(b$privados_tres < b$privados_oficial - 1e-9) || any(abs(b[b$ano == 1970, 2] - b[b$ano == 1970, 3]) > 1e-9)) stop('Sem telefone, a privação não pode ser menor, e em 1970 tem de ser igual')
b[-1] <- lapply(b[-1], round, 2); print(b, row.names = FALSE)
write.csv(b, file.path(PASTA_REVISAO, 'bens_tres_itens.csv'), row.names = FALSE)
desconectar(con)

r[-(1:2)] <- lapply(r[-(1:2)], round, 2)
print(r, row.names = FALSE)
write.csv(r, file.path(PASTA_REVISAO, 'sensibilidade_bens.csv'), row.names = FALSE)
