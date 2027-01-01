# Carrega as funções do projeto. Não instala pacotes nem apaga objetos da sessão.
if (!file.exists('R/comum/comum.R')) stop('Abra o R na pasta principal do projeto.')

.faltam <- Filter(function(p) !requireNamespace(p, quietly = TRUE), c('duckdb', 'DBI', 'arrow', 'dplyr', 'data.table', 'censobr', 'jsonlite'))
if (length(.faltam) > 0) stop('Instale antes: ', paste(.faltam, collapse = ', '))
suppressPackageStartupMessages(library(data.table))

for (.arquivo in c('R/comum/comum.R', 'R/comum/dicionario.R', 'R/comum/registro.R', 'R/coleta/01_censo.R', 'R/coleta/02_territorio.R', 'R/coleta/03_series.R', 'R/coleta/04_pof.R',
                   'R/processamento/02_indice.R', 'R/processamento/03_bases.R', 'R/processamento/04_resultados.R', 'R/processamento/05_pagina.R',
                   'R/modelagem/01_regressoes.R', 'R/modelagem/02_regioes.R', 'R/modelagem/03_componentes.R', 'R/processamento/06_painel.R', 'R/processamento/07_sensibilidade.R')) {
  source(.arquivo, encoding = 'UTF-8')
}
rm(.faltam, .arquivo)
conferir_pacotes()
