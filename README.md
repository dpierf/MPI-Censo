# MPI-Censo: pobreza multidimensional no Brasil

**[Resultados](https://dpierf.github.io/MPI-Censo/)** · **[Painel](https://dpierf.github.io/MPI-Censo/painel/)** · **[Metodologia](METODOLOGIA.md)** · **[Como rodar](#como-rodar)** · **[Dados](#dados)** · **[Como citar](#como-citar)**

Calcula a pobreza multidimensional nos domicílios brasileiros em 1970, 1980, 1991, 2000, 2010 e 2022, com os microdados da amostra dos Censos Demográficos, do IBGE. O índice é o **MPI-LA** (Santos *et al.*, 2015), adaptado para que os seis Censos sejam comparáveis.

Enquanto a PNAD acompanha o país ano a ano, o Censo permite ver o território de perto: aqui, os resultados chegam às **510 regiões imediatas** e às nove metrópoles históricas. O projeto irmão, com a série anual (de 1981 em diante), é o [MPI-PNAD](https://github.com/dpierf/MPI-PNAD).

---

## Resultados

**[Resultados](https://dpierf.github.io/MPI-Censo/)**: evolução, motivos da queda, faixas de pobreza, dimensões e indicadores, mapas por estado e por região imediata (RIM), metrópoles (as 9 originais de 1973-1974), urbano e rural, raça-cor, sexo do responsável, arranjos, análises de sensibilidade, comparação com a PNAD e com a pobreza de renda e dados para baixar.

**[Painel](https://dpierf.github.io/MPI-Censo/painel/)**, em três abas:

- **Explorar:** H, A e MPI por local, área urbana ou rural e corte, e por uma característica à escolha (sexo, raça-cor e idade do responsável, arranjo ou número de moradores).
- **Comparar:** quem é mais pobre com as demais características iguais, e o que mudaria se dois grupos tivessem o mesmo perfil.
- **Regiões:** mapas das 510 regiões imediatas, com o MPI comparável, sete tipos de região e a concentração da pobreza.

### Série histórica

| | 1970 | 1980 | 1991 | 2000 | 2010 | 2022 |
|---|---|---|---|---|---|---|
| Domicílios pobres (H) | 83,8% | 64,6% | 59,9% | 46,6% | 29,7% | 20,0% |
| Intensidade (A) | 61,6% | 56,2% | 49,0% | 43,4% | 38,3% | 33,4% |
| Índice (MPI) | 0,516 | 0,363 | 0,293 | 0,202 | 0,114 | 0,067 |

- **Quem é pobre:** o domicílio que soma 25% ou mais das privações.
- **A queda não depende do corte:** de cada Censo para o seguinte, a pobreza caiu com qualquer mínimo de privações.
- **1970 é aproximado:** aquele Censo não perguntou sobre contribuição à previdência nem sobre telefone. Se todos fossem privados de proteção social, a pobreza seria de 88,1%.
- **A mesma história com a mesma régua:** só com os dez indicadores presentes nos seis Censos, o MPI cai 89% de 1970 a 2022; com todos, 87%.
- **2022 tem lacunas:** energia e bens não foram perguntados. Calculada do mesmo jeito, a pobreza de 2010 seria de 29,2%, e não de 29,7%: a queda não vem do questionário.

As regras, as adaptações entre os Censos e as limitações estão em **[METODOLOGIA.md](METODOLOGIA.md)**. As tabelas completas, em CSV, estão em [docs/dados](docs/dados).

---

## Autoria

**Pier Francesco De Maria**  
Doutor em Demografia (2018), pela Universidade Estadual de Campinas (Unicamp)

[![Lattes](https://img.shields.io/badge/Lattes-CNPq-blue)](http://lattes.cnpq.br/8532403786219091)   [![ORCID](https://img.shields.io/badge/ORCID-0000--0003--1389--3082-green)](https://orcid.org/0000-0003-1389-3082)   [![Email](https://img.shields.io/badge/Email-dpierf%40gmail.com-red)](mailto:dpierf@gmail.com)   [![LinkedIn](https://img.shields.io/badge/LinkedIn-Pier%20F.%20De%20Maria-blue?logo=linkedin)](https://www.linkedin.com/in/dpierf)

---

## Como rodar

Há três níveis, conforme o que você precisa. Abra o R sempre na pasta principal do projeto.

| Objetivo | O que é preciso | O que rodar |
|---|---|---|
| Só as figuras | Nada além do repositório | `R/figuras/graficos.R` |
| O índice de 1970 a 2010 | Internet, para baixar os Censos | `R/rodar_pipeline.R` |
| Tudo, com 2022 | O arquivo de acesso controlado do IBGE | `R/rodar_pipeline.R` |

### 1. Pacotes

```r
# Para o índice, as tabelas e a página
install.packages(c('arrow', 'censobr', 'data.table', 'DBI', 'dplyr', 'duckdb', 'fixest', 'jsonlite'))

# Só para as figuras
install.packages(c('data.table', 'ggplot2', 'jsonlite'))

# Só para refazer as tabelas de território e os mapas da página
install.packages(c('geobr', 'readxl', 'sf'))
```

O projeto foi validado com o R 4.6.2 e com as versões listadas em [config/pacotes.csv](config/pacotes.csv). Com outra versão, ele roda e avisa.

### 2. Só as figuras

```r
source('R/figuras/graficos.R', encoding = 'UTF-8')
```

Gera 28 figuras e 5 anexos em `output/figuras`, a partir das tabelas que já vêm no repositório.

### 3. O índice

```r
source('R/rodar_pipeline.R', encoding = 'UTF-8')
```

Na primeira vez, baixa cerca de 3,5 GB. O que já foi baixado não é baixado de novo. O cálculo foi testado no Windows, em um computador com 16 GB de memória.

**Sem o Censo 2022**, o projeto calcula de 1970 a 2010 e grava as tabelas em `output/resultados`. As publicadas em `docs`, com 2022, não são alteradas.

### 4. Com o Censo 2022

A versão pública do Censo 2022 só identifica o estado e traz a idade em faixas. O índice usa a de **acesso controlado**, com município, área de ponderação e idade exata. O termo do IBGE proíbe repassar os arquivos e usá-los com fim comercial. Por isso, eles não estão aqui, e cada pessoa precisa pedir o seu.

1. Peça os microdados da amostra na página de [acesso controlado do IBGE](https://microdados.ibge.gov.br/acesso/acesso-controlado) e baixe o arquivo em CSV.
2. Ponha o zip do CSV, sem descompactar nem renomear, em `D:/Dados_Controlados/IBGE_Censo2022`. Para usar outra pasta, defina a variável de ambiente `MPI_CENSO_2022`.
3. Rode o pipeline.

**Já importou 2022 pelo `censobr`?** Se você rodou `censobr::import_microdata22()`, não precisa do zip de novo: crie a pasta do passo 2, vazia, e rode o pipeline. Ele encontra o arquivo no cache do pacote e só o lê.

| | Zip na pasta (padrão) | Importado pelo `censobr` |
|---|---|---|
| O que é guardado | Só as variáveis usadas no índice | As quatro tabelas inteiras, no cache do pacote |
| Espaço para importar | Uma UF por vez | Cerca de 10 GB, com tudo descompactado |
| Quando preferir | Só para rodar este projeto | Para usar outras variáveis de 2022 em outros trabalhos |

O projeto não importa pelo `censobr` por conta própria, para não criar uma segunda cópia completa dos dados controlados. Se você importar, essa cópia também está sujeita ao termo do IBGE.

A pasta precisa ficar **fora do projeto e da nuvem**: o código recusa OneDrive, Google Drive, Dropbox e outros serviços. Tudo que tem uma linha por domicílio de 2022, inclusive o índice, fica só nela. Para o projeto, vão apenas resultados agregados.

---

## Etapas do pipeline

| Etapa | Função | O que faz |
|---|---|---|
| Coleta | `baixar_censo()` | Baixa os Censos de 1970 a 2010 pelo `censobr` e lê o zip de 2022, só com as variáveis usadas |
| Índice | `calcular_indice()` | Calcula os 13 indicadores, o score e a pobreza, um domicílio por linha |
| Bases | `base_rim()`, `base_rm()`, `amostra_modelos()` | Médias por região imediata e metropolitana e amostra para modelos |
| Resultados | `gerar_resultados()` | Tabelas agregadas de `docs/dados` |
| Modelos | `gerar_regressoes()` | Quem é mais pobre, com as demais características iguais, e de onde vêm as diferenças entre grupos |
| Regiões | `gerar_regioes()`, `gerar_componentes()` | Convergência, tipos de região e concentração da pobreza nas 510 regiões imediatas |
| Sensibilidade | `gerar_limites()`, `gerar_escolaridade()`, `gerar_deflator()` | Limites de 1970 e 2022 e o índice com a escolaridade da lei de cada época e com outra correção da inflação |
| Página | `gerar_pagina()` | Dados e mapas da página |
| Painel | `gerar_painel()` | Dados do painel, com os recortes pequenos ocultos |
| Conferência | `conferir_referencia()` | Compara com o resultado esperado e avisa se algo mudou |

Um código que não está no dicionário de um Censo **interrompe o cálculo**, em vez de virar privação sem ninguém perceber.

### Para mudar alguma coisa

| O que mudar | Onde |
|---|---|
| Pesos, cortes, linha de renda e regras dos indicadores | `R/comum/comum.R` |
| Variáveis e códigos de cada Censo | `R/comum/dicionario.R` |
| Faixas de pobreza e recortes das tabelas | `R/processamento/04_resultados.R` |
| Tipos de região | `R/modelagem/02_regioes.R` |
| Características e tamanho mínimo dos recortes do painel | `R/processamento/06_painel.R` |
| Cenário pessimista de 2022, escolaridade da época e outra correção da inflação | `R/processamento/07_sensibilidade.R` |
| Regiões imediatas, metrópoles e série do MPI-PNAD | `R/coleta/02_territorio.R` |
| Preços de 1970 a 1979 e pobreza de renda | `R/coleta/03_series.R` |
| Pobreza de renda na POF | `R/coleta/04_pof.R` |

Depois de uma mudança proposital, rode `gravar_referencia(con)` e registre o motivo no histórico.

---

## Testes

Cada arquivo roda sozinho, na pasta principal. Exemplo: `Rscript tests/01_regras.R 2010`.

| Arquivo | O que confere | Precisa de |
|---|---|---|
| `01_regras.R` | Refaz os indicadores por outro caminho, em 2% dos domicílios de cada Censo | Censos |
| `02_sensibilidade_bens.R` | Efeito do número de bens exigido e da falta do telefone em 1970 | Índice |
| `03_lacunas_2022.R` | 2010 calculado com as lacunas de 2022 | Índice e Censo 2022 |
| `04_regioes_metropolitanas.R` | Composição e resultados das nove metrópoles | Índice |
| `05_territorio.R` | Refaz as tabelas de território e as séries do Ipeadata e compara | Internet |
| `06_resultados.R` | Tabelas iguais ao índice, coerentes entre si e só com agregados | Índice |
| `07_pagina.R` | Página e README iguais às tabelas; nenhum dado por domicílio em `docs` | Pacotes do pipeline |
| `08_modelos.R` | Regressões e decomposição refeitas por outro caminho | Índice |
| `09_regioes.R` | Convergência, tipos de região, concentração e componentes refeitos por outro caminho | Índice |
| `10_painel.R` | Recortes do painel refeitos direto do índice; nenhum recorte pequeno aparece nem se descobre por subtração | Índice |
| `11_sensibilidade.R` | Limites, escolaridade e outra correção da inflação refeitos por outro caminho; renda comparada com a do Ipea e a do Atlas | Índice e Censos |
| `12_pof.R` | Renda em dinheiro da POF igual à do IBGE em 2017-2018 | Arquivos da POF, baixados por `atualizar_pof()` |

---

## Dados

| Dado | Fonte | Versão |
|---|---|---|
| Censos de 1970 a 2010 | IBGE, pelo pacote [censobr](https://github.com/ipeaGIT/censobr), do Ipea | 1.0.0, baixada em 30/12/2026 (1970, em 01/01/2027) |
| Censo 2022 | IBGE, acesso controlado | Arquivo recebido em 31/12/2026 |
| Inflação (IPCA) | Banco Central, série 433 | `config/ipca.csv` |
| Preços de 1970 a 1979 e pobreza de renda | [Ipeadata](http://www.ipeadata.gov.br) | `config/precos_1970_1979.csv` e `config/pobreza_renda.csv`, consultadas em 01/01/2027 |
| Pobreza de renda na POF | IBGE, [microdados da Pesquisa de Orçamentos Familiares](https://ftp.ibge.gov.br/Orcamentos_Familiares/) de 2002-2003 a 2024-2025 | `config/pobreza_renda_pof.csv`, calculada em 01/01/2027 |
| Regiões imediatas e municípios | IBGE: tabela de municípios de 2022, que acompanha o dicionário do `censobr`, e mapas do pacote `geobr` | Mapas de 1970 a 2020 |
| Regiões metropolitanas | Leis Complementares [14/1973](https://www.planalto.gov.br/ccivil_03/leis/lcp/lcp14.htm) e [20/1974](https://www.planalto.gov.br/ccivil_03/leis/lcp/lcp20.htm); composição de 2022 | `config/municipio_rm.csv` |
| Série da PNAD | [MPI-PNAD](https://dpierf.github.io/MPI-PNAD/) | Edição de 23/12/2026 |

O endereço, o tamanho e o SHA-256 de cada arquivo de origem dos Censos estão em [config/dados.csv](config/dados.csv). O resultado esperado está em [config/referencia.csv](config/referencia.csv). Assim, se uma fonte mudar, a diferença aparece.

---

## Estrutura de pastas

```
MPI-Censo/
├── R/
│   ├── rodar_pipeline.R           # execução
│   ├── carregar.R                 # carrega as funções e confere os pacotes
│   ├── comum/                     # regras do índice, dicionário dos Censos, versões e referência
│   ├── coleta/                    # 01 a 04: Censos, território, séries do Ipeadata e POF
│   ├── processamento/             # 02 a 07: índice, bases, tabelas, página, painel e sensibilidade
│   ├── modelagem/                 # 01 a 03: regressões, regiões e componentes
│   ├── figuras/graficos.R         # figuras em PNG
│   └── 00 e 08                    # migração, da versão anterior, em revisão (ver abaixo)
├── config/                        # inflação, território, séries, versões e resultado de referência
├── tests/                         # 01 a 12
├── docs/                          # página de resultados, painel/ e, em dados/, as tabelas em CSV
├── output/00_revisao/             # análises de sensibilidade e efeito da revisão do índice
├── METODOLOGIA.md
└── data/, output/figuras/, output/resultados/   # criadas pelo código, fora do repositório
```

O repositório traz só código e resultados agregados.

> **Migração em revisão.** Os scripts `00_packages.R` e `08_espacial.R` (redes migratórias e modelos gravitacionais) são da versão anterior do índice, com corte de 1/3 e sem 2022. Eles **não rodam** com as bases atuais e serão refeitos.

---

## Histórico

**01/01/2027: mês da renda**

- **Erro corrigido:** a inflação era descontada a partir do mês do Censo em 1980, 1991, 2000 e 2010, mas a renda é a do mês anterior. 1970 e 2022 já estavam certos.
- **Efeito em H:** de 65,3% para 64,6% em 1980; de 61,9% para 59,9% em 1991; de 46,7% para 46,6% em 2000. Em 2010, não muda.
- **Outra correção da inflação,** sugerida pelo Ipea, como análise de sensibilidade: a pobreza de 1970 a 1991 seria até 2,0 pontos menor.
- **Pobreza de renda:** entra a POF, só com a renda em dinheiro, e a página explica por que 1991 tem dois valores nos Atlas.

**01/01/2027: Censo de 1970**

- **Censo de 1970 incluído** nas tabelas, na página, no painel e nas figuras. É aproximado, porque não mede a proteção social, e não traz raça-cor.
- **Limites:** o máximo de 1970 e um cenário pessimista para 2022, com a privação de energia e de bens no dobro da de 2010.
- **MPI ajustado:** o índice só com os dez indicadores presentes nos seis Censos, ao lado do medido.
- **Pobreza de renda:** comparação com quatro séries do Ipeadata, e cálculo próprio até 2022.
- **Escolaridade pela lei de cada época,** como análise de sensibilidade.
- Os resultados dos outros cinco Censos não mudaram nessa etapa.

**01/01/2027: municípios ligados à região imediata atual**

- **Erro corrigido:** alguns municípios muito extensos estavam na região imediata errada, sobretudo em 1980 e 1991, porque a ligação usava um ponto no mapa. Agora vale a região em que o município está hoje, pela tabela do IBGE. Os casos maiores são Boa Vista e Macapá, contadas em regiões vizinhas.
- **Efeito:** em 1991, a pobreza da região de Boa Vista passa de 93,6% para 72,4%, e a da região de Macapá, de 86,0% para 72,3%. Os totais do Brasil não mudam. Em 1980, Campos Belos (GO) sai do Tocantins, com efeito de até 0,1 ponto nos dois estados.
- **Regiões sem dado:** passam de cinco para dez em 1980, e de nenhuma para uma em 1991.

**31/12/2026: Censo 2022, território e página**

- **Censo 2022 incluído**, com os microdados de acesso controlado. Energia e bens não são medidos, e a proteção social é aproximada.
- **Nove regiões metropolitanas**, com a mesma composição em todos os anos. Em 1980, o território do Tocantins aparece separado do de Goiás.
- **Novas faixas:** vulnerável (15% a menos de 25%), pobre (25% a menos de 50%) e extremamente pobre (50% ou mais).
- **Painel** com filtros, comparação entre grupos e mapas das regiões imediatas. Recortes com menos de 200 domicílios na amostra não aparecem.
- **Sete tipos de região**, definidos por uma regra fixa, no lugar dos cinco grupos por semelhança.
- **Página de resultados** e tabelas agregadas. As figuras passaram a ser geradas por quem roda o projeto.
- **Erros corrigidos nas figuras:** a decomposição do MPI contava uma parte duas vezes; as curvas de dominância de 1991 incluíam domicílios sem renda informada; a escala de cores dos mapas era irregular.
- **Modelos refeitos:** regressões e diferenças entre grupos com o Censo inteiro e sem a renda, que faz parte do índice; convergência, tipos de região e concentração até 2022. Saíram *random forest*, regressão quantílica, *hotspots* e modelos espaciais de 2010.
- **Versão anterior retirada:** scripts `01` a `07`, testes de comparação e figuras. Tudo continua no histórico do repositório.

**30/12/2026: revisão do índice**

- Cálculo reorganizado: um só conjunto de regras para todos os Censos e um dicionário por ano. Com as regras antigas, o código novo repetiu a versão anterior em todos os domicílios.
- **Erros corrigidos:** atraso escolar em 2010 (ensino médio regular não era reconhecido); escolaridade de idosos em 2010; proteção social em 2000 e 2010 (quem tinha carteira assinada, era militar ou servidor contava como não contribuinte) e em 1991 (quem não trabalhava ficava sem resposta); idade ignorada em 1980; enteados em 1991; renda por pessoa dividida também por empregados domésticos e pensionistas; peso da amostra dos modelos.
- **Regras revistas:** corte oficial de 25%; escolaridade, atraso escolar, emprego, proteção social, bens, água, saneamento, taipa revestida, linha de renda e arranjo "Outros".
- **Efeito em H** (k = 25%): de 74,4% para 65,3% em 1980; de 74,5% para 61,9% em 1991; de 61,6% para 46,7% em 2000; de 45,1% para 29,7% em 2010. O efeito de cada mudança está em [efeito_das_mudancas.csv](output/00_revisao/efeito_das_mudancas.csv).

---

## Como citar

> MARIA, Pier Francesco De. **MPI-Censo**: pobreza multidimensional no Brasil. [S. l.]: GitHub, 2026. Disponível em: https://github.com/dpierf/MPI-Censo. Acesso em: dia mês ano.

Ao citar um número, informe também a data da edição, que aparece no fim da página.

O projeto expande, geográfica e temporalmente, a tese de doutorado do autor, que havia sido desenvolvida a partir dos 645 municípios do Estado de São Paulo para os Censos de 1991 a 2010:

> MARIA, Pier Francesco De. **Diferenciais sociodemográficos e espaciais da pobreza no Estado de São Paulo (1991-2015)**. 2018. Tese (Doutorado em Demografia) – Universidade Estadual de Campinas, Campinas, 2018. DOI: [10.47749/T/UNICAMP.2018.1043475](https://doi.org/10.47749/T/UNICAMP.2018.1043475).

O índice segue:

> SANTOS, Maria Emma; VILLATORO, Pablo; MANCERO, Xavier; GERSTENFELD, Pascual. **A multidimensional poverty index for Latin America**. Oxford: OPHI, 2015. (OPHI working paper, n. 79). Disponível em: https://www.ophi.org.uk/sites/default/files/2024-01/OPHIWP079_0.pdf. Acesso em: 23 dez. 2026.

---

## Uso de Inteligência Artificial Generativa (GenAI)

Este projeto foi desenvolvido em colaboração extensiva com grandes modelos de linguagem (LLMs) da Anthropic. Ele atualiza e amplia, para todo o Brasil, a minha tese de doutorado ([Maria, 2018](https://doi.org/10.47749/T/UNICAMP.2018.1043475)), feita sem essas ferramentas e para o Estado de São Paulo, com os Censos Demográficos de 1991 a 2010. Esta seção declara como elas foram usadas.

### Normas seguidas

| Norma | O que pede |
|---|---|
| [Portaria CNPq nº 3.004](https://ses.sp.bvs.br/wp-content/uploads/2026/11/U_PT-MCTI-CNPq-3004_161126.pdf), de 16/11/2026 | Declarar a ferramenta e a versão, a fase da pesquisa e a finalidade (art. 4º). O pesquisador responde por todo o conteúdo e pela validação final (art. 6º) |
| [Portaria CNPq nº 2.664](https://ppgcs.ufba.br/sites/ppgcs.ufba.br/files/portaria_cnpq_no_2.664_de_6_de_marco_de_2026_-_portaria_cnpq_no_2.664_de_6_de_marco_de_2026_-_dou_-_imprensa_nacional.pdf), de 06/03/2026 | Declarar o uso em qualquer fase da pesquisa (art. 9º) |
| [Portaria Capes nº 494](https://www.gov.br/capes/pt-br/assuntos/noticias/capes-publica-portaria-com-diretrizes-para-o-uso-da-inteligencia-artificial-na-pos-graduacao-e-em-pesquisas), de 10/12/2026 | Declarar, no próprio trabalho, os sistemas e a finalidade (art. 14). Manter supervisão humana e não substituir nem ocultar a participação intelectual do autor (arts. 29 e 30) |
| [Deliberação CONSU-A-005/2026](https://www.pg.unicamp.br/norma/32327/0), da Unicamp | Declarar o uso de forma explícita, manter a autoria humana e verificar os resultados (art. 3º) |
| Recomendações do ICMJE, do COPE e da WAME | Identificar a ferramenta, descrever o uso e não listar a IA como autora |

O autor é usuário da Plataforma Lattes e, por isso, está entre os agentes a que se aplica a Política de Integridade do CNPq (Portaria nº 2.664, art. 4º, II). O projeto não é uma tese nem tem financiamento de agência; as demais normas são adotadas como referência.

### Declaração de uso

**Claude Sonnet 4.6** (07/06/2026 a 30/06/2026)

| Fase | Finalidade |
|---|---|
| Concepção | Arquitetura inicial do *pipeline* |
| Coleta e tratamento | Primeiras versões dos códigos de *download* e tratamento dos Censos de 1980 a 2010 |
| Análise | Primeiras versões do índice, dos gráficos, dos modelos e da análise espacial |
| Redação | Documentação da primeira versão |

**Claude Opus 5.6**, por meio do Claude Code (29/12/2026 a 01/01/2027)

| Fase | Finalidade |
|---|---|
| Revisão | Comparação do código com a metodologia do MPI-LA, com a tese e com os dicionários do IBGE, e correção de erros |
| Concepção | Medição de alternativas metodológicas, com decisão do autor |
| Análise | Reescrita do cálculo, inclusão dos Censos de 1970 e 2022, tabelas, figuras e testes automáticos |
| Divulgação | Página de resultados, painel e mapas |
| Redação | *README* e metodologia |

### Participação e responsabilidade do autor

- **Escolhas metodológicas.** As decisões foram do autor: indicadores, regras de privação, cortes, linha de renda, tratamento das lacunas de 1970 e de 2022, faixas de pobreza, regiões e arranjos. Parte das alternativas foi proposta e medida pelos modelos de linguagem, e só foi implementada com a aprovação do autor.
- **Leitura do código.** O autor leu e validou os códigos linha a linha, tanto os da primeira versão (até 30/06/2026) quanto os atuais (até 01/01/2027).
- **Validação.** O cálculo de cada Censo é refeito por um caminho independente em 2% dos domicílios, e as tabelas e a página são conferidas com o índice por testes automáticos. A trajetória nacional e a diferença entre domicílios com responsável homem e mulher foram comparadas com as do MPI-PNAD.
- **Dados.** Os resultados usam microdados do IBGE e séries externas, todas públicas: IPCA (Banco Central), salário mínimo nominal e real e taxas de pobreza de renda (Ipeadata), série do MPI-PNAD e mapas e tabelas de municípios do IBGE. Entram também os microdados públicos da POF, do IBGE. Nenhum resultado usa dados gerados ou simulados por IA. Os arquivos controlados de 2022 foram processados no computador do autor: o modelo de linguagem escreveu e executou o código, e recebeu de volta só contagens e resultados agregados.
- **Referências.** As fontes foram localizadas com apoio de IA e conferidas quanto à existência. O que foi citado por meio de outra fonte está indicado no texto. O autor responde por todas as citações.

O autor mantém responsabilidade integral pela exatidão, integridade e originalidade deste trabalho, incluindo código, resultados e interpretações. As ferramentas de IA não são autoras.

---

## Licença

**GPL-3.0 © Pier Francesco De Maria.** Você pode usar, copiar e modificar o código, desde que atribua o trabalho ao autor, mantenha a mesma licença nas versões que distribuir e disponibilize o código-fonte delas. O texto completo está em [LICENSE](LICENSE).
