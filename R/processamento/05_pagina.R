# ==============================================================================
# MPI-Censo: dados da página (docs/index.html)
#
#   docs/dados.js   as tabelas de docs/dados, no formato que a página lê
#   docs/mapas.js   contornos das 510 regiões imediatas e das UFs, bem simplificados
#
# Nenhum cálculo é feito aqui: tudo vem das tabelas de 04_resultados.R. Os mapas só são
# refeitos se docs/mapas.js não existir, e só para isso são usados os pacotes geobr e sf.
# ==============================================================================

gerar_pagina <- function(pasta = PASTA_RESULTADOS, edicao = Sys.Date()) {
  ler   <- function(n) fread(file.path(pasta, paste0(n, '.csv')), encoding = 'UTF-8', na.strings = '')
  anos  <- sort(unique(ler('medidas')$ano))
  # Um vetor por grupo, na ordem dos censos; ano sem dado fica nulo
  serie <- function(x, valor, casas = 4) lapply(split(x, factor(x$grupo, unique(x$grupo))), function(g) round(g[[valor]][match(anos, g$ano)], casas))
  m  <- ler('medidas')[versao == 'oficial']; br <- m[recorte == 'brasil'][order(ano)]
  de <- function(r, v = 'H') serie(m[recorte == r], v)
  d  <- ler('dimensoes')[recorte == 'brasil'][, grupo := dimensao]
  i  <- ler('indicadores')[recorte == 'brasil'][, grupo := indicador]
  f  <- ler('faixas')[, grupo := faixa]
  k  <- ler('cortes')[, grupo := as.character(k)]
  v  <- ler('decomposicao')[recorte == 'brasil' & versao == 'oficial']
  r  <- ler('regioes_imediatas')
  p  <- fread('config/mpi_pnad.csv')
  z  <- ler('medidas')[recorte == 'brasil' & versao == 'dez_indicadores'][order(ano)]
  l  <- ler('limites'); e <- ler('escolaridade'); n <- ler('renda_censos')[order(ano)]; q <- fread('config/pobreza_renda.csv', encoding = 'UTF-8')
  o <- fread('config/pobreza_renda_pof.csv', encoding = 'UTF-8'); j <- ler('deflator')[correcao == 'do Ipea'][order(ano)]
  # De cada grupo, o valor medido e o do limite, em H e em MPI
  limite <- function(g, a, v) { x <- l[grupo == g & ano == a]; round(x[[v]][order(x$cenario != 'medido')], 4) }

  dados <- list(
    edicao = format(edicao), anos = anos, linha_renda = round(linha_renda(), 2),
    H = round(br$H, 4), A = round(br$A, 4), MPI = round(br$MPI, 4), n = br$n, domicilios = br$domicilios,
    H10_sem = ler('medidas')[recorte == 'brasil' & versao == 'sem_energia_e_bens' & ano == 2010, round(H, 4)],
    decomposicao = lapply(seq_len(nrow(v)), function(j) list(periodo = v$periodo[j], total = v$variacao_MPI[j], H = v$efeito_H[j], A = v$efeito_A[j])),
    faixas = serie(f[esquema == '15-25-50'], 'parcela'), faixas_tese = serie(f[esquema != '15-25-50'], 'parcela'),
    dimensoes = serie(d[versao == 'oficial'], 'privacao_media'), dimensoes_sem = serie(d[versao == 'sem_energia_e_bens'], 'privacao_media'),
    parcelas = serie(d[versao == 'oficial'], 'parcela'), indicadores = serie(i, 'privados'), pesos = as.list(stats::setNames(PESOS, NOMES_INDICADORES[names(PESOS)])),
    regiao = de('regiao'), uf = de('uf'), rm = de('rm'), rm_mpi = de('rm', 'MPI'), situacao = de('situacao'), cor = de('cor'), sexo = de('sexo'),
    arranjo = de('arranjo'), sexo_arranjo = de('sexo_arranjo'), responsavel_mulher = m[recorte == 'sexo', .(p = round(domicilios[grupo == 'Mulher'] / sum(domicilios), 4)), keyby = ano]$p,
    cortes = serie(k, 'H'),
    rim = lapply(split(r, r$rim), function(g) c(list(g$nome[1], g$uf[1]), as.list(round(g$H[match(anos, g$ano)], 3)))),
    pnad = list(anos = p$ano, H = p$H),
    dez = list(H = round(z$H, 4), MPI = round(z$MPI, 4)),
    limites = lapply(stats::setNames(nm = unique(l$grupo)), function(g) list(H1970 = limite(g, 1970, 'H'), MPI1970 = limite(g, 1970, 'MPI'), H2022 = limite(g, 2022, 'H'), MPI2022 = limite(g, 2022, 'MPI'))),
    escolaridade = lapply(list(indice = 'do índice', epoca = 'da época'), function(r) list(privados = round(e[regra == r][order(ano), privados], 4), H = round(e[regra == r][order(ano), H], 4))),
    renda = lapply(split(q, factor(q$codigo, unique(q$codigo))), function(x) list(anos = x$ano, pobres = round(x$pobres / 100, 4))),
    renda_propria = n$pobres, pof = list(anos = o$ano, edicoes = o$edicao, pobres = round(o$pobres / 100, 4)),
    deflator = list(H = j$H, MPI = j$MPI, privados = j$privados_renda, pobres = j$pobres_renda))
  json <- jsonlite::toJSON(dados, auto_unbox = TRUE, digits = 8, na = 'null')
  .escrever_js('docs/dados.js', 'CENSO', json)
  if (!file.exists('docs/mapas.js')) gerar_mapas()
  message('Página em docs/index.html')
  invisible(dados)
}

.escrever_js <- function(arquivo, nome, json) {
  saida <- file(arquivo, 'wb'); on.exit(close(saida))
  writeLines(enc2utf8(paste0('window.', nome, ' = ', json, ';')), saida, useBytes = TRUE)
}

# Contornos em pontos inteiros de uma tela de 'largura' por ~1,03 x largura. Regiões vizinhas usam
# os mesmos pontos, e por isso não aparecem frestas entre elas
gerar_mapas <- function(largura = 900) {
  sf::sf_use_s2(FALSE)
  g <- sf::st_transform(geobr::read_immediate_region(year = 2019, showProgress = FALSE), 5880)
  g$rim <- as.integer(g$code_immediate)
  ilhas <- sf::st_bbox(g); limite <- sf::st_bbox(sf::st_transform(sf::st_as_sfc(sf::st_bbox(c(xmin = -74.1, ymin = -34, xmax = -34.5, ymax = 5.4), crs = 4674)), 5880))
  g <- suppressWarnings(sf::st_crop(sf::st_make_valid(g), limite))                 # sem as ilhas oceânicas
  u <- stats::aggregate(g['rim'], list(uf = NOMES$uf[as.character(g$rim %/% 10000)]), function(x) x[1])
  b <- sf::st_bbox(g); escala <- largura / (b[['xmax']] - b[['xmin']]); altura <- ceiling((b[['ymax']] - b[['ymin']]) * escala)

  # minimo: área abaixo da qual um anel é sobra da união das regiões, e não uma ilha
  caminho <- function(geometria, passo, minimo = 0) {
    aneis <- sf::st_coordinates(sf::st_cast(sf::st_geometry(geometria), 'MULTIPOLYGON'))
    aneis <- split(as.data.frame(aneis[, 1:2, drop = FALSE]), interaction(as.data.frame(aneis[, -(1:2), drop = FALSE]), drop = TRUE))
    partes <- vapply(aneis, function(a) {
      x <- round((a$X - b[['xmin']]) * escala / passo) * passo; y <- round((b[['ymax']] - a$Y) * escala / passo) * passo
      fica <- c(TRUE, diff(x) != 0 | diff(y) != 0); x <- x[fica]; y <- y[fica]
      if (length(x) < 4 || abs(sum(x * c(y[-1], y[1]) - c(x[-1], x[1]) * y)) / 2 < minimo) return('')
      paste0('M', x[1], ' ', y[1], 'l', paste(diff(x), diff(y), collapse = ' '), 'z')
    }, '')
    gsub(' -', '-', paste(partes, collapse = ''), fixed = TRUE)
  }
  g <- g[!g$rim %in% c(437777, 438888), ]     # Lagoa Mirim e Lagoa dos Patos: água, e não regiões
  todos <- function(s, nomes, passo, minimo = 0) stats::setNames(lapply(seq_len(nrow(s)), function(j) caminho(s[j, ], passo, minimo)), nomes)
  mapas <- list(largura = largura, altura = altura, rim = todos(g, g$rim, 1), uf = todos(u, u$uf, 1, 15), uf_leve = todos(u, u$uf, 3, 30))
  if (any(!nzchar(unlist(mapas$rim)))) stop('Região sem contorno no mapa')
  .escrever_js('docs/mapas.js', 'MAPAS', jsonlite::toJSON(mapas, auto_unbox = TRUE))
  invisible(TRUE)
}
