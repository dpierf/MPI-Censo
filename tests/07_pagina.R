# ==============================================================================
# Confere os arquivos da página (docs)
#
#   1. docs/dados.js repete as tabelas de docs/dados
#   2. O mapa tem as 510 regiões imediatas e as 27 UFs
#   3. Os números e os links do README e da metodologia estão em dia
#   4. A página e o painel só chamam arquivos que existem, e nada em docs traz dado por domicílio
#   Rscript tests/07_pagina.R
# ==============================================================================

source('R/carregar.R', encoding = 'UTF-8')
FALHAS <- 0
testar <- function(nome, ok) { if (!isTRUE(ok)) FALHAS <<- FALHAS + 1; cat(if (isTRUE(ok)) '  ok     ' else '  FALHOU ', nome, '\n') }
ler_js <- function(arquivo) jsonlite::fromJSON(sub(';$', '', sub('^window[.][A-Z]+ = ', '', paste(readLines(arquivo, encoding = 'UTF-8', warn = FALSE), collapse = ''))), simplifyVector = TRUE)
ler    <- function(n) fread(file.path(PASTA_RESULTADOS, paste0(n, '.csv')), encoding = 'UTF-8', na.strings = '')
iguais <- function(a, b, tol = 1e-4) { a <- as.numeric(a); b <- as.numeric(b); length(a) == length(b) && identical(is.na(a), is.na(b)) && (all(is.na(a)) || max(abs(a - b), na.rm = TRUE) <= tol) }

P <- ler_js('docs/dados.js'); M <- ler_js('docs/mapas.js')
m <- ler('medidas')[versao == 'oficial']
testar('os seis censos', identical(as.numeric(P$anos), c(1970, 1980, 1991, 2000, 2010, 2022)))
br <- m[recorte == 'brasil'][order(ano)]
testar('H, A e MPI do Brasil', iguais(P$H, br$H) && iguais(P$A, br$A) && iguais(P$MPI, br$MPI))
for (r in c('regiao', 'uf', 'rm', 'situacao', 'cor', 'sexo', 'arranjo', 'sexo_arranjo')) {
  x <- m[recorte == r]
  testar(sprintf('%s: %d grupos', r, uniqueN(x$grupo)), setequal(names(P[[r]]), x$grupo) &&
           all(vapply(names(P[[r]]), function(g) iguais(P[[r]][[g]], x[grupo == g][match(P$anos, ano), H]), TRUE)))
}
i <- ler('indicadores')[recorte == 'brasil']
testar('13 indicadores, com os não medidos vazios', length(P$indicadores) == 13 && all(vapply(names(P$indicadores), function(g) iguais(P$indicadores[[g]], i[indicador == g][match(P$anos, ano), privados]), TRUE)))
f <- ler('faixas')[esquema == '15-25-50']
testar('faixas de pobreza', all(vapply(names(P$faixas), function(g) iguais(P$faixas[[g]], f[faixa == g][match(P$anos, ano), parcela]), TRUE)))
testar('2010 sem energia e bens', iguais(P$H10_sem, ler('medidas')[recorte == 'brasil' & versao == 'sem_energia_e_bens' & ano == 2010, H]))
z <- ler('medidas')[recorte == 'brasil' & versao == 'dez_indicadores'][order(ano)]; testar('MPI ajustado, com os dez indicadores comuns', iguais(P$dez$H, z$H) && iguais(P$dez$MPI, z$MPI))
z <- ler('limites'); testar('limites de 1970 e 2022', setequal(names(P$limites), z$grupo) && all(vapply(names(P$limites), function(g) all(vapply(c('H1970', 'MPI1970', 'H2022', 'MPI2022'), function(k) iguais(P$limites[[g]][[k]], z[grupo == g & ano == as.numeric(sub('^[A-Z]+', '', k))][order(cenario != 'medido')][[sub('[0-9]+$', '', k)]]), TRUE)), TRUE)))
z <- ler('escolaridade'); testar('escolaridade pela lei da época', iguais(P$escolaridade$indice$H, z[regra == 'do índice'][order(ano), H]) && iguais(P$escolaridade$epoca$H, z[regra == 'da época'][order(ano), H]) && iguais(P$escolaridade$epoca$privados, z[regra == 'da época'][order(ano), privados]))
z <- fread('config/pobreza_renda.csv', encoding = 'UTF-8'); testar('pobreza de renda', iguais(P$renda_propria, ler('renda_censos')[order(ano), pobres]) && setequal(names(P$renda), z$codigo) && all(vapply(names(P$renda), function(k) iguais(P$renda[[k]]$pobres, z[codigo == k, pobres] / 100), TRUE)))
z <- fread('config/pobreza_renda_pof.csv', encoding = 'UTF-8'); testar('pobreza de renda na POF', iguais(P$pof$anos, z$ano) && iguais(P$pof$pobres, z$pobres / 100))
z <- ler('deflator')[correcao == 'do Ipea'][order(ano)]; testar('outra correção da inflação', iguais(P$deflator$H, z$H) && iguais(P$deflator$MPI, z$MPI) && iguais(P$deflator$privados, z$privados_renda) && iguais(P$deflator$pobres, z$pobres_renda))
r <- ler('regioes_imediatas')
v <- vapply(names(P$rim), function(g) { x <- r[rim == as.integer(g)]; p <- P$rim[[g]]; p[[1]] == x$nome[1] && p[[2]] == x$uf[1] && iguais(unlist(lapply(p[3:8], function(z) if (is.null(z)) NA else z)), x$H[match(P$anos, x$ano)], 6e-4) }, TRUE)
testar(sprintf('regiões imediatas: %d', length(v)), length(v) == 510 && all(v))
testar('mapa com as mesmas 510 regiões e 27 UFs', setequal(names(M$rim), names(P$rim)) && setequal(names(M$uf), names(P$uf)) && setequal(names(M$uf_leve), names(P$uf)) && all(nzchar(unlist(M[c('rim', 'uf', 'uf_leve')]))))

leia  <- readLines('README.md', encoding = 'UTF-8', warn = FALSE)
valores <- function(inicio) as.numeric(gsub(',', '.', gsub('%', '', trimws(strsplit(sub('^[|]', '', grep(inicio, leia, fixed = TRUE, value = TRUE)[1]), '|', fixed = TRUE)[[1]][-1]))))
testar('tabela de resultados do README', identical(valores('| Domicílios pobres (H)'), round(100 * br$H, 1)) && identical(valores('| Intensidade (A)'), round(100 * br$A, 1)) && identical(valores('| Índice (MPI)'), round(br$MPI, 3)))
citados <- function(arquivo) { t <- paste(readLines(arquivo, encoding = 'UTF-8', warn = FALSE), collapse = '\n')
  links  <- regmatches(t, gregexpr('(?<=\\]\\()(?!http|#|mailto)[^)]+', t, perl = TRUE))[[1]]
  codigo <- regmatches(t, gregexpr('(?<=`)(R|config|docs|tests|output/00_revisao)/[A-Za-z0-9_./-]+(?=`)', t, perl = TRUE))[[1]]
  unique(c(links, codigo)) }
faltam <- Filter(function(a) !file.exists(a), unique(c(citados('README.md'), citados('METODOLOGIA.md'))))
testar(paste(c('arquivos citados no README e na metodologia existem', faltam), collapse = ' | '), length(faltam) == 0)
testar('todos os testes aparecem no README', all(vapply(list.files('tests'), function(a) any(grepl(a, leia, fixed = TRUE)), TRUE)))

for (p in list(c('docs', 10), c('docs/painel', 5))) {
  pagina <- paste(readLines(file.path(p[1], 'index.html'), encoding = 'UTF-8', warn = FALSE), collapse = '\n')
  locais <- unique(regmatches(pagina, gregexpr('(?<=href="|src=")(?!http|#)[^"$]+', pagina, perl = TRUE))[[1]])
  testar(sprintf('%s: arquivos chamados existem (%d)', p[1], length(locais)), length(locais) >= as.integer(p[2]) && all(file.exists(sub('/$', '', file.path(p[1], locais)))))
  testar(paste0(p[1], ': nenhum código carregado de outro site'), !grepl('<script[^>]+src="http|<link[^>]+href="http|@import', pagina))
}
docs <- list.files('docs', recursive = TRUE)
testar('só página, dados agregados e mapas em docs', all(grepl('^(index[.]html|dados[.]js|mapas[.]js|dados/[a-z_]+[.]csv|painel/(index[.]html|painel[.]js|painel_dados[.]js)|[.]nojekyll)$', docs)))
testar('nenhum código de município em docs', !any(vapply(file.path('docs', docs), function(a) grepl('code_muni|V0300|\\b(3550308|3304557|5300108)\\b', paste(readLines(a, warn = FALSE), collapse = '')), TRUE)))
if (FALHAS > 0) { cat(FALHAS, 'falha(s)\n'); quit(status = 1) }
