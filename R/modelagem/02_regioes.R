# ==============================================================================
# MPI-Censo: as 510 regiões imediatas no tempo e no espaço
#
#   1. Convergência: as regiões mais pobres se aproximam das demais?
#   2. Tipos: sete tipos de região, pela % de domicílios pobres e pela moradia, com a mesma regra em todos os anos
#   3. Concentração (LISA): onde a pobreza alta ou baixa forma blocos de regiões vizinhas
#
# Tudo usa o MPI sem energia e bens, em todos os anos. O Censo de 2022 não mede os dois, e eles
# pesavam mais nas regiões pobres: comparar com o índice completo criaria uma aproximação falsa.
# Em 1970, falta também a proteção social, que fica sem somar pontos.
#
# Saída: convergencia, desigualdade_regional, grupos_regioes, grupos_perfil e concentracao,
# em docs/dados.
# ==============================================================================

INDICADORES_COMUNS <- setdiff(names(PESOS), c('d23', 'd32'))

# MPI comparável e privações de cada região em cada Censo
.regioes_comparaveis <- function(con, anos = ANOS) {
  pontos <- paste(sprintf('%g * coalesce(%s, 0)', PESOS[INDICADORES_COMUNS], INDICADORES_COMUNS), collapse = ' + ')
  as.data.table(DBI::dbGetQuery(con, sprintf("
    SELECT rim, ano, sum(peso * p * (p * 4 >= 27)::int) / 27 / sum(peso) AS MPI, sum(peso * (p * 4 >= 27)::int) / sum(peso) AS H, sum(peso) AS w, %s
    FROM (SELECT c.rim, m.*, %s AS p FROM read_parquet([%s]) m JOIN '%s' c USING (ano, code_muni) WHERE score IS NOT NULL)
    GROUP BY rim, ano ORDER BY ano, rim", paste(sprintf('sum(peso * %1$s) / sum(peso) AS %1$s', INDICADORES_COMUNS), collapse = ', '),
    pontos, paste(sprintf("'%s'", arquivo_indice(anos)), collapse = ', '), .CORRESPONDENCIA)))
}

# Matriz de vizinhança das regiões presentes: 1 se têm divisa. Com linhas = TRUE, cada linha soma 1
.vizinhanca <- function(rims, linhas = TRUE) {
  v <- fread('config/vizinhos_rim.csv'); v <- v[rim %in% rims & vizinha %in% rims]
  W <- matrix(0, length(rims), length(rims)); W[cbind(match(v$rim, rims), match(v$vizinha, rims))] <- 1
  if (linhas) W / pmax(rowSums(W), 1) else W
}

# Índice de Moran, com valor-p por permutação: vizinhas são mais parecidas do que ao acaso?
.moran <- function(x, W, vezes = 999) {
  x <- x - mean(x); indice <- function(z) sum(z * (W %*% z)) / sum(z^2)
  o <- indice(x); set.seed(2026); s <- replicate(vezes, indice(sample(x)))
  c(I = o, p = (1 + sum(abs(s - mean(s)) >= abs(o - mean(s)))) / (vezes + 1))
}


# 1. CONVERGÊNCIA --------------------------------------------------------------

# Regressão com erro espacial (SEM), por máxima verossimilhança: vizinhas podem errar juntas
.sem <- function(y, X, W) {
  autovalores <- eigen(W, only.values = TRUE)$values; n <- length(y)
  residuo <- function(l) { A <- diag(n) - l * W; stats::lm.fit(A %*% X, as.vector(A %*% y)) }
  menos_ll <- function(l) n / 2 * log(sum(residuo(l)$residuals^2) / n) - sum(log(Mod(1 - l * autovalores)))
  l <- stats::optimize(menos_ll, c(-.99, .999), tol = 1e-8)$minimum
  A <- diag(n) - l * W; f <- residuo(l); s2 <- sum(f$residuals^2) / n
  list(b = f$coefficients, ep = sqrt(diag(s2 * solve(crossprod(A %*% X)))), lambda = l)
}
# Erro-padrão robusto (HC1), com ou sem agrupamento por estado
.robusto <- function(m, grupo = NULL) {
  X <- stats::model.matrix(m); u <- stats::residuals(m); B <- solve(crossprod(X)); n <- nrow(X); k <- ncol(X)
  E <- if (is.null(grupo)) X * u else rowsum(X * u, grupo); g <- nrow(E)
  sqrt(diag(B %*% crossprod(E) %*% B) * if (is.null(grupo)) n / (n - k) else g / (g - 1) * (n - 1) / (n - k))
}

# Variação anual do ln(MPI) explicada pelo ln(MPI) inicial. Negativo: as mais pobres se aproximam
convergencia <- function(r, periodos) {
  w <- dcast(r, rim ~ ano, value.var = 'MPI')
  rbindlist(lapply(periodos, function(p) {
    x <- w[!is.na(get(as.character(p[1]))) & !is.na(get(as.character(p[2])))]
    y <- log(x[[as.character(p[2])]] / x[[as.character(p[1])]]) / (p[2] - p[1]); inicial <- log(x[[as.character(p[1])]])
    W <- .vizinhanca(x$rim); uf <- factor(x$rim %/% 10000)
    simples <- stats::lm(y ~ inicial); estado <- stats::lm(y ~ inicial + uf); s <- .sem(y, cbind(1, inicial), W)
    linha <- function(modelo, b, ep, u, lambda = NA) { m <- .moran(u, W); data.table(periodo = paste(p, collapse = '-'), modelo, regioes = nrow(x), beta = 100 * b, ic_inferior = 100 * (b - 1.96 * ep), ic_superior = 100 * (b + 1.96 * ep), lambda, moran = m[['I']], moran_p = m[['p']]) }
    rbind(linha('Simples', stats::coef(simples)[[2]], .robusto(simples)[[2]], stats::residuals(simples)),
          linha('Dentro de cada estado', stats::coef(estado)[[2]], .robusto(estado, uf)[[2]], stats::residuals(estado)),
          linha('Com efeito das vizinhas', s$b[[2]], s$ep[[2]], as.vector((diag(nrow(W)) - s$lambda * W) %*% (y - cbind(1, inicial) %*% s$b)), s$lambda))
  }))
}

# Distância entre as regiões em cada ano, e quanto dela está entre estados. Cada região vale um.
# As duas últimas colunas acompanham grupos fixos: as 20% mais pobres e as 20% menos pobres em 1980
desigualdade_regional <- function(r) {
  q <- r[ano == 1980, .(rim, quinto = ceiling(5 * frank(MPI, ties.method = 'first') / .N))]
  grupo <- function(k, nome) r[rim %in% q[quinto == k, rim], stats::setNames(list(mean(MPI)), nome), keyby = ano]
  .desigualdade(r)[grupo(5, 'mais_pobres_1980'), on = 'ano'][grupo(1, 'menos_pobres_1980'), on = 'ano']
}
.desigualdade <- function(r) r[, {
  l <- log(MPI); uf <- rim %/% 10000; entre <- stats::ave(l, uf)
  .(regioes = .N, media = mean(MPI), desvio_em_pontos = 100 * stats::sd(MPI), variancia_log = mean((l - mean(l))^2), entre_estados = mean((entre - mean(l))^2) / mean((l - mean(l))^2), moran = .moran(MPI, .vizinhanca(rim))[['I']])
}, by = ano]


# 2. TIPOS --------------------------------------------------------------------

# A regra usa dois números: a % de domicílios pobres e a % com moradia de material precário. Como ela
# não muda, um tipo significa o mesmo em 1980 e em 2022, e a região muda de tipo quando melhora
TIPOS_REGIAO <- c('Extrema', 'Crítica', 'Severa', 'Acentuada', 'Intermediária', 'Atenuada', 'Residual')
LIMITES_TIPO <- c(.80, .60, .45, .30, .15)
MORADIA_PRECARIA <- 1 / 3        # separa Extrema de Crítica, as duas com 80% ou mais de pobres

tipo_regiao <- function(H, precaria) {
  k <- 7L - findInterval(H, rev(LIMITES_TIPO))     # 2 = 80% ou mais, ..., 7 = menos de 15%
  ifelse(k == 2L & precaria >= MORADIA_PRECARIA, 1L, k)
}


# 3. CONCENTRAÇÃO (LISA) -------------------------------------------------------

# Compara a média das vizinhas de cada região com a de vizinhas sorteadas. A força é a distância,
# em desvios-padrão, entre a média observada e a sorteada. Como são 510 testes por ano, os
# valores-p são corrigidos (Benjamini-Hochberg): espera-se até 5% de falsas concentrações
lisa <- function(r, vezes = 9999, limite = .05) r[, {
  W <- .vizinhanca(rim, linhas = FALSE); z <- (MPI - mean(MPI)) / stats::sd(MPI); n <- length(z); q <- rowSums(W)
  media <- as.vector(W %*% z) / pmax(q, 1); set.seed(2026)
  s <- vapply(seq_len(n), function(i) {
    if (q[i] == 0) return(c(1, 0))
    x <- colMeans(matrix(z[-i][sample.int(n - 1, q[i] * vezes, replace = TRUE)], q[i]))
    c(min(1, 2 * (1 + min(sum(x >= media[i]), sum(x <= media[i]))) / (vezes + 1)), (media[i] - mean(x)) / stats::sd(x))
  }, c(0, 0))
  p <- stats::p.adjust(s[1, ], 'BH'); sig <- p < limite
  .(rim, MPI, vizinhas = q, tipo = fcase(!sig, 'Sem concentração', z > 0 & media > 0, 'Pobreza alta', z < 0 & media < 0, 'Pobreza baixa', z > 0, 'Mais pobre que as vizinhas', default = 'Menos pobre que as vizinhas'), forca = s[2, ], p_corrigido = p)
}, by = ano]


# GRAVAÇÃO ---------------------------------------------------------------------

gerar_regioes <- function(con, anos = ANOS, pasta = PASTA_RESULTADOS) {
  gravar <- function(x, nome, casas = 5) {
    v <- setdiff(names(x)[vapply(x, is.double, TRUE)], 'ano'); x <- copy(x); x[, (v) := lapply(.SD, round, casas), .SDcols = v]
    fwrite(x, file.path(pasta, paste0(nome, '.csv')), na = '', encoding = 'UTF-8')
  }
  r <- .regioes_comparaveis(con, anos)
  seguidos <- lapply(seq_along(anos)[-1], function(i) anos[c(i - 1, i)])
  gravar(convergencia(r, c(seguidos, list(range(anos)))), 'convergencia')
  gravar(desigualdade_regional(r), 'desigualdade_regional')

  nomes <- fread('config/nomes_rim.csv', encoding = 'UTF-8')
  g <- copy(r)[, grupo := tipo_regiao(H, d11)]
  gravar(g[nomes, on = 'rim', `:=`(nome = i.nome, uf = i.uf)][, .(rim, nome, uf, ano, grupo, tipo = TIPOS_REGIAO[grupo], H, MPI)], 'grupos_regioes')
  perfil <- melt(g, id.vars = c('grupo', 'w', 'MPI', 'H'), measure.vars = INDICADORES_COMUNS, variable.name = 'indicador')
  gravar(perfil[, .(privados = sum((value * w)[!is.na(value)]) / sum(w[!is.na(value)]), MPI = stats::weighted.mean(MPI, w), H = stats::weighted.mean(H, w)), keyby = .(grupo, tipo = TIPOS_REGIAO[grupo], indicador = factor(NOMES_INDICADORES[as.character(indicador)], NOMES_INDICADORES))], 'grupos_perfil')

  gravar(lisa(r)[nomes, on = 'rim', `:=`(nome = i.nome, uf = i.uf)][, .(rim, nome, uf, ano, MPI, tipo, forca, p_corrigido)], 'concentracao', 4)
  message('Convergência, tipos e concentração em ', pasta)
  invisible(r)
}
