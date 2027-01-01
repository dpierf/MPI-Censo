# ==============================================================================
# Confere as regressões e a decomposição de R/modelagem/01_regressoes.R
#
#   1. Usar grupos dá o mesmo resultado que usar os domicílios, um a um
#   2. O efeito médio é igual ao calculado de novo, à mão, pela previsão do glm do R
#   3. A decomposição soma a diferença, e as tabelas gravadas estão em dia
#   Rscript tests/08_modelos.R
# ==============================================================================

source('R/carregar.R', encoding = 'UTF-8')
FALHAS <- 0
testar <- function(nome, ok) { if (!isTRUE(ok)) FALHAS <<- FALHAS + 1; cat(if (isTRUE(ok)) '  ok     ' else '  FALHOU ', nome, '\n') }
perto  <- function(a, b, tol = 1e-6) length(a) == length(b) && length(a) > 0 && !anyNA(c(a, b)) && max(abs(a - b)) <= tol
con <- conectar()
ano <- max(ANOS)

# 1. Uma em cada dez regiões imediatas, domicílio a domicílio
d <- grupos_modelo(con, ano)[rim %% 10 == 3]
u <- as.data.table(DBI::dbGetQuery(con, sprintf("SELECT c.rim, c.rim // 100000 AS regiao, urbano AS situacao, sexo, raca AS cor, arranjo2 AS arranjo, peso AS w, pobre_25 AS pobre, score
  FROM '%s' m JOIN '%s' c USING (ano, code_muni) WHERE c.rim %% 10 = 3 AND score IS NOT NULL AND raca IS NOT NULL", arquivo_indice(ano), .CORRESPONDENCIA)))
for (v in names(VARIAVEIS_MODELO)) u[, (v) := factor(NOMES[[v]][as.character(get(v))], VARIAVEIS_MODELO[[v]])]
u[, w := w / mean(w)]
f <- function(y) as.formula(paste(y, '~', paste(names(VARIAVEIS_MODELO), collapse = ' + ')))
for (y in c('pobre', 'score')) {
  g <- fixest::feglm(f(y), d, family = quasibinomial(), weights = ~w, vcov = ~rim, ssc = .CORRECAO(), glm.tol = 1e-10, notes = FALSE)
  m <- fixest::feglm(f(y), u, family = quasibinomial(), weights = ~w, vcov = ~rim, ssc = .CORRECAO(), glm.tol = 1e-10, notes = FALSE)
  testar(sprintf('%s: %s grupos dão os coeficientes de %s domicílios', y, nrow(d), nrow(u)), perto(coef(g), coef(m)[names(coef(g))], 1e-5))
  testar(paste(y, ': e os mesmos erros-padrão'), perto(fixest::se(g), fixest::se(m)[names(coef(g))], 1e-5))
}
rm(u)

# 2. Efeito médio refeito com glm e predict
h <- suppressWarnings(glm(f('pobre'), quasibinomial(), d, weights = w, control = glm.control(epsilon = 1e-12)))
prever <- function(v, k) { z <- copy(d); z[, (v) := factor(k, levels(d[[v]]))]; weighted.mean(predict(h, z, type = 'response'), d$w) }
r <- regressao(d, 'pobre')
testar('efeitos médios iguais aos refeitos', perto(r$efeito, unlist(lapply(names(VARIAVEIS_MODELO), function(v) vapply(levels(d[[v]])[-1], function(k) prever(v, k) - prever(v, levels(d[[v]])[1]), 0))), 1e-6))

# 3. Tabelas gravadas
e <- fread(file.path(PASTA_RESULTADOS, 'modelos_efeitos.csv'), encoding = 'UTF-8'); o <- fread(file.path(PASTA_RESULTADOS, 'modelos_diferencas.csv'), encoding = 'UTF-8')
testar('composição e parte que sobra somam a diferença', perto(o$composicao + o$nao_explicado, o$diferenca, 3e-5) && perto(o$media_a - o$media_b, o$diferenca, 3e-5))
testar('as características somam a composição', perto(rowSums(o[, grep('^composicao_', names(o)), with = FALSE], na.rm = TRUE), o$composicao, 5e-5))
d <- grupos_modelo(con, ano); desconectar(con)
p <- d[cor %in% c('Preta', 'Parda'), sum(w * (regiao %in% c('Norte', 'Nordeste'))) / sum(w)]
testar('perfil dos grupos igual ao refeito', perto(o[ano == max(ANOS) & modelo == 'Ser pobre' & comparacao == 'Negros e brancos', perfil_a_regiao], p, 1e-5))
r <- regressao(d, 'pobre')
testar('efeitos gravados estão em dia', perto(e[ano == max(ANOS) & modelo == 'Ser pobre', efeito], r$efeito, 2e-5))
m <- fread(file.path(PASTA_RESULTADOS, 'medidas.csv'), encoding = 'UTF-8')[versao == 'oficial']
x <- e[modelo == 'Ser pobre' & variavel == 'Sexo do responsável', .(ano, diferenca_observada)]; y <- dcast(m[recorte == 'sexo'], ano ~ grupo, value.var = 'H')[, d := Mulher - Homem]
testar('diferença observada por sexo igual à da página', perto(x$diferenca_observada, y[match(x$ano, ano), d], 2e-3))    # aqui, sem os de cor ignorada
testar('todos os censos, dois modelos, cinco comparações (quatro em 1970, sem cor)', uniqueN(e$ano) == length(ANOS) && uniqueN(e$modelo) == 2 && nrow(o) == 5 * 2 * length(ANOS) - 2 && !e[ano == 1970, any(variavel == 'Cor ou raça')])
testar('a renda não está entre as variáveis', !any(grepl('renda|rpc', c(names(VARIAVEIS_MODELO), names(d)), ignore.case = TRUE)))
if (FALHAS > 0) { cat(FALHAS, 'falha(s)\n'); quit(status = 1) }
