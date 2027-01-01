# ==============================================================================
# MPI-Censo: figuras em PNG
#
# Lê as mesmas tabelas da página (docs/dados), que já vêm com o projeto: não é preciso baixar
# os Censos nem ter os dados controlados de 2022. Rode na pasta principal do projeto:
#   source('R/figuras/graficos.R', encoding = 'UTF-8')
#
# Grava em output/figuras, que fica fora do GitHub. As figuras 'anexo' são mais técnicas.
# ==============================================================================

.faltam <- Filter(function(p) !requireNamespace(p, quietly = TRUE), c('ggplot2', 'data.table', 'jsonlite'))
if (length(.faltam) > 0) stop('Instale antes: ', paste(.faltam, collapse = ', '))
if (!file.exists('docs/dados/medidas.csv')) stop('Abra o R na pasta principal do projeto.')
suppressPackageStartupMessages({ library(ggplot2); library(data.table) })

PASTA_FIGURAS <- 'output/figuras'
dir.create(PASTA_FIGURAS, recursive = TRUE, showWarnings = FALSE)


# 1. DADOS, CORES E TEMA -------------------------------------------------------

ler <- function(nome) fread(file.path('docs/dados', paste0(nome, '.csv')), encoding = 'UTF-8', na.strings = '')
medidas <- ler('medidas')
oficial <- medidas[versao == 'oficial']
ANOS    <- sort(unique(medidas$ano))

DIMENSOES <- c('Moradia', 'Serviços básicos', 'Padrão de vida', 'Educação', 'Emprego e proteção')
REGIOES   <- c('Norte', 'Nordeste', 'Sudeste', 'Sul', 'Centro-Oeste')
ARRANJOS  <- c('Casal com filhos', 'Casal sem filhos', 'Monoparental', 'Unipessoal', 'Outros')
FAIXAS    <- c('Não pobre', 'Vulnerável', 'Pobre', 'Extremamente pobre')

# As cores da página, no modo claro
CORES  <- c('#257de0', '#f47230', '#00b894', '#f2a600', '#ee7fac')
AZUIS  <- c('#84b9f3', '#519ced', '#257de0', '#1b64be', '#0e3d7e')
CINZA  <- '#a3a3a3'
COR_ANOS <- c('#a3a3a3', AZUIS)        # 1970 em cinza: é aproximado
FONTE  <- 'Fonte: Censos Demográficos, IBGE. Elaboração própria (MPI-Censo).'

pct     <- function(casas = 0) function(x) ifelse(is.na(x), '', paste0(formatC(100 * x, format = 'f', digits = casas, decimal.mark = ','), '%'))
decimal <- function(casas) function(x) ifelse(is.na(x), '', sub('-', '\u2212', formatC(x, format = 'f', digits = casas, decimal.mark = ',')))
cores   <- function(nomes, valores = CORES) setNames(valores[seq_along(nomes)], nomes)

theme_set(theme_minimal(base_size = 12) + theme(
  plot.title = element_text(face = 'bold', size = 15), plot.subtitle = element_text(colour = 'grey40', size = 11, margin = margin(b = 10)),
  plot.caption = element_text(colour = 'grey40', size = 9, hjust = 0, margin = margin(t = 10)),
  plot.title.position = 'plot', plot.caption.position = 'plot', plot.background = element_rect(fill = 'white', colour = NA),
  legend.position = 'bottom', legend.title = element_blank(), strip.text = element_text(face = 'bold', hjust = 0),
  panel.grid.minor = element_blank(), panel.grid.major.x = element_blank(), panel.spacing = unit(16, 'pt')))

textos <- function(titulo, subtitulo = NULL, nota = NULL) labs(title = titulo, subtitle = subtitulo, x = NULL, y = NULL,
                                                              caption = paste(c(nota, FONTE), collapse = '\n'))
# Eixo proporcional: o intervalo entre os Censos vai de 9 a 12 anos
eixo_anos <- function(...) scale_x_continuous(breaks = ANOS, ...)
# 1970 é aproximado: círculo vazio, ligado a 1980 por uma linha tracejada. Recebe a camada de dados do gráfico
serie_anos <- function(largura = .8, tamanho = 2.2, ...) list(
  geom_line(data = function(d) d[d$ano >= 1980, ], linewidth = largura, ...), geom_line(data = function(d) d[d$ano <= 1980, ], linewidth = largura, linetype = '22', ...),
  geom_point(data = function(d) d[d$ano >= 1980, ], size = tamanho, ...), geom_point(data = function(d) d[d$ano < 1980, ], shape = 21, fill = 'white', size = tamanho, stroke = 1, ...))
NOTA_1970 <- '1970 é aproximado: aquele Censo não perguntou sobre contribuição à previdência nem sobre telefone.'

FIGURAS <- list()
figura  <- function(nome, grafico, largura = 9, altura = 6) FIGURAS[[nome]] <<- list(grafico = grafico, largura = largura, altura = altura)

# H, A e MPI lado a lado, no mesmo formato para todos os recortes
tres_medidas <- function(rec, ordem, titulo, subtitulo, paleta = cores(ordem), nota = NULL) {
  nota <- paste(c(nota, if (oficial[recorte == rec & ano == 1970, .N]) NOTA_1970), collapse = '\n')
  x <- melt(oficial[recorte == rec & grupo %in% ordem], id.vars = c('grupo', 'ano'), measure.vars = c('H', 'A', 'MPI'))
  x[, `:=`(grupo = factor(grupo, ordem), variable = factor(variable, c('H', 'A', 'MPI'), c('Domicílios pobres (H)', 'Intensidade (A)', 'Índice (MPI = H × A)')))]
  ggplot(x, aes(ano, value, colour = grupo)) + serie_anos() +
    facet_wrap(~variable, scales = 'free_y') + scale_colour_manual(values = paleta) + expand_limits(y = 0) +
    scale_y_continuous(labels = pct(), expand = expansion(mult = c(0, .06))) + eixo_anos() +
    theme(axis.text.x = element_text(angle = 45, hjust = 1)) + textos(titulo, subtitulo, nota)
}


# 2. EVOLUÇÃO ------------------------------------------------------------------

x <- melt(oficial[recorte == 'brasil'], id.vars = 'ano', measure.vars = c('H', 'A', 'MPI'))
x[, variable := factor(variable, c('H', 'A', 'MPI'), c('Domicílios pobres (H)', 'Intensidade (A)', 'Índice (MPI = H × A)'))]
x[, rotulo := ifelse(variable == 'Índice (MPI = H × A)', decimal(3)(value), pct(1)(value))]
figura('01_brasil', ggplot(x, aes(ano, value, colour = variable)) + serie_anos(1, 2.8) +
  geom_text(aes(label = rotulo, vjust = fifelse(variable == 'Intensidade (A)' & ano <= 2000, 2, -1)), size = 3.4, show.legend = FALSE, colour = 'grey20') +
  scale_colour_manual(values = cores(levels(x$variable))) + eixo_anos() + scale_y_continuous(labels = pct(), limits = c(0, .92), expand = c(0, 0)) +
  textos('Pobreza multidimensional no Brasil', 'Corte de 25% das privações. No eixo, o MPI aparece multiplicado por 100', NOTA_1970))

figura('02_regioes', tres_medidas('regiao', REGIOES, 'Pobreza multidimensional por região', '% dos domicílios (H), % das privações (A) e MPI × 100',
  nota = 'Estados de hoje em todos os anos: até 1980, o território do Tocantins, então em Goiás, já está no Norte.'), 11, 5.7)

d <- ler('decomposicao')[recorte == 'brasil' & versao == 'oficial']
d <- melt(d, id.vars = c('periodo', 'variacao_MPI'), measure.vars = c('efeito_H', 'efeito_A'))
d[, `:=`(variable = factor(variable, c('efeito_A', 'efeito_H'), c('Pobres com menos privações (A)', 'Menos domicílios pobres (H)')), periodo = gsub('-', '–', periodo))]
figura('03_decomposicao', ggplot(d, aes(periodo, 100 * value, fill = variable)) + geom_col(width = .6, colour = 'white') +
  geom_text(aes(label = decimal(1)(100 * value)), position = position_stack(vjust = .5), size = 3.6, colour = 'grey10') +
  geom_text(data = unique(d[, .(periodo, variacao_MPI)]), aes(periodo, 100 * variacao_MPI, label = paste('total', decimal(1)(100 * variacao_MPI))), inherit.aes = FALSE, vjust = 1.6, fontface = 'bold', size = 3.6) +
  scale_fill_manual(values = cores(c('Menos domicílios pobres (H)', 'Pobres com menos privações (A)'))) + guides(fill = guide_legend(reverse = TRUE)) +
  scale_y_continuous(labels = decimal(0), breaks = seq(0, -14, -2), expand = expansion(mult = c(.1, 0))) +
  textos('Por que o MPI caiu', 'Variação do MPI × 100 entre os Censos, em pontos', 'A parte em que H e A mudam juntos é dividida ao meio entre os dois (Shapley). 1970 é aproximado.'))


# 3. MAPAS ---------------------------------------------------------------------
# Os contornos são os da página: "Mx yl dx dy dx dy ... z", em pontos inteiros

mapas <- jsonlite::fromJSON(sub(';$', '', sub('^window.MAPAS = ', '', paste(readLines('docs/mapas.js', encoding = 'UTF-8', warn = FALSE), collapse = ''))))
contornos <- function(lista) rbindlist(lapply(names(lista), function(id) rbindlist(lapply(
  Filter(nzchar, strsplit(lista[[id]], 'z', fixed = TRUE)[[1]]), function(anel) {
    n <- as.numeric(regmatches(anel, gregexpr('-?[0-9]+', anel))[[1]])
    data.table(id = id, x = cumsum(n[c(TRUE, FALSE)]), y = -cumsum(n[c(FALSE, TRUE)]))
  }), idcol = 'anel')))

CLASSES <- c('menos de 20%', '20% a 40%', '40% a 60%', '60% a 80%', '80% ou mais', 'sem dado')
classe  <- function(h) factor(fifelse(is.na(h), 'sem dado', CLASSES[findInterval(h, c(0, .2, .4, .6, .8))]), CLASSES)
mapa <- function(formas, valores, titulo, subtitulo, nota, borda, limites = NULL) {
  v <- valores[CJ(id = unique(formas$id), ano = ANOS), on = .(id, ano)][, classe := classe(H)]
  z <- merge(formas[, ordem := .I], v[, .(id, ano, classe)], by = 'id', allow.cartesian = TRUE)[order(ano, ordem)]
  g <- ggplot(z, aes(x, y)) + geom_polygon(aes(group = id, subgroup = anel, fill = classe), colour = 'white', linewidth = borda)
  if (!is.null(limites)) g <- g + geom_polygon(data = limites, aes(group = id, subgroup = anel), fill = NA, colour = 'black', linewidth = .25)
  g + facet_wrap(~ano, ncol = 3) + coord_equal() + scale_fill_manual(values = cores(CLASSES, c(AZUIS, '#dedede')), drop = TRUE) +
    guides(fill = guide_legend(nrow = 1)) + textos(titulo, subtitulo, nota) + theme(axis.text = element_blank(), panel.grid = element_blank())
}
ufs <- contornos(mapas$uf)
figura('04_mapa_uf', mapa(ufs, oficial[recorte == 'uf', .(id = grupo, ano, H)], 'Domicílios pobres por estado', '% dos domicílios com pelo menos 25% das privações',
  'Estados de hoje em todos os anos. 1970 é aproximado.', .25), 11, 8.5)
figura('05_mapa_regioes_imediatas', mapa(contornos(mapas$rim), ler('regioes_imediatas')[, .(id = as.character(rim), ano, H)], 'Domicílios pobres nas 510 regiões imediatas',
  '% dos domicílios com pelo menos 25% das privações', 'Sem dado: 19 regiões em 1970, 10 em 1980 e uma em 1991, quase todas porque seus municípios ainda não existiam. 1970 é aproximado.', .08, ufs), 11, 8.5)

m <- oficial[recorte == 'rm']
ordem <- m[ano == max(ANOS) & grupo != 'Nove RMs'][order(-H), grupo]
figura('06_metropoles', ggplot(m[grupo != 'Nove RMs'][, grupo := factor(grupo, ordem)], aes(ano, H)) +
  geom_line(data = m[grupo == 'Nove RMs', .(ano, H)], colour = CINZA, linewidth = .7) + serie_anos(.9, 2, colour = CORES[1]) +
  geom_text(data = m[grupo != 'Nove RMs' & ano %in% range(ANOS)][m[grupo == 'Nove RMs'], on = 'ano', juntas := i.H][, grupo := factor(grupo, ordem)],
            aes(label = pct()(H), vjust = fifelse(H < juntas, 2, -1)), size = 3.2) +
  facet_wrap(~grupo) + eixo_anos(expand = expansion(add = 3)) + scale_y_continuous(labels = pct(), limits = c(0, 1), expand = expansion(add = c(.04, 0))) +
  textos('Domicílios pobres nas nove metrópoles', 'Em cinza, as nove juntas', 'RMs criadas em 1973 e 1974, com os municípios de 2022 em todos os anos. 1970 é aproximado.'), 10, 8)


# 4. COMPOSIÇÃO DA POBREZA -----------------------------------------------------

d <- ler('dimensoes'); d[, dimensao := factor(dimensao, DIMENSOES)]
b <- d[recorte == 'brasil' & versao == 'oficial']
afetadas <- c('Serviços básicos', 'Padrão de vida')
sem <- d[recorte == 'brasil' & versao == 'sem_energia_e_bens' & dimensao %in% afetadas & ano >= 2010]
figura('07_dimensoes', ggplot(b, aes(ano, privacao_media, colour = dimensao)) +
  geom_line(data = b[ano >= 1980 & !(dimensao %in% afetadas & ano == 2022)], linewidth = .9) + geom_line(data = b[ano <= 1980], linewidth = .9, linetype = '22') + geom_line(data = sem, linewidth = .9, linetype = '22') +
  geom_point(data = b[ano >= 1980], size = 2.4) + geom_point(data = b[ano == 1970], shape = 21, fill = 'white', size = 2.6, stroke = 1) + geom_point(data = sem[ano == 2010], shape = 21, fill = 'white', size = 2.6, stroke = 1) +
  facet_wrap(~dimensao) + scale_colour_manual(values = cores(DIMENSOES), guide = 'none') + eixo_anos() + scale_y_continuous(labels = pct(), limits = c(0, .85), expand = c(0, 0)) +
  textos('Privação média em cada dimensão', '% do máximo possível, em todos os domicílios',
         'Círculo vazio: 2010 sem energia e bens, que o Censo de 2022 não mediu. A comparação com 2022 é a da linha tracejada.\nEm 1970, falta a proteção social: em Emprego e proteção, a alta até 1980 não é real.'), 10, 6.8)

c1 <- d[recorte %in% c('brasil', 'regiao') & versao == 'oficial'][, grupo := factor(grupo, c('Brasil', REGIOES))]
figura('08_contribuicao', ggplot(c1, aes(factor(ano), parcela, fill = factor(dimensao, rev(DIMENSOES)))) + geom_col(width = .75, colour = 'white', linewidth = .4) +
  geom_text(aes(label = fifelse(parcela > .07, pct()(parcela), '')), position = position_stack(vjust = .5), size = 2.9, colour = 'grey10') +
  facet_wrap(~grupo) + scale_fill_manual(values = cores(DIMENSOES), breaks = DIMENSOES) + scale_y_continuous(labels = pct(), expand = c(0, 0)) +
  textos('Contribuição de cada dimensão ao MPI', '% do índice', 'Em 2022, energia e bens não foram medidos: serviços básicos e padrão de vida ficam um pouco menores. Em 1970, o mesmo vale para a proteção social.'), 10, 7.5)

f <- ler('faixas')[esquema == '15-25-50'][, faixa := factor(faixa, FAIXAS)]
COR_FAIXAS <- cores(FAIXAS, c('#dedede', AZUIS[c(1, 3, 5)]))
figura('09_faixas', ggplot(f, aes(factor(ano), parcela, fill = factor(faixa, rev(FAIXAS)))) + geom_col(width = .7, colour = 'white', linewidth = .5) +
  geom_text(aes(group = factor(faixa, rev(FAIXAS)), label = fifelse(parcela > .03, pct()(parcela), ''), colour = faixa %in% c('Pobre', 'Extremamente pobre')), position = position_stack(vjust = .5), size = 3.6) +
  scale_colour_manual(values = c('FALSE' = 'grey10', 'TRUE' = 'white'), guide = 'none') + scale_fill_manual(values = COR_FAIXAS, breaks = FAIXAS) +
  scale_y_continuous(labels = pct(), expand = c(0, 0)) +
  textos('Domicílios em cada faixa de pobreza', 'Vulnerável: 15% a menos de 25% das privações. Pobre: 25% a menos de 50%. Extremamente pobre: 50% ou mais'))

p <- melt(f, id.vars = c('ano', 'faixa'), measure.vars = DIMENSOES, variable.name = 'dimensao')[ano %in% c(1980, 2010, 2022)]
figura('10_perfil_das_faixas', ggplot(p, aes(value, factor(dimensao, rev(DIMENSOES)), fill = factor(faixa, rev(FAIXAS)))) + geom_col(position = position_dodge(.8), width = .72) +
  facet_wrap(~ano) + scale_fill_manual(values = COR_FAIXAS, breaks = FAIXAS) + scale_x_continuous(labels = pct(), limits = c(0, 1), breaks = c(0, .5, 1), expand = expansion(add = c(0, .06))) +
  theme(panel.grid.major.y = element_blank(), panel.grid.major.x = element_line(colour = 'grey92')) +
  textos('O que falta em cada faixa de pobreza', 'Privação média por dimensão, em % do máximo possível', 'Em 2022, energia e bens não foram medidos.'), 11, 6)


# 5. QUEM É MAIS POBRE ---------------------------------------------------------

sub <- '% dos domicílios (H), % das privações (A) e MPI × 100'
figura('11_urbano_rural', tres_medidas('situacao', c('Urbano', 'Rural'), 'Pobreza multidimensional nas áreas urbana e rural', sub), 11, 5)
figura('12_sexo', tres_medidas('sexo', c('Homem', 'Mulher'), 'Pobreza multidimensional por sexo do responsável', sub,
  nota = 'As mulheres eram 14% dos responsáveis em 1980 e são 49% em 2022: mais casais passaram a declarar a mulher.'), 11, 5)
figura('13_cor', tres_medidas('cor', c('Branca', 'Preta', 'Parda'), 'Pobreza multidimensional por cor ou raça do responsável', sub,
  nota = 'Amarelos e indígenas são grupos pequenos e estão em docs/dados/medidas.csv.'), 11, 5)
figura('14_arranjo', tres_medidas('arranjo', ARRANJOS, 'Pobreza multidimensional por arranjo domiciliar', sub), 11, 5.5)

s <- oficial[recorte == 'sexo_arranjo']; s[, c('sexo', 'arranjo') := tstrsplit(grupo, ' | ', fixed = TRUE)]
figura('15_sexo_arranjo', ggplot(s, aes(factor(ano), factor(sexo, c('Mulher', 'Homem')), fill = MPI)) + geom_tile(colour = 'white', linewidth = 1) +
  geom_text(aes(label = decimal(3)(MPI), colour = MPI > .2), size = 3.4) + facet_wrap(~factor(arranjo, ARRANJOS), ncol = 2) +
  scale_fill_gradient(low = '#eaf3fd', high = AZUIS[5], labels = decimal(1)) + scale_colour_manual(values = c('FALSE' = 'grey10', 'TRUE' = 'white'), guide = 'none') +
  theme(panel.grid = element_blank(), legend.title = element_text()) + textos('MPI por sexo do responsável e arranjo', 'Quanto mais perto de zero, menos pobreza'), 10, 6.5)


# 6. DISTRIBUIÇÃO DO SCORE E ROBUSTEZ ------------------------------------------

score <- ler('score')
# O score só tem 28 valores. A curva os suaviza com um passo (1/27) de cada lado
suavizar <- function(x) { k <- density(x$score, weights = x$parcela / sum(x$parcela), bw = 1 / 27, from = 0, to = 1, n = 400); list(score = k$x, densidade = k$y) }
z <- score[recorte == 'brasil', suavizar(.SD), by = ano]
figura('16_score', ggplot(z, aes(score, densidade, colour = factor(ano))) + geom_vline(xintercept = .25, colour = 'grey50', linewidth = .4) + geom_line(linewidth = 1) +
  annotate('text', x = .26, y = Inf, label = 'corte de 25%', hjust = 0, vjust = 1.5, size = 3.4, colour = 'grey40') +
  scale_colour_manual(values = cores(ANOS, COR_ANOS)) + scale_x_continuous(labels = pct()) + scale_y_continuous(labels = NULL, expand = expansion(mult = c(0, .05))) +
  textos('Distribuição das privações entre os domicílios', '% das privações que cada domicílio acumula. Curvas suavizadas, com a mesma área', 'Em 2022, sem energia e bens, o máximo possível é 85%. Em 1970, sem proteção social, 96%.'))

k <- ler('cortes'); k[, oficial := k == 25]
figura('17_cortes', ggplot(k, aes(ano, H, group = k, colour = oficial)) + geom_line(data = k[ano >= 1980], aes(linewidth = oficial)) + geom_line(data = k[ano <= 1980], aes(linewidth = oficial), linetype = '22') +
  geom_text(data = k[ano == min(ANOS)], aes(label = paste0(k, '%')), hjust = 1.3, size = 3.5) + scale_colour_manual(values = c('FALSE' = CINZA, 'TRUE' = CORES[1]), guide = 'none') +
  scale_linewidth_manual(values = c('FALSE' = .6, 'TRUE' = 1.1), guide = 'none') + eixo_anos(expand = expansion(add = c(4, 1))) + scale_y_continuous(labels = pct(), limits = c(0, 1), expand = c(0, 0)) +
  textos('E se o corte fosse outro?', '% de domicílios pobres conforme o mínimo de privações. Em azul, o corte oficial', NOTA_1970))

# Curva mais alta = menos privação em qualquer corte
acumulada <- function(x, cor, paleta, titulo, ...) ggplot(x, aes(score, acumulada, colour = .data[[cor]])) + geom_step(linewidth = .8) + scale_colour_manual(values = paleta) +
  scale_x_continuous(labels = pct()) + scale_y_continuous(labels = pct()) + textos(titulo, '% de domicílios com até tantas % das privações. Curva mais alta: menos pobreza em qualquer corte', ...)
figura('18_dominancia', acumulada(score[recorte == 'brasil'][, ano := factor(ano)], 'ano', cores(ANOS, COR_ANOS), 'Privações acumuladas em cada Censo'))

z <- score[recorte == 'regiao', suavizar(.SD), by = .(ano, grupo)][, grupo := factor(grupo, REGIOES)]
figura('anexo_a_score_regioes', ggplot(z, aes(score, densidade, colour = grupo)) + geom_line(linewidth = .8) + facet_wrap(~ano) + scale_colour_manual(values = cores(REGIOES)) +
  scale_x_continuous(labels = pct()) + scale_y_continuous(labels = NULL, expand = expansion(mult = c(0, .05))) +
  textos('Distribuição das privações por região', '% das privações que cada domicílio acumula. Curvas suavizadas, com a mesma área'), 11, 7)
figura('anexo_b_dominancia_regioes', acumulada(score[recorte == 'regiao'][, grupo := factor(grupo, REGIOES)], 'grupo', cores(REGIOES), 'Privações acumuladas por região') + facet_wrap(~ano), 11, 7)
figura('anexo_c_dominancia_arranjos', acumulada(score[recorte == 'arranjo'][, grupo := factor(grupo, ARRANJOS)], 'grupo', cores(ARRANJOS), 'Privações acumuladas por arranjo domiciliar') + facet_wrap(~ano), 11, 7)

gini <- function(v, w) { w <- w / sum(w); 1 - sum(w * (2 * cumsum(w * v) - w * v)) / sum(w * v) }   # v em ordem crescente
b <- score[recorte == 'brasil'][order(ano, pontos)]
g <- rbind(b[, .(grupo = 'Todos os domicílios', gini = gini(score, parcela)), by = ano], b[pontos >= 7, .(grupo = 'Só os pobres', gini = gini(score, parcela)), by = ano])
g[, grupo := factor(grupo, c('Todos os domicílios', 'Só os pobres'))]
figura('anexo_d_gini', ggplot(g, aes(ano, gini, colour = grupo)) + geom_line(linewidth = .9) + geom_point(size = 2.6) +
  geom_text(aes(label = decimal(2)(gini)), vjust = -1, size = 3.4, show.legend = FALSE, colour = 'grey20') +
  scale_colour_manual(values = cores(c('Todos os domicílios', 'Só os pobres'))) + eixo_anos() + scale_y_continuous(labels = decimal(1), limits = c(0, .6), expand = c(0, 0)) +
  textos('Desigualdade na distribuição das privações', 'Índice de Gini do score',
         'O índice de todos os domicílios sobe porque mais deles têm poucas ou nenhuma privação, e não porque a pobreza aumentou.'))


# 7. MODELOS -------------------------------------------------------------------

e <- ler('modelos_efeitos')[modelo == 'Ser pobre' & categoria != 'Amarela']
e[, `:=`(painel = paste0(variavel, ' (referência: ', referencia, ')'), categoria = factor(categoria, unique(categoria)))]
e[, painel := factor(painel, unique(painel))]
rotulos <- e[ano == max(ano)]
figura('19_modelo_quem_e_mais_pobre', ggplot(e, aes(ano, efeito, group = categoria)) + geom_hline(yintercept = 0, colour = 'grey50', linewidth = .4) +
  geom_ribbon(aes(ymin = ic_inferior, ymax = ic_superior), fill = CORES[1], alpha = .13) + geom_line(colour = CORES[1], linewidth = .8) + geom_point(colour = CORES[1], size = 1.8) +
  geom_text(data = rotulos, aes(label = decimal(0)(100 * efeito)), hjust = -.6, size = 3.2) + facet_wrap(~painel + categoria, ncol = 4, labeller = function(x) list(paste0(x$categoria, '\n', sub(' [(].*', '', x$painel)))) +
  eixo_anos(expand = expansion(add = c(1, 7))) + scale_y_continuous(labels = function(x) decimal(0)(100 * x)) +
  theme(axis.text.x = element_text(angle = 45, hjust = 1)) +
  textos('Quem é mais pobre, com as demais características iguais', 'Diferença na % de domicílios pobres em relação à referência, em pontos percentuais',
         'Referências: Sudeste, urbano, homem, branca e casal sem filhos. Faixa: intervalo de 95%. A renda não entra, porque faz parte do índice.\nO Censo de 1970 não pergunta a cor, e o modelo daquele ano não a considera.'), 11, 10)

o <- melt(ler('modelos_diferencas')[modelo == 'Ser pobre'], id.vars = c('ano', 'comparacao', 'diferenca'), measure.vars = c('composicao', 'nao_explicado'))
o[, `:=`(comparacao = factor(comparacao, unique(comparacao)), variable = factor(variable, c('nao_explicado', 'composicao'), c('Entre domicílios parecidos', 'Características diferentes')))]
figura('20_diferencas_entre_grupos', ggplot(o, aes(factor(ano), 100 * value, fill = variable)) + geom_col(width = .7, colour = 'white') + geom_hline(yintercept = 0, colour = 'grey50', linewidth = .4) +
  geom_point(data = unique(o[, .(ano, comparacao, diferenca)]), aes(factor(ano), 100 * diferenca), inherit.aes = FALSE, size = 2.4) + facet_wrap(~comparacao, scales = 'free_y') +
  scale_fill_manual(values = cores(c('Entre domicílios parecidos', 'Características diferentes'))) + scale_y_continuous(labels = decimal(0)) +
  textos('De onde vem a diferença entre os grupos', 'Diferença na % de domicílios pobres, em pontos. Ponto preto: diferença total',
         'Características: região, situação, sexo do responsável, cor e arranjo, menos a que define os grupos (Oaxaca-Blinder). Em 1970, sem cor.'), 10, 7)


# 8. REGIÕES NO TEMPO E NO ESPAÇO ----------------------------------------------

# Queda do MPI por dimensão. De 2010 a 2022, os dois lados sem energia e bens
q <- ler('dimensoes')[recorte == 'brasil'][order(ano)]
q <- rbind(q[versao == 'oficial' & ano <= 2010], q[versao == 'sem_energia_e_bens' & ano >= 2010])
q[, `:=`(queda = 100 * (shift(contribuicao) - contribuicao), periodo = paste0(shift(ano), '–', ano)), by = .(versao, dimensao)]
q <- q[!is.na(queda)][, dimensao := factor(dimensao, rev(DIMENSOES))]
figura('21_queda_por_dimensao', ggplot(q, aes(periodo, queda, fill = dimensao)) + geom_col(width = .65, colour = 'white') +
  geom_text(aes(label = fifelse(abs(queda) > .35, decimal(1)(queda), '')), position = position_stack(vjust = .5), size = 3.4, colour = 'grey10') +
  scale_fill_manual(values = cores(DIMENSOES), breaks = DIMENSOES) + scale_y_continuous(labels = decimal(0), breaks = seq(-2, 16, 2), expand = expansion(mult = c(.02, .05))) + geom_hline(yintercept = 0, colour = 'grey50', linewidth = .4) +
  textos('O que mais contribuiu para a queda do MPI', 'Queda do MPI × 100 em cada dimensão, em pontos', 'De 2010 a 2022, sem energia e bens nos dois anos. 1970 não mede a proteção social: até 1980, a queda em Emprego e proteção deve ter sido maior que a mostrada.'))

k <- ler('convergencia')[, `:=`(periodo = factor(gsub('-', '–', periodo), unique(gsub('-', '–', periodo))), modelo = factor(modelo, unique(modelo)))]
figura('22_convergencia', ggplot(k, aes(periodo, beta, colour = modelo)) + geom_hline(yintercept = 0, colour = 'grey50', linewidth = .4) +
  geom_pointrange(aes(ymin = ic_inferior, ymax = ic_superior), position = position_dodge(.5), linewidth = .8, size = .5) + scale_colour_manual(values = cores(levels(k$modelo))) + scale_y_continuous(labels = decimal(0), breaks = seq(-4, 10, 2)) +
  textos('As regiões mais pobres se aproximam das demais?', 'Abaixo de zero: aproximação relativa. Acima: afastamento. Barras: intervalo de 95%',
         'Variação anual do MPI (%) para cada 1% a mais de MPI no início do período, × 100. MPI sem energia e bens em todos os anos; 1970 é aproximado.'), 9.5, 6)

TIPOS <- c('Extrema', 'Crítica', 'Severa', 'Acentuada', 'Intermediária', 'Atenuada', 'Residual')
COR_TIPOS <- c('#7d3df3', '#9b5896', '#ca2c23', '#eeb97b', '#9dddff', '#57a1ea', '#194292')
z <- ler('grupos_regioes')[, .(id = as.character(rim), ano, valor = factor(tipo, TIPOS))]
rims <- contornos(mapas$rim)[, ordem := .I]
juntar <- function(v) merge(rims, v[CJ(id = unique(rims$id), ano = ANOS), on = .(id, ano)], by = 'id', allow.cartesian = TRUE)[order(ano, ordem)]
em_mapa <- list(geom_polygon(data = ufs, aes(x, y, group = id, subgroup = anel), inherit.aes = FALSE, fill = NA, colour = 'black', linewidth = .25), facet_wrap(~ano, ncol = 3), coord_equal(),
                theme(axis.text = element_blank(), panel.grid = element_blank()))
z <- juntar(z)[, valor := factor(fifelse(is.na(valor), 'sem dado', as.character(valor)), c(TIPOS, 'sem dado'))]
figura('23_grupos_de_regioes', ggplot(z, aes(x, y, group = id, subgroup = anel, fill = valor)) + geom_polygon(colour = 'white', linewidth = .08) + em_mapa +
  scale_fill_manual(values = cores(c(TIPOS, 'sem dado'), c(COR_TIPOS, '#dedede'))) + guides(fill = guide_legend(nrow = 1)) +
  textos('Sete tipos de região', 'Pela % de domicílios pobres e pela qualidade da moradia. A regra é a mesma em todos os anos',
         'Extrema: 80% ou mais de pobres e um terço ou mais com moradia precária. Crítica: 80% ou mais, com moradia melhor. As demais: a partir de 60%, 45%, 30%, 15% e menos de 15%.\nSem energia e bens em todos os anos.'), 11, 8.8)

z <- ler('grupos_perfil')[, `:=`(tipo = factor(tipo, TIPOS), indicador = factor(indicador, rev(unique(indicador))))]
figura('24_perfil_dos_grupos', ggplot(z, aes(tipo, indicador, fill = privados)) + geom_tile(colour = 'white', linewidth = .8) + geom_text(aes(label = pct()(privados), colour = privados > .45), size = 3.4) +
  scale_fill_gradient(low = '#eaf3fd', high = AZUIS[5], guide = 'none') + scale_colour_manual(values = c('FALSE' = 'grey10', 'TRUE' = 'white'), guide = 'none') + scale_x_discrete(position = 'top') + theme(panel.grid = element_blank()) +
  textos('O que distingue cada tipo de região', '% dos domicílios com privação em cada indicador, com os seis Censos juntos. Proteção social começa em 1980'), 9.5, 6.5)

# Degradê: quanto mais forte a cor, mais distante do acaso está o bloco de vizinhas
z <- ler('concentracao')[, .(id = as.character(rim), ano, tipo, forca = fifelse(tipo %in% c('Pobreza alta', 'Pobreza baixa'), forca, NA_real_))]
z <- juntar(z)
figura('25_concentracao', ggplot(z, aes(x, y, group = id, subgroup = anel)) + geom_polygon(aes(fill = forca), colour = 'white', linewidth = .08) +
  geom_polygon(data = z[grepl('que as vizinhas', tipo)], fill = '#8a5cc4', colour = 'white', linewidth = .08) + em_mapa +
  scale_fill_gradient2(low = '#1b64be', mid = '#f3f1ee', high = '#c8372d', limits = c(-6, 6), oob = function(x, ...) pmax(-6, pmin(6, x)), na.value = '#dcdcdc', breaks = c(-6, -3, 3, 6), labels = c('pobreza baixa,\nforte', 'moderada', 'moderada', 'pobreza alta,\nforte')) +
  theme(legend.key.width = unit(2.2, 'cm')) +
  textos('Onde a pobreza se concentra', 'Blocos de regiões vizinhas com pobreza alta (vermelho) ou baixa (azul). Roxo: menos pobre que as vizinhas. Cinza: sem concentração',
         'Moran local (LISA), com 5% de falsas concentrações esperadas. A força é a distância do acaso, em desvios-padrão. MPI sem energia e bens.'), 11, 8.8)

p <- ler('componentes')[componente <= 3][, componente := factor(paste0(componente, 'º'), paste0(1:3, 'º'))]
figura('anexo_e_componentes', ggplot(p, aes(ano, parcela, colour = componente)) + geom_hline(yintercept = 1 / 11, colour = 'grey50', linewidth = .4) + geom_line(linewidth = .9) + geom_point(size = 2.6) +
  geom_text(aes(label = pct()(parcela), vjust = fifelse(componente == '3º', 2, -1)), size = 3.4, colour = 'grey20', show.legend = FALSE) + scale_colour_manual(values = cores(levels(p$componente))) + eixo_anos() + scale_y_continuous(labels = pct(), limits = c(0, .36), expand = c(0, 0)) +
  textos('As privações andam juntas?', '% da variação dos 11 indicadores resumida por cada um dos três primeiros componentes principais', 'Linha cinza: o que cada componente explicaria se as privações fossem independentes (9%). Em 1970, sem proteção social, são 10 indicadores.'))


# 9. SEIS CENSOS: RÉGUA COMUM, RENDA E ESCOLARIDADE ----------------------------

z <- medidas[recorte == 'brasil' & versao %in% c('oficial', 'dez_indicadores')][, serie := factor(versao, c('oficial', 'dez_indicadores'), c('MPI medido', 'MPI ajustado'))]
l <- dcast(ler('limites')[recorte == 'brasil'], ano ~ cenario == 'medido', value.var = 'MPI'); setnames(l, c('ano', 'maximo', 'medido'))
figura('26_medido_e_ajustado', ggplot(z, aes(ano, MPI, colour = serie)) + geom_errorbar(data = l, aes(ano, ymin = medido, ymax = maximo), inherit.aes = FALSE, width = .9, colour = CORES[2]) + serie_anos(.9, 2.6) +
  geom_text(aes(label = decimal(3)(MPI), vjust = fcase(serie == 'MPI ajustado', 2.2, ano == 1970, .2, ano == 2022, -2, default = -1.2), hjust = fifelse(ano == 1970 & serie == 'MPI medido', -.35, .5)), size = 3.3, colour = 'grey20', show.legend = FALSE) +
  scale_colour_manual(values = cores(c('MPI medido', 'MPI ajustado'), CORES[2:1])) + eixo_anos() + scale_y_continuous(labels = decimal(1), limits = c(0, .6), expand = expansion(add = c(.03, 0))) +
  textos('O índice com a mesma régua nos seis Censos', 'Ajustado: só os dez indicadores presentes em todos, sem energia, bens e proteção social',
         'Hastes: em 1970, todos privados de proteção social; em 2022, privação de energia e de bens no dobro da de 2010.'))

q <- fread('config/pobreza_renda.csv', encoding = 'UTF-8')[, .(ano, H = pobres / 100, serie = c(P0 = 'Renda, Censos (Atlas de 1998)', ADH_PMPOB = 'Renda, Censos (Atlas de 2013; 2022: cálculo próprio)', DISOC_PPY = 'Renda, PNAD (cesta de alimentos)', PNADS_PERCPOBRE830 = 'Renda, PNAD (US$ 8,30 por dia)')[codigo])]
q <- rbind(oficial[recorte == 'brasil', .(ano, H, serie = 'MPI-Censo (H)')], q, fread('config/pobreza_renda_pof.csv', encoding = 'UTF-8')[, .(ano, H = pobres / 100, serie = 'Renda em dinheiro, POF (cálculo próprio)')],
           ler('renda_censos')[ano == 2022, .(ano, H = pobres, serie = 'Renda, Censos (Atlas de 2013; 2022: cálculo próprio)')]); SERIES <- c('MPI-Censo (H)', 'Renda, Censos (Atlas de 1998)', 'Renda, Censos (Atlas de 2013; 2022: cálculo próprio)', 'Renda em dinheiro, POF (cálculo próprio)', 'Renda, PNAD (cesta de alimentos)', 'Renda, PNAD (US$ 8,30 por dia)'); q[, serie := factor(serie, SERIES)]
figura('27_renda', ggplot(q, aes(ano, H, colour = serie)) + geom_line(data = q[serie %in% SERIES[5:6]], linewidth = .9) + geom_line(data = q[serie %in% SERIES[1:4]], linewidth = .7, linetype = 'dashed') + geom_point(data = q[serie %in% SERIES[1:4]], size = 3) +
  geom_text(data = q[serie == SERIES[1]], aes(label = pct()(H)), vjust = -1.1, size = 3.4, colour = 'grey20') + scale_colour_manual(values = cores(SERIES, c(CORES[c(2, 3, 5)], '#9a6bdc', CORES[c(1, 4)]))) + guides(colour = guide_legend(nrow = 3)) +
  scale_x_continuous(breaks = seq(1970, 2020, 10)) + scale_y_continuous(labels = pct(), limits = c(0, 1), expand = c(0, 0)) +
  textos('Pobreza multidimensional e pobreza de renda', '% de domicílios pobres no MPI-Censo e % de pessoas pobres pela renda',
         'As linhas de pobreza são diferentes: compare as trajetórias, e não os níveis.\nRenda: séries P0, ADH_PMPOB, DISOC_PPY e PNADS_PERCPOBRE830, do Ipeadata; POF: microdados do IBGE, linha de R$ 140.\nTracejado: ligação entre Censos ou entre edições da POF, sem dado no meio.'))

e <- melt(ler('escolaridade'), id.vars = c('ano', 'regra'), measure.vars = c('privados', 'H'))[, `:=`(variable = factor(variable, c('privados', 'H'), c('Privados em escolaridade', 'Domicílios pobres (H)')), regra = factor(paste('Regra', regra), paste('Regra', c('do índice', 'da época'))))]
figura('28_escolaridade', ggplot(e, aes(ano, value, colour = regra)) + serie_anos(.9, 2.4) + facet_wrap(~variable) + scale_colour_manual(values = cores(levels(e$regra))) + eixo_anos() +
  scale_y_continuous(labels = pct(), limits = c(0, 1), expand = c(0, 0)) +
  textos('E se a escolaridade seguisse a lei de cada época?', '% dos domicílios', 'Regra da época: bastam 4 anos de estudo (5 em 2022) para quem nasceu até 1956, antes da Lei 5.692/1971. Ver METODOLOGIA.md.'), 10, 5.5)


# 10. GRAVAÇÃO ------------------------------------------------------------------

for (n in names(FIGURAS)) {
  i <- FIGURAS[[n]]
  ggsave(file.path(PASTA_FIGURAS, paste0(n, '.png')), i$grafico, width = i$largura, height = i$altura, dpi = 200)
}
message(length(FIGURAS), ' figuras em ', PASTA_FIGURAS)
