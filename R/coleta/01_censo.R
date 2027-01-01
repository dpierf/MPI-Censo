# ==============================================================================
# MPI-Censo: download dos microdados, pelo pacote censobr (2022: leitura do arquivo do IBGE)
#
# Só baixa o que falta. Se o dicionário ganhar uma variável nova, baixa apenas ela e a
# grava em um arquivo de complemento, sem mexer no que já existe.
# ==============================================================================

.CHAVE   <- c('1970' = 'id_household', '1980' = 'V601', '1991' = 'V0102', '2000' = 'V0300', '2010' = 'V0300')
.ESPECIE <- list('1970' = list('V007', 0), '1980' = list('V201', c(1, 3)), '1991' = list('V0201', 1:2),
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
  if (tipo == 'pes' && ano == 1970) d <- d[!d$V024 %in% 2, ]      # fora quem só estava de visita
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

# 2022 não é baixado aqui: cada pessoa pede o seu arquivo ao IBGE e põe o zip em CSV, sem
# descompactar, em PASTA_CONTROLADA. Daqui saem só as colunas do dicionário, para a mesma pasta.
# Não se usa censobr::import_microdata22(): ela descompacta tudo e guarda uma segunda cópia completa
# dos dados controlados no cache do pacote. Mas quem já a rodou não precisa do zip: na falta dele,
# o arquivo importado é aceito, e só lido
.importado_2022 <- function() {
  pasta <- censobr::get_censobr_cache_dir()
  achar <- function(tabela) { x <- list.files(pasta, paste0('^2022_', tabela, '[.]controlado_.*[.]parquet$'), recursive = TRUE, full.names = TRUE); if (length(x)) normalizePath(x[which.max(file.mtime(x))], winslash = '/') else NA_character_ }
  c(dom = achar('households'), pes = achar('population'))
}

.preparar_2022 <- function() {
  conferir_pasta_controlada()
  colunas  <- dicionario(2022)$colunas
  destinos <- c(dom = arquivo_bruto('dom', 2022), pes = arquivo_bruto('pes', 2022))
  completo <- function(tipo) file.exists(destinos[[tipo]]) && all(colunas[[tipo]] %in% names(arrow::open_dataset(destinos[[tipo]])))
  faltam   <- Filter(Negate(completo), names(destinos))
  if (length(faltam) == 0) return(invisible(TRUE))

  zip <- list.files(PASTA_CONTROLADA, '^microdados_censo_amostra_2022_csv_.*[.]zip$', full.names = TRUE)
  if (length(zip) > 1) stop('Deixe só um zip em CSV do Censo 2022 em ', PASTA_CONTROLADA, call. = FALSE)
  importado <- if (length(zip) == 0) .importado_2022()
  if (length(zip) == 0 && anyNA(importado)) stop('Falta o Censo 2022: ponha o zip em CSV do IBGE em ', PASTA_CONTROLADA, ', ou importe-o com censobr::import_microdata22()', call. = FALSE)
  dentro <- if (length(zip) == 1) utils::unzip(zip, list = TRUE)$Name
  partes <- file.path(PASTA_CONTROLADA, paste0('partes_', Sys.getpid())); dir.create(partes)
  con <- conectar(); on.exit({ desconectar(con); unlink(partes, recursive = TRUE) })

  for (tipo in faltam) {
    v   <- colunas[[tipo]]
    id  <- if (tipo == 'dom') 'D0020::BIGINT * 100000000 + D0100::BIGINT' else 'P0020::BIGINT * 100000000 + P0100::BIGINT'
    lista <- paste(sprintf('%1$s::%2$s AS %1$s', v, ifelse(v == 'D0111', 'DOUBLE', ifelse(v %in% c('D0090', 'D0100', 'P0100', 'D0350'), 'BIGINT', 'INT'))), collapse = ', ')
    so_particulares <- if (tipo == 'dom') 'WHERE D0130::INT IN (1, 5)' else ''   # particulares ocupados

    if (length(zip) == 0) {
      message('Censo 2022: lendo ', importado[[tipo]], ', importado pelo censobr')
      ufs <- DBI::dbGetQuery(con, sprintf("SELECT count(DISTINCT %s::INT) n FROM '%s'", v[1], importado[[tipo]]))$n
      if (ufs != 27) stop('O arquivo importado de 2022 não tem as 27 UFs em ', tipo, call. = FALSE)
      DBI::dbExecute(con, sprintf("COPY (SELECT %s AS V0300, %s FROM '%s' %s) TO '%s' (FORMAT parquet, COMPRESSION zstd)", id, lista, importado[[tipo]], so_particulares, destinos[[tipo]]))
      next
    }

    arquivos <- grep(c(dom = '/Domicilios_', pes = '/Pessoas_')[[tipo]], dentro, value = TRUE)
    if (length(arquivos) != 27) stop('O zip de 2022 não tem as 27 UFs em ', tipo, call. = FALSE)
    message('Censo 2022: lendo ', zip, ' (', tipo, ')')
    for (a in arquivos) {      # uma UF por vez, para ocupar pouco disco
      csv <- utils::unzip(zip, a, exdir = partes, junkpaths = TRUE)
      DBI::dbExecute(con, sprintf("COPY (SELECT %s AS V0300, %s FROM read_csv('%s', delim = ';', header = true, all_varchar = true, nullstr = '') %s) TO '%s/%s_%s.parquet' (FORMAT parquet)",
        id, lista, csv, so_particulares, partes, tipo, dirname(a)))
      unlink(csv)
    }
    DBI::dbExecute(con, sprintf("COPY (FROM read_parquet('%s/%s_*.parquet')) TO '%s' (FORMAT parquet, COMPRESSION zstd)", partes, tipo, destinos[[tipo]]))
  }
  invisible(TRUE)
}

baixar_censo <- function(ano) {
  if (ano == 2022) return(.preparar_2022())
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
