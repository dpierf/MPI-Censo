# ==============================================================================
# MPI-Censo: séries do Ipeadata
#
#   config/precos_1970_1979.csv   variação mensal dos preços, de agosto de 1970 a dezembro de 1979
#   config/pobreza_renda.csv      % de pessoas pobres pela renda, para comparação na página
#
# As duas já vêm com o projeto, e o cálculo não roda este arquivo. Para refazê-las, com internet:
#   source('R/carregar.R', encoding = 'UTF-8'); atualizar_series()
# ==============================================================================

.ipeadata <- function(codigo) {
  x <- as.data.table(jsonlite::fromJSON(sprintf("http://www.ipeadata.gov.br/api/odata4/ValoresSerie(SERCODIGO='%s')", codigo))$value)
  x[!is.na(VALVALOR) & NIVNOME %in% c('', 'Brasil'), .(mes = substr(VALDATA, 1, 7), valor = as.numeric(VALVALOR))][order(mes)]
}

# O Ipeadata corrige o salário mínimo pelo IGPC até março de 1979 e pelo INPC depois. A razão entre o
# salário nominal e o real devolve esse índice de preços. O IPCA só começa em 1980
.precos_1970 <- function() {
  x <- merge(.ipeadata('MTE12_SALMIN12'), .ipeadata('GAC12_SALMINRE12'), by = 'mes')[mes >= '1970-08' & mes <= '1979-12']
  x[, indice := valor.x / valor.y][, .(mes, variacao = round(100 * (indice / shift(indice, fill = indice[1]) - 1), 6))]
}

# Séries com linhas de pobreza diferentes: servem para comparar trajetórias, e não níveis. As duas dos Censos
# têm linhas quase iguais, perto de R$ 140 de agosto de 2010, mas foram calculadas em épocas e com métodos diferentes
SERIES_RENDA <- c(P0 = 'Censos, Atlas de 1998', ADH_PMPOB = 'Censos, Atlas de 2013', DISOC_PPY = 'PNAD, cesta de alimentos', PNADS_PERCPOBRE830 = 'PNAD, US$ 8,30')
.pobreza_renda <- function() rbindlist(lapply(names(SERIES_RENDA), function(k) .ipeadata(k)[, .(codigo = k, serie = SERIES_RENDA[[k]], ano = as.integer(substr(mes, 1, 4)), pobres = round(valor, 2))]))

atualizar_series <- function(pasta = 'config') {
  p <- .precos_1970(); r <- .pobreza_renda()
  if (nrow(p) != 113 || anyNA(p) || anyNA(r) || uniqueN(r$codigo) != length(SERIES_RENDA)) stop('Séries do Ipeadata incompletas: nada foi gravado')
  fwrite(p, file.path(pasta, 'precos_1970_1979.csv')); fwrite(r, file.path(pasta, 'pobreza_renda.csv'), encoding = 'UTF-8')
  invisible(TRUE)
}
