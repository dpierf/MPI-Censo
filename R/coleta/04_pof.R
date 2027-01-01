# ==============================================================================
# MPI-Censo: pobreza de renda na Pesquisa de Orçamentos Familiares (POF), só com a renda em dinheiro
#
#   config/pobreza_renda_pof.csv   % de pessoas abaixo de R$ 140 por mês, a preços de agosto de 2010
#
# A tabela já vem com o projeto, e o cálculo não roda este arquivo. Para refazê-la, com internet (baixa
# cerca de 500 MB do IBGE):
#   source('R/carregar.R', encoding = 'UTF-8'); atualizar_pof()
#
# A renda é a monetária do IBGE: trabalho, aposentadorias, transferências, aluguéis e outras rendas, sem
# a variação patrimonial (venda de bens, herança, empréstimo, saque de FGTS e resgate de aplicações) e sem
# o que não é dinheiro. Em 2017-2018, o resultado é igual à variável pronta do IBGE em todas as famílias
# ==============================================================================

PASTA_POF <- Sys.getenv('MPI_CENSO_POF', 'data/01_raw/pof')

# Posição e tamanho de cada campo nos arquivos do IBGE; o terceiro número são as casas decimais, usadas
# quando o arquivo não traz o ponto.
#   precos       mês a que o IBGE leva os valores. Em 2024-2025, é suposto: o mês da população da pesquisa
#   fora         moradores que não entram na família: empregados domésticos e parentes deles
#   mensais      quadros com valor de um mês, multiplicados pelos meses em que foi recebido
#   patrimonial  itens da variação patrimonial, pela classificação do IBGE em 2017-2018 e 2024-2025; nas
#                outras edições, os itens de mesmo nome. Os quadros de aplicações ficam todos de fora
.EDICOES_POF <- local({
  antiga <- list(uf = c(3, 2), seq = c(5, 3), dv = c(8, 1), dom = c(9, 2), uc = c(11, 1)); nova <- list(upa = c(8, 9), dom = c(17, 2), uc = c(19, 1))
  list(
    '2002-2003' = list(ano = 2003, precos = '2003-01', zip = '2002_2003/Microdados/Dados.zip', chave = antiga, fora = 7:8,
      morador = list('^T_MORADOR.TXT', rel = c(38, 1), peso = c(25, 11, 5)),
      trabalho = list('^T_RENDIMENTOS1', anual = c(92, 16, 2)), outros = list('^T_OUTROS_RECI', quadro = c(38, 2), item = c(40, 5), anual = c(71, 16, 2)),
      quadros = 53:54, patrimonial = 54000 + c(2, 5, 7, 8, 9, 14, 16, 25, 35, 44, 46, 48:51, 91)),
    '2008-2009' = list(ano = 2009, precos = '2009-01', zip = '2008_2009/Microdados/Dados_20231009.zip', chave = antiga, fora = 7:8,
      morador = list('^T_MORADOR_S', rel = c(44, 2), peso = c(30, 14, 8)),
      trabalho = list('^T_RENDIMENTOS', meses = c(68, 2), vezes = c(119, 2), valor = c(126, 11, 2)),
      outros = list('^T_OUTROS_RECI', quadro = c(44, 2), item = c(46, 5), meses = c(80, 2), vezes = c(82, 2), valor = c(89, 11, 2)),
      quadros = 54:55, mensais = 54, patrimonial = 55000 + c(2, 5:10, 14, 16, 19, 28, 36, 44, 46:49, 62)),
    '2017-2018' = list(ano = 2018, precos = '2018-01', zip = '2017_2018/Microdados/Dados_20230713.zip', chave = nova, fora = 18:19,
      morador = list('^MORADOR.txt', rel = c(22, 2), peso = c(92, 14, 8), renda_ibge = c(137, 20, 10)),
      trabalho = list('^RENDIMENTO_TRAB', meses = c(69, 2), valor = c(87, 10, 2), vezes = c(128, 1)),
      outros = list('^OUTROS_REND', quadro = c(22, 2), item = c(28, 5), meses = c(55, 2), valor = c(69, 10, 2), vezes = c(90, 1)),
      quadros = 54:55, mensais = 54, patrimonial = 55000 + c(8, 10, 16, 20:26, 35, 37, 44, 53, 61)),
    '2024-2025' = list(ano = 2025, precos = '2025-05', zip = '2024_2025/Microdados/Dados_20261127.zip', chave = nova, fora = 18:19,
      morador = list('^MORADOR.txt', rel = c(22, 2), peso = c(43, 14, 8)),
      trabalho = list('^RENDIMENTO_TRAB', meses = c(79, 2), valor = c(93, 10, 2), vezes = c(134, 2)),
      outros = list('^OUTROS_REND', quadro = c(22, 2), item = c(29, 5), meses = c(56, 2), valor = c(70, 10, 2), vezes = c(91, 2)),
      quadros = 3:9, mensais = c(3, 5, 6, 7), patrimonial = c(4003, 4004, 9000 + c(1, 2, 4, 6:12, 20, 21, 47))))
})

.baixar_pof <- function(e, pasta) {
  destino <- file.path(pasta, paste0('pof_', e$ano, '.zip'))
  if (file.exists(destino)) return(destino)
  dir.create(pasta, showWarnings = FALSE, recursive = TRUE)
  espera <- options(timeout = 1800); on.exit(options(espera))
  parcial <- paste0(destino, '.parcial')
  utils::download.file(paste0('https://ftp.ibge.gov.br/Orcamentos_Familiares/Pesquisa_de_Orcamentos_Familiares_', e$zip), parcial, mode = 'wb', quiet = TRUE)
  file.rename(parcial, destino); destino
}

# Um arquivo de largura fixa de dentro do zip, com a família em 'id'
.ler_pof <- function(zip, campos, chave) {
  arquivo <- grep(campos[[1]], utils::unzip(zip, list = TRUE)$Name, value = TRUE)
  if (length(arquivo) != 1) stop('Arquivo ', campos[[1]], ' não encontrado em ', zip)
  pasta <- tempfile('pof_'); on.exit(unlink(pasta, recursive = TRUE))
  linhas <- readLines(utils::unzip(zip, arquivo, exdir = pasta), warn = FALSE, encoding = 'latin1')
  campo <- function(p) { s <- substr(linhas, p[1], p[1] + p[2] - 1); v <- suppressWarnings(as.numeric(s))
    if (length(p) == 3 && !any(grepl('.', s, fixed = TRUE))) v / 10^p[3] else v }
  x <- as.data.table(lapply(campos[-1], campo)); k <- lapply(chave, campo)
  x[, id := do.call(paste, k)][]
}

# Renda em dinheiro por mês de cada família, por pessoa. 'e' é uma edição de .EDICOES_POF
.renda_pof <- function(e, pasta = PASTA_POF) {
  zip <- .baixar_pof(e, pasta)
  # As edições novas dão o valor do mês e quantas vezes ele se repete no ano; a de 2002-2003, o valor anual
  mensal <- function(x, repete = TRUE) if (!is.null(x$anual)) x$anual / 12 else x$valor * ifelse(rep_len(repete, nrow(x)), x$meses, 1) * x$vezes / 12
  t <- .ler_pof(zip, e$trabalho, e$chave); t[, renda := mensal(t)]
  o <- .ler_pof(zip, e$outros, e$chave); o[, renda := mensal(o, quadro %in% e$mensais)]
  o <- o[quadro %in% e$quadros & !(1000 * quadro + item %/% 100) %in% e$patrimonial]
  r <- rbind(t[, .(id, renda)], o[, .(id, renda)])[, .(renda = sum(renda, na.rm = TRUE)), by = id]
  m <- .ler_pof(zip, e$morador, e$chave)[!rel %in% e$fora]
  f <- m[, .(pessoas = .N, peso = peso[1], renda_ibge = if (is.null(m$renda_ibge)) NA_real_ else renda_ibge[1]), by = id]
  f[, renda := r$renda[match(f$id, r$id)]][is.na(renda), renda := 0]      # família sem nenhum rendimento
  f[, rpc := renda / pessoas][]
}

atualizar_pof <- function(pasta = 'config', origem = PASTA_POF) {
  x <- rbindlist(lapply(names(.EDICOES_POF), function(n) { e <- .EDICOES_POF[[n]]; f <- .renda_pof(e, origem)
    linha <- (LINHA_ATLAS + .005) * .inflacao('2010-08') / .inflacao(e$precos)
    f[, .(edicao = n, ano = e$ano, precos = e$precos, linha = round(linha, 2), renda_media = round(sum(peso * renda) / sum(peso * pessoas), 2), pobres = round(100 * sum(peso * pessoas * (rpc <= linha)) / sum(peso * pessoas), 2), familias = .N)] }))
  fwrite(x, file.path(pasta, 'pobreza_renda_pof.csv'), encoding = 'UTF-8')
  invisible(x)
}
