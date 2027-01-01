# ==============================================================================
# Confere as tabelas de docs/dados, que alimentam as figuras e a página
#
#   1. Repetem os índices por domicílio, as bases por RIM e por RM e a referência
#   2. São coerentes entre si: contribuições somam o MPI, parcelas somam 100%, a decomposição
#      soma a variação, e a distribuição do score devolve o H
#   3. Só trazem agregados: nenhum grupo pequeno nem coluna de domicílio
#   Rscript tests/06_resultados.R
# ==============================================================================

source('R/carregar.R', encoding = 'UTF-8')
FALHAS <- 0
testar <- function(nome, ok) { if (!isTRUE(ok)) FALHAS <<- FALHAS + 1; cat(if (isTRUE(ok)) '  ok     ' else '  FALHOU ', nome, '\n') }
perto  <- function(a, b, tol = 2e-5) length(a) == length(b) && length(a) > 0 && !anyNA(a) && !anyNA(b) && max(abs(a - b)) <= tol
ler    <- function(n) fread(file.path(PASTA_RESULTADOS, paste0(n, '.csv')), encoding = 'UTF-8', na.strings = '')
nomes  <- c('medidas', 'dimensoes', 'indicadores', 'score', 'faixas', 'cortes', 'decomposicao', 'regioes_imediatas')
T <- setNames(lapply(nomes, ler), nomes); m <- T$medidas; of <- m[versao == 'oficial']
con <- conectar()

# 1. Contra os índices
ref <- fread('config/referencia.csv')
testar('Brasil igual à referência', perto(of[recorte == 'brasil'][order(ano), c(H, A, MPI)], ref[order(ano), c(H, A, MPI)]) && identical(of[recorte == 'brasil'][order(ano), as.numeric(n)], as.numeric(ref[order(ano), n])))
direto <- function(coluna) rbindlist(lapply(ANOS, function(a) DBI::dbGetQuery(con, sprintf(
  "SELECT %d AS ano, (%s)::VARCHAR AS g, sum(peso * pobre_25) / sum(peso) AS H, sum(peso * score_c) / sum(peso) AS MPI, count(*) AS n FROM '%s' WHERE score IS NOT NULL AND (%s) IS NOT NULL GROUP BY 2", as.integer(a), coluna, arquivo_indice(a), coluna))))
for (r in list(c('situacao', 'urbano'), c('sexo', 'sexo'), c('cor', 'raca'), c('arranjo', 'arranjo2'), c('uf', 'uf'), c('regiao', 'uf // 10'))) {
  x <- direto(r[2])[, grupo := NOMES[[r[1]]][g]]
  # Goiás, Tocantins e as regiões deles seguem o território atual em 1980: conferidos à parte
  if (r[1] == 'uf') x <- x[!(ano == 1980 & g %in% c('17', '20', '52', '26'))]
  if (r[1] == 'regiao') x <- x[!(ano == 1980 & g %in% c('1', '2', '5'))]
  y <- of[recorte == r[1]][x, on = .(grupo, ano)]
  testar(paste(r[1], 'igual ao índice por domicílio:', nrow(x), 'linhas'), perto(c(y$H, y$MPI), c(y$i.H, y$i.MPI)) && all(y$n == y$i.n))
}
x <- as.data.table(DBI::dbGetQuery(con, sprintf("SELECT c.rim // 10000 AS uf, sum(peso * pobre_25) / sum(peso) AS H, count(*) AS n FROM '%s' m JOIN '%s' c USING (ano, code_muni) WHERE uf = 52 AND score IS NOT NULL GROUP BY 1 ORDER BY 1", arquivo_indice(1980), .CORRESPONDENCIA)))
testar('Tocantins e Goiás em 1980 pelo território atual', perto(of[recorte == 'uf' & ano == 1980 & grupo %in% c('TO', 'GO')][order(-grupo), H], x$H))
desconectar(con)
testar('27 UFs e 5 regiões em todos os censos', all(of[recorte == 'uf', .N, by = ano]$N == 27) && all(of[recorte == 'regiao', .N, by = ano]$N == 5))
for (r in c('regiao', 'uf', 'situacao', 'sexo', 'arranjo', 'sexo_arranjo')) {
  x <- of[recorte == r, .(H = sum(H * domicilios) / sum(domicilios), n = sum(n)), keyby = ano]
  testar(paste('os grupos de', r, 'recompõem o Brasil'), perto(x$H, of[recorte == 'brasil'][order(ano), H]) && all(x$n == of[recorte == 'brasil'][order(ano), n]))
}
rm <- as.data.table(arrow::read_parquet(file.path(PASTA_INDICE, 'mpi_rms.parquet'))); y <- of[recorte == 'rm'][rm, on = .(grupo = rm, ano)]
testar('RMs iguais a mpi_rms', nrow(y) == 10 * length(ANOS) && perto(c(y$H, y$MPI), c(y$i.H, y$i.MPI)))
ri <- as.data.table(arrow::read_parquet(file.path(PASTA_INDICE, 'mpi_rims.parquet'))); y <- T$regioes_imediatas[ri, on = .(rim, ano)]
testar('RIMs iguais a mpi_rims, todas com nome', nrow(T$regioes_imediatas) == nrow(ri) && perto(c(y$H, y$MPI), c(y$i.H, y$i.MPI)) && !anyNA(T$regioes_imediatas$nome))

# 2. Coerência entre as tabelas
ch <- c('recorte', 'grupo', 'ano', 'versao')
x <- T$dimensoes[, .(soma = sum(contribuicao), parcela = sum(parcela)), by = ch][m, on = ch]
testar('dimensões somam o MPI, e as parcelas, 100%', perto(x$soma, x$MPI, 5e-5) && perto(x$parcela, rep(1, nrow(x)), 5e-5))
x <- T$indicadores[, .(soma = sum(contribuicao, na.rm = TRUE)), by = .(recorte, grupo, ano)][of, on = .(recorte, grupo, ano)]
testar('indicadores somam o MPI', perto(x$soma, x$MPI, 1e-4))
falta <- T$indicadores[, (ano == 2022 & indicador %in% c('Energia', 'Bens')) | (ano == 1970 & indicador == 'Proteção social')]
testar('vazios: energia e bens em 2022, proteção social em 1970, e só', identical(is.na(T$indicadores$privados), falta))
x <- T$score[, .(total = sum(parcela), H = sum(parcela[pontos >= 7]), k = .N), by = .(recorte, grupo, ano)][of, on = .(recorte, grupo, ano), nomatch = NULL]
testar('a distribuição do score soma 100% e devolve o H', all(x$k == 28) && perto(x$total, rep(1, nrow(x)), 5e-5) && perto(x$H, x$i.H, 5e-5))
testar('faixas somam 100%; pobres e extremamente pobres dão o H', perto(T$faixas[, sum(parcela), by = .(esquema, ano)]$V1, rep(1, 2 * length(ANOS)), 5e-5) &&
         perto(T$faixas[esquema == '15-25-50' & faixa %in% c('Pobre', 'Extremamente pobre'), sum(parcela), keyby = ano]$V1, of[recorte == 'brasil'][order(ano), H], 5e-5))
testar('corte de 25% igual ao oficial, e H cai com k', perto(T$cortes[k == 25][order(ano), H], of[recorte == 'brasil'][order(ano), H]) && T$cortes[order(ano, k), all(diff(H) <= 0), by = ano][, all(V1)])
testar('efeitos de H e de A somam a variação do MPI', perto(T$decomposicao[, efeito_H + efeito_A], T$decomposicao$variacao_MPI, 3e-6))
z <- m[recorte == 'brasil' & ano == 2022 & versao != 'dez_indicadores']; testar('em 2022, a oficial e a sem energia e bens coincidem', uniqueN(z$H) == 1 && nrow(z) == 2)
z <- dcast(m, recorte + grupo + ano ~ versao, value.var = 'MPI'); testar('quanto menos indicadores, menor o MPI, em todos os grupos', all(z$dez_indicadores <= z$sem_energia_e_bens + 1e-5) && all(z$sem_energia_e_bens <= z$oficial + 1e-5))

# 3. Só agregados
testar('nenhum grupo com menos de 100 domicílios na amostra', min(m$n) >= MINIMO && min(T$regioes_imediatas$n) >= MINIMO)
colunas <- unique(unlist(lapply(T, names)))
testar('nenhuma coluna de domicílio, município ou área de ponderação', !any(colunas %in% c('V0300', 'code_muni', 'area', 'peso', 'estrato', 'idade')))
kb <- sum(file.size(file.path(PASTA_RESULTADOS, paste0(nomes, '.csv')))) / 1024
testar(sprintf('tabelas leves para a página: %.0f KB', kb), kb < 3000)
print(m[recorte == 'brasil', .(versao, ano, H, A, MPI)])
if (FALHAS > 0) { cat(FALHAS, 'falha(s)\n'); quit(status = 1) }
