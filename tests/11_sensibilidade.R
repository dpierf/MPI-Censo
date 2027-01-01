# ==============================================================================
# Confere os limites, a escolaridade pela lei da época, os preços de 1970 e a renda de 1970
#
#   1. Limites de 1970 refeitos no índice; cenário de 2022 com as taxas pedidas e a mesma população
#   2. Escolaridade da época refeita em R, morador a morador, em 2% dos domicílios de 1970
#   3. A renda de 1970 repete a taxa de pobreza que o Ipea calculou com o mesmo Censo
#   Rscript tests/11_sensibilidade.R
# ==============================================================================

source('R/carregar.R', encoding = 'UTF-8')
FALHAS <- 0
testar <- function(nome, ok) { if (!isTRUE(ok)) FALHAS <<- FALHAS + 1; cat(if (isTRUE(ok)) '  ok     ' else '  FALHOU ', nome, '\n') }
perto  <- function(a, b, tol = 2e-5) length(a) == length(b) && length(a) > 0 && !anyNA(c(a, b)) && max(abs(a - b)) <= tol
ler    <- function(n) fread(file.path(PASTA_RESULTADOS, paste0(n, '.csv')), encoding = 'UTF-8', na.strings = '')
con <- conectar(); q <- function(...) DBI::dbGetQuery(con, sprintf(...))
l <- ler('limites'); m <- ler('medidas')[versao == 'oficial']

# 1. Limites
x <- m[l[cenario == 'medido'], on = .(recorte, grupo, ano)]; testar('valores medidos iguais às tabelas', perto(c(x$H, x$MPI), c(x$i.H, x$i.MPI)))
x <- q("SELECT sum(peso * (score + 1 / 27 >= .25 - 1e-9)::INT) / sum(peso) AS H, sum(peso * (score + 1 / 27) * (score + 1 / 27 >= .25 - 1e-9)::INT) / sum(peso) AS MPI FROM '%s'", arquivo_indice(1970))
testar('1970 com todos privados de proteção social', perto(unlist(x), unlist(l[grupo == 'Brasil' & ano == 1970 & cenario != 'medido', .(H, MPI)])))
testar('o limite nunca fica abaixo do medido', l[, .(d = H[cenario != 'medido'] - H[cenario == 'medido']), by = .(grupo, ano)][, all(d > 0)])
s <- cenario_2022(con)
a <- as.data.table(q("SELECT uf // 10 AS regiao, 2 * sum(peso * d23) / sum(peso) AS e, 2 * sum(peso * d32) / sum(peso) AS b FROM '%s' WHERE pontos IS NOT NULL GROUP BY 1 ORDER BY 1", arquivo_indice(2010)))
z <- s[, .(e = sum(w * d23) / sum(w), b = sum(w * d32) / sum(w)), keyby = regiao]; testar('cenário pessimista: o dobro das taxas de 2010 em cada região', perto(c(z$e, z$b), c(a$e, a$b), 1e-6))
u <- as.data.table(q("SELECT uf // 10 AS regiao, urbano, sum(peso) AS w, sum(peso * pontos) AS p FROM '%s' GROUP BY 1, 2 ORDER BY 1, 2", arquivo_indice(2022)))
z <- s[, .(w = sum(w), p = sum(w * (pontos - 2 * d23 - 2 * d32))), keyby = .(regiao, urbano)]; testar('a população e as demais privações de 2022 não mudam', perto(z$w / u$w, rep(1, nrow(u)), 1e-9) && perto(z$p / u$p, rep(1, nrow(u)), 1e-9))
h <- vapply(c(0, .5, 1), function(x) cenario_2022(con, x)[, sum(w * (pontos * 4 >= 27)) / sum(w)], 0)
testar(sprintf('H cresce com o aumento suposto: %s', paste(sprintf('%.1f', 100 * h), collapse = ', ')), all(diff(c(m[recorte == 'brasil' & ano == 2022, H], h)) > 0) && perto(h[3], l[grupo == 'Brasil' & cenario == 'pessimista', H]))

# 2. Escolaridade: em 1970, basta um adulto com quatro anos
e <- ler('escolaridade'); testar('regra do índice igual às tabelas', perto(e[regra == 'do índice'][order(ano), H], m[recorte == 'brasil'][order(ano), H]))
p <- as.data.table(q("SELECT V0300::BIGINT AS id, (%s) AS idade, (%s) AS estudo FROM %s WHERE hash(V0300::BIGINT) %% 50 = 7", .idade_1970, .estudo_1970, .fonte('pes', 1970)))
i <- as.data.table(q("SELECT V0300 AS id, peso, pontos, d43 FROM '%s' WHERE hash(V0300::BIGINT) %% 50 = 7", arquivo_indice(1970)))
p <- p[idade >= 20, .(x = as.integer(!any(estudo >= 4, na.rm = TRUE))), by = id]; i[, x := p$x[match(id, p$id)]][is.na(x), x := 0L]
dic <- dicionario(1970); .fonte_do_projeto <- .fonte; .fonte <- function(tipo, ano) sprintf('(SELECT * FROM %s WHERE hash(V0300::BIGINT) %% 50 = 7)', .fonte_do_projeto(tipo, ano))
arrow::write_parquet(as.data.frame(as.data.table(q("SELECT * FROM '%s' WHERE hash(V0300::BIGINT) %% 50 = 7", arquivo_indice(1970)))), f <- file.path(tempdir(), 'mpi_1970.parquet'))
antes <- arquivo_indice; arquivo_indice <- function(ano) gsub('\\\\', '/', f); r <- .escolaridade_da_epoca(con, 1970); arquivo_indice <- antes; .fonte <- .fonte_do_projeto
testar(sprintf('escolaridade da época refeita em %s domicílios de 1970', nrow(i)), nrow(i) > 50000 && perto(c(r$p_epoca, r$H_epoca), c(i[, sum(peso * x) / sum(peso)], i[, sum(peso * ((pontos + 2 * (x - d43)) * 4 >= 27)) / sum(peso)]), 1e-9))
testar('idade do mínimo menor em cada censo', identical(vapply(c(1970, 1980, 1991, 2000, 2010, 2022), .idade_da_epoca, 0L), c(20L, 24L, 35L, 44L, 54L, 66L)))

# 3. Renda: meio salário mínimo de setembro de 1991 por pessoa, a linha da série P0 do Ipeadata
linha <- 21000 * fator_real(1991); ipea <- fread('config/pobreza_renda.csv', encoding = 'UTF-8')[codigo == 'P0']
n <- vapply(ipea$ano, function(a) q("SELECT 100 * sum(peso * moradores * (rpcr < %f)::INT) / sum(peso * moradores) AS x FROM '%s' WHERE rpcr IS NOT NULL", linha, arquivo_indice(a))$x, 0)
testar(sprintf('pobreza de renda com a linha do Ipea: %s', paste(sprintf('%d: %.1f e %.1f', ipea$ano, n, ipea$pobres), collapse = '; ')), abs(n - ipea$pobres)[ipea$ano == 1970] < 1 && all(abs(n - ipea$pobres) < 6))
desconectar(con)
if (FALHAS > 0) { cat(FALHAS, 'falha(s)\n'); quit(status = 1) }
