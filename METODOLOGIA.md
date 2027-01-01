# MPI-Censo: metodologia

Como o MPI-LA é calculado com os Censos Demográficos de 1970, 1980, 1991, 2000, 2010 e 2022, e por que cada escolha foi feita. As regras estão em `R/comum/comum.R`, e as variáveis de cada censo, em `R/comum/dicionario.R`.

---

## 1. O índice

O MPI-LA segue o método Alkire-Foster (Alkire; Foster, 2011). Cada domicílio recebe um score, que é a soma ponderada das suas privações. É pobre quem soma **25% ou mais**, o corte de Santos *et al.* (2015). Os cortes de 10%, 20%, 33%, 40%, 50% e 67% servem à análise de sensibilidade.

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

Dois Censos não medem tudo: falta a proteção social em 1970, e faltam energia e bens em 2022. Os pesos e o corte não mudam, e o que falta fica vazio, sem somar pontos (ver "Lacunas de 1970" e "Lacunas de 2022").

Fonte: adaptado de Santos *et al.* (2015) e do Quadro 3 da tese ([Maria, 2018](https://doi.org/10.47749/T/UNICAMP.2018.1043475), p. 60-61).

---

## 3. Adaptações entre os censos

Os censos não fazem as mesmas perguntas. Quando não há comparação plena, usa-se a melhor aproximação que cada questionário permite.

**Material de moradia.**

| Censo | O que é usado | É precário |
|---|---|---|
| 1970 | Tipo do domicílio: durável, rústico ou improvisado | Rústico ou improvisado |
| 1980, 1991 | Paredes e cobertura | Taipa não revestida, material aproveitado, palha ou outro |
| 2000 | Espécie e tipo do domicílio: não há pergunta sobre material | Improvisado ou cômodo |
| 2010 | Paredes | Taipa não revestida, madeira aproveitada, palha, outro ou sem parede |
| 2022 | Paredes | Taipa não revestida, madeira aproveitada, outro ou sem parede |

Por isso, a privação de 2000 (1,8%) não deve ser comparada diretamente com a dos outros anos. O "rústico" de 1970 parece mais amplo que o critério de 1980: 26,3% dos domicílios eram privados em 1970, e 13,5% em 1980. Parte dessa queda pode vir da medida. A taipa revestida não é precária: o Censo de 2022 a reúne à alvenaria revestida.

**Bens.** São quatro, presentes nos censos de 1980 a 2010: geladeira, locomoção, telefone e televisão. Em 1970 são três, porque o telefone não é perguntado. A regra é a mesma: é privado quem tem no máximo um. Em 2022, o indicador não é medido (ver "Lacunas de 2022").

| Bem | 1970 | 1980 | 1991 | 2000 | 2010 |
|---|---|---|---|---|---|
| Geladeira | sim | sim | sim | ou freezer | sim |
| Locomoção | automóvel | automóvel, particular ou para trabalho | igual a 1980 | automóvel | automóvel ou moto |
| Telefone | não perguntado | fixo | fixo | fixo | fixo ou celular |
| Televisão | sim | sim | sim | sim | sim |

A falta do telefone em 1970 quase não pesa. Sem ele em todos os anos, o resultado seria este:

| Privados de bens e pobres (H), em % | 1970 | 1980 | 1991 | 2000 | 2010 |
|---|---|---|---|---|---|
| Três bens, sem telefone | 78,7 e 83,8 | 52,2 e 64,6 | 35,5 e 59,9 | 19,9 e 46,7 | 7,5 e 30,0 |
| **Regra adotada** | 78,7 e 83,8 | 52,0 e 64,6 | 35,3 e 59,9 | 19,3 e 46,6 | 4,8 e 29,7 |

O rádio e o fogão de 1970 não entram no lugar do telefone. O rádio estava em 59% dos domicílios naquele ano, e o telefone, em 13% em 1980: a troca reduziria a pobreza só em 1970. Tabela em `output/00_revisao/bens_tres_itens.csv`.

A máquina de lavar não é perguntada em 1980, e o fogão só tem pergunta própria nesse ano. Trocar um pelo outro distorcia a comparação: 91% tinham fogão em 1980, e 26% tinham máquina em 1991. O corte não muda em 2010, quando quase todos já têm esses bens, porque a privação é absoluta: com um corte só daquele ano, parte da queda sumiria por causa da régua.

**Água.** Em 1970, 1980 e 1991, a resposta reúne fonte e canalização. Em 2000, 2010 e 2022, há uma pergunta para cada. Só conta o poço ou a nascente com água encanada até pelo menos um cômodo. No rural de 1980 e 1991, quem tinha poço sem canalização somava privações, nos outros indicadores, quase como quem usava rio, açude ou carro-pipa:

| Água no rural | Score sem o item água, 1980 | 1991 |
|---|---|---|
| Rede geral | 0,421 | 0,424 |
| Poço canalizado | 0,458 | 0,446 |
| **Poço sem canalização** | **0,605** | **0,594** |
| Outra fonte | 0,650 | 0,617 |

Os scores acima usam as regras da versão anterior. O poço dentro ou fora da propriedade só é separado em 2010, e por isso a localização não entra.

**Saneamento.** O uso exclusivo do banheiro é perguntado em 1980 e 1991, e não em 1970, em que conta só o tipo de instalação. Em 2010 e 2022, conta o número de banheiros exclusivos. Em 2000, que não pergunta sobre compartilhamento, basta haver banheiro. A fossa rudimentar é sempre privação, também no rural, como no Quadro 3 da tese ([Maria, 2018](https://doi.org/10.47749/T/UNICAMP.2018.1043475), p. 60-61) e no MPI-PNAD. Com isso, mais de 80% do rural é privado em todos os anos, e o indicador distingue pouco dentro dele.

**Emprego.** Todos os inativos contam, como no MPI-PNAD, porque a inatividade traz desalento e insegurança financeira de médio prazo. Emprego sem carteira não conta aqui: a informalidade aparece em parte na proteção social. Em 1980 e 1991, a referência são os últimos 12 meses; em 2000, 2010 e 2022, a semana da pesquisa. **A comparação entre os dois períodos exige cautela.** Em 1970, vale a ocupação habitual: conta como sem trabalho quem não tem ocupação, estava desempregado ou procurava o primeiro emprego. Quem cuida dos afazeres domésticos está entre os inativos em todos os censos. Em 1970, mudar o tratamento de desempregados, não remunerados ou subocupados alteraria o H em no máximo 0,02 ponto.

**Proteção social.** Contam contribuição à previdência, aposentadoria e pensão. Bolsa Família e outras transferências não contam, porque não são contribuição social. Em 2000 e 2010, a contribuição não é perguntada a quem tem carteira assinada, é militar ou servidor. Nesses vínculos ela é automática, e o morador conta como contribuinte. Em 1980, a renda de aposentadoria ou pensão também é usada. Em 2022, a regra é aproximada (ver "Lacunas de 2022"). Em 1970, não é medida (ver "Lacunas de 1970").

**Anos de estudo.** Contam os anos **concluídos**, no padrão de oito séries, com entrada aos 7 anos. Quem está na 3ª série tem dois. A entrada aos 7 anos era a regra da Lei 5.692/1971. A entrada aos 6, com nove anos de fundamental, veio com a Lei 11.274/2006, com prazo até 2010. Naquele ano, os dois sistemas conviviam, e o Censo reúne 1ª série e 2º ano na mesma resposta. Pré-escola e alfabetização valem zero, e curso sem série definida conta como sem resposta, ou seja, privação. Em 2022, a transição já tinha terminado: a entrada é aos 6 anos, o fundamental tem nove, e os mínimos passam a 9 e 5 anos. O IBGE já converte os cursos antigos para essa escala.

| Censo | Atraso escolar (6 a 17 anos) | Escolaridade (20 anos ou mais) |
|---|---|---|
| 1970 | Calculados pela última série concluída, pelo grau dela e pelo curso concluído | Igual |
| 1980 | Calculados pela série e pelo grau, frequentados ou concluídos | Igual |
| 1991, 2000 | Variável pronta do IBGE | Igual |
| 2010 | Calculados pela série que frequenta. O 2º ano equivale à antiga 1ª série. Para quem saiu da escola, só se sabe o curso, e usa-se o meio da faixa | Até 59 anos: fundamental completo. Com 60 ou mais: 4ª série, antigo primário concluído ou curso acima |
| 2022 | Variável pronta do IBGE, com a idade exata | Igual |

- **Atraso** = idade − 7 − anos de estudo (em 2022, idade − 6). Há privação quando passa de dois.
- Em 2010, o meio da faixa pesa pouco: nos dois extremos possíveis, o atraso iria de 7,7% a 8,3%. O valor adotado dá 8,0%.

**Arranjo domiciliar.** Quem mora sem cônjuge nem filhos, mas com outros parentes ou agregados, fica em "Outros" (`OU`), separado de "Unipessoal" (`NN`), como no MPI-PNAD. Pensionistas e empregados domésticos não contam como companhia. Em 1970, o parentesco é com o chefe da família, e não do domicílio: quem é de família secundária conta como outro morador. São 5% dos domicílios, e parte dos filhos que já tinham a própria família fica fora de "com filhos".

**Idade ignorada.** Em 1980, o código 999 é tratado como sem idade. Em 2022, usa-se a idade entregue pelo IBGE. Há 110 pessoas com mais de 110 anos na amostra, e tratá-las como sem idade não muda o resultado.

**Lacunas de 1970.** O questionário não pergunta sobre contribuição à previdência nem sobre telefone. Há aposentados, mas só quando essa é a situação principal da pessoa. Por isso, a proteção social (d52) fica vazia. Também não há raça-cor. Quem estava só de visita no domicílio não conta.

Até onde a falta da proteção social levaria o resultado (`docs/dados/limites.csv`):

| 1970 | H (%) | A (%) | MPI |
|---|---|---|---|
| **Medido:** ninguém privado do que falta | **83,8** | **61,6** | **0,516** |
| Máximo: todos privados | 88,1 | 63,4 | 0,558 |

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

**Cenário pessimista.** Supõe que a falta de energia e a de bens, em vez de cair, tenham dobrado desde 2010 em cada região. No Brasil, passariam de 1,4% e 4,8% para 2,9% e 9,7%. As privações são postas em domicílios parecidos com os que as tinham em 2010: mesma região, mesma situação e mesmos pontos nos demais indicadores. O H iria de 20,0% para 21,8%, e o MPI, de 0,067 para 0,078. Os limites de 1970 e este cenário **não são intervalos de confiança**. O cálculo está em `R/processamento/07_sensibilidade.R`.

Outras leituras da proteção levariam o H de 2022 a 22,0% (só contribuição) ou 16,8% (qualquer benefício). Tabela em `output/00_revisao/lacunas_2022.csv`.

---

## 4. A linha de renda

A linha é **metade do salário mínimo real médio de 2012 a 2019**: R$ 403,89 por pessoa, a preços de setembro de 2015. É a mesma do MPI-PNAD, que a expressa a preços de dezembro de 2025 (R$ 684,21), e é igual em termos reais em todos os anos.

A renda por pessoa segue o MPI-PNAD: pensionistas, empregados domésticos e parentes deles ficam fora da soma da renda e da contagem de moradores. Em 1991, 2000 e 2010, a renda do domicílio publicada pelo IBGE já os exclui, o que foi confirmado somando a renda dos moradores. Em 1970 e em 2022, usa-se também a renda do domicílio publicada. Em 1980, a soma é feita aqui. Em 1970, quem não tem renda e quem não a declarou aparecem juntos: 4% dos domicílios têm renda zero.

A renda é corrigida pelo IPCA (Banco Central, série 433, em `config/ipca.csv`), a partir do mês em que foi recebida. Esse mês é sempre o anterior ao da data de referência do Censo:

| Censo | Data de referência | Mês da renda |
|---|---|---|
| 1970, 1980 e 1991 | 1º de setembro | Agosto |
| 2000, 2010 e 2022 | 1º de agosto | Julho |

Até 01/01/2027, usava-se o próprio mês do Censo em 1980, 1991, 2000 e 2010. Com a inflação de 1991, perto de 15% ao mês, isso fazia a renda parecer menor. A correção reduz o H em 0,7 ponto em 1980, 2,0 pontos em 1991 e 0,1 ponto em 2000. Quem tem renda variável declara, em geral, a média de 12 meses, o que nenhuma escolha de mês resolve.

**Preços antes do IPCA.** O IPCA começa em 1980. De agosto de 1970 a dezembro de 1979, usam-se os preços que o Ipeadata aplica ao salário mínimo real: IGPC, do Ministério do Trabalho, até março de 1979, e INPC depois. O Ipeadata indica Corseuil e Foguel (2002) como referência. Os preços subiram 14,2 vezes no período (`config/precos_1970_1979.csv`). Com o IGP-DI (14,8) ou o IPC-Fipe (13,4), o H de 1970 seria 83,4% ou 84,1%.

**Conferência da renda de 1970.** O Ipea calculou, com os mesmos Censos, a proporção de pessoas com renda familiar por pessoa abaixo de meio salário mínimo de setembro de 1991. Com essa linha, a nossa renda dá:

| % de pessoas | 1970 | 1980 | 1991 |
|---|---|---|---|
| MPI-Censo | 67,3 | 36,1 | 44,8 |
| Ipea (Ipeadata, série P0) | 67,9 | 39,5 | 45,5 |

Em 1970, a correlação entre os municípios é de 0,93.

**Outra correção de preços.** Corseuil e Foguel (2002), do Ipea, sugerem duas mudanças para rendas de pesquisas domiciliares. Os preços são os do dia 1º do mês seguinte ao da renda, quando os salários costumam ser pagos (a média geométrica dos dois meses). E a inflação de julho de 1994 ganha 22,25%, que os índices não captaram na passagem para o real. Aqui, a sugestão é uma análise de sensibilidade, com o IPCA e sem mudar a linha (`docs/dados/deflator.csv`):

| | 1970 | 1980 | 1991 | 2000 | 2010 | 2022 |
|---|---|---|---|---|---|---|
| Abaixo da linha de renda, correção do índice (%) | 80,1 | 54,3 | 62,5 | 49,9 | 31,2 | 21,7 |
| Abaixo da linha de renda, correção do Ipea (%) | 75,6 | 48,0 | 58,3 | 50,0 | 31,2 | 21,7 |
| **H, correção do índice (%)** | **83,8** | **64,6** | **59,9** | **46,6** | **29,7** | **20,0** |
| H, correção do Ipea (%) | 82,2 | 62,6 | 57,9 | 46,7 | 29,7 | 20,0 |
| MPI, correção do índice | 0,516 | 0,363 | 0,293 | 0,202 | 0,114 | 0,067 |
| MPI, correção do Ipea | 0,507 | 0,351 | 0,286 | 0,202 | 0,114 | 0,067 |

A pobreza de 1970 a 1991 seria de 1,6 a 2,0 pontos menor, e a trajetória, a mesma. A sugestão não foi adotada no índice porque a linha é a do MPI-PNAD, que também teria de mudar nos anos anteriores a 1994.

---

## 5. Limites da comparação e pontos em aberto

- **Censo 1970.** É aproximado. Sem proteção social, o score vai no máximo a 26/27, e a pobreza tende a ficar subestimada. Na dimensão de emprego e proteção, a alta de 1970 a 1980 vem dessa falta. Não há raça-cor.
- **Material de moradia.** O censo de 2000 não pergunta sobre material, e a aproximação capta bem menos privação. A de 1970 capta mais.
- **Período de referência do trabalho.** É a ocupação habitual em 1970, são 12 meses em 1980 e 1991, e uma semana em 2000, 2010 e 2022. Afeta emprego e contribuição à previdência.
- **Censo 2022.** Sem energia nem bens, o score vai no máximo a 23/27, e a pobreza fica levemente subestimada. Nas dimensões de serviços básicos e padrão de vida, compare com 2010 usando a versão com as mesmas lacunas.
- **Raça-cor amarela em 2010.** Os domicílios com responsável amarelo passaram de 247 mil em 2000 para 714 mil em 2010, e a parcela no Nordeste, de 6% para 27%. Em 2022, voltaram a 362 mil. Com a distribuição regional de 2000, o H de 2010 seria 18,0%, e não 26,7%. A mudança está em quem se declarou amarelo, e o grupo não deve ser comparado no tempo.
- **Atraso escolar em 2010 e 2022.** Em 2010 ele é aproximado, porque não há anos de estudo. Parte da queda (de 8,0% para 2,4%) pode vir da medida.

---

## 6. Sensibilidade da regra de bens

H (%) com k = 25%, conforme o número máximo de bens de quem é considerado privado. A regra adotada é "até 1". Em 1970, o máximo são três bens.

| Privado se tem até | 1970 | 1980 | 1991 | 2000 | 2010 |
|---|---|---|---|---|---|
| 0 bem | 82,9 | 63,3 | 58,8 | 45,9 | 29,4 |
| **1 bem** | **83,8** | **64,6** | **59,9** | **46,6** | **29,7** |
| 2 bens | 85,7 | 68,4 | 65,2 | 51,4 | 30,8 |
| 3 bens | 86,7 | 70,4 | 67,7 | 55,0 | 35,8 |
| 4 bens (todos privados) | 86,7 | 71,2 | 68,8 | 56,6 | 39,7 |

O nível muda, mas a queda de 1970 a 2010 aparece com qualquer regra. Tabela completa em `output/00_revisao/sensibilidade_bens.csv`, gerada por `tests/02_sensibilidade_bens.R`.

### Escolaridade pela lei de cada época

O índice pede o mesmo mínimo de estudo em todos os anos: 8 anos, ou 4 para quem tem 60 anos ou mais (em 2022, 9 e 5). Em 1970, a lei ainda não pedia oito anos. Esta análise mede o efeito dessa escolha.

| Norma | O que estabelecia |
|---|---|
| [Lei 4.024/1961](https://www2.camara.leg.br/legin/fed/lei/1960-1969/lei-4024-20-dezembro-1961-353722-publicacaooriginal-1-pl.html), arts. 26 e 27 | Ensino primário com ao menos quatro séries, obrigatório a partir dos 7 anos |
| [Constituição de 1967](https://www2.camara.leg.br/legin/fed/consti/1960-1969/constituicao-1967-24-janeiro-1967-365194-publicacaooriginal-1-pl.html), art. 168 | Ensino obrigatório dos 7 aos 14 anos, gratuito nos estabelecimentos primários oficiais |
| [Lei 5.692/1971](https://www2.camara.leg.br/legin/fed/lei/1970-1979/lei-5692-11-agosto-1971-357752-publicacaooriginal-1-pl.html), arts. 18 e 20 | 1º grau de oito anos, obrigatório dos 7 aos 14 anos |
| [Lei 11.274/2006](https://www2.camara.leg.br/legin/fed/lei/2006/lei-11274-6-fevereiro-2006-540875-publicacaooriginal-42341-pl.html), art. 3º | Ensino fundamental de nove anos, a partir dos 6 anos de idade |

**Como é calculado.** Quem nasceu até 1956 já tinha completado 14 anos em 1970 e não foi alcançado pelos oito anos obrigatórios. Para essas pessoas, bastam 4 anos de estudo (5 em 2022, na escala de nove anos). Para as demais, continuam 8 (9 em 2022). Na prática, muda a idade a partir da qual vale o mínimo menor:

| | 1970 | 1980 | 1991 | 2000 | 2010 | 2022 |
|---|---|---|---|---|---|---|
| Idade, regra do índice | 60 | 60 | 60 | 60 | 60 | 60 |
| Idade, regra da época | 20 (todos os adultos) | 24 | 35 | 44 | 54 | 66 |
| Privação, regra do índice (%) | 83,0 | 69,2 | 54,6 | 43,6 | 29,5 | 17,5 |
| Privação, regra da época (%) | 57,5 | 44,1 | 40,8 | 37,4 | 28,2 | 19,0 |
| **H, regra do índice (%)** | **83,8** | **64,6** | **59,9** | **46,6** | **29,7** | **20,0** |
| H, regra da época (%) | 81,4 | 61,5 | 57,6 | 45,7 | 29,5 | 20,2 |

Como antes, há privação quando **nenhum** adulto de 20 anos ou mais atinge o próprio mínimo. A privação em escolaridade cairia muito em 1970, e a pobreza, 2,4 pontos: a trajetória não depende dessa régua. Tabela em `docs/dados/escolaridade.csv`.

---

## 7. Amostra, estratos e pesos

- **Amostra dos modelos:** até 250 domicílios por grupo de ano, UF, situação, sexo, raça-cor (menos em 1970) e arranjo, com sorteio repetível. O peso é corrigido para que os sorteados representem todo o grupo. O original fica em `peso_original`.
- **Estrato:** área de ponderação em 2000, 2010 e 2022. Em 1970, 1980 e 1991, que não a trazem, usa-se município × urbano ou rural, como aproximação.
- **Regiões imediatas:** 510, com o mesmo recorte em todos os anos. Cada município fica na região em que está hoje, pela tabela do IBGE. Ver abaixo.
- **Regiões metropolitanas:** as nove criadas pelas Leis Complementares [14/1973](https://www.planalto.gov.br/ccivil_03/leis/lcp/lcp14.htm) e [20/1974](https://www.planalto.gov.br/ccivil_03/leis/lcp/lcp20.htm): São Paulo, Rio de Janeiro, Belo Horizonte, Porto Alegre, Curitiba, Recife, Salvador, Fortaleza e Belém. Os resultados saem para cada uma e para o agregado. Ver abaixo.
- **PSU:** não há. O sorteio do Censo é feito dentro do setor censitário, que não é divulgado nestas bases.

**Como cada município entra em uma região imediata.** As regiões imediatas foram criadas pelo IBGE em 2017 (IBGE, 2017), e os Censos anteriores não as trazem. O município é ligado à região atual pelo código do IBGE, que acompanha a sede mesmo quando o território muda.

- **Por que não pelo mapa.** Até 31/12/2026, valia a região em que caía um ponto no interior do município. Isso erra nos municípios muito extensos que depois se dividiram. O ponto de Boa Vista em 1991 caía na região de Pacaraima: a da capital aparecia com 93,6% de pobres, e o valor, com a mesma renda, era 72,4% (hoje, 70,5%, com o mês da renda corrigido).
- **Qual acerta mais.** Nos municípios de 1980 em que os dois métodos divergem, 70% dos domicílios do território antigo estavam, em 2000, na região escolhida pela sede, e 24% na escolhida pelo ponto. Em todos os municípios, são 98,5% e 97,7%.
- **Limite.** Quando um município antigo se dividiu entre regiões, todos os seus moradores ficam na região da sede.
- **Regiões sem dado.** São 19 em 1970, 10 em 1980 e uma em 1991, quase todas porque os municípios que as formam ainda não existiam. As exceções são Juara (MT), em 1970, e Porto Grande (AP), em 1991, com menos de 100 domicílios na amostra.
- **1970.** O `censobr` já traz os municípios daquele ano com o código atual, mesmo em Mato Grosso do Sul, no Tocantins e na antiga Guanabara.

O ponto no mapa só vale para códigos que não existem mais.

**Por que só nove regiões metropolitanas.** Hoje, os estados é que criam as RMs, e o país tem mais de 80, muitas sem dinâmica metropolitana. As nove têm base legal anterior a 1980 e estão entre as 15 metrópoles que o IBGE identifica pela influência sobre outras cidades.

**Composição.** Vale a lista de 2022 (211 municípios) em todos os anos. A leitura é: como evoluiu a pobreza no território que hoje forma cada metrópole. A lista está em `config/municipio_rm.csv` e não muda sozinha se uma lei estadual mudar.

- Os municípios que não existiam em 1980 saíram de outros que já estão na lista, o que foi conferido sobrepondo os mapas de 1980 e 2020.
- Em Porto Alegre, 17 municípios se separaram e ficaram fora da RM. Por isso, a área de 1980 é 24% maior que a atual. Mantê-los em todos os anos mudaria o H em no máximo 0,2 ponto.
- Com o território original das leis, o H das nove juntas seria até 1,1 ponto menor. A maior diferença é a de Porto Alegre em 1970 (4,0 pontos).

| H (%), nove RMs | 1970 | 1980 | 1991 | 2000 | 2010 | 2022 |
|---|---|---|---|---|---|---|
| **Lista de 2022** | 63,6 | 41,4 | 40,8 | 31,2 | 19,9 | 15,4 |
| Território das leis | 62,5 | 40,4 | 39,9 | 30,3 | 19,3 | 15,0 |

Resultados em `docs/dados/medidas.csv` e comparação dos recortes em `output/00_revisao/rms_recortes.csv`.

**Território em 1970 e 1980.** Nas tabelas por UF e por região, vale o território atual. Os 52 municípios de então que hoje formam o Tocantins, criado em 1988, saem de Goiás e do Centro-Oeste e entram no Norte. Fernando de Noronha entra em Pernambuco.

### Faixas de pobreza

| Faixa | Score |
|---|---|
| Não pobre | Menos de 15% |
| Vulnerável | De 15% a menos de 25% |
| Pobre | De 25% a menos de 50% |
| Extremamente pobre | 50% ou mais |

A tese usava os limites 20%, 33% e 50%, com corte de 1/3 ([Maria, 2018](https://doi.org/10.47749/T/UNICAMP.2018.1043475), p. 64). Como o score anda em passos de 1/27, entre 20% e 25% só cabe um valor. Com o limite em 15%, cabem dois. Em 2022, 20% dos domicílios entre 15% e 20% estavam abaixo da linha de renda, contra 0,6% dos que têm menos de 15%. As faixas da tese continuam em `faixas.csv`, como sensibilidade.

### Tabelas de resultados

`docs/dados` guarda os resultados que alimentam as figuras e a página do projeto. São só agregados, inclusive os de 2022, e nenhum grupo tem menos de 100 domicílios na amostra. O menor nível de desagregação dos resultados é a região imediata.

| Arquivo | Conteúdo |
|---|---|
| `medidas.csv` | H, A e MPI do Brasil, regiões, UFs, nove RMs, situação, sexo, raça-cor e arranjo |
| `dimensoes.csv`, `indicadores.csv` | Privação média e contribuição ao MPI |
| `score.csv` | Distribuição do score |
| `faixas.csv` | Tamanho e perfil de cada faixa |
| `limites.csv` | H, A e MPI de 1970 com todos privados de proteção social, e de 2022 no cenário pessimista |
| `escolaridade.csv` | Privação e H com o mínimo de estudo da lei de cada época |
| `deflator.csv` | Renda, H e MPI com a correção de preços sugerida pelo Ipea |
| `renda_censos.csv` | % de pessoas pobres pela renda, com a linha do Atlas |
| `cortes.csv` | Sensibilidade ao corte k |
| `decomposicao.csv` | Variação do MPI entre censos, dividida nos efeitos de H e de A (Shapley; ver Shorrocks, 2013) |
| `regioes_imediatas.csv` | H, A e MPI das 510 regiões imediatas |

A página (`docs/index.html`) lê dois arquivos gerados por `R/processamento/05_pagina.R`: `docs/dados.js`, com essas mesmas tabelas, e `docs/mapas.js`, com os contornos simplificados das regiões imediatas e das UFs. A comparação com a PNAD usa a série publicada do MPI-PNAD, na edição de 23/12/2026 (`config/mpi_pnad.csv`).

As figuras em PNG saem das mesmas tabelas: `R/figuras/graficos.R` grava 28 figuras e 5 anexos em `output/figuras`, sem precisar dos microdados. As curvas de privação acumulada mostram que a pobreza caiu de cada Censo para o seguinte **em qualquer corte**, e não só no de 25%.

A versão `sem_energia_e_bens` retira esses dois indicadores de todos os anos. Serve para comparar com 2022, que não os mede.

**MPI medido e MPI ajustado.** A versão `dez_indicadores` usa só os dez indicadores presentes nos seis Censos: ficam fora energia, bens e proteção social. Pesos e corte não mudam, e por isso o ajustado é sempre menor. As aproximações da seção 3, como o "rústico" de 1970, continuam valendo.

| Brasil | 1970 | 1980 | 1991 | 2000 | 2010 | 2022 |
|---|---|---|---|---|---|---|
| MPI medido | 0,516 | 0,363 | 0,293 | 0,202 | 0,114 | 0,067 |
| MPI ajustado | 0,415 | 0,285 | 0,242 | 0,166 | 0,093 | 0,047 |

A queda de 1970 a 2022 é parecida: 87% no medido e 89% no ajustado.

O MPI ajustado não é o **MPI comparável** do painel. Os dois retiram indicadores sem mexer nos pesos nem no corte, mas respondem a perguntas diferentes:

| | MPI comparável | MPI ajustado |
|---|---|---|
| O que retira | Energia e bens, que 2022 não mede | Energia, bens e proteção social, que 2022 ou 1970 não medem |
| Indicadores | 11 (10 em 1970, sem proteção social) | 10, os mesmos em todos os Censos |
| Para que serve | Comparar regiões e tipos, sobretudo de 1980 a 2022 | Ver o país de 1970 a 2022 com uma só régua |
| Onde aparece | Mapas, tipos e convergência das regiões imediatas | Gráfico da página de resultados, só para o Brasil |
| Versão na tabela | `sem_energia_e_bens` | `dez_indicadores` |

Em 1970, os dois coincidem (0,415). Em 2022, o comparável é igual ao medido (0,067), e o ajustado é menor (0,047), porque também deixa de fora a proteção social.

**Pobreza de renda.** A página compara o H com quatro séries do Ipeadata, em `config/pobreza_renda.csv`, e com a POF. As linhas são diferentes, e por isso só as trajetórias são comparáveis. As séries contam pessoas; o MPI-Censo, domicílios.

| Série | Fonte | Linha |
|---|---|---|
| P0 | Censos de 1970, 1980 e 1991, no Atlas de 1998 | Meio salário mínimo de setembro de 1991, por pessoa da família |
| ADH_PMPOB | Censos de 1991, 2000 e 2010, no Atlas do Desenvolvimento Humano de 2013 | R$ 140 por pessoa do domicílio, a preços de agosto de 2010 |
| DISOC_PPY | PNAD, 1976 a 2014 | O dobro do custo de uma cesta de alimentos, por região |
| PNADS_PERCPOBRE830 | PNAD e PNAD Contínua, desde 1995 | US$ 8,30 por dia, em paridade de poder de compra de 2021 |

As linhas da P0 e da ADH_PMPOB são quase iguais em termos reais: a primeira equivale a R$ 139 de agosto de 2010. Nenhuma das duas chega a 2022. Para completar a série, aplicamos a linha de R$ 140 à renda usada no índice (`docs/dados/renda_censos.csv`):

| % de pessoas pobres pela renda | 1970 | 1980 | 1991 | 2000 | 2010 | 2022 |
|---|---|---|---|---|---|---|
| Atlas de 1998 (P0) | 67,9 | 39,5 | 45,5 | – | – | – |
| Atlas de 2013 (ADH_PMPOB) | – | – | 38,2 | 27,9 | 15,2 | – |
| Cálculo próprio, linha de R$ 140 | 67,4 | 36,3 | 44,9 | 30,1 | 17,6 | 11,3 |
| Cálculo próprio, com a correção de preços do Ipea | 61,6 | 30,4 | 40,9 | 30,1 | 17,6 | 11,3 |

**Por que 1991 tem dois valores.** O Atlas de 2013 refez a conta com outro método e não é comparável ao de 1998, que usa a renda da família, e não a do domicílio. O que mais pesa é o índice de preços. Com a nossa renda, a linha de R$ 140 dá 44,9% na correção do índice, perto do Atlas de 1998, e 40,9% na sugerida pelo Ipea. Se ela usar o INPC, como no texto original, no lugar do IPCA, a linha equivale a Cr$ 14.890 da época e dá 38,0%, quase o valor do Atlas de 2013 (`tests/11_sensibilidade.R`).

**POF.** A Pesquisa de Orçamentos Familiares, do IBGE, mede a renda com mais detalhe. Aplicamos aos microdados a mesma linha de R$ 140, a preços de agosto de 2010, só com a **renda em dinheiro** (`config/pobreza_renda_pof.csv`, por `R/coleta/04_pof.R`):

| POF | Preços de | Renda média por pessoa (R$) | Pobres pela renda (%) |
|---|---|---|---|
| 2002-2003 | Janeiro de 2003 | 390 | 27,2 |
| 2008-2009 | Janeiro de 2009 | 680 | 16,9 |
| 2017-2018 | Janeiro de 2018 | 1.434 | 10,9 |
| 2024-2025 | Maio de 2025 | 2.632 | 7,2 |

- **O que fica de fora:** o que não é dinheiro (aluguel estimado de quem mora em casa própria, doações e produção própria) e a variação patrimonial (venda de bens, herança, empréstimos, saque de FGTS e resgates). Com tudo isso, a pobreza seria bem menor: 17,3%, 10,0%, 5,0% e 1,0%.
- **Conferência:** em 2017-2018, a renda é igual à variável pronta do IBGE (`RENDA_MONET_PC`) em todas as famílias. Em 2008-2009, a do IBGE inclui a variação patrimonial e dá 16,3%. Nas outras duas edições, não há variável pronta: aplicamos a mesma regra.
- **Família:** a POF usa a unidade de consumo, que reúne quem divide as despesas, e não o domicílio.
- **2024-2025 é preliminar.** São os primeiros resultados, divulgados em 27/11/2026. O mês dos preços é suposto: é o da população da pesquisa, que coincidiu com o dos preços nas duas edições anteriores. Com janeiro de 2025, a pobreza seria de 6,9%.

### Modelos

`R/modelagem/01_regressoes.R` responde a duas perguntas, em cada Censo. As tabelas estão em `docs/dados/modelos_efeitos.csv` e `modelos_diferencas.csv`.

**Quem é mais pobre, com as demais características iguais?** Uma regressão logística (ser pobre) e uma fracionária (parte das privações; Papke; Wooldridge, 1996) usam região, situação, sexo e raça-cor do responsável e arranjo. O resultado é o efeito médio: quanto mudaria a % de domicílios pobres se todos passassem da referência para a categoria, com o resto como é. As referências são Sudeste, urbano, homem, branca e casal sem filhos.

**De onde vem a diferença entre dois grupos?** A decomposição de Oaxaca-Blinder (Oaxaca, 1973; Blinder, 1973) separa a diferença na % de domicílios pobres em duas partes: a das características (os grupos vivem em regiões ou arranjos diferentes, por exemplo) e a que permanece entre domicílios parecidos. A segunda parte não mede, sozinha, discriminação: ela reúne tudo o que não foi observado. São cinco comparações: negros e brancos; rural e urbano; responsável mulher e homem; monoparental e casal com filhos; e casal com filhos e sem filhos. A mesma conta para a parte das privações está na tabela, na coluna `modelo`.

- **A renda não entra.** Ela faz parte do índice e pesa mais que qualquer outro indicador. Em 2022, eram pobres 81% dos domicílios abaixo da linha e 3% dos demais. Com a renda no modelo, a desvantagem que passa por ela sumiria: famílias monoparentais apareceriam como *menos* pobres.
- **O Censo inteiro é usado**, e não a amostra. Como todas as variáveis são categorias, somar os domicílios de cada combinação dá os mesmos coeficientes e erros-padrão.
- **1970 não tem raça-cor.** Os modelos daquele ano não a consideram, e a comparação entre negros e brancos começa em 1980.
- **Os erros-padrão** são agrupados por região imediata. Domicílios com raça-cor não declarada ficam de fora (até 0,5%).
- **A idade do responsável** não entra. Incluí-la, em faixas de dez anos, mudaria os efeitos de 2022 em até 2,3 pontos (casal com filhos passaria de 10,2 para 7,9), sem inverter nenhuma conclusão.

### Painel

`docs/painel` lê `painel_dados.js`, gerado por `R/processamento/06_painel.R`. As abas Comparar e Regiões repetem as tabelas de `docs/dados`. A aba Explorar cruza local, área e **uma** característica por vez, para sete cortes.

- **Mínimo de 200 domicílios na amostra.** Com 200 a 400, a margem de erro típica do H é de 7 pontos; com 400 a 1.000, de 4. Recortes menores não aparecem.
- **Sigilo de 2022.** Quando só um recorte de um grupo está oculto, ele poderia ser achado subtraindo os demais do total. Nesses casos, o menor dos outros também é oculto, e a conferência se repete até não sobrar nenhum. São 199 recortes a mais.
- **O arquivo só traz o que aparece.** Os recortes ocultos são retirados antes da gravação, e o número de domicílios é arredondado para a centena.
- **Uma característica por vez.** Com quatro ao mesmo tempo, a mesma proteção esconderia quase metade dos recortes de 2022. Com uma, aparecem 89%.
- **Fora do painel:** renda e escolaridade, que fazem parte do índice, e filtros por região imediata, em que os grupos ficariam pequenos demais.

### Regiões imediatas no tempo e no espaço

`R/modelagem/02_regioes.R` usa o MPI **sem energia e bens em todos os anos**. O Censo de 2022 não mede os dois, e eles pesavam mais nas regiões pobres: comparar com o índice completo criaria uma aproximação falsa. No painel, ele se chama **MPI comparável**. Em 1970, falta também a proteção social, que fica sem somar pontos.

| Brasil | 1970 | 1980 | 1991 | 2000 | 2010 | 2022 |
|---|---|---|---|---|---|---|
| MPI completo | 0,516 | 0,363 | 0,293 | 0,202 | 0,114 | 0,067 |
| MPI comparável | 0,415 | 0,298 | 0,255 | 0,182 | 0,109 | 0,067 |

A ordem das regiões quase não muda entre os dois (correlação de 0,997 ou mais em todos os anos).

**Convergência.** Mede se as regiões que começaram mais pobres reduziram a pobreza em proporção maior. Valores negativos indicam aproximação. São três modelos: o simples; o que compara só regiões do mesmo estado; e o que considera que regiões vizinhas têm trajetórias parecidas (SEM, estimado por máxima verossimilhança). O simples deixa muita semelhança entre vizinhas sem explicar (índice de Moran dos resíduos de até 0,75), e por isso não deve ser lido sozinho. Nos anos 1970, as regiões se afastaram nos três modelos. O tamanho desse afastamento pede cautela: em 1970 o índice é aproximado, e a falta da proteção social pesa mais nas regiões pobres.

**Quanto as regiões mais pobres avançaram?** Para quem não usa o teste de convergência, o painel acompanha dois grupos fixos: as 20% de regiões mais pobres e as 20% menos pobres em 1980. Cada região conta igual na média. Os valores estão em `desigualdade_regional.csv`.

| MPI comparável médio | 1970 | 1980 | 1991 | 2000 | 2010 | 2022 |
|---|---|---|---|---|---|---|
| 20% mais pobres em 1980 | 0,567 | 0,548 | 0,492 | 0,388 | 0,273 | 0,174 |
| 20% menos pobres em 1980 | 0,373 | 0,220 | 0,184 | 0,109 | 0,052 | 0,029 |

De 1980 a 2022, a distância caiu de 0,328 para 0,145, mas a proporção subiu de 2,5 para 6,0 vezes: as mais pobres melhoraram, em ritmo mais lento. De 1970 a 1980, a distância tinha aumentado. Como os grupos foram formados pelo resultado de 1980, parte desse aumento vem da própria escolha.

**Tipos de região.** Sete tipos, definidos por uma regra fixa. Por isso, um tipo significa o mesmo em 1980 e em 2022, e a região muda de tipo quando a situação dela muda.

| Tipo | Domicílios pobres | Regiões em 1970 | Em 1980 | Em 2022 |
|---|---|---|---|---|
| Extrema | 80% ou mais, e um terço ou mais com paredes ou cobertura precárias | 225 | 118 | 0 |
| Crítica | 80% ou mais, com moradia melhor | 216 | 159 | 0 |
| Severa | 60% a menos de 80% | 46 | 143 | 17 |
| Acentuada | 45% a menos de 60% | 5 | 52 | 69 |
| Intermediária | 30% a menos de 45% | 0 | 26 | 111 |
| Atenuada | 15% a menos de 30% | 0 | 2 | 99 |
| Residual | Menos de 15% | 0 | 0 | 214 |

Parte da queda do tipo Extrema entre 1970 e 1980 vem da medida: o material da moradia de 1970 é aproximado por um critério mais amplo.

Antes, os tipos vinham de um agrupamento por semelhança (k-means, com 11 indicadores). A regra foi preferida porque qualquer pessoa consegue conferir em que tipo a região está. O agrupamento já separava as regiões quase só pelo nível de pobreza e pela moradia, que são os dois números da regra.

**Concentração (LISA; Anselin, 1995).** Compara a média das vizinhas de cada região com a de vizinhas sorteadas ao acaso, em 9.999 sorteios. Como são 510 testes por ano, os valores-p são corrigidos (Benjamini; Hochberg, 1995), para que até 5% das concentrações apontadas sejam falsas. A força, usada no degradê do mapa, é a distância do acaso em desvios-padrão. Ela tem correlação próxima de 1 com o Gi* de Getis e Ord (Ord; Getis, 1995), que por isso não é calculado à parte.

**Componentes principais.** `R/modelagem/03_componentes.R` usa todos os domicílios e os 11 indicadores medidos de 1980 a 2022 (10 em 1970, sem proteção social). O primeiro componente resumia 31% da variação em 1980 e resume 19% em 2022: as privações andam menos juntas que antes.

---

## 8. Testes

| Arquivo | O que comprova |
|---|---|
| `tests/01_regras.R` | Regras refeitas de forma independente em 2% dos domicílios; código desconhecido ou coluna ausente interrompe |
| `tests/02_sensibilidade_bens.R` | Efeito do número de bens exigido, de 1970 a 2010, e da falta do telefone em 1970 |
| `tests/03_lacunas_2022.R` | 2010 calculado com as lacunas de 2022, para separar a queda real da mudança do questionário |
| `tests/04_regioes_metropolitanas.R` | Composição das nove RMs, resultado refeito a partir dos municípios e sensibilidade ao recorte |
| `tests/05_territorio.R` | As tabelas de regiões, RMs, PNAD, preços e pobreza de renda em `config` podem ser refeitas por `R/coleta/02_territorio.R` e `03_series.R` e saem iguais |
| `tests/06_resultados.R` | Tabelas de `docs/dados` iguais aos índices, coerentes entre si e só com agregados |
| `tests/07_pagina.R` | A página e o README repetem as tabelas, o mapa está completo e `docs` não traz dado por domicílio nem por município |
| `tests/08_modelos.R` | Regressões e decomposição iguais às calculadas domicílio a domicílio e por outro caminho |
| `tests/09_regioes.R` | Convergência, tipos de região, concentração e componentes refeitos por outro caminho |
| `tests/10_painel.R` | Recortes do painel iguais aos refeitos direto do índice; nenhum recorte pequeno aparece nem se descobre por subtração |
| `tests/11_sensibilidade.R` | Limites, cenário pessimista, escolaridade da época e correção de preços do Ipea refeitos por outro caminho; renda de 1970 e de 1991 comparada com a do Ipea e a do Atlas |
| `tests/12_pof.R` | Renda em dinheiro da POF igual à do IBGE em 2017-2018, e tabela refeita dos microdados |

**Comparação com a versão anterior.** Na revisão de 30/12/2026, o cálculo novo foi rodado com as regras antigas e repetiu o índice anterior em todos os domicílios dos quatro censos. Depois, cada regra foi trocada, uma a uma. O efeito de cada troca está em `output/00_revisao/efeito_das_mudancas.csv`. Os testes que fizeram isso dependiam de arquivos da versão anterior e foram retirados; continuam no histórico do repositório.

---

## 9. Dados, versões e validação

Os microdados de 1970 a 2010 vêm do IBGE, pelo pacote `censobr`, do Ipea. Todos os arquivos são da **versão 1.0.0** do pacote e dos dados, publicada em 16/09/2026 e **baixada em 30/12/2026** (1970, em 01/01/2027). Outras versões podem funcionar, mas não foram testadas.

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
2. Ponha o zip do **CSV**, sem descompactar nem renomear, em `D:/Dados_Controlados/IBGE_Censo2022`. O zip do TXT não serve: o código procura o arquivo `microdados_censo_amostra_2022_csv_*.zip`. Para usar outra pasta, defina a variável de ambiente `MPI_CENSO_2022`.
3. Rode `R/rodar_pipeline.R`.

Quem já importou o arquivo com `censobr::import_microdata22()` pode deixar a pasta vazia: o código lê o que está no cache do pacote.

Sem essa pasta, o projeto roda normalmente de 1970 a 2010.

| Fica só na pasta controlada | Vai para o projeto |
|---|---|
| Os arquivos do IBGE | O código |
| As colunas extraídas (`dom_2022`, `pes_2022`) | Totais do Brasil e das UFs |
| O índice por domicílio (`mpi_2022`) | Médias por região imediata e metropolitana (mínimo de 100 domicílios na amostra) |
| A amostra dos modelos (`mpi_amostra_2022`) | |

O código recusa uma pasta que esteja dentro do projeto, que o Windows registre como de nuvem ou que tenha o nome de um serviço conhecido (OneDrive, Google Drive, Dropbox, iCloud, Box, MEGA e outros). O `.gitignore` bloqueia os arquivos de 2022 pelo nome. **Nada disso detecta programas de backup em nuvem que copiam pastas comuns:** não inclua a pasta controlada neles.

---

## 10. Referências sugeridas

As obras citadas no texto e outras leituras para aprofundar os temas do projeto. A lista não é exaustiva.

**Censos Demográficos, território e harmonização**

- ARRETCHE, Marta (org.). **Paths of inequality in Brazil**: a half-century of changes. Cham: Springer, 2019. DOI: [10.1007/978-3-319-78184-6](https://doi.org/10.1007/978-3-319-78184-6). Desigualdades medidas com os Censos de 1960 a 2010. Edição brasileira: **Trajetórias das desigualdades** (São Paulo: Editora Unesp, 2015).
- CORSEUIL, Carlos Henrique; FOGUEL, Miguel N. **Uma sugestão de deflatores para rendas obtidas a partir de algumas pesquisas domiciliares do IBGE**. Rio de Janeiro: Ipea, 2002. (Texto para discussão, n. 897). Disponível em: [Ipeadata](http://www.ipeadata.gov.br/doc/Corseuil2002.pdf). Acesso em: 1 jan. 2027.
- EHRL, Philipp. Minimum comparable areas for the period 1872-2010: an aggregation of Brazilian municipalities. **Estudos Econômicos**, São Paulo, v. 47, n. 1, p. 215-229, 2017. DOI: [10.1590/0101-416147182phe](https://doi.org/10.1590/0101-416147182phe). Outra forma de comparar municípios que se dividiram.
- IBGE. **Divisão regional do Brasil em regiões geográficas imediatas e regiões geográficas intermediárias**: 2017. Rio de Janeiro: IBGE, 2017. Disponível em: [Biblioteca do IBGE](https://biblioteca.ibge.gov.br/visualizacao/livros/liv100600.pdf). Acesso em: 1 jan. 2027.
- IBGE. **Metodologia do Censo Demográfico 2010**. 2. ed. Rio de Janeiro: IBGE, 2016. (Relatórios metodológicos, v. 41). Disponível em: [Biblioteca do IBGE](https://biblioteca.ibge.gov.br/visualizacao/livros/liv95987.pdf). Acesso em: 1 jan. 2027.
- McCAA, Robert; ESTEVE, Albert; RUGGLES, Steven; SOBEK, Matt. La integración de los microdatos censales de América Latina: el proyecto IPUMS-América Latina. **Estudios Demográficos y Urbanos**, Ciudad de México, v. 20, n. 1, 2005. DOI: [10.24201/edu.v20i1.1229](https://doi.org/10.24201/edu.v20i1.1229).
- OLIVEIRA, Luiz Antônio Pinto de; SIMÕES, Celso Cardoso da Silva. O IBGE e as pesquisas populacionais. **Revista Brasileira de Estudos de População**, São Paulo, v. 22, n. 2, p. 291-302, 2005. DOI: [10.1590/S0102-30982005000200007](https://doi.org/10.1590/S0102-30982005000200007).
- PEREIRA, Rafael H. M.; BARBOSA, Rogério J. {censobr}: easy access to Brazilian population census data. **Dados**, Rio de Janeiro, v. 69, n. 1, 2026. DOI: [10.1590/dados.2026.69.1.006x](https://doi.org/10.1590/dados.2026.69.1.006x). O pacote usado aqui para baixar os Censos.

**Raça-cor nos Censos**

- MUNIZ, Jerônimo O. Preto no branco? Mensuração, relevância e concordância classificatória no país da incerteza racial. **Dados**, Rio de Janeiro, v. 55, n. 1, p. 251-282, 2012. DOI: [10.1590/S0011-52582012000100007](https://doi.org/10.1590/S0011-52582012000100007).
- OSORIO, Rafael Guerreiro. **O sistema classificatório de "cor ou raça" do IBGE**. Brasília: Ipea, 2003. (Texto para discussão, n. 996). Disponível em: [Repositório do Ipea](https://repositorio.ipea.gov.br/bitstream/11058/2958/1/TD_996.pdf). Acesso em: 1 jan. 2027.

**Medição da pobreza multidimensional**

- ALKIRE, Sabina; FOSTER, James. Counting and multidimensional poverty measurement. **Journal of Public Economics**, Amsterdam, v. 95, n. 7-8, p. 476-487, 2011. DOI: [10.1016/j.jpubeco.2010.11.006](https://doi.org/10.1016/j.jpubeco.2010.11.006).
- SANTOS, Maria Emma; VILLATORO, Pablo. A multidimensional poverty index for Latin America. **Review of Income and Wealth**, [S. l.], v. 64, n. 1, p. 52-82, 2018. DOI: [10.1111/roiw.12275](https://doi.org/10.1111/roiw.12275). Versão publicada em periódico do índice usado aqui.
- SANTOS, Maria Emma; VILLATORO, Pablo; MANCERO, Xavier; GERSTENFELD, Pascual. **A multidimensional poverty index for Latin America**. Oxford: OPHI, 2015. (OPHI working paper, n. 79). Disponível em: [OPHI](https://www.ophi.org.uk/sites/default/files/2024-01/OPHIWP079_0.pdf). Acesso em: 23 dez. 2026.

**Pobreza no Brasil**

- BARROS, Ricardo Paes de; CARVALHO, Mirela de; FRANCO, Samuel. **Pobreza multidimensional no Brasil**. Rio de Janeiro: Ipea, 2006. (Texto para discussão, n. 1227). Disponível em: [Repositório do Ipea](https://repositorio.ipea.gov.br/bitstream/11058/1688/1/TD_1227.pdf). Acesso em: 1 jan. 2027.
- KAGEYAMA, Angela; HOFFMANN, Rodolfo. Pobreza no Brasil: uma perspectiva multidimensional. **Economia e Sociedade**, Campinas, v. 15, n. 1, p. 79-112, jan./jun. 2006. Disponível em: [Instituto de Economia da Unicamp](https://www.eco.unicamp.br/images/arquivos/artigos/603/05-kageyama_hoffmann.pdf). Acesso em: 1 jan. 2027.
- MARIA, Pier Francesco De. **Diferenciais sociodemográficos e espaciais da pobreza no Estado de São Paulo (1991-2015)**. 2018. Tese (Doutorado em Demografia) – Universidade Estadual de Campinas, Campinas, 2018. DOI: [10.47749/T/UNICAMP.2018.1043475](https://doi.org/10.47749/T/UNICAMP.2018.1043475).
- ROCHA, Sonia. **Pobreza no Brasil**: afinal, de que se trata? Rio de Janeiro: FGV, 2003. Pobreza de renda desde 1970.

**Métodos usados**

- ANSELIN, Luc. Local indicators of spatial association: LISA. **Geographical Analysis**, [S. l.], v. 27, n. 2, p. 93-115, 1995. DOI: [10.1111/j.1538-4632.1995.tb00338.x](https://doi.org/10.1111/j.1538-4632.1995.tb00338.x).
- BARRO, Robert J.; SALA-I-MARTIN, Xavier. Convergence. **Journal of Political Economy**, Chicago, v. 100, n. 2, p. 223-251, 1992. DOI: [10.1086/261816](https://doi.org/10.1086/261816). Base do teste de convergência.
- BENJAMINI, Yoav; HOCHBERG, Yosef. Controlling the false discovery rate: a practical and powerful approach to multiple testing. **Journal of the Royal Statistical Society: Series B**, [S. l.], v. 57, n. 1, p. 289-300, 1995. DOI: [10.1111/j.2517-6161.1995.tb02031.x](https://doi.org/10.1111/j.2517-6161.1995.tb02031.x).
- BLINDER, Alan S. Wage discrimination: reduced form and structural estimates. **The Journal of Human Resources**, [S. l.], v. 8, n. 4, p. 436-455, 1973. DOI: [10.2307/144855](https://doi.org/10.2307/144855).
- OAXACA, Ronald. Male-female wage differentials in urban labor markets. **International Economic Review**, [S. l.], v. 14, n. 3, p. 693-709, 1973. DOI: [10.2307/2525981](https://doi.org/10.2307/2525981).
- ORD, J. Keith; GETIS, Arthur. Local spatial autocorrelation statistics: distributional issues and an application. **Geographical Analysis**, [S. l.], v. 27, n. 4, p. 286-306, 1995. DOI: [10.1111/j.1538-4632.1995.tb00912.x](https://doi.org/10.1111/j.1538-4632.1995.tb00912.x).
- PAPKE, Leslie E.; WOOLDRIDGE, Jeffrey M. Econometric methods for fractional response variables with an application to 401(k) plan participation rates. **Journal of Applied Econometrics**, [S. l.], v. 11, n. 6, p. 619-632, 1996. DOI: [10.1002/(SICI)1099-1255(199611)11:6<619::AID-JAE418>3.0.CO;2-1](https://doi.org/10.1002/%28SICI%291099-1255%28199611%2911:6%3C619::AID-JAE418%3E3.0.CO;2-1).
- SHORROCKS, Anthony F. Decomposition procedures for distributional analysis: a unified framework based on the Shapley value. **The Journal of Economic Inequality**, [S. l.], v. 11, n. 1, p. 99-126, 2013. DOI: [10.1007/s10888-011-9214-z](https://doi.org/10.1007/s10888-011-9214-z).

As leis citadas estão ligadas no próprio texto, nas seções 6 e 7.
