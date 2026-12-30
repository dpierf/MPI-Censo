# ==============================================================================
# MPI-Censo: download dos microdados, pelo pacote censobr
#
# Só baixa o que falta. Se o dicionário ganhar uma variável nova, baixa apenas ela e a
# grava em um arquivo de complemento, sem mexer no que já existe.
# ==============================================================================

.CHAVE   <- c('1980' = 'V601', '1991' = 'V0102', '2000' = 'V0300', '2010' = 'V0300')
.ESPECIE <- list('1980' = list('V201', c(1, 3)), '1991' = list('V0201', 1:2),
                 '2000' = list('V0201', 1:2), '2010' = list('V4001', c(1, 5)))   # particulares ocupados

# Nomes dentro dos arquivos: o identificador é V0300 em todos os anos
.nome_local <- function(x, ano) {
  x[x == .CHAVE[[as.character(ano)]]] <- 'V0300'
  sub('^code_muni_1980$', 'code_muni', x)
}

.ler_censo <- function(tipo, ano, colunas) {
  ler <- if (tipo == 'dom') censobr::read_households else censobr::read_population
  d <- ler(year = ano, columns = colunas, add_labels = NULL, cache = FALSE, showProgress = interactive())
  d <- as.data.frame(dplyr::collect(d))
  if (tipo == 'dom') {
    # Como número: conforme a versão, o censobr entrega '01' ou 1
    especie <- .ESPECIE[[as.character(ano)]]
    d <- d[as.integer(d[[especie[[1]]]]) %in% especie[[2]], ]
  }
  if (nrow(d) == 0) stop('Download vazio: censo ', ano, ', ', tipo, call. = FALSE)
  names(d) <- .nome_local(names(d), ano)
  d
}

# 1980 não traz moradores nem renda do domicílio: somam-se as pessoas.
#   V001 = moradores; V002 = renda de todos
#   V002M = renda sem pensionistas, empregados domésticos e parentes deles, como o IBGE faz nos outros censos
.moradores_e_renda_1980 <- function() {
  rendas  <- c('V607', 'V608', 'V609', 'V610', 'V611', 'V612', 'V613')
  pessoas <- gsub('\\\\', '/', tempfile(fileext = '.parquet'))
  arrow::write_parquet(.ler_censo('pes', 1980, c('V601', 'V503', rendas)), pessoas)
  con <- conectar(); on.exit({ desconectar(con); unlink(pessoas) })
  validas <- sprintf('CASE WHEN %1$s <> 9999999 THEN %1$s END', rendas)   # 9999999 = sem declaração
  DBI::dbGetQuery(con, sprintf(
    "SELECT V0300, count(*)::int AS V001, sum(renda) AS V002, sum(renda) FILTER (V503 NOT IN ('7', '8', '9')) AS V002M
     FROM (SELECT V0300, V503, CASE WHEN coalesce(%s) IS NOT NULL THEN %s END AS renda FROM '%s') GROUP BY V0300",
    paste(validas, collapse = ', '), paste(sprintf('coalesce(%s, 0)', validas), collapse = ' + '), pessoas))
}

baixar_censo <- function(ano) {
  dir.create(PASTA_BRUTOS, recursive = TRUE, showWarnings = FALSE)
  for (tipo in c('dom', 'pes')) {
    colunas <- dicionario(ano)$colunas[[tipo]]
    destino <- arquivo_bruto(tipo, ano)

    if (!file.exists(destino)) {
      message('Censo ', ano, ': baixando ', destino)
      d <- .ler_censo(tipo, ano, colunas)
      if (ano == 1980 && tipo == 'dom') d <- dplyr::left_join(d, .moradores_e_renda_1980(), by = 'V0300')
      arrow::write_parquet(d, destino)
      .anotar_download(destino, nrow(d))
      next
    }

    complemento <- arquivo_bruto(paste0(tipo, '_complemento'), ano)
    existentes  <- names(arrow::open_dataset(destino))
    if (file.exists(complemento)) existentes <- c(existentes, names(arrow::open_dataset(complemento)))
    if (ano == 1980 && tipo == 'dom' && !'V002M' %in% existentes) {
      message('Censo 1980: refazendo a renda do domicílio')
      novo <- .moradores_e_renda_1980()[c('V0300', 'V002M')]
      arrow::write_parquet(novo, complemento)
      .anotar_download(complemento, nrow(novo))
      existentes <- c(existentes, 'V002M')
    }
    faltam <- colunas[!.nome_local(colunas, ano) %in% existentes]
    if (length(faltam) == 0) next

    # Em pessoas não há chave por morador, e um complemento não teria como ser unido
    if (tipo == 'pes') stop('Faltam variáveis em ', destino, ': ', paste(faltam, collapse = ', '),
                            '. Renomeie o arquivo para baixá-lo de novo.', call. = FALSE)
    message('Censo ', ano, ': baixando complemento (', paste(faltam, collapse = ', '), ')')
    novo <- .ler_censo(tipo, ano, unique(c(.CHAVE[[as.character(ano)]], .ESPECIE[[as.character(ano)]][[1]], faltam)))
    novo <- novo[, c('V0300', .nome_local(faltam, ano))]
    if (file.exists(complemento)) novo <- dplyr::left_join(arrow::read_parquet(complemento), novo, by = 'V0300')
    arrow::write_parquet(novo, complemento)
    .anotar_download(complemento, nrow(novo))
  }
  invisible(TRUE)
}
