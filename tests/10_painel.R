# ==============================================================================
# Confere os dados do painel (docs/painel/painel_dados.js)
#
#   1. Explorar: 60 recortes sorteados, refeitos direto do índice, domicílio a domicílio
#   2. Sigilo: nenhum recorte pequeno, e nenhum que se descubra por subtração em 2022
#   3. Comparar e Regiões repetem as tabelas de docs/dados
#   Rscript tests/10_painel.R
# ==============================================================================

source('R/carregar.R', encoding = 'UTF-8')
FALHAS <- 0
testar <- function(nome, ok) { if (!isTRUE(ok)) FALHAS <<- FALHAS + 1; cat(if (isTRUE(ok)) '  ok     ' else '  FALHOU ', nome, '\n') }
perto  <- function(a, b, tol) { a <- as.numeric(a); b <- as.numeric(b); length(a) == length(b) && length(a) > 0 && identical(is.na(a), is.na(b)) && max(abs(a - b), na.rm = TRUE) <= tol }
ler    <- function(n) fread(file.path(PASTA_RESULTADOS, paste0(n, '.csv')), encoding = 'UTF-8', na.strings = '')
P <- jsonlite::fromJSON(sub(';$', '', sub('^window[.]PAINEL = ', '', paste(readLines('docs/painel/painel_dados.js', encoding = 'UTF-8', warn = FALSE), collapse = ''))))
con <- conectar()

# 1. Explorar. Lê o texto como a página lê: amostra, H e MPI em cada corte e 13 indicadores, em base 36
x <- rbindlist(lapply(names(P$explorar$recortes), function(l) data.table(local = l, chave = names(P$explorar$recortes[[l]]), texto = unlist(P$explorar$recortes[[l]]))))
x[, `:=`(ano = P$anos[as.integer(substr(chave, 1, 1)) + 1], area = as.integer(substr(chave, 2, 2)), atributo = as.integer(substr(chave, 3, 3)), categoria = as.integer(substr(chave, 4, 4)))]
b36 <- function(t, inicio, largura) { v <- substr(t, inicio, inicio + largura - 1); ifelse(startsWith(v, '-'), NA, strtoi(v, 36)) }
nk <- length(CORTES); k25 <- match('25', names(CORTES)); k40 <- match('40', names(CORTES))
x[, `:=`(amostra = 100 * b36(texto, 1, 4), H = b36(texto, 5 + 4 * (k25 - 1), 4) / 1e5, M = b36(texto, 5 + 4 * (nk + k25 - 1), 4) / 1e5, H40 = b36(texto, 5 + 4 * (k40 - 1), 4) / 1e5, agua = b36(texto, 5 + 8 * nk + 2 * 3, 2) / 1000, energia = b36(texto, 5 + 8 * nk + 2 * 5, 2) / 1000)]
filtro <- function(a, k) { if (a == 0) return('true'); v <- ATRIBUTOS[[a]][k]
  switch(names(ATRIBUTOS)[a], sexo = sprintf("sexo = %s", names(NOMES$sexo)[NOMES$sexo == v]), cor = sprintf("raca = %s", names(NOMES$cor)[NOMES$cor == v]), arranjo = sprintf("arranjo2 = '%s'", names(NOMES$arranjo)[NOMES$arranjo == v]),
         idade = c('idade <= 29', 'idade BETWEEN 30 AND 44', 'idade BETWEEN 45 AND 59', 'idade >= 60')[k], moradores = if (k == 5) 'moradores >= 5' else paste('moradores =', k)) }
onde <- function(l) if (l == 'Brasil') 'true' else if (l %in% NOMES$regiao) sprintf('uf // 10 = %s', names(NOMES$regiao)[NOMES$regiao == l]) else if (l %in% NOMES$uf) sprintf('uf = %s', names(NOMES$uf)[NOMES$uf == l]) else
  sprintf("(CASE WHEN ano = 1980 THEN code_muni ELSE code_muni // 10 END) IN (SELECT code_muni // 10 FROM read_csv('config/municipio_rm.csv', header = true) WHERE lista_2022 = 1 %s)", if (l == 'RM Total') '' else sprintf("AND rm = '%s'", sub('^RM ', '', l)))
set.seed(2026); s <- x[!(ano == 1980 & local %in% c('Norte', 'Nordeste', 'Centro-Oeste', 'GO', 'TO', 'PE'))][, .SD[sample(.N, 12)], by = ano]   # 1980: território atual, conferido em 06_resultados.R
r <- rbindlist(lapply(seq_len(nrow(s)), function(i) DBI::dbGetQuery(con, sprintf("SELECT count(*) AS n, sum(peso * pobre_25) / sum(peso) AS H, sum(peso * score_c) / sum(peso) AS M, sum(peso * pobre_40) / sum(peso) AS H40, sum(peso * d21) / sum(peso) AS agua, sum(peso * d23) / sum(peso) AS energia
  FROM '%s' WHERE score IS NOT NULL AND %s AND %s AND %s", arquivo_indice(s$ano[i]), onde(s$local[i]), if (s$area[i] == 0) 'true' else paste('urbano =', s$area[i]), filtro(s$atributo[i], s$categoria[i])))))
testar(sprintf('%d recortes sorteados iguais aos do índice', nrow(s)), perto(s$H, r$H, 6e-6) && perto(s$M, r$M, 6e-6) && perto(s$H40, r$H40, 6e-6) && perto(s$agua, r$agua, 6e-4) && perto(s$energia, r$energia, 6e-4) && all(abs(s$amostra - r$n) <= 50))
m <- ler('medidas')[versao == 'oficial']; q <- m[recorte %in% c('brasil', 'regiao', 'uf')][x[area == 0 & atributo == 0], on = .(grupo = local, ano), nomatch = NULL]
testar('Brasil, regiões e estados iguais às tabelas', nrow(q) == 33 * length(ANOS) && perto(q$H, q$i.H, 2e-5) && perto(q$MPI, q$M, 2e-5))

# 2. Sigilo, contado de novo a partir do que foi publicado
t <- .recortes(con); desconectar(con); t[, publicado := FALSE]; t[x, on = .(local, ano, area, atributo, categoria), publicado := TRUE]
testar('nada publicado além dos recortes que existem', sum(t$publicado) == nrow(x))
testar(sprintf('nenhum recorte com menos de %d domicílios na amostra', MINIMO_PAINEL), min(t[publicado == TRUE, n]) >= MINIMO_PAINEL && MINIMO_PAINEL >= 200)
testar('até 2010, só os pequenos ficam ocultos', t[ano < 2022, all(publicado == (n >= MINIMO_PAINEL))])
z <- t[ano == 2022]; visto <- z[publicado == TRUE, paste(local, area, atributo, categoria)]
um_so <- function(filhos, pai) filhos[, .(ocultos = sum(!publicado)), by = pai][, pai := do.call(paste, .SD), .SDcols = pai][ocultos == 1 & pai %in% visto, .N]
por_categoria <- z[categoria > 0, .(ocultos = sum(!publicado)), by = .(local, area, atributo)][ocultos == 1 & paste(local, area, 0, 0) %in% visto, .N]
por_area <- um_so(z[area > 0][, z0 := 0L], c('local', 'z0', 'atributo', 'categoria'))
maior <- function(l) ifelse(l %in% NOMES$regiao, 'Brasil', ifelse(l %in% NOMES$uf, NOMES$regiao[substr(names(NOMES$uf)[match(l, NOMES$uf)], 1, 1)], ifelse(startsWith(l, 'RM ') & l != 'RM Total', 'RM Total', NA)))
por_local <- um_so(z[!is.na(maior(local))][, acima := maior(local)], c('acima', 'area', 'atributo', 'categoria'))
testar(sprintf('em 2022, nenhum oculto sai por subtração (categoria %d, área %d, local %d)', por_categoria, por_area, por_local), por_categoria == 0 && por_area == 0 && por_local == 0)
testar('o número de domicílios aparece arredondado', all(x$amostra %% 100 == 0))

# 3. Comparar e Regiões
e <- ler('modelos_efeitos')[modelo == 'Ser pobre']; testar('Comparar: efeitos iguais à tabela', nrow(P$efeitos) == nrow(e) && perto(P$efeitos$efeito, 100 * e$efeito, .051) && perto(P$efeitos$obs, 100 * e$diferenca_observada, .051))
o <- ler('modelos_diferencas')[modelo == 'Ser pobre']; testar('Comparar: diferenças iguais à tabela, e as partes somam', identical(P$dif$par, o$comparacao) && perto(P$dif$a, 100 * o$media_a, .051) && max(abs(P$dif$a - P$dif$b - P$dif$perfil - P$dif$resto)) < .21)
g <- ler('grupos_regioes'); d <- ler('regioes_imediatas'); ids <- names(P$rim)
testar('Regiões: 510, com tipo, MPI comparável e MPI completo iguais às tabelas', length(ids) == 510 && all(vapply(ids, function(i) { a <- g[rim == as.integer(i)]; b <- d[rim == as.integer(i)]; p <- P$rim[[i]]
  perto(p$t, a$grupo[match(P$anos, a$ano)], 0) && perto(p$m, a$MPI[match(P$anos, a$ano)], 6e-5) && perto(p$hc, a$H[match(P$anos, a$ano)], 6e-5) && perto(p$mp, b$MPI[match(P$anos, b$ano)], 6e-5) }, TRUE)))
testar('Regiões: faixas do MPI nos limites publicados', all(vapply(ids, function(i) perto(P$rim[[i]]$b, findInterval(g[rim == as.integer(i)]$MPI[match(P$anos, g[rim == as.integer(i)]$ano)], c(.05, .1, .2, .33, .5)) + 1, 0), TRUE)))
if (FALHAS > 0) { cat(FALHAS, 'falha(s)\n'); quit(status = 1) }
