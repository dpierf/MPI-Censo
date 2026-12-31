# ==============================================================================
# Refaz as tabelas de R/coleta/02_territorio.R em uma pasta temporária e compara com as de
# config. Usa a internet. Diferença na série da PNAD só avisa: pode haver uma edição nova.
#   Rscript tests/05_territorio.R
# ==============================================================================

source('R/carregar.R', encoding = 'UTF-8')
FALHAS <- 0
testar <- function(nome, ok) { if (!isTRUE(ok)) FALHAS <<- FALHAS + 1; cat(if (isTRUE(ok)) '  ok     ' else '  FALHOU ', nome, '\n') }
nova <- file.path(tempdir(), 'territorio'); dir.create(nova, showWarnings = FALSE)
gerar_territorio(nova)

linhas <- function(d, ...) sort(do.call(paste, c(lapply(as.list(d)[c(...)], as.character), sep = '|')))
a <- as.data.table(arrow::read_parquet('config/municipio_rim.parquet'))[code_muni > 0]; b <- as.data.table(arrow::read_parquet(file.path(nova, 'municipio_rim.parquet')))
for (i in sort(unique(a$ano))) testar(sprintf('município x região imediata, %d: %d linhas', as.integer(i), nrow(a[ano == i])), identical(linhas(a[ano == i], 'code_muni', 'rim'), linhas(b[ano == i], 'code_muni', 'rim')))
ler <- function(p, f) fread(file.path(p, f), encoding = 'UTF-8')
a <- ler('config', 'nomes_rim.csv'); b <- ler(nova, 'nomes_rim.csv')
testar('nomes das 510 regiões imediatas', identical(linhas(a, 'rim', 'nome', 'uf'), linhas(b, 'rim', 'nome', 'uf')))
a <- ler('config', 'municipio_rm.csv'); b <- ler(nova, 'municipio_rm.csv')
for (k in c('lista_2022', 'leis_1973_74', 'separado_fora')) {
  x <- linhas(a[get(k) == 1], 'rm', 'code_muni', 'municipio'); y <- linhas(b[get(k) == 1], 'rm', 'code_muni', 'municipio')
  testar(sprintf('regiões metropolitanas, %s: %d municípios', k, length(x)), identical(x, y))
  if (!identical(x, y)) cat('     só na atual:', paste(setdiff(x, y), collapse = '; '), '\n     só na nova:', paste(setdiff(y, x), collapse = '; '), '\n')
}
a <- ler('config', 'vizinhos_rim.csv'); testar(sprintf('regiões vizinhas: %d pares', nrow(a) / 2), isTRUE(all.equal(a, ler(nova, 'vizinhos_rim.csv'))))
atualizar_pnad(nova)
a <- ler('config', 'mpi_pnad.csv'); b <- ler(nova, 'mpi_pnad.csv')
if (isTRUE(all.equal(a, b))) testar('série do MPI-PNAD', TRUE) else cat('  aviso   a série publicada do MPI-PNAD mudou: rode atualizar_pnad() se quiser usá-la\n')
if (FALHAS > 0) { cat(FALHAS, 'falha(s)\n'); quit(status = 1) }
