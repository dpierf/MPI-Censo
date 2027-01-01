# MPI-Censo: metodologia

Como o MPI-LA é calculado com os Censos Demográficos de 1980, 1991, 2000, 2010 e 2022, e por que cada escolha foi feita. As regras estão em `R/comum/comum.R`, e as variáveis de cada censo, em `R/comum/dicionario.R`.

---

## 1. O índice

O MPI-LA segue o método Alkire-Foster. Cada domicílio recebe um score, que é a soma ponderada das suas privações. É pobre quem soma **25% ou mais**, o corte de Santos *et al.* (2015). Os cortes de 10%, 20%, 33%, 40%, 50% e 67% servem à análise de sensibilidade.

- **H**: proporção de domicílios pobres
- **A**: score médio dos pobres
- **MPI** = H × A

A unidade é o **domicílio** particular ocupado, como no MPI-PNAD. Sem resposta conta como privação, exceto na renda: domicílio sem renda informada fica sem score e sai do cálculo. Isso ocorre em 2,7% dos domicílios da amostra de 1991 e em praticamente nenhum nos demais anos.

---

## 2. Os 13 indicadores

| Dimensão | Indicador | Peso | Há privação quando |
|---|---|---|---|
| **Moradia** (2/9) | Material (d11) | 2/27 | O material é precário (ver seção 3) |
| | Espaço (d12) | 2/27 | Há três ou mais pessoas por cômodo |
| | Posse (d13) | 2/27 | O imóvel não é próprio nem alugado |
| **Serviços básicos** (2/9) | Água (d21) | 2/27 | Urbano: não vem da rede geral. Rural: não vem da rede geral nem de poço ou nascente canalizado |
| | Saneamento (d22) | 2/27 | Não há banheiro, ele não é exclusivo ou o esgoto não vai para rede nem fossa séptica |
| | Energia (d23) | 2/27 | Não há eletricidade |
| **Padrão de vida** (2/9) | Renda (d31) | 4/27 | A renda por pessoa fica abaixo da linha |
| | Bens (d32) | 2/27 | O domicílio tem no máximo um de quatro bens |
| **Educação** (2/9) | Frequência (d41) | 2/27 | Alguém de 6 a 17 anos está fora da escola |
| | Atraso (d42) | 2/27 | Alguém de 6 a 17 anos tem mais de dois anos de atraso escolar |
| | Escolaridade (d43) | 2/27 | Ninguém de 20 anos ou mais atingiu o mínimo: 8 anos de estudo, ou 4 para quem tem 60 anos ou mais (em 2022, 9 e 5) |
| **Emprego e proteção social** (1/9) | Emprego (d51) | 2/27 | Alguém de 15 a 65 anos está inativo, desempregado ou trabalha sem remuneração |
| | Proteção (d52) | 1/27 | Ninguém contribui para a previdência nem recebe aposentadoria ou pensão |

Fonte: adaptado de Santos *et al.* (2015) e do Quadro 3 da tese (Maria, 2018, p. 60-61).

---

## 3. Adaptações entre os censos

Os censos não fazem as mesmas perguntas. Quando não há comparação plena, usa-se a melhor aproximação que cada questionário permite.

**Material de moradia.**

| Censo | O que é usado | É precário |
|---|---|---|
| 1980, 1991 | Paredes e cobertura | Taipa não revestida, material aproveitado, palha ou outro |
| 2000 | Espécie e tipo do domicílio: não há pergunta sobre material | Improvisado ou cômodo |
| 2010 | Paredes | Taipa não revestida, madeira aproveitada, palha, outro ou sem parede |
| 2022 | Paredes | Taipa não revestida, madeira aproveitada, outro ou sem parede |

Por isso, a privação de 2000 (1,8%) não deve ser comparada diretamente com a dos outros anos. A taipa revestida não é precária: o Censo de 2022 a reúne à alvenaria revestida.

**Bens.** São quatro, os únicos presentes em todos os censos até 2010: geladeira, locomoção, telefone e televisão. A regra é a mesma nesses anos. Em 2022, o indicador não é medido (ver "Lacunas de 2022").

| Bem | 1980 | 1991 | 2000 | 2010 |
|---|---|---|---|---|
| Geladeira | sim | sim | ou freezer | sim |
| Locomoção | automóvel, particular ou para trabalho | igual a 1980 | automóvel | automóvel ou moto |
| Telefone | fixo | fixo | fixo | fixo ou celular |
| Televisão | sim | sim | sim | sim |

A máquina de lavar não é perguntada em 1980, e o fogão só tem pergunta própria nesse ano. Trocar um pelo outro distorcia a comparação: 91% tinham fogão em 1980, e 26% tinham máquina em 1991. O corte não muda em 2010, quando quase todos já têm esses bens, porque a privação é absoluta: com um corte só daquele ano, parte da queda sumiria por causa da régua.

**Água.** Em 1980 e 1991, a resposta reúne fonte e canalização. Em 2000, 2010 e 2022, há uma pergunta para cada. Só conta o poço ou a nascente com água encanada até pelo menos um cômodo. No rural de 1980 e 1991, quem tinha poço sem canalização somava privações, nos outros indicadores, quase como quem usava rio, açude ou carro-pipa:

| Água no rural | Score sem o item água, 1980 | 1991 |
|---|---|---|
| Rede geral | 0,421 | 0,424 |
| Poço canalizado | 0,458 | 0,446 |
| **Poço sem canalização** | **0,605** | **0,594** |
| Outra fonte | 0,650 | 0,617 |

Os scores acima usam as regras da versão anterior. O poço dentro ou fora da propriedade só é separado em 2010, e por isso a localização não entra.

**Saneamento.** O uso exclusivo do banheiro é perguntado em 1980 e 1991. Em 2010 e 2022, conta o número de banheiros exclusivos. Em 2000, que não pergunta sobre compartilhamento, basta haver banheiro. A fossa rudimentar é sempre privação, também no rural, como no Quadro 3 da tese e no MPI-PNAD. Com isso, mais de 80% do rural é privado em todos os anos, e o indicador distingue pouco dentro dele.

**Emprego.** Todos os inativos contam, como no MPI-PNAD, porque a inatividade traz desalento e insegurança financeira de médio prazo. Emprego sem carteira não conta aqui: a informalidade aparece em parte na proteção social. Em 1980 e 1991, a referência são os últimos 12 meses; em 2000, 2010 e 2022, a semana da pesquisa. **A comparação entre os dois períodos exige cautela.**

**Proteção social.** Contam contribuição à previdência, aposentadoria e pensão. Bolsa Família e outras transferências não contam, porque não são contribuição social. Em 2000 e 2010, a contribuição não é perguntada a quem tem carteira assinada, é militar ou servidor. Nesses vínculos ela é automática, e o morador conta como contribuinte. Em 1980, a renda de aposentadoria ou pensão também é usada. Em 2022, a regra é aproximada (ver "Lacunas de 2022").

**Anos de estudo.** Contam os anos **concluídos**, no padrão de oito séries, com entrada aos 7 anos. Quem está na 3ª série tem dois. A entrada aos 7 anos era a regra da Lei 5.692/1971. A entrada aos 6, com nove anos de fundamental, veio com a Lei 11.274/2006, com prazo até 2010. Naquele ano, os dois sistemas conviviam, e o Censo reúne 1ª série e 2º ano na mesma resposta. Pré-escola e alfabetização valem zero, e curso sem série definida conta como sem resposta, ou seja, privação. Em 2022, a transição já tinha terminado: a entrada é aos 6 anos, o fundamental tem nove, e os mínimos passam a 9 e 5 anos. O IBGE já converte os cursos antigos para essa escala.

| Censo | Atraso escolar (6 a 17 anos) | Escolaridade (20 anos ou mais) |
|---|---|---|
| 1980 | Calculados pela série e pelo grau, frequentados ou concluídos | Igual |
| 1991, 2000 | Variável pronta do IBGE | Igual |
| 2010 | Calculados pela série que frequenta. O 2º ano equivale à antiga 1ª série. Para quem saiu da escola, só se sabe o curso, e usa-se o meio da faixa | Até 59 anos: fundamental completo. Com 60 ou mais: 4ª série, antigo primário concluído ou curso acima |
| 2022 | Variável pronta do IBGE, com a idade exata | Igual |

- **Atraso** = idade − 7 − anos de estudo (em 2022, idade − 6). Há privação quando passa de dois.
- Em 2010, o meio da faixa pesa pouco: nos dois extremos possíveis, o atraso iria de 7,7% a 8,3%. O valor adotado dá 8,0%.

**Arranjo domiciliar.** Quem mora sem cônjuge nem filhos, mas com outros parentes ou agregados, fica em "Outros" (`OU`), separado de "Unipessoal" (`NN`), como no MPI-PNAD. Pensionistas e empregados domésticos não contam como companhia.

**Idade ignorada.** Em 1980, o código 999 é tratado como sem idade. Em 2022, usa-se a idade entregue pelo IBGE. Há 110 pessoas com mais de 110 anos na amostra, e tratá-las como sem idade não muda o resultado.

**Lacunas de 2022.** O questionário não traz tudo o que o índice usa. Os pesos e o corte continuam os mesmos.

| Indicador | O que há em 2022 | Tratamento |
|---|---|---|
| Energia (d23) | Não é perguntada | Fica vazio e não soma pontos |
| Bens (d32) | Só máquina de lavar e internet, fora da lista comum | Fica vazio e não soma pontos |
| Proteção (d52) | Contribuição existe. Aposentadoria e pensão vêm somadas a Bolsa Família, BPC e aluguel | Protegido se alguém contribui ou recebe R$ 1.212 ou mais nessa soma |

O corte de R$ 1.212 é o salário mínimo de 2022, piso da aposentadoria. Ele erra em alguns casos: conta como protegido quem recebe BPC ou aluguel desse valor, e deixa de fora quem divide uma pensão. Aplicada a 2010, a regra dá a mesma resposta da oficial em 97% dos domicílios.

A queda não vem dessas lacunas. Com 2010 calculado do mesmo jeito (`tests/03_lacunas_2022.R`):

| | H (%) | A (%) | MPI |
|---|---|---|---|
| 2010, oficial | 29,7 | 38,3 | 0,114 |
| 2010, com as lacunas de 2022 | 29,2 | 37,2 | 0,109 |
| **2022** | **20,0** | **33,4** | **0,067** |

Outras leituras da proteção levariam o H de 2022 a 22,0% (só contribuição) ou 16,8% (qualquer benefício). Tabela em `output/00_revisao/lacunas_2022.csv`.

---

## 4. A linha de renda

A linha é **metade do salário mínimo real médio de 2012 a 2019**: R$ 403,89 por pessoa, a preços de setembro de 2015. É a mesma do MPI-PNAD, que a expressa a preços de dezembro de 2025 (R$ 684,21), e é igual em termos reais em todos os anos.

A renda por pessoa segue o MPI-PNAD: pensionistas, empregados domésticos e parentes deles ficam fora da soma da renda e da contagem de moradores. Em 1991, 2000 e 2010, a renda do domicílio publicada pelo IBGE já os exclui, o que foi confirmado somando a renda dos moradores. Em 2022, usa-se também a renda do domicílio publicada. Em 1980, a soma é feita aqui.

A renda é corrigida pelo IPCA (Banco Central, série 433, em `config/ipca.csv`), com referência em setembro de 1980, setembro de 1991, agosto de 2000, agosto de 2010 e julho de 2022. Usar agosto em 2022 mudaria o H em menos de 0,01 ponto.

---

## 5. Limites da comparação e pontos em aberto

- **Material de moradia.** O censo de 2000 não pergunta sobre material, e a aproximação capta bem menos privação.
- **Período de referência do trabalho.** São 12 meses em 1980 e 1991, e uma semana em 2000, 2010 e 2022. Afeta emprego e contribuição à previdência.
- **Censo 2022.** Sem energia nem bens, o score vai no máximo a 23/27, e a pobreza fica levemente subestimada. Nas dimensões de serviços básicos e padrão de vida, compare com 2010 usando a versão com as mesmas lacunas.
- **Cor amarela em 2010.** Os domicílios com responsável amarelo passaram de 247 mil em 2000 para 714 mil em 2010, e a parcela no Nordeste, de 6% para 27%. Em 2022, voltaram a 362 mil. Com a distribuição regional de 2000, o H de 2010 seria 18,0%, e não 26,7%. A mudança está em quem se declarou amarelo, e o grupo não deve ser comparado no tempo.
- **Atraso escolar em 2010 e 2022.** Em 2010 ele é aproximado, porque não há anos de estudo. Parte da queda (de 8,0% para 2,4%) pode vir da medida.

---

## 6. Sensibilidade da regra de bens

H (%) com k = 25%, conforme o número máximo de bens de quem é considerado privado. A regra adotada é "até 1".

| Privado se tem até | 1980 | 1991 | 2000 | 2010 |
|---|---|---|---|---|
| 0 bem | 64,1 | 60,9 | 46,0 | 29,4 |
| **1 bem** | **65,3** | **61,9** | **46,7** | **29,7** |
| 2 bens | 69,0 | 67,5 | 51,5 | 30,8 |
| 3 bens | 71,0 | 70,1 | 55,1 | 35,8 |
| 4 bens (todos privados) | 71,8 | 71,4 | 56,7 | 39,7 |

O nível muda, mas a queda de 1980 a 2010 aparece com qualquer regra. Tabela completa em `output/00_revisao/sensibilidade_bens.csv`, gerada por `tests/02_sensibilidade_bens.R`.

---

## 7. Amostra, estratos e pesos

- **Amostra dos modelos:** até 250 domicílios por grupo de ano, UF, situação, sexo, cor e arranjo, com sorteio repetível. O peso é corrigido para que os sorteados representem todo o grupo. O original fica em `peso_original`.
- **Estrato:** área de ponderação em 2000, 2010 e 2022. Em 1980 e 1991, que não a trazem, usa-se município × urbano ou rural, como aproximação.
- **Regiões imediatas:** 510, com o mesmo recorte em todos os anos. Cada município fica na região em que está hoje, pela tabela do IBGE. Ver abaixo.
- **Regiões metropolitanas:** as nove criadas pelas [Leis Complementares 14/1973](https://www.planalto.gov.br/ccivil_03/leis/lcp/lcp14.htm) e [20/1974](https://www.planalto.gov.br/ccivil_03/leis/lcp/lcp20.htm): São Paulo, Rio de Janeiro, Belo Horizonte, Porto Alegre, Curitiba, Recife, Salvador, Fortaleza e Belém. Os resultados saem para cada uma e para o agregado. Ver abaixo.
- **PSU:** não há. O sorteio do Censo é feito dentro do setor censitário, que não é divulgado nestas bases.

**Como cada município entra em uma região imediata.** As regiões imediatas foram criadas pelo IBGE em 2017, e os Censos anteriores não as trazem. O município é ligado à região atual pelo código do IBGE, que acompanha a sede mesmo quando o território muda.

- **Por que não pelo mapa.** Até 31/12/2026, valia a região em que caía um ponto no interior do município. Isso erra nos municípios muito extensos que depois se dividiram. O ponto de Boa Vista em 1991 caía na região de Pacaraima: a da capital aparecia com 93,6% de pobres, e o valor correto é 72,4%.
- **Qual acerta mais.** Nos municípios de 1980 em que os dois métodos divergem, 70% dos domicílios do território antigo estavam, em 2000, na região escolhida pela sede, e 24% na escolhida pelo ponto. Em todos os municípios, são 98,5% e 97,7%.
- **Limite.** Quando um município antigo se dividiu entre regiões, todos os seus moradores ficam na região da sede.
- **Regiões sem dado.** Dez em 1980, porque os municípios que as formam ainda não existiam, e Porto Grande (AP) em 1991, com menos de 100 domicílios na amostra.

O ponto no mapa só vale para códigos que não existem mais.

**Por que só nove regiões metropolitanas.** Hoje, os estados é que criam as RMs, e o país tem mais de 80, muitas sem dinâmica metropolitana. As nove têm base legal anterior a 1980 e estão entre as 15 metrópoles que o IBGE identifica pela influência sobre outras cidades.

**Composição.** Vale a lista de 2022 (211 municípios) em todos os anos. A leitura é: como evoluiu a pobreza no território que hoje forma cada metrópole. A lista está em `config/municipio_rm.csv` e não muda sozinha se uma lei estadual mudar.

- Os municípios que não existiam em 1980 saíram de outros que já estão na lista, o que foi conferido sobrepondo os mapas de 1980 e 2020.
- Em Porto Alegre, 17 municípios se separaram e ficaram fora da RM. Por isso, a área de 1980 é 24% maior que a atual. Mantê-los em todos os anos mudaria o H em no máximo 0,2 ponto.
- Com o território original das leis, o H das nove juntas seria até 1,0 ponto menor. A maior diferença é a de Belém em 2010 (3,8 pontos).

| H (%), nove RMs | 1980 | 1991 | 2000 | 2010 | 2022 |
|---|---|---|---|---|---|
| **Lista de 2022** | 42,4 | 43,3 | 31,3 | 19,9 | 15,4 |
| Território das leis | 41,3 | 42,4 | 30,4 | 19,3 | 15,0 |

Resultados em `docs/dados/medidas.csv` e comparação dos recortes em `output/00_revisao/rms_recortes.csv`.

**Território em 1980.** Nas tabelas por UF e por região, vale o território atual. Os 52 municípios de então que hoje formam o Tocantins, criado em 1988, saem de Goiás e do Centro-Oeste e entram no Norte. Fernando de Noronha entra em Pernambuco.

### Faixas de pobreza

| Faixa | Score |
|---|---|
| Não pobre | Menos de 15% |
| Vulnerável | De 15% a menos de 25% |
| Pobre | De 25% a menos de 50% |
| Extremamente pobre | 50% ou mais |

A tese usava os limites 20%, 33% e 50%, com corte de 1/3. Como o score anda em passos de 1/27, entre 20% e 25% só cabe um valor. Com o limite em 15%, cabem dois. Em 2022, 20% dos domicílios entre 15% e 20% estavam abaixo da linha de renda, contra 0,6% dos que têm menos de 15%. As faixas da tese continuam em `faixas.csv`, como sensibilidade.

### Tabelas de resultados

`docs/dados` guarda os resultados que alimentam as figuras e a página do projeto. São só agregados, inclusive os de 2022, e nenhum grupo tem menos de 100 domicílios na amostra.

| Arquivo | Conteúdo |
|---|---|
| `medidas.csv` | H, A e MPI do Brasil, regiões, UFs, nove RMs, situação, sexo, cor e arranjo |
| `dimensoes.csv`, `indicadores.csv` | Privação média e contribuição ao MPI |
| `score.csv` | Distribuição do score |
| `faixas.csv` | Tamanho e perfil de cada faixa |
| `cortes.csv` | Sensibilidade ao corte k |
| `decomposicao.csv` | Variação do MPI entre censos, dividida nos efeitos de H e de A (Shapley) |
| `regioes_imediatas.csv` | H, A e MPI das 510 regiões imediatas |

A página (`docs/index.html`) lê dois arquivos gerados por `R/processamento/05_pagina.R`: `docs/dados.js`, com essas mesmas tabelas, e `docs/mapas.js`, com os contornos simplificados das regiões imediatas e das UFs. A comparação com a PNAD usa a série publicada do MPI-PNAD, na edição de 23/12/2026 (`config/mpi_pnad.csv`).

As figuras em PNG saem das mesmas tabelas: `R/figuras/graficos.R` grava 25 figuras e 5 anexos em `output/figuras`, sem precisar dos microdados. As curvas de privação acumulada mostram que a pobreza caiu de cada Censo para o seguinte **em qualquer corte**, e não só no de 25%.

A versão `sem_energia_e_bens` retira esses dois indicadores de todos os anos. Serve para comparar com 2022, que não os mede.

### Modelos

`R/modelagem/01_regressoes.R` responde a duas perguntas, em cada Censo. As tabelas estão em `docs/dados/modelos_efeitos.csv` e `modelos_diferencas.csv`.

**Quem é mais pobre, com as demais características iguais?** Uma regressão logística (ser pobre) e uma fracionária (parte das privações) usam região, situação, sexo e cor do responsável e arranjo. O resultado é o efeito médio: quanto mudaria a % de domicílios pobres se todos passassem da referência para a categoria, com o resto como é. As referências são Sudeste, urbano, homem, branca e casal sem filhos.

**De onde vem a diferença entre dois grupos?** A decomposição de Oaxaca-Blinder separa a diferença na % de domicílios pobres em duas partes: a das características (os grupos vivem em regiões ou arranjos diferentes, por exemplo) e a que permanece entre domicílios parecidos. A segunda parte não mede, sozinha, discriminação: ela reúne tudo o que não foi observado. São cinco comparações: negros e brancos; rural e urbano; responsável mulher e homem; monoparental e casal com filhos; e casal com filhos e sem filhos. A mesma conta para a parte das privações está na tabela, na coluna `modelo`.

- **A renda não entra.** Ela faz parte do índice e pesa mais que qualquer outro indicador. Em 2022, eram pobres 81% dos domicílios abaixo da linha e 3% dos demais. Com a renda no modelo, a desvantagem que passa por ela sumiria: famílias monoparentais apareceriam como *menos* pobres.
- **O Censo inteiro é usado**, e não a amostra. Como todas as variáveis são categorias, somar os domicílios de cada combinação dá os mesmos coeficientes e erros-padrão.
- **Os erros-padrão** são agrupados por região imediata. Domicílios com cor não declarada ficam de fora (até 0,5%).
- **A idade do responsável** não entra. Incluí-la, em faixas de dez anos, mudaria os efeitos de 2022 em até 2,3 pontos (casal com filhos passaria de 10,2 para 7,9), sem inverter nenhuma conclusão.

### Painel

`docs/painel` lê `painel_dados.js`, gerado por `R/processamento/06_painel.R`. As abas Comparar e Regiões repetem as tabelas de `docs/dados`. A aba Explorar cruza local, área e **uma** característica por vez, para sete cortes.

- **Mínimo de 200 domicílios na amostra.** Com 200 a 400, a margem de erro típica do H é de 7 pontos; com 400 a 1.000, de 4. Recortes menores não aparecem.
- **Sigilo de 2022.** Quando só um recorte de um grupo está oculto, ele poderia ser achado subtraindo os demais do total. Nesses casos, o menor dos outros também é oculto, e a conferência se repete até não sobrar nenhum. São 199 recortes a mais.
- **O arquivo só traz o que aparece.** Os recortes ocultos são retirados antes da gravação, e o número de domicílios é arredondado para a centena.
- **Uma característica por vez.** Com quatro ao mesmo tempo, a mesma proteção esconderia quase metade dos recortes de 2022. Com uma, aparecem 89%.
- **Fora do painel:** renda e escolaridade, que fazem parte do índice, e filtros por região imediata, em que os grupos ficariam pequenos demais.

### Regiões imediatas no tempo e no espaço

`R/modelagem/02_regioes.R` usa o MPI **sem energia e bens em todos os anos**. O Censo de 2022 não mede os dois, e eles pesavam mais nas regiões pobres: comparar com o índice completo criaria uma aproximação falsa. No painel, ele se chama **MPI comparável**.

| Brasil | 1980 | 1991 | 2000 | 2010 | 2022 |
|---|---|---|---|---|---|
| MPI completo | 0,368 | 0,302 | 0,203 | 0,114 | 0,067 |
| MPI comparável | 0,302 | 0,263 | 0,182 | 0,109 | 0,067 |

A ordem das regiões quase não muda entre os dois (correlação de 0,997 ou mais em todos os anos).

**Convergência.** Mede se as regiões que começaram mais pobres reduziram a pobreza em proporção maior. Valores negativos indicam aproximação. São três modelos: o simples; o que compara só regiões do mesmo estado; e o que considera que regiões vizinhas têm trajetórias parecidas (SEM, estimado por máxima verossimilhança). O simples deixa muita semelhança entre vizinhas sem explicar (índice de Moran dos resíduos de até 0,71), e por isso não deve ser lido sozinho.

**Quanto as regiões mais pobres avançaram?** Para quem não usa o teste de convergência, o painel acompanha dois grupos fixos: as 20% de regiões mais pobres e as 20% menos pobres em 1980. Cada região conta igual na média. Os valores estão em `desigualdade_regional.csv`.

| MPI comparável médio | 1980 | 1991 | 2000 | 2010 | 2022 |
|---|---|---|---|---|---|
| 20% mais pobres em 1980 | 0,551 | 0,495 | 0,389 | 0,273 | 0,174 |
| 20% menos pobres em 1980 | 0,226 | 0,194 | 0,110 | 0,052 | 0,029 |

A distância caiu de 0,325 para 0,145, mas a proporção subiu de 2,4 para 6,0 vezes: as mais pobres melhoraram, em ritmo mais lento.

**Tipos de região.** Sete tipos, definidos por uma regra fixa. Por isso, um tipo significa o mesmo em 1980 e em 2022, e a região muda de tipo quando a situação dela muda.

| Tipo | Domicílios pobres | Regiões em 1980 | Em 2022 |
|---|---|---|---|
| Extrema | 80% ou mais, e um terço ou mais com paredes ou cobertura precárias | 118 | 0 |
| Crítica | 80% ou mais, com moradia melhor | 167 | 0 |
| Severa | 60% a menos de 80% | 142 | 17 |
| Acentuada | 45% a menos de 60% | 49 | 69 |
| Intermediária | 30% a menos de 45% | 22 | 111 |
| Atenuada | 15% a menos de 30% | 2 | 99 |
| Residual | Menos de 15% | 0 | 214 |

Antes, os tipos vinham de um agrupamento por semelhança (k-means, com 11 indicadores). A regra foi preferida porque qualquer pessoa consegue conferir em que tipo a região está. O agrupamento já separava as regiões quase só pelo nível de pobreza e pela moradia, que são os dois números da regra.

**Concentração (LISA).** Compara a média das vizinhas de cada região com a de vizinhas sorteadas ao acaso, em 9.999 sorteios. Como são 510 testes por ano, os valores-p são corrigidos (Benjamini-Hochberg), para que até 5% das concentrações apontadas sejam falsas. A força, usada no degradê do mapa, é a distância do acaso em desvios-padrão. Ela tem correlação próxima de 1 com o Gi* de Getis e Ord, que por isso não é calculado à parte.

**Componentes principais.** `R/modelagem/03_componentes.R` usa todos os domicílios e os 11 indicadores medidos nos cinco Censos. O primeiro componente resumia 31% da variação em 1980 e resume 19% em 2022: as privações andam menos juntas que antes.

---

## 8. Testes

| Arquivo | O que comprova |
|---|---|
| `tests/01_regras.R` | Regras refeitas de forma independente em 2% dos domicílios; código desconhecido ou coluna ausente interrompe |
| `tests/02_sensibilidade_bens.R` | Efeito do número de bens exigido, de 1980 a 2010 |
| `tests/03_lacunas_2022.R` | 2010 calculado com as lacunas de 2022, para separar a queda real da mudança do questionário |
| `tests/04_regioes_metropolitanas.R` | Composição das nove RMs, resultado refeito a partir dos municípios e sensibilidade ao recorte |
| `tests/05_territorio.R` | As tabelas de regiões, RMs e PNAD em `config` podem ser refeitas por `R/coleta/02_territorio.R` e saem iguais |
| `tests/06_resultados.R` | Tabelas de `docs/dados` iguais aos índices, coerentes entre si e só com agregados |
| `tests/07_pagina.R` | A página e o README repetem as tabelas, o mapa está completo e `docs` não traz dado por domicílio nem por município |
| `tests/08_modelos.R` | Regressões e decomposição iguais às calculadas domicílio a domicílio e por outro caminho |
| `tests/09_regioes.R` | Convergência, tipos de região, concentração e componentes refeitos por outro caminho |
| `tests/10_painel.R` | Recortes do painel iguais aos refeitos direto do índice; nenhum recorte pequeno aparece nem se descobre por subtração |

**Comparação com a versão anterior.** Na revisão de 30/12/2026, o cálculo novo foi rodado com as regras antigas e repetiu o índice anterior em todos os domicílios dos quatro censos. Depois, cada regra foi trocada, uma a uma. O efeito de cada troca está em `output/00_revisao/efeito_das_mudancas.csv`. Os testes que fizeram isso dependiam de arquivos da versão anterior e foram retirados; continuam no histórico do repositório.

---

## 9. Dados, versões e validação

Os microdados de 1980 a 2010 vêm do IBGE, pelo pacote `censobr`, do Ipea. Todos os arquivos são da **versão 1.0.0** do pacote e dos dados, publicada em 16/09/2026 e **baixada em 30/12/2026**. Outras versões podem funcionar, mas não foram testadas.

O índice anterior a esta revisão usou uma versão mais antiga dos dados, baixada em 07/06/2026. As duas foram comparadas e dão o mesmo índice em todos os domicílios. Entre elas, mudaram o formato dos códigos (de texto para número), o código de renda sem declaração em 1991 e uma pessoa a menos em 2000. O cálculo aceita os dois formatos.

O registro fica em arquivos que o próprio código usa:

| Arquivo | O que guarda | O que acontece se mudar |
|---|---|---|
| `config/pacotes.csv` | Versões do R e dos pacotes usados no cálculo do índice | Aviso ao carregar o projeto |
| `config/dados.csv` | Endereço, tamanho, data e SHA-256 dos arquivos de origem | Permite provar que um arquivo é o mesmo |
| `config/referencia.csv` | Resultado esperado: H, A, MPI, domicílios e soma dos pesos de cada censo | Aviso ao fim do cálculo |

O SHA-256 é uma impressão digital: muda se um único byte do arquivo mudar. Cada novo download também é anotado, com data e versão, em `data/01_raw/registro_downloads.csv`.

### Censo 2022: dados de acesso controlado

A versão pública do Censo 2022 só identifica a UF e traz a idade em faixas. O índice usa a versão de **acesso controlado**, com município, área de ponderação e idade exata. O termo do IBGE proíbe repassar os arquivos e usá-los com fim comercial. Por isso, eles **não estão neste repositório**, e cada pessoa precisa pedir o próprio acesso.

Para reproduzir 2022:

1. Peça os microdados na página de [acesso controlado do IBGE](https://microdados.ibge.gov.br/acesso/acesso-controlado) e baixe o arquivo em CSV.
2. Ponha o zip, sem descompactar nem renomear, em `D:/Dados_Controlados/IBGE_Censo2022`. Para usar outra pasta, defina a variável de ambiente `MPI_CENSO_2022`.
3. Rode `R/rodar_pipeline.R`.

Quem já importou o arquivo com `censobr::import_microdata22()` pode deixar a pasta vazia: o código lê o que está no cache do pacote.

Sem essa pasta, o projeto roda normalmente de 1980 a 2010.

| Fica só na pasta controlada | Vai para o projeto |
|---|---|
| Os arquivos do IBGE | O código |
| As colunas extraídas (`dom_2022`, `pes_2022`) | Totais do Brasil e das UFs |
| O índice por domicílio (`mpi_2022`) | Médias por região imediata e metropolitana (mínimo de 100 domicílios na amostra) |
| A amostra dos modelos (`mpi_amostra_2022`) | |

O código recusa uma pasta que esteja dentro do projeto, que o Windows registre como de nuvem ou que tenha o nome de um serviço conhecido (OneDrive, Google Drive, Dropbox, iCloud, Box, MEGA e outros). O `.gitignore` bloqueia os arquivos de 2022 pelo nome. **Nada disso detecta programas de backup em nuvem que copiam pastas comuns:** não inclua a pasta controlada neles.
