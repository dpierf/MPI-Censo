# ==============================================================================
# MPI-Censo: registro de versões, dados e resultados de referência
#
#   config/pacotes.csv     versões do R e dos pacotes com que tudo foi validado
#   config/dados.csv       arquivos de origem: endereço, tamanho, SHA-256 e data
#   config/referencia.csv  resultado que esses dados e versões produzem
#
# Versão diferente gera aviso. Resultado diferente da referência também: se o IBGE ou o
# censobr mudarem um dado ou um código, a mudança aparece aqui, e não em silêncio.
# ==============================================================================

.versao_instalada <- function(pacote) {
  if (pacote == 'R') return(as.character(getRversion()))
  if (requireNamespace(pacote, quietly = TRUE)) as.character(utils::packageVersion(pacote)) else 'ausente'
}

conferir_pacotes <- function() {
  p <- utils::read.csv('config/pacotes.csv', colClasses = 'character')
  p$instalada <- vapply(p$pacote, .versao_instalada, '')
  outras <- p[p$instalada != p$versao, ]
  if (nrow(outras) > 0) {
    warning('Versões diferentes das validadas: ', paste0(outras$pacote, ' ', outras$instalada, ' (validada: ', outras$versao, ')', collapse = '; '),
            '. Compare o resultado com config/referencia.csv.', call. = FALSE, immediate. = TRUE)
  }
  invisible(p)
}

# Anota cada download nesta máquina, em data/01_raw/registro_downloads.csv
.anotar_download <- function(arquivo, linhas) {
  registro <- file.path(PASTA_BRUTOS, 'registro_downloads.csv')
  linha <- data.frame(arquivo = basename(arquivo), baixado_em = format(Sys.time(), '%Y-%m-%d %H:%M'),
                      censobr = .versao_instalada('censobr'), linhas = linhas)
  utils::write.table(linha, registro, sep = ',', row.names = FALSE, append = file.exists(registro), col.names = !file.exists(registro))
}

# Compara o índice calculado com a referência
conferir_referencia <- function(con, anos = ANOS) {
  ref <- utils::read.csv('config/referencia.csv')
  ok  <- TRUE
  for (a in anos) {
    m <- medidas(con, sprintf("'%s'", arquivo_indice(a)))
    r <- ref[ref$ano == a, ]
    iguais <- m$n == r$n && all(abs(unlist(m[c('H', 'A', 'MPI')]) - unlist(r[c('H', 'A', 'MPI')])) < 1e-6) && abs(m$n_exp / r$n_exp - 1) < 1e-6
    if (!iguais) {
      ok <- FALSE
      warning('Censo ', a, ': resultado diferente da referência (H = ', round(100 * m$H, 2), '%, antes ', round(100 * r$H, 2), '%).', call. = FALSE, immediate. = TRUE)
    }
  }
  message(if (ok) 'Resultado igual ao de config/referencia.csv.'
          else 'Se a mudança foi intencional, rode gravar_referencia(con) e registre o motivo.')
  invisible(ok)
}

gravar_referencia <- function(con) {
  m <- do.call(rbind, lapply(ANOS, function(a) medidas(con, sprintf("'%s'", arquivo_indice(a)))))
  m[c('H', 'A', 'MPI')] <- lapply(m[c('H', 'A', 'MPI')], round, 8)
  m$n_exp <- round(m$n_exp, 2)
  utils::write.csv(m, 'config/referencia.csv', row.names = FALSE)
}
