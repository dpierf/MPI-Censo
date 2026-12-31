# ==============================================================================
# MPI-Censo: do download às bases finais. Rode na pasta principal do projeto:
#   source('R/rodar_pipeline.R', encoding = 'UTF-8')
#
# O que já foi baixado não é baixado de novo. Para mudar uma regra, edite comum.R; para
# mudar uma variável ou um código, dicionario.R. Depois, rode os testes da pasta tests.
# ==============================================================================

source('R/carregar.R', encoding = 'UTF-8')

if (!TEM_2022) message('Censo 2022 fora do cálculo: a pasta ', PASTA_CONTROLADA, ' não existe (ver METODOLOGIA.md, seção 9)')
for (ano in ANOS) baixar_censo(ano)

con <- conectar()
for (ano in ANOS) calcular_indice(ano, con)
base_rim(con)
base_rm(con)
gerar_resultados(con)      # tabelas de docs/dados, para as figuras e a página
gerar_pagina()             # dados e mapas de docs/index.html
amostra_modelos(con)
print(medidas(con, sprintf("read_parquet([%s])", paste(sprintf("'%s'", arquivo_indice(ANOS)), collapse = ', '))))
conferir_referencia(con)
desconectar(con)
