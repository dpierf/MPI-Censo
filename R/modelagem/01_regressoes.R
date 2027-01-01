# ==============================================================================
# MPI-Censo: quem é mais pobre, com as demais características iguais
#
#   1. Regressão logística: chance de o domicílio ser pobre
#   2. Regressão fracionária: parte das privações (score), com todos os domicílios
#   3. Decomposição de Oaxaca-Blinder: quanto da diferença entre dois grupos vem da composição
#
# A renda NÃO entra como explicação: ela faz parte do índice e pesa mais que qualquer outro
# indicador. Com ela no modelo, a pobreza explicaria a si mesma, e a desvantagem que passa
# pela renda sumiria.
#
# Todas as variáveis são categorias. Por isso, basta somar os domicílios de cada combinação
# (grupos), e o resultado é o mesmo de usar o Censo inteiro, domicílio a domicílio, inclusive
# nos erros-padrão, que são agrupados por região imediata.
#
# Saída, só com agregados: docs/dados/modelos_efeitos.csv e modelos_diferencas.csv
# ==============================================================================

# Categorias de cada variável. A primeira é a referência
VARIAVEIS_MODELO <- list(
  regiao   = c('Sudeste', 'Norte', 'Nordeste', 'Sul', 'Centro-Oeste'),
  situacao = c('Urbano', 'Rural'),
  sexo     = c('Homem', 'Mulher'),
  cor      = c('Branca', 'Preta', 'Parda', 'Amarela', 'Indígena'),
  arranjo  = c('Casal sem filhos', 'Casal com filhos', 'Monoparental', 'Unipessoal', 'Outros'))
NOMES_VARIAVEIS <- c(regiao = 'Região', situacao = 'Situação', sexo = 'Sexo do responsável', cor = 'Cor ou raça', arranjo = 'Arranjo')

# Um Censo resumido: cada linha é uma combinação de categorias em uma região imediata. O de 1970 não
# pergunta a cor: ela fica vazia, e os modelos daquele ano não a usam
grupos_modelo <- function(con, ano, idade = FALSE) {
  d <- as.data.table(DBI::dbGetQuery(con, sprintf("
    SELECT c.rim, c.rim // 100000 AS regiao, urbano AS situacao, sexo, raca AS cor, arranjo2 AS arranjo %s,
           sum(peso) AS w, sum(peso * pobre_%s) / sum(peso) AS pobre, sum(peso * score) / sum(peso) AS score, count(*) AS n
    FROM '%s' m JOIN '%s' c USING (ano, code_muni)
    WHERE score IS NOT NULL AND (raca IS NOT NULL OR m.ano = 1970) AND peso > 0 %s GROUP BY ALL ORDER BY ALL",
    if (idade) ", least(greatest(idade, 15), 80) // 10 AS faixa" else '', CORTE, arquivo_indice(ano), .CORRESPONDENCIA, if (idade) 'AND idade IS NOT NULL' else '')))
  for (v in names(VARIAVEIS_MODELO)) d[, (v) := factor(NOMES[[v]][as.character(get(v))], VARIAVEIS_MODELO[[v]])]
  for (v in names(VARIAVEIS_MODELO)) d[, (v) := droplevels(get(v))]        # não há indígenas em 1980
  if (idade) d[, faixa := factor(faixa)]
  d[, w := w / mean(w)][]
}

# Efeito médio de estar na categoria, e não na referência, com o resto como é: diferença, em
# pontos, entre a pobreza prevista nos dois casos. Erro-padrão pelo método delta
.efeito_medio <- function(m, d, v, categoria, X, V) {
  trocar <- function(k) { Z <- X; Z[, grep(paste0('^', v), colnames(X))] <- 0; col <- paste0(v, k); if (col %in% colnames(X)) Z[, col] <- 1; Z }
  b  <- stats::coef(m); p <- d$w / sum(d$w)
  X1 <- trocar(categoria); X0 <- trocar(levels(d[[v]])[1])
  p1 <- stats::plogis(as.vector(X1 %*% b)); p0 <- stats::plogis(as.vector(X0 %*% b))
  g  <- colSums(p * p1 * (1 - p1) * X1) - colSums(p * p0 * (1 - p0) * X0)
  c(efeito = sum(p * (p1 - p0)), ep = sqrt(as.numeric(t(g) %*% V %*% g)))
}

# Variáveis que o Censo mediu
.presentes <- function(d, v = names(VARIAVEIS_MODELO)) Filter(function(x) !all(is.na(d[[x]])), v)

# Sem a correção que conta linhas: aqui as linhas são grupos, e não domicílios
.CORRECAO <- function() fixest::ssc(K.adj = FALSE)

regressao <- function(d, resposta, variaveis = .presentes(d)) {
  f <- stats::as.formula(paste(resposta, '~', paste(variaveis, collapse = ' + ')))
  m <- fixest::feglm(f, d, family = stats::quasibinomial(), weights = ~w, vcov = ~rim, ssc = .CORRECAO(), glm.tol = 1e-10, notes = FALSE)
  X <- stats::model.matrix(f, d); X <- X[, names(stats::coef(m))]; V <- stats::vcov(m)
  rbindlist(lapply(intersect(variaveis, names(VARIAVEIS_MODELO)), function(v) rbindlist(lapply(levels(d[[v]])[-1], function(k) {
    e <- .efeito_medio(m, d, v, k, X, V); termo <- paste0(v, k)
    observado <- d[, .(y = stats::weighted.mean(get(resposta), w)), by = c(v)]
    data.table(variavel = NOMES_VARIAVEIS[[v]], categoria = k, referencia = levels(d[[v]])[1],
               diferenca_observada = observado[get(v) == k, y] - observado[get(v) == levels(d[[v]])[1], y],
               efeito = e[['efeito']], ic_inferior = e[['efeito']] - 1.96 * e[['ep']], ic_superior = e[['efeito']] + 1.96 * e[['ep']],
               razao_de_chances = exp(stats::coef(m)[[termo]]), rc_inferior = exp(stats::coef(m)[[termo]] - 1.96 * sqrt(V[termo, termo])), rc_superior = exp(stats::coef(m)[[termo]] + 1.96 * sqrt(V[termo, termo])))
  }))))
}

# Diferença média entre dois grupos = parte da composição + parte que sobra. A resposta é ser
# pobre (o que o painel mostra) ou a parte das privações.
# Os pesos de cada característica vêm da regressão com os dois grupos juntos e um indicador do
# grupo. A parte que sobra é o coeficiente desse indicador: a distância entre domicílios com as
# mesmas características observadas. Não mede, sozinha, discriminação
COMPARACOES <- list(
  list(nome = 'Negros e brancos',                      variavel = 'cor',      a = c('Preta', 'Parda'),   b = 'Branca'),
  list(nome = 'Rural e urbano',                        variavel = 'situacao', a = 'Rural',               b = 'Urbano'),
  list(nome = 'Responsável mulher e homem',            variavel = 'sexo',     a = 'Mulher',              b = 'Homem'),
  list(nome = 'Monoparental e casal com filhos',       variavel = 'arranjo',  a = 'Monoparental',        b = 'Casal com filhos'),
  list(nome = 'Casal com filhos e sem filhos',         variavel = 'arranjo',  a = 'Casal com filhos',    b = 'Casal sem filhos'))

# Resumo do perfil de cada grupo: % dos domicílios em cada situação
PERFIL <- list(regiao = c('Norte', 'Nordeste'), situacao = 'Rural', sexo = 'Mulher', cor = c('Preta', 'Parda'), arranjo = c('Casal com filhos', 'Monoparental'))

oaxaca_blinder <- function(d, comp, resposta = 'pobre') {
  x <- d[get(comp$variavel) %in% c(comp$a, comp$b)][, grupo := as.integer(get(comp$variavel) %in% comp$a)]
  outras <- setdiff(.presentes(d), comp$variavel)
  for (v in outras) x[, (v) := droplevels(get(v))]
  f  <- stats::as.formula(paste(resposta, '~ grupo +', paste(outras, collapse = ' + ')))
  m  <- fixest::feols(f, x, weights = ~w, vcov = ~rim, ssc = .CORRECAO(), notes = FALSE)
  t  <- fixest::feols(stats::as.formula(paste(resposta, '~ grupo')), x, weights = ~w, vcov = ~rim, ssc = .CORRECAO(), notes = FALSE)
  X  <- stats::model.matrix(f, x); b <- stats::coef(m)
  A  <- x$grupo == 1
  medias <- colSums(X[A, ] * x$w[A]) / sum(x$w[A]) - colSums(X[!A, ] * x$w[!A]) / sum(x$w[!A])
  parte  <- vapply(outras, function(v) { k <- grep(paste0('^', v), names(b), value = TRUE); sum(medias[k] * b[k]) }, 0)
  r <- data.table(comparacao = comp$nome, media_a = stats::weighted.mean(x[[resposta]][A], x$w[A]), media_b = stats::weighted.mean(x[[resposta]][!A], x$w[!A]),
                  diferenca = stats::coef(t)[['grupo']], dif_inferior = stats::coef(t)[['grupo']] - 1.96 * fixest::se(t)[['grupo']], dif_superior = stats::coef(t)[['grupo']] + 1.96 * fixest::se(t)[['grupo']],
                  composicao = sum(parte), nao_explicado = b[['grupo']], ne_inferior = b[['grupo']] - 1.96 * fixest::se(m)[['grupo']], ne_superior = b[['grupo']] + 1.96 * fixest::se(m)[['grupo']])
  for (v in names(VARIAVEIS_MODELO)) r[, paste0('composicao_', v) := if (v %in% outras) parte[[v]] else NA_real_]
  for (g in c('a', 'b')) for (v in names(PERFIL)) { z <- if (g == 'a') A else !A; r[, paste0('perfil_', g, '_', v) := if (v %in% .presentes(d)) sum(x$w[z & x[[v]] %in% PERFIL[[v]]]) / sum(x$w[z]) else NA_real_] }
  r[]
}

gerar_regressoes <- function(con, anos = ANOS, pasta = PASTA_RESULTADOS) {
  if (!requireNamespace('fixest', quietly = TRUE)) stop('Instale antes: fixest', call. = FALSE)
  efeitos <- list(); diferencas <- list()
  for (a in anos) {
    d <- grupos_modelo(con, a); pares <- Filter(function(k) k$variavel %in% .presentes(d), COMPARACOES)
    efeitos[[length(efeitos) + 1]] <- cbind(ano = a, modelo = 'Ser pobre', regressao(d, 'pobre'))
    efeitos[[length(efeitos) + 1]] <- cbind(ano = a, modelo = 'Parte das privações', regressao(d, 'score'))
    diferencas[[length(diferencas) + 1]] <- cbind(ano = a, modelo = 'Ser pobre', rbindlist(lapply(pares, function(k) oaxaca_blinder(d, k, 'pobre'))))
    diferencas[[length(diferencas) + 1]] <- cbind(ano = a, modelo = 'Parte das privações', rbindlist(lapply(pares, function(k) oaxaca_blinder(d, k, 'score'))))
    message('Modelos de ', a, ': ', format(sum(d$n), big.mark = '.', decimal.mark = ','), ' domicílios em ', format(nrow(d), big.mark = '.', decimal.mark = ','), ' grupos')
  }
  gravar <- function(x, nome) {
    v <- setdiff(names(x)[vapply(x, is.double, TRUE)], 'ano'); x[, (v) := lapply(.SD, round, 5), .SDcols = v]
    fwrite(x, file.path(pasta, paste0(nome, '.csv')), na = '', encoding = 'UTF-8')
  }
  gravar(rbindlist(efeitos), 'modelos_efeitos'); gravar(rbindlist(diferencas), 'modelos_diferencas')
  invisible(TRUE)
}
