# ==============================================================================
# Confere as nove regiões metropolitanas e a sensibilidade à composição
#
#   1. A lista tem as nove RMs, sem município repetido, e todos são encontrados nos censos
#   2. H, A e MPI refeitos em R, a partir dos totais de cada município, dão o mesmo resultado
#   3. Compara a lista de 2022 com o território das leis e com a área inteira de 1980.
#      Grava em output/00_revisao/rms_recortes.csv
#   Rscript tests/04_regioes_metropolitanas.R
# ==============================================================================

source('R/carregar.R', encoding = 'UTF-8')
FALHAS <- 0
testar <- function(nome, ok) { if (!isTRUE(ok)) FALHAS <<- FALHAS + 1; cat(if (isTRUE(ok)) '  ok     ' else '  FALHOU ', nome, '\n') }
con <- conectar()

lista <- fread('config/municipio_rm.csv', encoding = 'UTF-8')
atual <- lista[lista_2022 == 1]
esperado <- c('Belo Horizonte' = 34, 'Belém' = 7, 'Curitiba' = 29, 'Fortaleza' = 19, 'Porto Alegre' = 34, 'Recife' = 14, 'Rio de Janeiro' = 22, 'Salvador' = 13, 'São Paulo' = 39)
testar('nove RMs, com o número de municípios de 2022', all(table(atual$rm)[names(esperado)] == esperado) && nrow(atual) == sum(esperado))
testar('sem município repetido', !anyDuplicated(lista$code_muni))
testar('Leis de 1973 e 1974: 117 municípios e os que se separaram deles', sum(lista$leis_1973_74) == 153)

# Totais por município, somados aqui com as RMs, sem passar por medias_rm()
m <- as.data.table(DBI::dbGetQuery(con, paste(vapply(ANOS, function(a) sprintf(
  "SELECT %d AS ano, code_muni %s AS c6, count(*) AS n, sum(peso) AS w, sum(peso * pobre_25) AS pobres, sum(peso * pobre_25 * pontos) / 27 AS soma FROM '%s' WHERE pontos IS NOT NULL GROUP BY ALL",
  as.integer(a), if (a == 1980) '' else '// 10', arquivo_indice(a)), ''), collapse = ' UNION ALL ')))
m[, rm := atual$rm[match(c6, atual$code_muni %/% 10)]]
g <- rbind(m[!is.na(rm)], m[!is.na(rm)][, rm := AGREGADO_RM])[, .(H = sum(pobres) / sum(w), A = sum(soma) / sum(pobres), MPI = sum(soma) / sum(w), n = sum(n), municipios = .N), keyby = .(ano, rm)]
x <- as.data.table(medias_rm(con)); setkey(x, ano, rm)
testar('mesmas RMs e anos', identical(x[, paste(ano, rm)], g[, paste(ano, rm)]) && nrow(x) == 10 * length(ANOS))
testar('H, A, MPI e amostra iguais aos refeitos', all(abs(as.matrix(x[, .(H, A, MPI)]) - as.matrix(g[, .(H, A, MPI)])) < 1e-9) && all(x$n == g$n))
# Os demais foram criados depois, a partir de municípios que já estão na lista
existiam <- c('1970' = 166, '1980' = 166, '1991' = 185, '2000' = 210, '2010' = 211, '2022' = 211)
for (a in ANOS) testar(sprintf('%d: %d municípios encontrados', a, existiam[[as.character(a)]]), g[ano == a & rm == AGREGADO_RM, municipios] == existiam[[as.character(a)]])
gravado <- as.data.table(arrow::read_parquet(file.path(PASTA_INDICE, 'mpi_rms.parquet')))
testar('arquivo gravado está em dia', isTRUE(all.equal(gravado[order(ano, rm)]$MPI, x[order(ano, rm)]$MPI)))
testar('menor amostra acima de 1.000 domicílios', min(x$n) > 1000)

recortes <- c('Lista de 2022' = 'lista_2022', 'Leis de 1973 e 1974' = 'leis_1973_74', 'Lista de 2022 e a área que se separou' = 'lista_2022 + separado_fora')
r <- rbindlist(lapply(names(recortes), function(i) cbind(recorte = i, as.data.table(medias_rm(con, recorte = recortes[[i]]))[, .(rm, ano, H = round(H, 4), A = round(A, 4), MPI = round(MPI, 4), n)])))
desconectar(con)
write.csv(r, file.path(PASTA_REVISAO, 'rms_recortes.csv'), row.names = FALSE, fileEncoding = 'UTF-8')
print(dcast(r[rm %in% c(AGREGADO_RM, 'Porto Alegre', 'Fortaleza', 'Belém')], rm + recorte ~ ano, value.var = 'H'))
if (FALHAS > 0) { cat(FALHAS, 'falha(s)\n'); quit(status = 1) }
