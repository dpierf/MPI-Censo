# ==============================================================================
# MPI-Censo: funções e tabelas usadas por mais de um script
#
#   1. Pastas e conexão
#   2. Pesos, cortes e linha de renda
#   3. Regras dos indicadores (iguais em todos os anos)
#   4. Cálculo do índice
#   5. Medidas de pobreza (H, A e MPI)
#
# As variáveis e os códigos de cada censo ficam em dicionario.R, e só lá.
# ==============================================================================

ANOS <- c(1980, 1991, 2000, 2010)


# 1. PASTAS E CONEXÃO ----------------------------------------------------------

PASTA_BRUTOS <- 'data/01_raw'
PASTA_INDICE <- 'data/05_indice'
PASTA_REVISAO <- 'output/00_revisao'

arquivo_bruto  <- function(tipo, ano) file.path(PASTA_BRUTOS, paste0(tipo, '_', ano, '.parquet'))
arquivo_indice <- function(ano) file.path(PASTA_INDICE, paste0('mpi_', ano, '.parquet'))

# O DuckDB lê os arquivos por partes: o Censo inteiro não precisa caber na memória
conectar <- function(memoria = '3GB', nucleos = max(1, parallel::detectCores() - 2)) {
  con <- DBI::dbConnect(duckdb::duckdb())
  temporaria <- gsub('\\\\', '/', file.path(tempdir(), 'duckdb'))
  DBI::dbExecute(con, sprintf("SET memory_limit = '%s'", memoria))
  DBI::dbExecute(con, sprintf('SET threads = %d', as.integer(nucleos)))
  DBI::dbExecute(con, sprintf("SET temp_directory = '%s'", temporaria))
  con
}
desconectar <- function(con) DBI::dbDisconnect(con, shutdown = TRUE)


# 2. PESOS, CORTES E LINHA DE RENDA --------------------------------------------

# Pesos em 27 avos. Com números inteiros, um score igual ao corte nunca fica de fora
# por arredondamento
PESOS <- c(d11 = 2, d12 = 2, d13 = 2,
           d21 = 2, d22 = 2, d23 = 2,
           d31 = 4, d32 = 2,
           d41 = 2, d42 = 2, d43 = 2,
           d51 = 2, d52 = 1)

DIMENSOES <- list(d1 = c('d11', 'd12', 'd13'),
                  d2 = c('d21', 'd22', 'd23'),
                  d3 = c('d31', 'd32'),
                  d4 = c('d41', 'd42', 'd43'),
                  d5 = c('d51', 'd52'))

# Corte oficial e cortes da análise de sensibilidade, como frações
CORTE  <- 25
CORTES <- list('10' = c(1, 10), '20' = c(1, 5), '25' = c(1, 4), '33' = c(1, 3),
               '40' = c(2, 5),  '50' = c(1, 2), '67' = c(2, 3))

# IPCA mensal (Banco Central, série 433)
.ipca <- local({
  x <- utils::read.csv('config/ipca.csv', colClasses = c(mes = 'character'))
  stats::setNames(cumprod(1 + x$variacao / 100), x$mes)
})

PRECOS_DE <- '2015-09'

# Mês da renda em cada censo e quantas unidades da moeda da época valem um real
.renda_censo <- data.frame(
  ano   = c(1980, 1991, 2000, 2010),
  mes   = c('1980-09', '1991-09', '2000-08', '2010-08'),
  moeda = c(2.75e12, 2.75e6, 1, 1)
)

.inflacao <- function(mes) {
  if (any(!mes %in% names(.ipca))) stop('Falta o IPCA de ', paste(setdiff(mes, names(.ipca)), collapse = ', '))
  unname(.ipca[[PRECOS_DE]] / .ipca[mes])
}

# Leva a renda da época a reais de PRECOS_DE
fator_real <- function(ano) {
  r <- .renda_censo[match(ano, .renda_censo$ano), ]
  .inflacao(r$mes) / r$moeda
}

# Linha de renda por pessoa: metade da média real do salário mínimo de 2012 a 2019.
# É a mesma regra do MPI-PNAD (setembro até 2015, julho a partir de 2016)
linha_renda <- function() {
  minimo <- c(622, 678, 724, 788, 880, 937, 954, 998)
  mes    <- paste0(2012:2019, ifelse(2012:2019 <= 2015, '-09', '-07'))
  0.5 * mean(minimo * .inflacao(mes))
}


# 3. REGRAS DOS INDICADORES ----------------------------------------------------
# Escritas uma única vez, sobre os conceitos que dicionario.R monta em cada ano.
# 1 = privação. Sem resposta conta como privação, exceto na renda (domicílio sem score).

MAXIMO_BENS <- 1               # privado quem tem até este número de bens, entre os quatro comuns a todos os censos
EXIGE_POCO_CANALIZADO <- TRUE  # rural: poço ou nascente só serve se chega encanado à casa

regras_domicilio <- function(poco_canalizado = EXIGE_POCO_CANALIZADO, maximo_bens = MAXIMO_BENS) c(
  d11 = 'coalesce(precario, true)',
  d12 = 'coalesce(pessoas_comodo >= 3, true)',
  d13 = 'not coalesce(posse_segura, false)',
  # Água: 1 = rede geral, 2 = poço canalizado, 3 = poço sem canalização, 4 = outra
  d21 = sprintf('not coalesce(agua = 1 or (urbano = 2 and agua <= %d), false)', if (poco_canalizado) 2L else 3L),
  # Esgoto: 1 = rede, 2 = fossa séptica, 3 = fossa rudimentar, 4 = outro ou não tem
  d22 = 'not coalesce(esgoto <= 2 and banheiro_exclusivo, false)',
  d23 = 'not coalesce(luz, false)',
  d31 = sprintf('rpcr < %.10f', linha_renda()),
  d32 = sprintf('n_bens <= %d', as.integer(maximo_bens))
)

# Atraso: mais de dois anos em relação à entrada aos 7 anos.
# 'alguém' = max; 'ninguém atingiu' = min. Sem morador na faixa de idade, não há privação
REGRAS_MORADORES <- c(
  d41 = 'coalesce(max(case when idade between 6 and 17 then (not coalesce(frequenta, false))::int end), 0)',
  d42 = 'coalesce(max(case when idade between 6 and 17 then coalesce(idade - 7 - estudo > 2, true)::int end), 0)',
  d43 = 'coalesce(min(case when idade >= 20 then coalesce(baixa_escolaridade, true)::int end), 0)',
  d51 = 'coalesce(max(case when idade between 15 and 65 then (coalesce(sem_trabalho, true) or coalesce(sem_remuneracao, false))::int end), 0)',
  d52 = 'coalesce(min((not protegido)::int), 0)'
)


# 4. CÁLCULO DO ÍNDICE ---------------------------------------------------------

.lista <- function(expressoes) paste(sprintf('%s AS %s', expressoes, names(expressoes)), collapse = ',\n  ')

# Domicílios ou pessoas de um ano, com o complemento, se houver (ver coleta/01_censo.R)
.fonte <- function(tipo, ano) {
  complemento <- arquivo_bruto(paste0(tipo, '_complemento'), ano)
  if (!file.exists(complemento)) return(sprintf("'%s'", arquivo_bruto(tipo, ano)))
  sprintf("(SELECT * FROM '%s' LEFT JOIN (SELECT * REPLACE (V0300::BIGINT AS V0300) FROM '%s') USING (V0300))",
          arquivo_bruto(tipo, ano), complemento)
}

# Um código que não está no dicionário interrompe a execução, em vez de virar
# privação (ou deixar de virar) sem ninguém perceber
conferir_codigos <- function(con, ano, dic = dicionario(ano)) {
  for (tipo in names(dic$codigos)) for (v in names(dic$codigos[[tipo]])) {
    achados <- DBI::dbGetQuery(con, sprintf('SELECT DISTINCT %s::VARCHAR x FROM %s WHERE %s IS NOT NULL', v, .fonte(tipo, ano), v))$x
    # Como número: conforme a versão, o censobr entrega '01' ou 1
    novos <- achados[!suppressWarnings(as.numeric(achados)) %in% as.numeric(dic$codigos[[tipo]][[v]])]
    if (length(novos) > 0) stop('Censo ', ano, ', ', v, ': código fora do dicionário: ', paste(novos, collapse = ', '), call. = FALSE)
  }
  invisible(TRUE)
}

# Consulta que calcula um censo inteiro, com uma linha por domicílio
sql_indice <- function(ano, dic = dicionario(ano), domicilio = regras_domicilio(), moradores = REGRAS_MORADORES) {
  indicadores <- c(names(domicilio), names(moradores))
  soma  <- function(nomes) paste(sprintf('%g * %s', PESOS[nomes], nomes), collapse = ' + ')
  dims  <- vapply(DIMENSOES, function(i) sprintf('(%s) / %g', soma(i), sum(PESOS[i])), '')
  cortes <- vapply(CORTES, function(k) sprintf('(pontos * %g >= 27 * %g)::int', k[2], k[1]), '')
  names(cortes) <- paste0('pobre_', names(CORTES))

  sprintf("
WITH dom AS (
  SELECT V0300::BIGINT AS id,\n  %s\n  FROM %s
), dom2 AS (
  SELECT *, coalesce(geladeira, false)::int + coalesce(locomocao, false)::int + coalesce(telefone, false)::int
           + coalesce(televisao, false)::int AS n_bens
  FROM dom
), pes AS (
  SELECT V0300::BIGINT AS id,\n  %s\n  FROM %s
), mor AS (
  SELECT id,\n  %s,
  max((posicao = 'conjuge')::int) AS tem_conjuge,
  max((posicao = 'filho')::int)   AS tem_filho,
  max((posicao = 'outro')::int)   AS outros_moradores,
  sum((posicao = 'externo')::int) AS externos
  FROM pes GROUP BY id
), resp AS (
  SELECT id, idade, sexo, raca FROM pes WHERE posicao = 'responsavel'
), casa AS (
  SELECT *, renda_domicilio / nullif(moradores - externos, 0) AS rpc, rpc * %.17g AS rpcr FROM dom2 JOIN mor USING (id)
), ind AS (
  SELECT %d AS ano, code_muni // %d AS uf, code_muni, id AS V0300,
  -- Tipos fixos: sem isso, juntar os censos arredondaria os pesos se o primeiro viesse como inteiro
  peso::DOUBLE AS peso, area::VARCHAR AS area, urbano::INT AS urbano, local::VARCHAR AS local,
  resp.idade::INT AS idade, resp.sexo::INT AS sexo, resp.raca::INT AS raca, moradores::INT AS moradores, externos::INT AS externos, rpc::DOUBLE AS rpc, rpcr::DOUBLE AS rpcr,
  agua, esgoto, n_bens,
  %s, %s,
  CASE WHEN resp.sexo = 1 THEN 'H' WHEN resp.sexo = 2 THEN 'M' END
    || CASE WHEN tem_conjuge = 0 AND tem_filho = 0 AND outros_moradores = 1 THEN 'OU'   -- outros arranjos
            ELSE CASE WHEN tem_conjuge = 1 THEN 'S' ELSE 'N' END || CASE WHEN tem_filho = 1 THEN 'S' ELSE 'N' END END AS arranjo,
  outros_moradores
  FROM casa JOIN resp USING (id)
), pts AS (
  SELECT *, %s AS pontos FROM ind
)
SELECT * EXCLUDE (pontos), substr(arranjo, 2, 2) AS arranjo2, uf // 10 AS regiao, ln(1 + rpcr) AS log_rpcr,
  %s,
  pontos::int AS pontos, pontos / 27 AS score, %s,
  CASE WHEN pobre_%s = 1 THEN pontos / 27 WHEN pontos IS NOT NULL THEN 0 END AS score_c
FROM pts",
    .lista(dic$dom), .fonte('dom', ano),
    .lista(dic$pes), .fonte('pes', ano), .lista(moradores), fator_real(ano),
    as.integer(ano), if (ano == 1980) 10000L else 100000L,
    paste(sprintf('(%s)::int AS %s', domicilio, names(domicilio)), collapse = ',\n  '),
    paste(names(moradores), collapse = ', '), soma(indicadores), .lista(dims), .lista(cortes), CORTE)
}


# 5. MEDIDAS DE POBREZA --------------------------------------------------------

# H (proporção de pobres), A (intensidade) e MPI = H x A, com pesos amostrais.
#   fonte: arquivo ou consulta entre parênteses; grupos: colunas; k: corte de CORTES
medidas <- function(con, fonte, grupos = 'ano', k = CORTE) {
  pobre <- paste0('pobre_', k)
  g <- paste(grupos, collapse = ', ')
  DBI::dbGetQuery(con, sprintf(
    'SELECT %1$s, sum(peso * %2$s) / sum(peso) AS H, sum(peso * score * %2$s) / nullif(sum(peso * %2$s), 0) AS A,
            sum(peso * score * %2$s) / sum(peso) AS MPI, count(*) AS n, sum(peso) AS n_exp
     FROM %3$s WHERE score IS NOT NULL GROUP BY %1$s ORDER BY %1$s', g, pobre, fonte))
}
