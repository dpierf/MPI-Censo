# ==============================================================================
# MPI-Censo: tabelas de resultados, só com agregados
#
# As figuras e a página do projeto leem estas tabelas, e não os domicílios. Por isso elas
# podem ir para o GitHub, inclusive com 2022. Nenhum grupo com menos de MINIMO domicílios
# na amostra é gravado.
#
#   medidas.csv        H, A e MPI por recorte, grupo e ano
#   dimensoes.csv      privação média e contribuição de cada dimensão
#   indicadores.csv    os 13 indicadores
#   score.csv          distribuição do score, em 27 avos
#   faixas.csv         faixas de pobreza e perfil de cada uma, Brasil
#   cortes.csv         sensibilidade ao corte k, Brasil
#   decomposicao.csv   variação do MPI entre censos: efeito de H e efeito de A
#   regioes_imediatas.csv   H, A e MPI das 510 RIMs
#
# versao: 'oficial' usa tudo o que cada censo traz; 'sem_energia_e_bens' retira esses dois
# indicadores de todos os anos, para comparar com 2022, que não os mede; 'dez_indicadores' usa só os
# presentes nos seis censos: sem energia, sem bens e sem proteção social. Pesos e corte não mudam.
# ==============================================================================

PASTA_RESULTADOS <- 'docs/dados'
MINIMO <- 100

NOMES <- list(
  regiao   = c('1' = 'Norte', '2' = 'Nordeste', '3' = 'Sudeste', '4' = 'Sul', '5' = 'Centro-Oeste'),
  uf       = c('11' = 'RO', '12' = 'AC', '13' = 'AM', '14' = 'RR', '15' = 'PA', '16' = 'AP', '17' = 'TO', '21' = 'MA', '22' = 'PI', '23' = 'CE',
               '24' = 'RN', '25' = 'PB', '26' = 'PE', '27' = 'AL', '28' = 'SE', '29' = 'BA', '31' = 'MG', '32' = 'ES', '33' = 'RJ', '35' = 'SP',
               '41' = 'PR', '42' = 'SC', '43' = 'RS', '50' = 'MS', '51' = 'MT', '52' = 'GO', '53' = 'DF'),
  situacao = c('1' = 'Urbano', '2' = 'Rural'),
  sexo     = c('1' = 'Homem', '2' = 'Mulher'),
  cor      = c('1' = 'Branca', '2' = 'Preta', '3' = 'Amarela', '4' = 'Parda', '5' = 'Indígena'),
  arranjo  = c(NN = 'Unipessoal', SN = 'Casal sem filhos', SS = 'Casal com filhos', NS = 'Monoparental', OU = 'Outros'))
NOMES_DIMENSOES <- c(d1 = 'Moradia', d2 = 'Serviços básicos', d3 = 'Padrão de vida', d4 = 'Educação', d5 = 'Emprego e proteção')
NOMES_INDICADORES <- c(d11 = 'Material', d12 = 'Espaço', d13 = 'Posse', d21 = 'Água', d22 = 'Saneamento', d23 = 'Energia', d31 = 'Renda', d32 = 'Bens',
                       d41 = 'Frequência escolar', d42 = 'Atraso escolar', d43 = 'Escolaridade', d51 = 'Emprego', d52 = 'Proteção social')

# Limites inferiores de cada faixa, em % do score. As da tese ficam como sensibilidade
FAIXAS <- list('15-25-50' = c(0, 15, 25, 50), '20-33-50 (tese)' = c(0, 20, 100 / 3, 50))
NOMES_FAIXAS <- c('Não pobre', 'Vulnerável', 'Pobre', 'Extremamente pobre')

.VERSOES <- list(oficial = character(0), sem_energia_e_bens = c('d23', 'd32'), dez_indicadores = c('d23', 'd32', 'd52'))

# Um censo por vez: totais por grupo e por valor do score. Tudo o mais sai daqui
.totais <- function(con, ano, versao) {
  usar   <- setdiff(names(PESOS), .VERSOES[[versao]])
  pontos <- if (versao == 'oficial') 'pontos' else paste(sprintf('%g * coalesce(%s, 0)', PESOS[usar], usar), collapse = ' + ')
  grupos <- c('regiao', 'uf', 'rm', 'situacao', 'sexo', 'cor', 'arranjo', 'sexo, arranjo', 'rim')
  chaves <- c('regiao', 'uf', 'rm', 'situacao', 'sexo', 'cor', 'arranjo', 'rim')
  d <- DBI::dbGetQuery(con, sprintf("
    WITH base AS (
      SELECT m.* EXCLUDE (uf, regiao, pontos, sexo), %s AS pontos, sexo::VARCHAR AS sexo, urbano::VARCHAR AS situacao, raca::VARCHAR AS cor, arranjo2, c.rim::VARCHAR AS rim, r.rm,
        -- Território atual: em 1980, Tocantins ainda era Goiás, e Fernando de Noronha era território federal
        CASE WHEN m.ano = 1980 AND m.uf IN (20, 52) THEN c.rim // 10000 ELSE m.uf END AS uf_atual
      FROM '%s' m
      LEFT JOIN (SELECT * FROM '%s' WHERE ano = %d) c ON c.code_muni = m.code_muni
      LEFT JOIN (SELECT rm, code_muni // 10 AS c6 FROM read_csv('config/municipio_rm.csv', header = true) WHERE lista_2022 = 1) r
        ON r.c6 = CASE WHEN m.ano = 1980 THEN m.code_muni ELSE m.code_muni // 10 END
      WHERE m.pontos IS NOT NULL
    ), b AS (
      SELECT * EXCLUDE (arranjo, arranjo2), arranjo2 AS arranjo, uf_atual::VARCHAR AS uf, (uf_atual // 10)::VARCHAR AS regiao FROM base
    )
    SELECT %s, grouping(%s) AS nivel, pontos::INT AS pontos, count(*) AS n, sum(peso) AS w, %s
    FROM b GROUP BY GROUPING SETS (%s, (pontos))",
    pontos, arquivo_indice(ano), .CORRESPONDENCIA, as.integer(ano), paste(chaves, collapse = ', '), paste(chaves, collapse = ', '),
    paste(sprintf('sum(peso * %1$s) AS %1$s', names(PESOS)), collapse = ', '), paste0('(', grupos, ', pontos)', collapse = ', ')))
  d <- as.data.table(d)

  # Que recorte é cada linha: em grouping(), o bit vale 0 quando a chave participa
  bit <- function(k) 2^(length(chaves) - match(k, chaves))
  tudo <- sum(vapply(chaves, bit, 0))
  d[, `:=`(recorte = NA_character_, grupo = NA_character_)]
  d[nivel == tudo, `:=`(recorte = 'brasil', grupo = 'Brasil')]
  for (k in chaves) d[nivel == tudo - bit(k), `:=`(recorte = k, grupo = get(k))]
  for (k in setdiff(names(NOMES), 'sexo_arranjo')) d[recorte == k, grupo := NOMES[[k]][grupo]]
  d[nivel == tudo - bit('sexo') - bit('arranjo'), `:=`(recorte = 'sexo_arranjo', grupo = paste0(NOMES$sexo[sexo], ' | ', NOMES$arranjo[arranjo]))]
  if (anyNA(d$recorte)) stop('Recorte não identificado em ', ano)
  d <- d[!is.na(grupo)]                             # cor não declarada e municípios fora das nove RMs
  d <- rbind(d, d[recorte == 'rm'][, grupo := AGREGADO_RM][, c(lapply(.SD, sum), regiao = NA, uf = NA, rm = NA, situacao = NA, sexo = NA, cor = NA, arranjo = NA, rim = NA, nivel = NA),
                                                         by = .(recorte, grupo, pontos), .SDcols = c('n', 'w', names(PESOS))], use.names = TRUE)
  d[, c(chaves, 'nivel') := NULL]
  d[, `:=`(ano = ano, versao = versao)][]
}

.somar <- function(t, por) {
  t[, pobre := pontos * 4 >= 27]                    # corte de 25%
  t[, c(list(n = sum(n), w = sum(w), H = sum(w[pobre]) / sum(w), MPI = sum((w * pontos)[pobre]) / 27 / sum(w)),
        setNames(lapply(names(PESOS), function(i) sum(get(i)) / sum(w)), paste0('bruto_', names(PESOS))),
        setNames(lapply(names(PESOS), function(i) sum(get(i)[pobre]) / sum(w)), paste0('cens_', names(PESOS)))), by = por]
}

gerar_resultados <- function(con, anos = ANOS, pasta = PASTA_RESULTADOS) {
  dir.create(pasta, recursive = TRUE, showWarnings = FALSE)
  # 2022 já não tem energia nem bens: a versão comparável é a própria oficial
  t <- rbindlist(lapply(anos, function(a) rbindlist(lapply(names(.VERSOES), function(v) {
    if (a == 2022 && v == 'sem_energia_e_bens') return(NULL)
    .totais(con, a, v)
  }))))
  t <- rbind(t, t[ano == 2022 & versao == 'oficial' & recorte != 'rim'][, versao := 'sem_energia_e_bens'])
  chave <- c('recorte', 'grupo', 'ano', 'versao')
  s <- .somar(t, chave)[n >= MINIMO]
  s[, A := MPI / H]
  t <- t[s[, ..chave], on = chave]

  gravar <- function(x, nome, casas = 5) {
    v <- names(x)[vapply(x, is.double, TRUE)]; v <- setdiff(v, c('ano', 'domicilios'))
    if (length(v)) x[, (v) := lapply(.SD, round, casas), .SDcols = v]
    fwrite(x, file.path(pasta, paste0(nome, '.csv')), na = '', encoding = 'UTF-8')
    invisible(x)
  }
  ordem <- function(x) x[order(match(recorte, c('brasil', 'regiao', 'uf', 'rm', 'situacao', 'sexo', 'cor', 'arranjo', 'sexo_arranjo')), versao, ano, grupo)]

  # H, A e MPI
  gravar(ordem(s[recorte != 'rim', .(recorte, grupo, ano, versao, H, A, MPI, n, domicilios = round(w))]), 'medidas')

  # Regiões imediatas, com nome para o mapa
  nomes <- fread('config/nomes_rim.csv', encoding = 'UTF-8')
  r <- s[recorte == 'rim' & versao == 'oficial'][, rim := as.integer(grupo)][nomes, on = 'rim', `:=`(nome = i.nome, uf = i.uf)]
  gravar(r[order(ano, rim), .(rim, nome, uf, ano, H, A, MPI, n)], 'regioes_imediatas')

  # Indicadores e dimensões. A contribuição soma o MPI. Indicador que o censo não mede fica vazio
  i <- melt(s[recorte != 'rim'], id.vars = c(chave, 'MPI'), measure.vars = list(privados = paste0('bruto_', names(PESOS)), pobres_e_privados = paste0('cens_', names(PESOS))), variable.name = 'k')
  i[, cod := names(PESOS)[as.integer(k)]]
  for (v in names(.VERSOES)) i[versao == v & cod %in% .VERSOES[[v]], `:=`(privados = NA_real_, pobres_e_privados = NA_real_)]
  for (a in anos) i[ano == a & cod %in% dicionario(a)$ausentes, `:=`(privados = NA_real_, pobres_e_privados = NA_real_)]
  i[, contribuicao := pobres_e_privados * PESOS[cod] / 27]
  i[, dim := substr(cod, 1, 2)]
  gravar(ordem(i[versao == 'oficial', .(recorte, grupo, ano, versao, indicador = NOMES_INDICADORES[cod], dimensao = NOMES_DIMENSOES[dim], privados, pobres_e_privados, contribuicao)])[, versao := NULL], 'indicadores')
  total <- tapply(PESOS, substr(names(PESOS), 1, 2), sum)
  d <- i[, .(privacao_media = sum(privados * PESOS[cod], na.rm = TRUE) / total[[dim]], contribuicao = sum(contribuicao, na.rm = TRUE), MPI = MPI[1]), by = c(chave, 'dim')]
  gravar(ordem(d[, .(recorte, grupo, ano, versao, dimensao = NOMES_DIMENSOES[dim], privacao_media, contribuicao, parcela = contribuicao / MPI)]), 'dimensoes')

  # Distribuição do score: todos os 28 valores, inclusive os que ninguém tem
  o <- t[versao == 'oficial' & recorte %in% c('brasil', 'regiao', 'rm', 'situacao', 'sexo', 'cor', 'arranjo')]
  grade <- unique(o[, .(recorte, grupo, ano)])[, .(pontos = 0:27), by = .(recorte, grupo, ano)]
  p <- o[grade, on = .(recorte, grupo, ano, pontos)][is.na(w), w := 0][, parcela := w / sum(w), by = .(recorte, grupo, ano)]
  p[, acumulada := cumsum(parcela), by = .(recorte, grupo, ano)]
  gravar(p[, .(recorte, grupo, ano, pontos, score = pontos / 27, parcela, acumulada)], 'score', 6)

  # Faixas de pobreza e o perfil de cada uma
  br <- o[recorte == 'brasil']
  f <- rbindlist(lapply(names(FAIXAS), function(e) {
    x <- copy(br)[, faixa := NOMES_FAIXAS[findInterval(pontos * 100 / 27 + 1e-9, FAIXAS[[e]])]]
    x <- x[, c(list(domicilios_w = sum(w)), lapply(DIMENSOES, function(k) { k <- setdiff(k, dicionario(ano[1])$ausentes)
      sum(vapply(k, function(j) sum(get(j)) * PESOS[[j]], 0)) / sum(w) })), by = .(ano, faixa)]
    setnames(x, names(DIMENSOES), NOMES_DIMENSOES)
    for (k in names(DIMENSOES)) x[, (NOMES_DIMENSOES[[k]]) := get(NOMES_DIMENSOES[[k]]) / sum(PESOS[DIMENSOES[[k]]])]
    x[, parcela := domicilios_w / sum(domicilios_w), by = ano][, `:=`(esquema = e, domicilios_w = NULL)]
  }))
  setcolorder(f, c('esquema', 'ano', 'faixa', 'parcela'))
  gravar(f[order(esquema, ano, match(faixa, NOMES_FAIXAS))], 'faixas')

  # Sensibilidade ao corte
  k <- rbindlist(lapply(names(CORTES), function(x) { q <- CORTES[[x]]
    br[, .(k = as.integer(x), H = sum(w[pontos * q[2] >= 27 * q[1]]) / sum(w), MPI = sum((w * pontos)[pontos * q[2] >= 27 * q[1]]) / 27 / sum(w)), by = ano] }))
  gravar(k[order(k, ano), .(k, ano, H, A = MPI / H, MPI)], 'cortes')

  # MPI = H x A: a variação se divide em dois efeitos que a somam exatamente. A parte em que
  # H e A mudam juntos é repartida ao meio (Shapley)
  m <- s[recorte != 'rim'][order(recorte, grupo, versao, ano)]
  m[, `:=`(ano0 = shift(ano), H0 = shift(H), A0 = shift(A), MPI0 = shift(MPI)), by = .(recorte, grupo, versao)]
  gravar(ordem(m[!is.na(ano0), .(recorte, grupo, ano, versao, periodo = paste0(ano0, '-', ano), variacao_MPI = MPI - MPI0, efeito_H = (H - H0) * (A + A0) / 2, efeito_A = (A - A0) * (H + H0) / 2)])[, ano := NULL], 'decomposicao', 6)

  message('Tabelas de resultados em ', pasta)
  invisible(s)
}
