# ==============================================================================
# MPI-Censo: até onde o que falta, e a régua da escolaridade, mudariam o resultado
#
#   limites.csv        1970 com todos privados de proteção social, e 2022 no cenário pessimista
#   escolaridade.csv   o índice com o mínimo de estudo que a lei de cada época exigia
#   deflator.csv       o índice com a correção de preços sugerida pelo Ipea
#   renda_censos.csv   % de pessoas pobres pela renda, com a linha do Atlas do Desenvolvimento Humano
#
# As tabelas vão para docs/dados, só com agregados.
# ==============================================================================

# 1. LIMITES -------------------------------------------------------------------

# Aumento suposto, no cenário pessimista, das taxas de privação de energia e de bens de 2010
AUMENTO_PESSIMISTA <- 1      # 1 = o dobro

# Domicílios por região, situação e pontos dos indicadores que os dois Censos medem
.celulas <- function(con, ano, extras = character(0)) {
  fora <- if (length(extras)) paste0(' - ', paste(sprintf('%g * %s', PESOS[extras], extras), collapse = ' - ')) else ''
  as.data.table(DBI::dbGetQuery(con, sprintf("SELECT uf // 10 AS regiao, urbano, (pontos%s)::INT AS pontos, %s sum(peso) AS w FROM '%s' WHERE pontos IS NOT NULL GROUP BY ALL ORDER BY ALL",
    fora, paste(sprintf('%s, ', extras), collapse = ''), arquivo_indice(ano))))
}
.hm <- function(pontos, w) { p <- pontos * 4 >= 27; list(H = sum(w[p]) / sum(w), MPI = sum((w * pontos)[p]) / 27 / sum(w)) }

# 2022 sem energia nem bens: as duas privações são postas em domicílios parecidos com os que as tinham em
# 2010 (mesma região, situação e pontos nos demais indicadores), e as taxas de cada região são levadas a
# (1 + aumento) vezes as de 2010. O ajuste alterna entre as duas taxas até as duas fecharem. Serve para
# aumentos a partir de zero: com taxa nula, não fecharia nos grupos em que todos eram privados em 2010
cenario_2022 <- function(con, aumento = AUMENTO_PESSIMISTA) {
  a <- .celulas(con, 2010, c('d23', 'd32')); b <- .celulas(con, 2022)
  alvo <- a[, .(energia = pmin(1, (1 + aumento) * sum(w * d23) / sum(w)), bens = pmin(1, (1 + aumento) * sum(w * d32) / sum(w))), by = regiao]
  g <- b[, CJ(d23 = 0:1, d32 = 0:1), by = .(regiao, urbano, pontos, w22 = w)]
  g[, w := a[g, on = .(regiao, urbano, pontos, d23, d32), x.w]][is.na(w), w := 0]
  # Combinação que não existia em 2010 na mesma situação: vale a região inteira e, na falta dela, sem privação
  r <- a[, .(w = sum(w)), by = .(regiao, pontos, d23, d32)]
  g[, r := r[g, on = .(regiao, pontos, d23, d32), x.w]][is.na(r), r := 0]
  g[, parte := if (sum(w) > 0) w / sum(w) else if (sum(r) > 0) r / sum(r) else as.numeric(d23 == 0 & d32 == 0), by = .(regiao, urbano, pontos)]
  g[alvo, on = 'regiao', `:=`(energia = i.energia, bens = i.bens)][, m := w22 * parte]
  for (i in 1:300) {
    g[, m := m * fifelse(d23 == 1, energia[1] * sum(m) / sum(m * d23), (1 - energia[1]) * sum(m) / sum(m * (1 - d23))), by = regiao]
    g[, m := m * fifelse(d32 == 1, bens[1] * sum(m) / sum(m * d32), (1 - bens[1]) * sum(m) / sum(m * (1 - d32))), by = regiao]
    g[, m := m * w22 / sum(m), by = .(regiao, urbano, pontos)]
  }
  g[, .(regiao, urbano, pontos = pontos + PESOS[['d23']] * d23 + PESOS[['d32']] * d32, d23, d32, w = m)]
}

gerar_limites <- function(con, pasta = PASTA_RESULTADOS) {
  juntar <- function(x, ano, cenario) rbind(x[, .hm(pontos, w)][, `:=`(recorte = 'brasil', grupo = 'Brasil')],
    x[, .hm(pontos, w), keyby = regiao][, `:=`(recorte = 'regiao', grupo = NOMES$regiao[as.character(regiao)], regiao = NULL)])[, `:=`(ano = ano, cenario = cenario)]
  p <- .celulas(con, 1970); u <- .celulas(con, 2022)
  x <- rbind(juntar(p, 1970, 'medido'), juntar(copy(p)[, pontos := pontos + PESOS[['d52']]], 1970, 'todos privados de proteção social'),
             juntar(u, 2022, 'medido'), juntar(cenario_2022(con), 2022, 'pessimista'))
  x[, A := MPI / H]; x[, c('H', 'A', 'MPI') := lapply(.SD, round, 5), .SDcols = c('H', 'A', 'MPI')]
  fwrite(x[, .(recorte, grupo, ano, cenario, H, A, MPI)], file.path(pasta, 'limites.csv'), encoding = 'UTF-8')
  invisible(x)
}


# 2. ESCOLARIDADE PELA LEI DA ÉPOCA --------------------------------------------

# Até 1971, a lei pedia quatro séries; a Lei 5.692/1971 passou a oito anos, dos 7 aos 14. Quem nasceu até
# 1956 já tinha 14 anos em 1970 e não foi alcançado: para essas pessoas bastam 4 anos (5 em 2022). É a idade
# a partir da qual vale o mínimo menor, no lugar dos 60 anos do índice. Em 1970, são todos os adultos
ULTIMO_NASCIMENTO <- 1956
.idade_da_epoca <- function(ano) max(20L, as.integer(ano - ULTIMO_NASCIMENTO))

.escolaridade_da_epoca <- function(con, ano) {
  p <- dicionario(ano)$pes; antes <- p[['baixa_escolaridade']]
  regra <- gsub('\\b60\\b', .idade_da_epoca(ano), antes, perl = TRUE)
  if (identical(regra, antes)) stop('A idade do mínimo menor não foi encontrada na regra de ', ano)
  as.data.table(DBI::dbGetQuery(con, sprintf("
    WITH z AS (SELECT V0300::BIGINT AS id, min(CASE WHEN (%s) >= 20 THEN coalesce(%s, true)::INT END) AS x FROM %s GROUP BY 1),
         b AS (SELECT peso, d43, pontos, coalesce(x, 0) AS novo FROM '%s' i LEFT JOIN z ON z.id = i.V0300 WHERE pontos IS NOT NULL)
    SELECT sum(peso * d43) / sum(peso) AS p_indice, sum(peso * novo) / sum(peso) AS p_epoca, sum(peso * (pontos * 4 >= 27)::INT) / sum(peso) AS H_indice,
      sum(peso * ((pontos + %g * (novo - d43)) * 4 >= 27)::INT) / sum(peso) AS H_epoca FROM b",
    p[['idade']], regra, .fonte('pes', ano), arquivo_indice(ano), PESOS[['d43']])))
}

gerar_escolaridade <- function(con, anos = ANOS, pasta = PASTA_RESULTADOS) {
  x <- rbindlist(lapply(anos, function(a) { r <- .escolaridade_da_epoca(con, a)
    data.table(ano = a, regra = c('do índice', 'da época'), idade_do_minimo_menor = c(60L, .idade_da_epoca(a)), privados = round(c(r$p_indice, r$p_epoca), 5), H = round(c(r$H_indice, r$H_epoca), 5)) }))
  fwrite(x, file.path(pasta, 'escolaridade.csv'), encoding = 'UTF-8')
  invisible(x)
}


# 3. POBREZA DE RENDA NOS CENSOS -----------------------------------------------

# A linha do Atlas do Desenvolvimento Humano: R$ 140 por pessoa, a preços de agosto de 2010. As séries
# publicadas vão até 2010; esta conta, com a renda do índice, leva a mesma linha até 2022
LINHA_ATLAS <- 140

gerar_renda <- function(con, anos = ANOS, pasta = PASTA_RESULTADOS) {
  # Meio centavo de folga: muita gente declarou exatamente R$ 140 em 2010, e a linha inclui quem tem esse valor
  x <- rbindlist(lapply(anos, function(a) data.table(ano = a, pobres = round(DBI::dbGetQuery(con, sprintf(
    "SELECT sum(peso * moradores * (rpcr <= %.10f)::INT) / sum(peso * moradores) AS p FROM '%s' WHERE rpcr IS NOT NULL", (LINHA_ATLAS + .005) * .inflacao('2010-08'), arquivo_indice(a)))$p, 5))))
  fwrite(x, file.path(pasta, 'renda_censos.csv'))
  invisible(x)
}


# 4. OUTRA CORREÇÃO DE PREÇOS --------------------------------------------------

# Corseuil e Foguel (2002) sugerem duas mudanças. Os preços são os do dia 1º do mês seguinte ao da renda,
# quando os salários costumam ser pagos: a média geométrica dos dois meses. E a inflação de julho de 1994
# ganha 22,25%, que os índices não captaram na passagem para o real. Aqui, com o IPCA
AJUSTE_1994 <- 1.2225
.fator_ipea <- function(ano) {
  r <- .renda_censo[match(ano, .renda_censo$ano), ]; k <- match(r$mes, names(.ipca))
  .ipca[[PRECOS_DE]] / sqrt(.ipca[[k]] * .ipca[[k + 1]]) / r$moeda * if (ano < 1994) AJUSTE_1994 else 1
}

# A linha de renda e a do Atlas não mudam: só a renda de cada Censo
gerar_deflator <- function(con, anos = ANOS, pasta = PASTA_RESULTADOS) {
  x <- rbindlist(lapply(anos, function(a) rbindlist(lapply(c('do índice', 'do Ipea'), function(d) data.table(ano = a, correcao = d, DBI::dbGetQuery(con, sprintf("
    WITH z AS (SELECT peso, moradores, rpcr * %1$.17g AS renda, d31, pontos FROM '%2$s' WHERE pontos IS NOT NULL),
         b AS (SELECT *, (renda < %3$.10f)::INT AS novo, pontos + %4$g * ((renda < %3$.10f)::INT - d31) AS p FROM z)
    SELECT sum(peso * novo) / sum(peso) AS privados_renda, sum(peso * (p * 4 >= 27)::INT) / sum(peso) AS H, sum(peso * p * (p * 4 >= 27)::INT) / 27 / sum(peso) AS MPI,
      sum(peso * moradores * (renda <= %5$.10f)::INT) / sum(peso * moradores) AS pobres_renda FROM b",
    if (d == 'do Ipea') .fator_ipea(a) / fator_real(a) else 1, arquivo_indice(a), linha_renda(), PESOS[['d31']], (LINHA_ATLAS + .005) * .inflacao('2010-08'))))))))
  x[, c('privados_renda', 'H', 'MPI', 'pobres_renda') := lapply(.SD, round, 5), .SDcols = c('privados_renda', 'H', 'MPI', 'pobres_renda')]
  fwrite(x, file.path(pasta, 'deflator.csv'), encoding = 'UTF-8')
  invisible(x)
}
