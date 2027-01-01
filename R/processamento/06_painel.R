# ==============================================================================
# MPI-Censo: dados do painel (docs/painel/index.html)
#
#   docs/painel/painel_dados.js   abas Explorar, Comparar e Regiões
#
# Comparar e Regiões vêm das tabelas de docs/dados. Só a aba Explorar usa o índice: ela cruza
# local x área x UMA característica por vez, para todos os cortes.
#
# Sigilo: nenhum recorte com menos de MINIMO_PAINEL domicílios na amostra é gravado. Em 2022, também
# sai o recorte 'irmão' que permitiria achar um deles por subtração, e isso se repete até não haver
# nenhum caso. O número de domicílios é arredondado. O navegador nunca recebe um valor oculto.
# ==============================================================================

MINIMO_PAINEL <- 200

ATRIBUTOS <- list(
  sexo      = c('Homem', 'Mulher'),
  cor       = c('Branca', 'Preta', 'Parda', 'Amarela', 'Indígena'),
  arranjo   = c('Casal com filhos', 'Casal sem filhos', 'Monoparental', 'Unipessoal', 'Outros'),
  idade     = c('Até 29 anos', '30 a 44 anos', '45 a 59 anos', '60 anos ou mais'),
  moradores = c('1', '2', '3', '4', '5 ou mais'))


# 1. RECORTES ------------------------------------------------------------------

# Totais por local, área (0 = todas), atributo (0 = nenhum) e categoria, com H e MPI em cada corte
.recortes <- function(con, anos = ANOS) {
  ind <- names(PESOS)
  b <- rbindlist(lapply(anos, function(a) as.data.table(DBI::dbGetQuery(con, sprintf("
    WITH b AS (
      SELECT (CASE WHEN m.ano = 1980 AND m.uf IN (20, 52) THEN c.rim // 10000 ELSE m.uf END)::VARCHAR AS uf, r.rm, urbano AS area,
        sexo::VARCHAR AS sexo, raca::VARCHAR AS cor, arranjo2 AS arranjo,
        CASE WHEN idade < 30 THEN '1' WHEN idade < 45 THEN '2' WHEN idade < 60 THEN '3' WHEN idade >= 60 THEN '4' END AS idade,
        least(moradores, 5)::VARCHAR AS moradores, pontos::INT AS pontos, peso, %s
      FROM '%s' m
      LEFT JOIN (SELECT * FROM '%s' WHERE ano = %d) c ON c.code_muni = m.code_muni
      LEFT JOIN (SELECT rm, code_muni // 10 AS c6 FROM read_csv('config/municipio_rm.csv', header = true) WHERE lista_2022 = 1) r
        ON r.c6 = CASE WHEN m.ano = 1980 THEN m.code_muni ELSE m.code_muni // 10 END
      WHERE m.pontos IS NOT NULL
    )
    SELECT %d AS ano, uf, rm, area, %s, grouping(%s) AS nivel, pontos, count(*)::DOUBLE AS n, sum(peso) AS w, %s
    FROM b GROUP BY GROUPING SETS (%s)",
    paste(ind, collapse = ', '), arquivo_indice(a), .CORRESPONDENCIA, as.integer(a), as.integer(a), paste(names(ATRIBUTOS), collapse = ', '), paste(names(ATRIBUTOS), collapse = ', '),
    paste(sprintf('coalesce(sum(peso * %1$s), 0) AS %1$s', ind), collapse = ', '), paste0('(uf, rm, area, pontos', c('', paste0(', ', names(ATRIBUTOS))), ')', collapse = ', '))))))

  # Em grouping(), o bit vale 0 quando a chave participa. Categoria vazia = não declarada: só entra no total
  k <- length(ATRIBUTOS); b[, `:=`(atributo = 0L, categoria = 0L)]
  for (i in seq_len(k)) {
    v <- names(ATRIBUTOS)[i]; l <- b$nivel == 2^k - 1 - 2^(k - i); x <- b[[v]][l]
    b[l, `:=`(atributo = i, categoria = if (v %in% names(NOMES)) match(NOMES[[v]][x], ATRIBUTOS[[v]]) else as.integer(x))]
  }
  for (q in names(CORTES)) { s <- CORTES[[q]]; b[, paste0('H', q) := w * (pontos * s[2] >= 27 * s[1])]; b[, paste0('M', q) := get(paste0('H', q)) * pontos / 27] }
  valores <- c('n', 'w', ind, paste0('H', names(CORTES)), paste0('M', names(CORTES)))

  b[, `:=`(brasil = 'Brasil', regiao = NOMES$regiao[substr(uf, 1, 1)], uf = NOMES$uf[uf], metropole = fifelse(is.na(rm), NA_character_, paste('RM', rm)), metropoles = fifelse(is.na(rm), NA_character_, 'RM Total'))]
  t <- rbindlist(lapply(c('brasil', 'regiao', 'uf', 'metropole', 'metropoles'), function(l) b[!is.na(get(l)), lapply(.SD, sum), by = .(ano, local = get(l), area, atributo, categoria), .SDcols = valores]))
  t <- rbind(t, t[, c(.(area = 0L), lapply(.SD, sum)), by = .(ano, local, atributo, categoria), .SDcols = valores], use.names = TRUE)
  t[!is.na(categoria)][order(ano, local, area, atributo, categoria)]
}


# 2. SIGILO --------------------------------------------------------------------

# Quem soma quem: categorias -> total, urbana e rural -> todas as áreas, local -> local maior
.somas <- function(d) {
  uf <- stats::setNames(NOMES$regiao[substr(names(NOMES$uf), 1, 1)], NOMES$uf); rms <- grep('^RM (?!Total)', unique(d$local), value = TRUE, perl = TRUE)
  maior <- c(stats::setNames(rep('Brasil', 5), NOMES$regiao), uf, stats::setNames(rep('RM Total', length(rms)), rms))
  chave <- c('ano', 'local', 'area', 'atributo', 'categoria'); d <- copy(d)[, linha := .I]
  ligar <- function(f, p) data.table(filho = f$linha, pai = d[p, on = chave, x.linha])
  a <- d[categoria > 0]; b <- d[area > 0]; c <- d[local %in% names(maior)]
  s <- rbindlist(list(ligar(a, copy(a)[, `:=`(atributo = 0L, categoria = 0L)]), ligar(b, copy(b)[, area := 0L]), ligar(c, copy(c)[, local := maior[local]])), idcol = 'soma')
  if (anyNA(s$pai)) stop('Recorte sem o total correspondente')
  s[, atributo := fifelse(soma == 1L, d$atributo[filho], 0L)][]
}

# TRUE para o que não pode aparecer. Com um só filho oculto e o total à vista, bastaria subtrair
.ocultar <- function(t, controlado = 2022) {
  o <- t$n < MINIMO_PAINEL; l <- which(t$ano %in% controlado); if (!length(l)) return(o)
  d <- t[l]; s <- .somas(d); x <- o[l]
  repeat {
    r <- s[, .(ocultos = sum(x[filho]), visivel = !x[pai[1]], menor = { v <- filho[!x[filho]]; if (length(v)) v[which.min(d$n[v])] else NA_integer_ }), by = .(soma, atributo, pai)][visivel & ocultos == 1]
    if (!nrow(r)) break
    x[unique(c(r[!is.na(menor), menor], r[is.na(menor), pai]))] <- TRUE
  }
  o[l] <- x; o
}


# 3. GRAVAÇÃO ------------------------------------------------------------------

# Números inteiros em base 36, com largura fixa: o arquivo fica bem menor. Vazio = '-'
.base36 <- function(x, largura) {
  a <- c(0:9, letters); y <- round(x); r <- rep('', length(x)); z <- ifelse(is.na(y), 0, y)
  for (i in seq_len(largura)) { r <- paste0(a[z %% 36 + 1], r); z <- z %/% 36 }
  if (any(z > 0)) stop('Número grande demais para a largura')
  r[is.na(y)] <- strrep('-', largura); r
}

gerar_painel <- function(con, pasta = PASTA_RESULTADOS, edicao = Sys.Date()) {
  ler <- function(n) fread(file.path(pasta, paste0(n, '.csv')), encoding = 'UTF-8', na.strings = '')
  anos <- ANOS; na_ordem <- function(x, coluna) x[[coluna]][match(anos, x$ano)]

  # Explorar
  t <- .recortes(con); t <- t[!.ocultar(t)]; ind <- names(PESOS)
  for (a in anos) for (k in dicionario(a)$ausentes) t[ano == a, (k) := NA_real_]      # o que o Censo não mediu
  t[, texto := do.call(paste0, c(list(.base36(n / 100, 4)), lapply(c(paste0('H', names(CORTES)), paste0('M', names(CORTES))), function(k) .base36(1e5 * get(k) / w, 4)), lapply(ind, function(k) .base36(1000 * get(k) / w, 2))))]
  t[, chave := paste0(match(ano, anos) - 1, area, atributo, categoria)]
  explorar <- list(cortes = as.integer(names(CORTES)), indicadores = unname(Map(function(a, b) c(a, b), NOMES_INDICADORES[ind], NOMES_DIMENSOES[substr(ind, 1, 2)])),
                   recortes = lapply(split(t, t$local), function(x) as.list(stats::setNames(x$texto, x$chave))))

  # Comparar
  m <- ler('medidas'); of <- m[versao == 'oficial']
  e <- ler('modelos_efeitos')[modelo == 'Ser pobre', .(ano, variavel, categoria, referencia, obs = round(100 * diferenca_observada, 1), efeito = round(100 * efeito, 1), inf = round(100 * ic_inferior, 1), sup = round(100 * ic_superior, 1))]
  o <- ler('modelos_diferencas')[modelo == 'Ser pobre']
  dif <- lapply(seq_len(nrow(o)), function(i) {
    por <- function(inicio, casas) lapply(stats::setNames(names(VARIAVEIS_MODELO), names(VARIAVEIS_MODELO)), function(v) round(100 * o[[paste0(inicio, v)]][i], casas))
    list(ano = o$ano[i], par = o$comparacao[i], a = round(100 * o$media_a[i], 1), b = round(100 * o$media_b[i], 1), perfil = round(100 * o$composicao[i], 1), resto = round(100 * o$nao_explicado[i], 1),
         partes = por('composicao_', 2), pa = por('perfil_a_', 1), pb = por('perfil_b_', 1)) })
  nivel <- lapply(stats::setNames(names(NOMES_VARIAVEIS), NOMES_VARIAVEIS), function(v) lapply(split(of[recorte == v], of[recorte == v, grupo]), function(x) round(na_ordem(x, 'H'), 4)))

  # Regiões
  g <- ler('grupos_regioes'); k <- ler('concentracao'); r <- ler('regioes_imediatas'); s <- ler('desigualdade_regional')
  k[, tipo := match(tipo, c('Pobreza alta', 'Pobreza baixa', 'Menos pobre que as vizinhas', 'Mais pobre que as vizinhas'), nomatch = 0L)]
  g[, faixa := findInterval(MPI, c(.05, .10, .20, .33, .50)) + 1L]
  rim <- lapply(split(g, g$rim), function(x) { j <- r[rim == x$rim[1]]; c1 <- k[rim == x$rim[1]]
    list(nome = x$nome[1], uf = x$uf[1], h = round(na_ordem(j, 'H'), 4), mp = round(na_ordem(j, 'MPI'), 4), hc = round(na_ordem(x, 'H'), 4), m = round(na_ordem(x, 'MPI'), 4),
         b = na_ordem(x, 'faixa'), t = na_ordem(x, 'grupo'), c = na_ordem(c1, 'tipo'), f = round(na_ordem(c1, 'forca'), 1)) })
  p <- ler('grupos_perfil'); perfil <- lapply(unique(p$indicador), function(i) list(i = i, v = p[indicador == i][order(grupo), round(privados, 4)]))
  sem <- m[recorte == 'brasil' & versao == 'sem_energia_e_bens']; br <- of[recorte == 'brasil']; sx <- of[recorte == 'sexo', .(p = domicilios[grupo == 'Mulher'] / sum(domicilios)), by = ano]

  dados <- list(edicao = format(edicao), anos = anos, minimo = MINIMO_PAINEL, tipos = TIPOS_REGIAO, efeitos = e, dif = dif, nivel = nivel, rim = rim, perfil = perfil,
                brasil = list(hc = round(na_ordem(sem, 'H'), 4), m = round(na_ordem(sem, 'MPI'), 4)), alcance = list(mais = round(na_ordem(s, 'mais_pobres_1980'), 4), menos = round(na_ordem(s, 'menos_pobres_1980'), 4)),
                mulher = round(na_ordem(sx, 'p'), 4), lacuna_2010 = round(100 * (br[ano == 2010, H] - sem[ano == 2010, H]), 1), explorar = explorar)
  dir.create('docs/painel', showWarnings = FALSE)
  .escrever_js('docs/painel/painel_dados.js', 'PAINEL', jsonlite::toJSON(dados, auto_unbox = TRUE, digits = 8, na = 'null'))
  message('Painel em docs/painel: ', format(nrow(t), big.mark = '.', decimal.mark = ','), ' recortes, ', round(file.size('docs/painel/painel_dados.js') / 1024), ' KB')
  invisible(dados)
}
