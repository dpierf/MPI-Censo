# ==============================================================================
# MPI-Censo: dicionário das variáveis de cada censo
#
# Traduz os códigos do IBGE para conceitos com o mesmo nome em todos os anos. Toda
# mudança de variável ou de código deve ser feita aqui, e só aqui.
#
#   colunas: o que baixar            codigos: valores aceitos (outro valor interrompe)
#   dom, pes: conceitos, em SQL, usados pelas regras de comum.R
#   ausentes: indicadores que o censo não permite medir      entrada: idade de entrada na escola, se não for 7
#
# Para incluir um censo: novo bloco abaixo, o ano em ANOS e o mês da renda em comum.R.
# ==============================================================================

dicionario <- function(ano) {
  switch(as.character(ano),
         '1970' = .dic_1970(), '1980' = .dic_1980(), '1991' = .dic_1991(), '2000' = .dic_2000(), '2010' = .dic_2010(), '2022' = .dic_2022(),
         stop('Censo sem dicionário: ', ano, call. = FALSE))
}

# 'estudo' = anos de estudo CONCLUÍDOS, no padrão de 8 séries (entrada aos 7 anos). Quem está
# na 3ª série tem 2. Pré-escola e alfabetização valem 0. NULL = não dá para saber.

# 'posicao' = papel no domicílio. 'externo' (pensionista, empregado doméstico e parente dele)
# não conta na renda por pessoa nem como companhia. O IBGE já o exclui da renda do domicílio.

# Mínimo de anos de estudo: 4 para quem tem 60 anos ou mais, 8 para os demais (em 2022, com nove anos: 5 e 9)
.estudo <- function(v) sprintf('CASE %1$s WHEN 20 THEN NULL WHEN 30 THEN 0 ELSE %1$s END', v)   # 20 = não determinado, 30 = alfabetização
.abaixo_do_minimo <- function(estudo, idade, idosos = 4, demais = 8) {
  sprintf('(%s) < CASE WHEN %s >= 60 THEN %d ELSE %d END', estudo, idade, as.integer(idosos), as.integer(demais))
}


# 1970 -------------------------------------------------------------------------
# V037 = última série concluída (2 = 1ª, 3 = 2ª, ...; 7 = admissão ou vestibular; 8 = artigo 99, o supletivo da
# época), V038 = grau dessa série, V039 = curso concluído. NULL só no supletivo ginasial, que não informa a série
.estudo_1970 <- "greatest(CASE
  WHEN V038 IS NULL OR V038 = 5 THEN 0 WHEN V038 = 2 AND V037 = 8 THEN NULL
  WHEN V038 = 1 THEN CASE WHEN V037 BETWEEN 1 AND 5 THEN V037 - 1 WHEN V037 IN (6, 7) THEN 4 ELSE 0 END      -- primário
  WHEN V038 = 2 THEN CASE WHEN V037 BETWEEN 2 AND 5 THEN 3 + V037 WHEN V037 IN (6, 7) THEN 8 ELSE 4 END      -- ginasial
  WHEN V038 = 3 THEN CASE WHEN V037 = 7 THEN 11 WHEN V037 BETWEEN 2 AND 5 THEN least(7 + V037, 11) ELSE 8 END -- colegial
  WHEN V038 = 4 THEN 11 END,                                                                                 -- superior
  CASE WHEN V039 BETWEEN 10 AND 29 THEN 4 WHEN V039 BETWEEN 30 AND 49 THEN 8 WHEN V039 BETWEEN 50 AND 69 THEN 11 WHEN V039 BETWEEN 70 AND 97 THEN 15 END)" |>
  gsub(pattern = ' *--[^\n]*', replacement = '')
.idade_1970 <- 'CASE WHEN V026 IN (3, 4) THEN V027 WHEN V026 IN (1, 2) THEN 0 END'      # V026: idade em anos (3, 4) ou em meses (1, 2)

.dic_1970 <- function() list(
  colunas = list(
    dom = c('id_household', 'V007', 'code_muni', 'weight_household', 'V004', 'V008', 'V009', 'V012', 'V013', 'V014', 'V016', 'V017', 'V018',
            'V019', 'V020', 'numb_residents', 'hh_income'),
    pes = c('id_household', 'V006', 'V023', 'V024', 'V025', 'V026', 'V027', 'V036', 'V037', 'V038', 'V039', 'V043', 'V046', 'V047')),
  codigos = list(
    dom = list(V007 = 0, V004 = 0:2, V008 = 0:2, V009 = 0:5, V012 = 0:5, V013 = 0:5, V014 = 0:2, V017 = 0:2, V018 = 0:2, V019 = 0:2),
    pes = list(V006 = 0:4, V023 = 0:1, V025 = 0:9, V026 = 0:4, V036 = 0:2, V037 = 0:9, V038 = 0:5, V043 = 0:7, V046 = 0:6, V047 = 0:5)),
  # Não pergunta sobre contribuição à previdência. Aposentado (V043 = 2) existe, mas só como situação principal
  ausentes = 'd52',
  dom = c(
    code_muni = 'code_muni', peso = 'weight_household', area = 'NULL::VARCHAR',   # sem área de ponderação
    urbano = "CASE WHEN V004 <= '1' THEN 1 ELSE 2 END", local = 'V004',
    precario = "V008 <> '0'",                                         # sem paredes nem cobertura: domicílio rústico ou improvisado
    pessoas_comodo = 'numb_residents / nullif(V020, 0)',
    posse_segura = "V009 IN ('1', '2', '3')",
    agua = "CASE WHEN V012 IN ('1', '2') THEN 1 WHEN V012 = '3' THEN 2 WHEN V012 = '4' THEN 3 ELSE 4 END",
    esgoto = "CASE V013 WHEN '1' THEN 1 WHEN '2' THEN 2 WHEN '3' THEN 3 ELSE 4 END",
    banheiro_exclusivo = 'true',                                      # não pergunta sobre uso compartilhado
    luz = "V014 = '1'",
    renda_domicilio = 'hh_income', moradores = 'numb_residents',      # já sem pensionistas e empregados domésticos, e sem visitantes
    geladeira = "V017 = '1'", locomocao = "V019 = '1'", telefone = 'false', televisao = "V018 = '1'"),   # não pergunta sobre telefone
  pes = c(
    # V025 é o papel na família. Quem é de família secundária (V006 = 3, 4) conta como outro morador
    posicao = "CASE WHEN V025 IN (7, 8) THEN 'externo' WHEN V006 IN (3, 4) THEN 'outro' WHEN V025 = 1 THEN 'responsavel'
               WHEN V025 = 2 THEN 'conjuge' WHEN V025 = 3 THEN 'filho' ELSE 'outro' END",
    idade = .idade_1970, sexo = 'V023 + 1', raca = 'NULL::INT',       # não pergunta cor ou raça
    frequenta = 'V036 = 1',
    estudo = .estudo_1970, baixa_escolaridade = .abaixo_do_minimo(.estudo_1970, .idade_1970),
    sem_trabalho = 'V043 IS NULL OR V043 <> 7 OR V047 IN (4, 5)', sem_remuneracao = 'V046 = 6',   # ocupação habitual
    protegido = 'NULL::BOOLEAN')
)


# 1980 -------------------------------------------------------------------------
.estudo_1980 <- "CASE
  WHEN V521 IN ('1', '3', '6') THEN .serie(V520) - 1          -- primário, 1º grau, supletivo de 1º grau
  WHEN V521 = '2' THEN 4 + .serie(V520) - 1                   -- ginasial
  WHEN V521 IN ('4', '5', '7') THEN 8 + .serie(V520) - 1      -- 2º grau, colegial, supletivo de 2º grau
  WHEN V521 = '8' THEN 11 + .serie(V520) - 1                  -- superior
  WHEN V522 IN ('1', '2') THEN 0
  WHEN V522 IN ('3', '5') THEN NULL                           -- supletivo de 1º grau sem série
  WHEN V522 IN ('4', '6') THEN 8 WHEN V522 = '7' THEN 11 WHEN V522 = '8' THEN 15
  -- Não frequenta: vale o que concluiu
  WHEN V524 IS NULL OR V524 IN ('0', '1') THEN 0
  WHEN V524 = '2' THEN least(coalesce(.serie(V523), 0), 4)
  WHEN V524 = '3' THEN least(4 + coalesce(.serie(V523), 0), 8)
  WHEN V524 = '4' THEN coalesce(.serie(V523), 0)
  WHEN V524 IN ('5', '6') THEN least(8 + coalesce(.serie(V523), 0), 11)
  WHEN V524 = '7' THEN least(11 + coalesce(.serie(V523), 0), 15)
  WHEN V524 = '8' THEN 15 END" |>
  gsub(pattern = '\\.serie\\((V52[03])\\)', replacement = "(CASE WHEN \\1 BETWEEN '1' AND '8' THEN \\1::int END)") |>
  gsub(pattern = ' *--[^\n]*', replacement = '')

.dic_1980 <- function() list(
  colunas = list(
    dom = c('V601', 'V201', 'code_muni_1980', 'V603', 'V198', 'V212', 'V209', 'V203', 'V205', 'V217', 'V206',
            'V207', 'V208', 'V218', 'V214', 'V219', 'V216', 'V220', 'V221'),
    pes = c('V601', 'V503', 'V606', 'V501', 'V509', 'V519', 'V520', 'V521', 'V522', 'V523', 'V524', 'V525',
            'V528', 'V529', 'V530', 'V533', 'V534', 'V610')),
  codigos = list(
    dom = list(V201 = c(1, 3), V198 = c(1, 3, 5, 7), V217 = c(2, 4, 8, 9),
               V203 = c(0, 2, 4, 6:9), V205 = c(0:7, 9), V206 = c(0, 1, 3, 5, 6, 7, 9), V207 = c(0, 2, 4, 6, 8, 9),
               V208 = c(1, 3, 8, 9), V209 = c(0, 1, 3, 5, 6, 7, 9), V214 = c(1, 3, 5, 8, 9), V216 = c(1, 8, 9),
               V219 = c(1, 8, 9), V220 = c(1, 3, 5, 8, 9), V221 = c(1, 3, 8, 9)),
    pes = list(V501 = c(1, 3), V503 = 0:9, V528 = c(1, 3, 5, 9), V529 = 0:9, V533 = 0:9, V534 = c(2, 4, 6, 8, 9))),
  dom = c(
    code_muni = 'code_muni', peso = 'V603', area = 'NULL::VARCHAR',   # sem área de ponderação
    urbano = "CASE WHEN V198 <= '3' THEN 1 ELSE 2 END", local = 'V198',
    # Paredes ou cobertura
    precario = "V203 NOT IN ('2', '4') OR V203 IS NULL OR V205 NOT IN ('1', '2', '3', '4', '5') OR V205 IS NULL",
    pessoas_comodo = 'V001 / nullif(V212, 0)',
    posse_segura = "V209 IN ('1', '3', '5')",
    agua = "CASE WHEN V206 IN ('1', '6') THEN 1 WHEN V206 = '3' THEN 2 WHEN V206 = '7' THEN 3 ELSE 4 END",
    esgoto = "CASE V207 WHEN '2' THEN 1 WHEN '4' THEN 2 WHEN '6' THEN 3 ELSE 4 END",
    banheiro_exclusivo = "V208 = '1'",
    luz = "V217 <= '4'",
    renda_domicilio = 'V002M', moradores = 'V001',                    # calculados em coleta/01_censo.R
    geladeira = "V219 = '1'", locomocao = "V221 IN ('1', '3')", telefone = "V216 = '1'",
    televisao = "V220 IN ('1', '3', '5')"),
  pes = c(
    posicao = "CASE WHEN V503 IN ('0', '1') THEN 'responsavel' WHEN V503 = '2' THEN 'conjuge'
               WHEN V503 = '3' THEN 'filho' WHEN V503 IN ('7', '8', '9') THEN 'externo' ELSE 'outro' END",
    idade = 'nullif(V606, 999)',                                      # 999 = ignorada
    sexo = "CASE V501 WHEN '1' THEN 1 WHEN '3' THEN 2 END",
    raca = "CASE V509 WHEN '2' THEN 1 WHEN '4' THEN 2 WHEN '6' THEN 3 WHEN '8' THEN 4 END",
    frequenta = "coalesce(V520 NOT IN ('0', '9'), false) OR coalesce(V521 NOT IN ('0', '9'), false)
                 OR coalesce(V522 NOT IN ('0', '9'), false)",
    estudo = .estudo_1980, baixa_escolaridade = .abaixo_do_minimo(.estudo_1980, 'V606'),
    sem_trabalho = "V528 NOT IN ('1', '5')", sem_remuneracao = "V533 = '0'",   # últimos 12 meses
    # V610 = renda de aposentadoria ou pensão: alcança também quem se aposentou e trabalha
    protegido = "coalesce(V534 IN ('2', '4', '6'), false) OR coalesce(V529 = '3', false) OR coalesce(V610 > 0 AND V610 < 9999999, false)")
)


# 1991 -------------------------------------------------------------------------
.dic_1991 <- function() list(
  colunas = list(
    dom = c('V0102', 'V0201', 'code_muni', 'V7300', 'V1061', 'V0211', 'V2111', 'V0208', 'V0203', 'V0204', 'V0205',
            'V0206', 'V0207', 'V0213', 'V0214', 'V0221', 'V0220', 'V0226', 'V0222', 'V0217', 'V0218', 'V0219',
            'V0223', 'V0224', 'V0111', 'V0112', 'V2012'),
    pes = c('V0102', 'V0302', 'V3072', 'V0301', 'V0309', 'V0323', 'V0324', 'V0325', 'V0326', 'V0327', 'V0328',
            'V3241', 'V0345', 'V0349', 'V0350', 'V0353', 'V0359', 'V0347')),
  codigos = list(
    dom = list(V0201 = 1:2, V1061 = 1:8, V0203 = 1:6, V0204 = 1:8, V0208 = 1:6, V0218 = 0:3, V0219 = 0:2, V0221 = 1:4, V0223 = 0:1,
               V0205 = 1:6, V0206 = 0:7, V0207 = 0:2, V0217 = 0:2, V0222 = 0:2, V0224 = 0:3, V0226 = 0:1),
    pes = list(V0301 = 1:2, V0302 = c(1:16, 20), V0345 = 1:3, V0349 = 1:11, V0353 = 1:3, V0359 = 0:3)),
  dom = c(
    code_muni = 'code_muni', peso = 'V7300', area = 'NULL::VARCHAR',  # sem área de ponderação
    urbano = "CASE WHEN V1061 <= '3' THEN 1 ELSE 2 END", local = 'V1061',
    precario = "V0203 > '2' OR V0203 IS NULL OR V0204 > '5' OR V0204 IS NULL",
    pessoas_comodo = '(V0111 + V0112) / nullif(V0211, 0)',
    posse_segura = "V0208 <= '3'",
    agua = "CASE WHEN V0205 IN ('1', '4') THEN 1 WHEN V0205 = '2' THEN 2 WHEN V0205 = '5' THEN 3 ELSE 4 END",
    esgoto = "CASE WHEN V0206 = '1' THEN 1 WHEN V0206 IN ('2', '3') THEN 2 WHEN V0206 = '4' THEN 3 ELSE 4 END",
    banheiro_exclusivo = "V0207 = '1'",
    luz = "V0221 <= '2'",
    # Sem declaração: 9999999999 ou, em versões recentes do censobr, 999999999
    renda_domicilio = 'CASE WHEN V2012 < 999999998 THEN V2012 END', moradores = 'V0111 + V0112',
    geladeira = "V0222 IN ('1', '2')", locomocao = "V0218 > '0' OR V0219 > '0'", telefone = "V0217 IN ('1', '2')",
    televisao = "V0223 = '1' OR V0224 IN ('1', '2', '3')"),
  pes = c(
    posicao = "CASE WHEN V0302 = 1 THEN 'responsavel' WHEN V0302 = 2 THEN 'conjuge'
               WHEN V0302 IN (3, 4) THEN 'filho' WHEN V0302 IN (14, 15, 16) THEN 'externo' ELSE 'outro' END",   # 4 = enteado
    idade = 'V3072', sexo = 'V0301', raca = 'nullif(V0309, 9)',
    frequenta = 'coalesce(V0324, 0) <> 0 OR coalesce(V0325, 0) <> 0 OR coalesce(V0326, 0) <> 0',
    estudo = .estudo('V3241'), baixa_escolaridade = .abaixo_do_minimo(.estudo('V3241'), 'V3072'),
    sem_trabalho = 'V0345 NOT IN (1, 2)', sem_remuneracao = 'V0349 = 11',      # últimos 12 meses
    # Quem não trabalhou não responde à contribuição (V0353): vale a aposentadoria ou pensão
    protegido = 'CASE WHEN V0353 = 1 OR V0359 IN (1, 2, 3) THEN true WHEN V0353 = 2 OR V0359 IS NULL THEN NULL ELSE false END')
)


# 2000 -------------------------------------------------------------------------
.dic_2000 <- function() list(
  colunas = list(
    dom = c('V0300', 'V0201', 'code_muni', 'P001', 'AREAP', 'V1006', 'V1005', 'V0203', 'V7203', 'V0205', 'V0202',
            'V0221', 'V0207', 'V0208', 'V0209', 'V0210', 'V0211', 'V0212', 'V0213', 'V0214', 'V0215', 'V0217',
            'V0219', 'V0220', 'V0222', 'V7100', 'V7616'),
    pes = c('V0300', 'V0402', 'V4752', 'V0401', 'V0408', 'V0428', 'V0429', 'V0430', 'V0431', 'V0432', 'V0433',
            'V0434', 'V4300', 'V0439', 'V0440', 'V0447', 'V0448', 'V0450', 'V0456', 'V4573', 'V4593', 'V4603')),
  codigos = list(
    dom = list(V0201 = 1:2, V1006 = 1:2, V0205 = 1:6,
               V0202 = 1:3, V0207 = 1:3, V0208 = 1:3, V0211 = 1:6, V0213 = 1:2, V0215 = 1:2, V0217 = 1:2, V0219 = 1:2),
    pes = list(V0401 = 1:2, V0402 = 1:12, V0429 = 1:4, V0439 = 1:2, V0440 = 1:2, V0447 = 1:9, V0450 = 1:2, V0456 = 1:2)),
  dom = c(
    code_muni = 'code_muni', peso = 'P001', area = 'AREAP', urbano = 'V1006::int', local = 'V1005',
    # Sem material das paredes: usa-se domicílio improvisado ou cômodo
    precario = "coalesce(V0201 = '2', false) OR coalesce(V0202 = '3', false)",
    pessoas_comodo = 'V7203',
    posse_segura = "V0205 <= '3'",
    agua = "CASE WHEN V0207 = '1' THEN 1 WHEN V0207 = '2' AND V0208 = '1' THEN 2 WHEN V0207 = '2' THEN 3 ELSE 4 END",
    esgoto = "CASE V0211 WHEN '1' THEN 1 WHEN '2' THEN 2 WHEN '3' THEN 3 ELSE 4 END",
    banheiro_exclusivo = 'V0209 > 0',                                 # não pergunta sobre uso compartilhado
    luz = "V0213 = '1'",
    renda_domicilio = 'CASE WHEN V7616 < 999998 THEN V7616 END', moradores = 'V7100',
    geladeira = "V0215 = '1'", locomocao = 'V0222 > 0', telefone = "V0219 = '1'", televisao = 'V0221 > 0'),
  pes = c(
    posicao = "CASE WHEN V0402 = 1 THEN 'responsavel' WHEN V0402 = 2 THEN 'conjuge'
               WHEN V0402 = 3 THEN 'filho' WHEN V0402 IN (9, 10, 11) THEN 'externo' ELSE 'outro' END",
    idade = 'V4752', sexo = 'V0401', raca = 'nullif(V0408, 9)',
    frequenta = 'V0429 < 3',
    estudo = .estudo('V4300'), baixa_escolaridade = .abaixo_do_minimo(.estudo('V4300'), 'V4752'),
    sem_trabalho = 'V0439 <> 1 AND V0440 <> 1', sem_remuneracao = 'V0447 IN (7, 8, 9)',   # semana de referência
    # Contribuição, aposentadoria ou pensão. Bolsas e outras transferências não contam
    # A contribuição não é perguntada a quem tem carteira (V0447 = 1, 3), é militar ou
    # servidor (V0448 = 1): nesses vínculos ela é automática
    protegido = 'CASE WHEN V0447 IN (1, 3) OR V0448 = 1 OR V0450 = 1 OR V0456 = 1 OR V4573 > 0 THEN true
                 WHEN coalesce(V0450, V0456, V4573) IS NULL THEN NULL ELSE false END')
)


# 2010 -------------------------------------------------------------------------
.dic_2010 <- function() list(
  colunas = list(
    dom = c('V0300', 'V4001', 'code_muni', 'V0010', 'V0011', 'V1006', 'V1005', 'V0201', 'V0202', 'V0203', 'V6203',
            'V0205', 'V0206', 'V0207', 'V0208', 'V0209', 'V0210', 'V0211', 'V0214', 'V0215', 'V0216', 'V0217', 'V0218',
            'V0213', 'V0221', 'V0222', 'V0401', 'V6529'),
    pes = c('V0300', 'V0502', 'V6036', 'V0601', 'V0606', 'V0627', 'V0628', 'V0629', 'V0630', 'V0633', 'V0634', 'V6400',
            'V0641', 'V0642', 'V0648', 'V0650', 'V0656', 'V0657', 'V0658')),
  codigos = list(
    dom = list(V4001 = c(1, 5), V1006 = 1:2,
               V0201 = 1:6, V0202 = 1:9, V0205 = 0:9, V0207 = 1:6, V0208 = sprintf('%02d', 1:10), V0209 = 1:3,
               V0211 = 1:3, V0214 = 1:2, V0215 = 1:2, V0216 = 1:2, V0217 = 1:2, V0218 = 1:2, V0221 = 1:2, V0222 = 1:2),
    pes = list(V0601 = 1:2, V0502 = sprintf('%02d', 1:20), V0628 = 1:4, V0629 = sprintf('%02d', 1:12),
               V0630 = sprintf('%02d', 1:10), V0633 = sprintf('%02d', 1:14), V6400 = 1:5, V0641 = 1:2, V0642 = 1:2,
               V0648 = 1:7, V0650 = 1:3)),
  dom = c(
    code_muni = 'code_muni', peso = 'V0010', area = 'V0011', urbano = 'V1006::int', local = 'V1005',
    # Só paredes. Taipa revestida (4) não é precária: o Censo 2022 a reúne à alvenaria
    precario = "V0202 NOT IN ('1', '2', '3', '4') OR V0202 IS NULL",
    pessoas_comodo = 'V6203',
    posse_segura = "V0201 <= '3'",
    # Poço: na propriedade, fora dela ou na aldeia
    agua = "CASE WHEN V0208 = '01' THEN 1 WHEN V0208 IN ('02', '03', '09', '10') AND V0209 = '1' THEN 2
                 WHEN V0208 IN ('02', '03', '09', '10') THEN 3 ELSE 4 END",
    esgoto = "CASE V0207 WHEN '1' THEN 1 WHEN '2' THEN 2 WHEN '3' THEN 3 ELSE 4 END",
    banheiro_exclusivo = "V0205 > '0'",
    luz = "V0211 IN ('1', '2')",
    renda_domicilio = 'CASE WHEN V6529 < 9999998 THEN V6529 END', moradores = 'V0401',
    geladeira = "V0216 = '1'", locomocao = "V0222 = '1' OR V0221 = '1'", telefone = "V0218 = '1' OR V0217 = '1'",
    televisao = "V0214 = '1'"),
  pes = c(
    posicao = "CASE WHEN V0502 = '01' THEN 'responsavel' WHEN V0502 IN ('02', '03') THEN 'conjuge'
               WHEN V0502 IN ('04', '05', '06') THEN 'filho' WHEN V0502 IN ('17', '18', '19') THEN 'externo' ELSE 'outro' END",
    idade = 'V6036', sexo = 'V0601::int', raca = 'nullif(V0606::int, 9)',
    frequenta = "V0628 < '3'",
    # Não há anos de estudo em 2010: aqui, só o que basta para medir o atraso aos 6-17 anos.
    # V0630: 1 = 1º ano, 2 = 1ª série ou 2º ano, ... No ensino médio, 8 anos já afastam o atraso
    estudo = "CASE
      WHEN V0629 IN ('01', '02', '03', '04') THEN 0
      WHEN V0629 = '05' AND V0630 <> '10' THEN greatest(V0630::int - 2, 0)
      WHEN V0629 IN ('05', '06') THEN NULL
      WHEN V0629 IS NOT NULL THEN 8
      -- Não frequenta. O curso cobre várias séries: usa-se o meio da faixa
      WHEN V0633 IS NULL OR V0633 IN ('01', '02') THEN 0
      WHEN V0633 >= '09' OR V0634 = '1' AND V0633 IN ('04', '07', '08') THEN 8
      WHEN V0633 = '05' THEN 2 WHEN V0633 = '06' THEN 4 WHEN V0633 = '03' THEN CASE WHEN V0634 = '1' THEN 4 ELSE 2 END
      ELSE 6 END" |> gsub(pattern = ' *--[^\n]*', replacement = ''),
    # Sem anos de estudo em 2010. Idosos com 4 anos: antigo primário concluído (03), antigo
    # ginásio (04) ou 4ª série em diante (06+). Demais adultos: fundamental completo
    baixa_escolaridade = "CASE WHEN V6036 < 60 THEN coalesce(V6400 = '1', false)
                               WHEN V0633 IS NULL THEN coalesce(V6400 = '1', false)
                               ELSE V0633 IN ('01', '02', '05') OR (V0633 = '03' AND coalesce(V0634, '2') <> '1') END",
    sem_trabalho = "V0641 <> '1' AND V0642 <> '1'", sem_remuneracao = "V0648 = '7'",      # semana de referência
    # Contribuição, aposentadoria ou pensão. Bolsa Família e outras transferências não contam
    # Também aqui, não se pergunta a quem tem carteira, é militar ou servidor (V0648 = 1 a 3)
    protegido = "CASE WHEN V0648 IN ('1', '2', '3') OR V0650 < '3' OR V0656 = '1' THEN true
                 WHEN V0650 IS NULL AND coalesce(V0656, '9') = '9' THEN NULL ELSE false END")
)


# 2022, acesso controlado ------------------------------------------------------
# V0300 = UF e número de controle, criado em coleta/01_censo.R
.dic_2022 <- function() list(
  colunas = list(
    dom = c('D0020', 'D0080', 'D0090', 'D0100', 'D0111', 'D0130', 'D0140', 'D0150', 'D0190', 'D0210', 'D0220',
            'D0250', 'D0260', 'D0270', 'D0300', 'D0350'),
    pes = c('P0020', 'P0100', 'P0160', 'P0170', 'P0181', 'P0210', 'P0650', 'P0790', 'P0940', 'P0960', 'P1020', 'P1090', 'P1100')),
  codigos = list(
    dom = list(D0130 = c(1, 5), D0140 = 1:2, D0190 = 1:7, D0210 = 1:7, D0250 = c(1:7, 9), D0260 = 1:8, D0270 = 1:7, D0300 = 1:3),
    pes = list(P0160 = 1:2, P0170 = 1:20, P0210 = c(1:5, 9), P0650 = 1:3, P0940 = 0:1, P0960 = 0:1, P1020 = 1:10, P1090 = c(1, 2, 9))),
  # Não pergunta sobre energia. Dos bens, só máquina de lavar e internet, fora da lista comum
  ausentes = c('d23', 'd32'),
  entrada = 6,                                                        # fundamental de nove anos
  dom = c(
    code_muni = 'D0080', peso = 'D0111', area = 'D0090', urbano = 'D0140', local = 'D0140',
    precario = 'D0210 NOT IN (1, 2, 4) OR D0210 IS NULL',             # só paredes
    pessoas_comodo = 'D0150 / nullif(D0220, 0)',
    posse_segura = 'D0190 <= 3',
    # Poço profundo, poço raso ou nascente: canalizado se chega encanado dentro de casa
    agua = 'CASE WHEN D0260 = 1 THEN 1 WHEN D0260 IN (2, 3, 4) AND D0300 = 1 THEN 2 WHEN D0260 IN (2, 3, 4) THEN 3 ELSE 4 END',
    esgoto = 'CASE WHEN D0250 = 1 THEN 1 WHEN D0250 IN (2, 3) THEN 2 WHEN D0250 = 4 THEN 3 ELSE 4 END',
    banheiro_exclusivo = 'D0270 <= 4',
    renda_domicilio = 'D0350', moradores = 'D0150'),
  pes = c(
    posicao = "CASE WHEN P0170 = 1 THEN 'responsavel' WHEN P0170 IN (2, 3) THEN 'conjuge'
               WHEN P0170 IN (4, 5, 6) THEN 'filho' WHEN P0170 IN (17, 18, 19) THEN 'externo' ELSE 'outro' END",
    idade = 'P0181', sexo = 'P0160', raca = 'nullif(P0210, 9)',
    frequenta = 'P0650 = 1',
    estudo = 'P0790', baixa_escolaridade = .abaixo_do_minimo('P0790', 'P0181', 5, 9),   # anos concluídos, em nove séries
    sem_trabalho = 'P0960 = 0', sem_remuneracao = 'P1020 = 10',       # semana de referência
    # Aposentadoria e pensão vêm somadas a Bolsa Família, BPC e aluguel. Contam a partir de um salário
    # mínimo de 2022 (R$ 1.212), que é o piso da aposentadoria
    protegido = 'coalesce(P0940 = 1, false) OR coalesce(P1090 = 1 AND P1100 >= 1212, false)')
)
