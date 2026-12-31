# MPI-LA Brasil: Censo Demográfico (1980-2010)

Pipeline reproduzível para cálculo, análise e visualização do **Índice de Pobreza Multidimensional para América Latina (MPI-LA)**, 
adaptado para os microdados do Censo Demográfico Brasileiro (1980-2010), se baseando na metodologia de Santos et al. (2015).

---

## Funcionalidades

- **Ingestão**: download e processamento dos microdados do Censo, a partir do pacote `censobr`
- **Cálculo**: construção dos indicadores e do score MPI-LA a nível de domicílio
- **Análise descritiva**: gráficos e tabelas de evolução, composição, decomposição, convergência, dominância e concentração
- **Machine Learning**: aplicação de análise de componentes principais (PCA), random forest (RF) e clusterização fuzzy (C-Means)
- **Modelagens Econométricas**: implementação de modelos de regressão logística, fracionária e quantílica
- **Análises de Convergência**: estudos de convergência beta e sigma (absoluta e condicional)
- **Econometria Espacial**: autocorrelação espacial (I de Moran, LISA), hotspots (Getis-Ord) e modelos SAR e SEM
- **Análises Espaciais**: análises de redes migratórias, modelos gravitacionais para fluxos migratórios

---

## Estrutura do repositório

```
MPI-Censo/
├── config/                      # Inflação mensal (IPCA) e tabela município x Região Imediata
├── output/                      # Resultados gráficos esperados
│   ├── 00_revisao/              # Efeito das mudanças e sensibilidade da regra de bens
│   ├── 01_descriptive/          # Gráficos da versão anterior; os atuais saem de `R/figuras/graficos.R`
│   ├── 02_ml/                   # Gráficos do código `05_modelagem1.R`
│   ├── 03_regressions/          # Gráficos do código `06_modelagem2.R`
│   ├── 04_decomposition/        # Gráficos do código `07_decomposicao.R`
│   └── 05_spatial/              # Gráficos do código `08_espacial.R`
├── R/
│   ├── rodar_pipeline.R         # Roda tudo, do download às bases finais
│   ├── carregar.R               # Carrega as funções
│   ├── comum/comum.R            # Pesos, cortes, linha de renda e regras dos indicadores
│   ├── comum/dicionario.R       # Variáveis e códigos de cada censo
│   ├── coleta/01_censo.R        # Download dos microdados
│   ├── coleta/02_territorio.R   # Regiões Imediatas, regiões metropolitanas e série do MPI-PNAD
│   ├── processamento/02_indice.R  # Índice por domicílio
│   ├── processamento/03_bases.R   # Base por Região Imediata e metropolitana e amostra para modelos
│   ├── processamento/04_resultados.R  # Tabelas de resultados (docs/dados)
│   ├── processamento/05_pagina.R  # Dados e mapas da página (docs)
│   ├── figuras/graficos.R       # Figuras em PNG, a partir das tabelas de resultados
│   └── 00 e 05 a 08             # Modelos da versão anterior do índice, a refazer
├── tests/                       # Testes
├── METODOLOGIA.md               # Regras, adaptações e pontos em aberto
├── LICENSE
└── README.md
```

Para calcular o índice, abra o R na pasta principal e rode `source('R/rodar_pipeline.R', encoding = 'UTF-8')`. As regras estão no [documento metodológico](METODOLOGIA.md).

> **Em revisão.** O índice já foi refeito. Os gráficos e modelos da pasta `output` (01 a 05) ainda são da versão anterior e serão atualizados.

---

## Dados necessários

Os microdados do Censo não estão incluídos no repositório, devendo ser baixados por meio das funções disponíveis no pacote `censobr`.
O download está em `R/coleta/01_censo.R` e só busca o que ainda falta.

A pasta `output` contém os resultados gráficos que se espera obter a partir da execução do código no estado atual. Arquivos RDS não foram incluídos.

---

## Autoria

**Pier Francesco De Maria**  
[![Lattes](https://img.shields.io/badge/Lattes-CNPq-blue)](http://lattes.cnpq.br/8532403786219091)

[![ORCID](https://img.shields.io/badge/ORCID-0000--0003--1389--3082-green)](https://orcid.org/0000-0003-1389-3082)  

[![Email](https://img.shields.io/badge/Email-dpierf%40gmail.com-red)](mailto:dpierf@gmail.com)

[![LinkedIn](https://img.shields.io/badge/LinkedIn-Pier%20F.%20De%20Maria-blue?logo=linkedin)](https://www.linkedin.com/in/dpierf)

---

## Origem e referência teórica

Estes códigos foram desenvolvidos no âmbito de pesquisa acadêmica em continuidade à dissertação de mestrado:

> MARIA, Pier Francesco De. **Diferenciais sociodemográficos e espaciais da pobreza no Estado de São Paulo (1991-2015)**. 2018. Tese (Doutorado em Demografia) - Universidade Estadual de Campinas, Campinas, 2018.

O desenvolvimento e a implementação do MPI-LA a nível Brasil seguiu, como referencial, o seguinte trabalho do Oxford Poverty and Human Development Initiative (OPHI):

> SANTOS, Maria Emma et al. **A multidimensional poverty index for Latin America**. Oxford: OPHI, 2015. (OPHI Working Paper, 79). Disponível em: https://ophi.org.uk/wp-content/uploads/OPHIWP079.pdf. Acesso em: 27 abr. 2026.

---

## Histórico de correções

**30/12/2026: revisão do índice**

- Cálculo reorganizado: um só conjunto de regras para todos os censos e um dicionário por ano. Com as regras antigas, o código novo repete a versão anterior em todos os domicílios.
- **Erros corrigidos:** atraso escolar em 2010 (ensino médio regular não era reconhecido); escolaridade de idosos em 2010; proteção social em 2000 e 2010 (quem tinha carteira assinada, era militar ou servidor contava como não contribuinte) e em 1991 (quem não trabalhava ficava sem resposta); idade ignorada em 1980; enteados em 1991; renda por pessoa dividida também por empregados domésticos e pensionistas; peso da amostra dos modelos.
- **Regras revistas:** corte oficial de 25%; escolaridade, atraso escolar, emprego, proteção social, bens, água, saneamento, taipa revestida, linha de renda e arranjo "Outros".
- **Efeito em H** (k = 25%): de 74,4% para 65,3% em 1980; de 74,5% para 61,9% em 1991; de 61,6% para 46,7% em 2000; de 45,1% para 29,7% em 2010. O efeito de cada mudança está em [efeito_das_mudancas.csv](output/00_revisao/efeito_das_mudancas.csv).

---

## Uso de inteligência artificial generativa

O desenvolvimento deste pacote contou com o auxílio extensivo de inteligência artificial generativa ao longo de todo o processo — incluindo arquitetura do pipeline, escrita e revisão de código, decisões metodológicas e documentação. A ferramenta utilizada foi:

> ANTHROPIC. **Claude Sonnet 4.6**. San Francisco: Anthropic, 2025. Disponível em: https://claude.ai. Acesso em: 30 dez. 2026.

O uso de IA não substitui a responsabilidade intelectual do autor sobre as escolhas metodológicas, interpretações e resultados apresentados.
