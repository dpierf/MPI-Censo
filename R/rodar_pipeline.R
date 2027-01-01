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
if (TEM_2022) {
  gerar_resultados(con)    # tabelas de docs/dados, para as figuras e a página
  gerar_regressoes(con)    # quem é mais pobre, com as demais características iguais
  gerar_regioes(con)       # convergência, tipos e concentração das regiões imediatas
  gerar_componentes(con)   # as privações andam juntas?
  gerar_limites(con)       # até onde o que 1970 e 2022 não mediram levaria o resultado
  gerar_escolaridade(con)  # o índice com o mínimo de estudo da lei de cada época
  gerar_renda(con)         # pobreza de renda com a linha do Atlas, para comparar com as séries publicadas
  gerar_deflator(con)      # o índice com a correção de preços sugerida pelo Ipea
  gerar_pagina()           # dados e mapas de docs/index.html
  gerar_painel(con)        # dados de docs/painel, com os recortes pequenos ocultos
} else {
  # Sem 2022, as tabelas vão para outra pasta: as publicadas em docs, com 2022, ficam como estão
  gerar_resultados(con, pasta = 'output/resultados')
}
amostra_modelos(con)
print(medidas(con, sprintf("read_parquet([%s])", paste(sprintf("'%s'", arquivo_indice(ANOS)), collapse = ', '))))
conferir_referencia(con)
desconectar(con)
