# ==============================================================================
# Confere a pobreza de renda da POF (config/pobreza_renda_pof.csv)
#
#   1. Em 2017-2018, a renda em dinheiro é a da variável pronta do IBGE, família a família
#   2. A tabela sai igual quando refeita dos microdados
# Precisa dos arquivos da POF em data/01_raw/pof ou na pasta de MPI_CENSO_POF. Sem eles, só confere a tabela
#   Rscript tests/12_pof.R
# ==============================================================================

source('R/carregar.R', encoding = 'UTF-8')
FALHAS <- 0
testar <- function(nome, ok) { if (!isTRUE(ok)) FALHAS <<- FALHAS + 1; cat(if (isTRUE(ok)) '  ok     ' else '  FALHOU ', nome, '\n') }
a <- fread('config/pobreza_renda_pof.csv', encoding = 'UTF-8')
testar('quatro edições, com a pobreza em queda', identical(a$edicao, names(.EDICOES_POF)) && all(diff(a$pobres) < 0))
i <- fread('config/ipca.csv'); linha <- vapply(a$precos, function(m) 140.005 * if (m < '2010-08') 1 / prod(1 + i[mes > m & mes <= '2010-08', variacao] / 100) else prod(1 + i[mes > '2010-08' & mes <= m, variacao] / 100), 0)
testar('linha de R$ 140 de agosto de 2010 em cada edição', max(abs(linha - a$linha)) < .006)
if (all(file.exists(file.path(PASTA_POF, paste0('pof_', a$ano, '.zip'))))) {
  f <- .renda_pof(.EDICOES_POF[['2017-2018']])
  testar(sprintf('2017-2018: renda igual à do IBGE em %s famílias', nrow(f)), nrow(f) > 50000 && max(abs(f$rpc - f$renda_ibge)) < .02)
  nova <- tempfile('pof'); dir.create(nova); atualizar_pof(nova)
  testar('tabela igual à refeita dos microdados', isTRUE(all.equal(a, fread(file.path(nova, 'pobreza_renda_pof.csv'), encoding = 'UTF-8'))))
} else cat('  aviso   sem os arquivos da POF em', PASTA_POF, ': a tabela não foi refeita\n')
if (FALHAS > 0) { cat(FALHAS, 'falha(s)\n'); quit(status = 1) }
