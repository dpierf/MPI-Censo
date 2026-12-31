# ==============================================================================
# A queda de 2010 a 2022 vem da mudança do questionário?
#
# Refaz 2010 com as três lacunas de 2022: sem energia, sem bens e com a proteção medida pelo
# valor somado dos benefícios (a partir de um salário mínimo da época). Testa também outras
# leituras da proteção. Grava só totais do Brasil em output/00_revisao/lacunas_2022.csv.
#   Rscript tests/04_lacunas_2022.R        exige os dados controlados de 2022
# ==============================================================================

source('R/carregar.R', encoding = 'UTF-8')
if (!TEM_2022) stop('Sem os dados controlados de 2022 em ', PASTA_CONTROLADA)
con <- conectar()

# O valor dos benefícios de 2010 (V6591) não está em data/01_raw: usa-se o arquivo inteiro do censobr
extras <- c('V0657', 'V0658', 'V0659', 'V6591')
duckdb::duckdb_register_arrow(con, 'pes_2010', censobr::read_population(
  year = 2010, columns = c(dicionario(2010)$colunas$pes, extras), add_labels = NULL, showProgress = FALSE))
.fonte_do_projeto <- .fonte
.fonte <- function(tipo, ano) if (ano == 2010 && tipo == 'pes') 'pes_2010' else .fonte_do_projeto(tipo, ano)

contribui <- c('2010' = "(coalesce(V0648 IN ('1', '2', '3'), false) OR coalesce(V0650 < '3', false))", '2022' = 'coalesce(P0940 = 1, false)')
recebe    <- c('2010' = "(coalesce(V0656 = '1', false) OR coalesce(V0657 = '1', false) OR coalesce(V0658 = '1', false) OR coalesce(V0659 = '1', false))",
               '2022' = 'coalesce(P1090 = 1, false)')
minimo    <- c('2010' = 'coalesce(V6591 >= 510, false)', '2022' = 'coalesce(P1100 >= 1212, false)')

calcular <- function(ano, versao, protegido = NULL, lacunas = TRUE) {
  dic <- dicionario(ano)
  if (lacunas) dic$ausentes <- c('d23', 'd32')
  if (!is.null(protegido)) dic$pes[['protegido']] <- protegido
  usar  <- setdiff(names(PESOS), dic$ausentes)
  parte <- vapply(DIMENSOES, function(i) { i <- intersect(i, usar)
    sprintf('sum(peso * pobre_%s * (%s)) / 27 / sum(peso)', CORTE, paste(sprintf('%g * %s', PESOS[i], i), collapse = ' + ')) }, '')
  DBI::dbGetQuery(con, sprintf(
    "SELECT %1$d AS ano, '%2$s' AS versao, sum(peso * pobre_%3$s) / sum(peso) AS H, sum(peso * score * pobre_%3$s) / sum(peso * pobre_%3$s) AS A,
            sum(peso * score * pobre_%3$s) / sum(peso) AS MPI, %4$s FROM (%5$s) WHERE score IS NOT NULL",
    as.integer(ano), versao, CORTE, .lista(parte), sql_indice(ano, dic)))
}

r <- calcular(2010, 'Oficial', lacunas = FALSE)
for (a in c('2010', '2022')) {
  ano <- as.numeric(a)
  r <- rbind(r, calcular(ano, if (ano == 2022) 'Oficial' else 'Com as lacunas de 2022', sprintf('%s OR (%s AND %s)', contribui[[a]], recebe[[a]], minimo[[a]])),
             calcular(ano, 'Lacunas; proteção: só contribuição', contribui[[a]]),
             calcular(ano, 'Lacunas; proteção: qualquer benefício', paste(contribui[[a]], 'OR', recebe[[a]])))
}

# As linhas oficiais têm de repetir os índices gravados, e as dimensões, somar o MPI
for (a in c(2010, 2022)) {
  m <- medidas(con, sprintf("'%s'", arquivo_indice(a))); o <- r[r$ano == a & r$versao == 'Oficial', ]
  if (max(abs(unlist(m[c('H', 'A', 'MPI')]) - unlist(o[c('H', 'A', 'MPI')]))) > 1e-9) stop('A linha oficial não repete o índice de ', a)
}
if (max(abs(rowSums(r[names(DIMENSOES)]) - r$MPI)) > 1e-9) stop('As dimensões não somam o MPI')
desconectar(con)

r[-(1:2)] <- lapply(r[-(1:2)], round, 4)
print(r, row.names = FALSE)
write.csv(r, file.path(PASTA_REVISAO, 'lacunas_2022.csv'), row.names = FALSE, fileEncoding = 'UTF-8')
