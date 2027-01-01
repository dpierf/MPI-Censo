# ==============================================================================
# Confere a convergência, os tipos de região, a concentração e os componentes (R/modelagem/02 e 03)
# por caminhos independentes, e se as tabelas gravadas estão em dia
#   Rscript tests/09_regioes.R
# ==============================================================================

source('R/carregar.R', encoding = 'UTF-8')
FALHAS <- 0
testar <- function(nome, ok) { if (!isTRUE(ok)) FALHAS <<- FALHAS + 1; cat(if (isTRUE(ok)) '  ok     ' else '  FALHOU ', nome, '\n') }
perto  <- function(a, b, tol = 1e-6) length(a) == length(b) && length(a) > 0 && !anyNA(c(a, b)) && max(abs(a - b)) <= tol
ler    <- function(n) fread(file.path(PASTA_RESULTADOS, paste0(n, '.csv')), encoding = 'UTF-8')
con <- conectar(); r <- .regioes_comparaveis(con)

# 1. Base
m <- ler('medidas')[versao == 'sem_energia_e_bens' & recorte == 'brasil'][order(ano)]
testar('as regiões recompõem o MPI comparável do Brasil', perto(r[, weighted.mean(MPI, w), keyby = ano]$V1, m$MPI, 2e-5))
v <- fread('config/vizinhos_rim.csv'); testar('vizinhança simétrica, com as 510 regiões', fsetequal(v, v[, .(rim = vizinha, vizinha = rim)]) && uniqueN(v$rim) == 510 && !any(v$rim == v$vizinha))

# 2. Convergência
w <- dcast(r, rim ~ ano, value.var = 'MPI')[!is.na(`2010`) & !is.na(`2022`)]
x <- data.table(y = log(w$`2022` / w$`2010`) / 12, inicial = log(w$`2010`), uf = factor(w$rim %/% 10000)); W <- .vizinhanca(w$rim)
c1 <- ler('convergencia')[periodo == '2010-2022']
f1 <- fixest::feols(y ~ inicial, x, vcov = 'hetero', notes = FALSE); f2 <- fixest::feols(y ~ inicial | uf, x, vcov = ~uf, ssc = fixest::ssc(K.fixef = 'full'), notes = FALSE)
testar('modelo simples igual ao do fixest', perto(c1[modelo == 'Simples', c(beta, (ic_superior - ic_inferior) / 3.92)], 100 * c(coef(f1)[[2]], fixest::se(f1)[[2]]), 1e-3))
testar('modelo por estado igual ao do fixest', perto(c1[modelo == 'Dentro de cada estado', c(beta, (ic_superior - ic_inferior) / 3.92)], 100 * c(coef(f2)[[1]], fixest::se(f2)[[1]]), 1e-3))
# SEM: otimiza beta, lambda e sigma juntos, pela densidade completa, sem a concentração usada no projeto
X <- cbind(1, x$inicial); n <- nrow(X); a <- .sem(x$y, X, W)
ll <- function(p) { A <- diag(n) - tanh(p[3]) * W; e <- as.vector(A %*% (x$y - X %*% p[1:2])); -(as.numeric(determinant(A)$modulus) - n / 2 * log(2 * pi) - n * p[4] - sum(e^2) / (2 * exp(2 * p[4]))) }
o <- optim(c(a$b + .002, atanh(.6), log(sd(x$y))), ll, method = 'BFGS', control = list(reltol = 1e-14, maxit = 500, parscale = c(.01, .01, .1, .1)))
testar('SEM igual ao da verossimilhança completa', perto(100 * o$par[2], 100 * a$b[[2]], 2e-2) && perto(tanh(o$par[3]), a$lambda, 2e-3))
set.seed(1); e <- solve(diag(n) - .7 * W, rnorm(n, sd = .1)); s <- .sem(2 + .5 * X[, 2] + e, X, W)
testar(sprintf('SEM recupera valores conhecidos: beta %.2f (0,50) e lambda %.2f (0,70)', s$b[[2]], s$lambda), abs(s$b[[2]] - .5) < .05 && abs(s$lambda - .7) < .1)
z <- x$inicial - mean(x$inicial); d <- 0; for (i in seq_len(n)) { k <- which(W[i, ] > 0); d <- d + z[i] * mean(z[k]) }
testar('índice de Moran refeito região a região', perto(.moran(x$inicial, W, 9)[['I']], d / sum(z^2)))

# 3. Tipos: a regra escrita de novo, por extenso
g <- ler('grupos_regioes')[order(ano, rim)]; r <- r[order(ano, rim)]
esperado <- r[, fcase(H >= .80 & d11 >= 1 / 3, 'Extrema', H >= .80, 'Crítica', H >= .60, 'Severa', H >= .45, 'Acentuada', H >= .30, 'Intermediária', H >= .15, 'Atenuada', default = 'Residual')]
testar('tipos iguais à regra, em todas as regiões e anos', identical(g$tipo, esperado) && identical(g$grupo, match(esperado, TIPOS_REGIAO)))
testar('limites exatos ficam no tipo de cima', identical(tipo_regiao(c(.8, .8, .6, .45, .3, .15, .1499), c(1 / 3, .33, 0, 0, 0, 0, 0)), 1:7))
testar('perfil dos tipos em dia', perto(ler('grupos_perfil')[indicador == 'Renda'][order(grupo), privados], r[, .(v = weighted.mean(d31, w)), keyby = match(esperado, TIPOS_REGIAO)]$v, 2e-5))
q <- r[ano == 1980][order(MPI)]; n <- nrow(q); ponta <- list(menos_pobres_1980 = q$rim[seq_len(n %/% 5)], mais_pobres_1980 = tail(q$rim, n - (4 * n) %/% 5)); a <- ler('desigualdade_regional')[order(ano)]
testar('grupos fixos de 1980 iguais aos refeitos', all(vapply(names(ponta), function(k) perto(a[[k]], r[rim %in% ponta[[k]], mean(MPI), keyby = ano]$V1, 2e-5), TRUE)))

# 4. Concentração: compara com o Gi* de Getis e Ord, em fórmula fechada
q <- ler('concentracao'); testar('uma linha por região e ano', nrow(q) == nrow(r) && !anyDuplicated(q[, .(rim, ano)]))
co <- vapply(ANOS, function(a) { b <- q[ano == a]; S <- .vizinhanca(b$rim, FALSE); diag(S) <- 1; t <- rowSums(S); N <- nrow(b); sg <- sqrt(mean(b$MPI^2) - mean(b$MPI)^2)
  gi <- (as.vector(S %*% b$MPI) - mean(b$MPI) * t) / (sg * sqrt((N * t - t^2) / (N - 1))); c(cor(gi, b$forca), sum((b$tipo == 'Pobreza alta' & gi < 0) | (b$tipo == 'Pobreza baixa' & gi > 0))) }, c(0, 0))
testar(sprintf('força acompanha o Gi* (correlação mínima %.2f), sem nenhum sinal contrário', min(co[1, ])), min(co[1, ]) > .97 && all(co[2, ] == 0))
testar('só há concentração com valor-p corrigido abaixo de 5%', all((q$p_corrigido < .05) == (q$tipo != 'Sem concentração') | abs(q$p_corrigido - .05) < 1e-3))

# 5. Componentes: correlação refeita domicílio a domicílio em 1991
u <- as.matrix(DBI::dbGetQuery(con, sprintf("SELECT peso, %s FROM '%s' WHERE score IS NOT NULL", paste(INDICADORES_COMUNS, collapse = ', '), arquivo_indice(1991))))
testar('correlações iguais às dos domicílios, 1991', perto(as.vector(cov.wt(u[, -1], u[, 1] / sum(u[, 1]), cor = TRUE)$cor), as.vector(correlacao_indicadores(con, 1991)), 1e-6)); rm(u)
p <- ler('componentes'); testar('componentes somam 100% em cada ano', perto(p[, sum(parcela), by = ano]$V1, rep(1, length(ANOS)), 1e-4))
desconectar(con)
if (FALHAS > 0) { cat(FALHAS, 'falha(s)\n'); quit(status = 1) }
