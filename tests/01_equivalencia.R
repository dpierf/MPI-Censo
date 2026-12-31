# ==============================================================================
# Prova de que a reorganização não mudou nenhum número
#
# Calcula cada censo com as regras anteriores e compara, domicílio a domicílio e indicador
# a indicador, com data/04_output/mpi.parquet, gerado pelo script antigo.
#   Rscript tests/01_equivalencia.R [ano]
# ==============================================================================

source('R/carregar.R', encoding = 'UTF-8')
ANOS <- ANOS[ANOS <= 2010]   # a versão anterior não tinha 2022
source('tests/regras_anteriores.R', encoding = 'UTF-8')

anos <- as.numeric(commandArgs(TRUE)); if (length(anos) == 0) anos <- ANOS
con  <- conectar()
campos <- c(names(PESOS), 'arranjo', 'code_muni', 'peso', 'idade', 'sexo', 'raca', 'urbano')
falhas <- 0

for (a in anos) {
  x <- anterior(a)
  diferentes <- paste(sprintf('count(*) FILTER (WHERE n.%1$s::VARCHAR IS DISTINCT FROM v.%1$s::VARCHAR) AS %1$s', campos), collapse = ', ')
  # O script antigo gravou alguns identificadores em notação científica (1e+05)
  r <- DBI::dbGetQuery(con, sprintf(
    "SELECT count(*) AS domicilios, count(n.V0300) AS novos, count(v.id) AS antigos, %s
     FROM (%s) n FULL JOIN (SELECT try_cast(V0300 AS DOUBLE)::BIGINT AS id, * EXCLUDE (V0300, idade, code_muni), idade::DOUBLE AS idade, code_muni
                            FROM 'data/04_output/mpi.parquet' WHERE ano = '%d') v ON n.V0300 = v.id",
    gsub('n.idade::VARCHAR', 'n.idade::DOUBLE::VARCHAR',
         # O arranjo 'Outros' (OU) antes ficava dentro de 'Unipessoal' (NN)
         gsub('n.arranjo::VARCHAR', "replace(n.arranjo, 'OU', 'NN')", diferentes, fixed = TRUE), fixed = TRUE),
    sql_indice(a, x$dic, x$domicilio, x$moradores), a))
  # O veículo era um indicador à parte (d33) e agora é um dos quatro bens
  veiculo <- DBI::dbGetQuery(con, sprintf(
    "SELECT count(*) AS n FROM (SELECT V0300::BIGINT AS id, (NOT coalesce(%s, false))::int AS d33 FROM %s) n
     JOIN (SELECT try_cast(V0300 AS DOUBLE)::BIGINT AS id, d33 FROM 'data/04_output/mpi.parquet' WHERE ano = '%d') v USING (id)
     WHERE n.d33 IS DISTINCT FROM v.d33", x$dic$dom[['locomocao']], .fonte('dom', a), a))$n
  dif <- r[, campos][, colSums(r[, campos]) > 0, drop = FALSE]
  ok  <- ncol(dif) == 0 && veiculo == 0 && r$novos == r$antigos && r$domicilios == r$novos
  falhas <- falhas + !ok
  cat(a, ':', r$domicilios, 'domicílios,', if (ok) 'todos iguais' else paste('DIFERENÇAS em', paste(c(names(dif), 'd33'), c(unlist(dif), veiculo), collapse = '; ')), '\n')
}
desconectar(con)
if (falhas > 0) quit(status = 1)
