# ==============================================================================
# Confere as regras em uma parte dos domicílios de cada censo
#
#   1. Refaz os indicadores em R, com os códigos digitados aqui a partir dos dicionários
#      do IBGE, sem consultar dicionario.R: se alguém errar um código lá, o teste acusa
#   2. Repete o cálculo com os códigos em texto ('01') no lugar de número (1), como vinham antes
#      da versão 1.0.0 do censobr
#      (2022 não passa por isso: o arquivo do IBGE é sempre convertido em número)
#   3. Confere que coluna ausente e código desconhecido interrompem a execução
#   Rscript tests/01_regras.R [ano]
# ==============================================================================

source('R/carregar.R', encoding = 'UTF-8')
anos <- as.numeric(commandArgs(TRUE)); if (length(anos) == 0) anos <- ANOS
FALHAS <- 0
testar <- function(nome, ok) { if (!isTRUE(ok)) FALHAS <<- FALHAS + 1; cat(if (isTRUE(ok)) '  ok     ' else '  FALHOU ', nome, '\n') }
erra   <- function(expr) inherits(try(expr, silent = TRUE), 'try-error')
em     <- function(x, codigos) !is.na(x) & x %in% codigos       # sem resposta = falso

originais <- c(PASTA_BRUTOS, PASTA_CONTROLADA)
con <- conectar()

for (a in anos) {
  cat('Censo', a, '\n')
  # A parte de 2022 também não sai da pasta controlada
  pasta <- file.path(if (a == 2022) originais[2] else tempdir(), paste0('parte_', a)); dir.create(pasta, showWarnings = FALSE)
  # Um em cada 50 domicílios. Em 1970 os números não são seguidos, e a conta é feita sobre o código embaralhado
  parte <- function(tipo) DBI::dbGetQuery(con, sprintf('SELECT * REPLACE (V0300::BIGINT AS V0300) FROM %s WHERE %s %% 50 = 7', .fonte(tipo, a), if (a == 1970) 'hash(V0300::BIGINT)' else 'V0300::BIGINT'))
  PASTA_BRUTOS <- originais[1]; PASTA_CONTROLADA <- originais[2]
  d <- parte('dom'); p <- parte('pes')
  gravar <- function(d, p) { arrow::write_parquet(d, file.path(pasta, basename(arquivo_bruto('dom', a)))); arrow::write_parquet(p, file.path(pasta, basename(arquivo_bruto('pes', a)))) }
  gravar(d, p); PASTA_BRUTOS <- PASTA_CONTROLADA <- pasta
  conferir_codigos(con, a)
  x <- DBI::dbGetQuery(con, paste(sql_indice(a), 'ORDER BY V0300'))

  # Tudo como número, para o gabarito e para o segundo cálculo
  numero <- function(t) { t[] <- lapply(t, function(v) if (is.character(v)) suppressWarnings(as.numeric(v)) else as.numeric(v)); t }
  dn <- numero(d); pn <- numero(p)
  D <- dn[match(x$V0300, dn$V0300), ]

  g <- switch(as.character(a),
    # Sem telefone, são três bens. Proteção social tem de sair vazia
    '1970' = with(D, { ur <- V004 <= 1; list(
      d11 = !em(V008, 0), d12 = is.na(V020) | V020 == 0 | numb_residents >= 3 * V020, d13 = !em(V009, 1:3), d23 = !em(V014, 1),
      d21 = !(em(V012, 1:2) | (!ur & em(V012, 3))), d22 = !em(V013, 1:2), bens = em(V017, 1) + em(V019, 1) + em(V018, 1)) }),
    '1980' = with(D, { ur <- V198 <= 3; list(
      d11 = !(em(V203, c(2, 4)) & em(V205, 1:5)), d13 = !em(V209, c(1, 3, 5)), d23 = !em(V217, 0:4),
      d21 = !(em(V206, c(1, 6)) | (!ur & em(V206, 3))), d22 = !(em(V207, c(2, 4)) & em(V208, 1)),
      bens = em(V219, 1) + em(V221, c(1, 3)) + em(V216, 1) + em(V220, c(1, 3, 5))) }),
    '1991' = with(D, { ur <- V1061 <= 3; list(
      d11 = !(em(V0203, 0:2) & em(V0204, 0:5)), d13 = !em(V0208, 0:3), d23 = !em(V0221, 0:2),
      d21 = !(em(V0205, c(1, 4)) | (!ur & em(V0205, 2))), d22 = !(em(V0206, 1:3) & em(V0207, 1)),
      bens = em(V0222, 1:2) + (em(V0218, 1:9) | em(V0219, 1:9)) + em(V0217, 1:2) + (em(V0223, 1) | em(V0224, 1:3))) }),
    '2000' = with(D, { ur <- V1006 == 1; list(
      d11 = em(V0201, 2) | em(V0202, 3), d13 = !em(V0205, 0:3), d23 = !em(V0213, 1),
      d21 = !(em(V0207, 1) | (!ur & em(V0207, 2) & em(V0208, 1))), d22 = !(em(V0211, 1:2) & em(V0209, 1:99)),
      bens = em(V0215, 1) + em(V0222, 1:99) + em(V0219, 1) + em(V0221, 1:99)) }),
    '2010' = with(D, { ur <- V1006 == 1; list(
      d11 = !em(V0202, 1:4), d13 = !em(V0201, 1:3), d23 = !em(V0211, 1:2),
      d21 = !(em(V0208, 1) | (!ur & em(V0208, c(2, 3, 9, 10)) & em(V0209, 1))), d22 = !(em(V0207, 1:2) & em(V0205, 1:9)),
      bens = em(V0216, 1) + (em(V0222, 1) | em(V0221, 1)) + (em(V0218, 1) | em(V0217, 1)) + em(V0214, 1)) }),
    # Sem pergunta sobre energia nem sobre os quatro bens: os dois indicadores têm de sair vazios
    '2022' = with(D, { ur <- D0140 == 1; nada <- rep(NA_integer_, length(D0140)); list(
      d11 = !em(D0210, c(1, 2, 4)), d12 = is.na(D0220) | D0220 == 0 | D0150 >= 3 * D0220, d13 = !em(D0190, 1:3), d23 = nada,
      d21 = !(em(D0260, 1) | (!ur & em(D0260, 2:4) & em(D0300, 1))), d22 = !(em(D0250, 1:3) & em(D0270, 1:4)), bens = nada) }))
  g$d32 <- g$bens <= 1

  # Moradores: anos de estudo concluídos, emprego, previdência e papel no domicílio
  s <- function(v) ifelse(em(v, 1:8), v, NA)
  m <- switch(as.character(a),
    '1970' = with(pn, {
      serie <- ifelse(em(V037, 2:5), V037 - 1, NA)                       # 2 = concluiu a 1ª série, ..., 5 = a 4ª
      e <- fcase(is.na(V038) | V038 == 5, 0, em(V038, 2) & em(V037, 8), NA_real_,
                 em(V038, 1), fcase(!is.na(serie), serie, em(V037, 6:7), 4, default = 0), em(V038, 2), fcase(!is.na(serie), 4 + serie, em(V037, 6:7), 8, default = 4),
                 em(V038, 3), fcase(em(V037, 7), 11, !is.na(serie), pmin(8 + serie, 11), default = 8), em(V038, 4), 11, default = NA_real_)
      curso <- fcase(em(V039, 10:29), 4, em(V039, 30:49), 8, em(V039, 50:69), 11, em(V039, 70:97), 15, default = NA_real_)
      secundaria <- em(V006, 3:4); externo <- em(V025, 7:8)
      data.table(id = V0300, idade = fcase(em(V026, 3:4), as.numeric(V027), em(V026, 1:2), 0, default = NA_real_), estudo = pmax(e, curso, na.rm = TRUE),
                 sem = !em(V043, 7) | em(V047, 4:5) | em(V046, 6), fora = !em(V036, 1), prot = FALSE, vale = TRUE,
                 conj = em(V025, 2) & !secundaria, filho = em(V025, 3) & !secundaria, outro = !externo & (secundaria | em(V025, c(0, 4:6, 9)))) }),
    '1980' = with(pn, {
      e <- rep(NA_real_, length(V606)); feito <- rep(FALSE, length(V606))
      por <- function(quem, valor) { q <- quem & !feito; e[q] <<- valor[q]; feito[q] <<- TRUE }
      zero <- rep(0, length(V606)); fim <- ifelse(is.na(s(V523)), 0, V523)
      por(em(V521, c(1, 3, 6)), s(V520) - 1); por(em(V521, 2), s(V520) + 3); por(em(V521, c(4, 5, 7)), s(V520) + 7); por(em(V521, 8), s(V520) + 10)
      por(em(V522, 1:2), zero); por(em(V522, c(3, 5)), zero * NA); por(em(V522, c(4, 6)), zero + 8); por(em(V522, 7), zero + 11); por(em(V522, 8), zero + 15)
      por(is.na(V524) | em(V524, 0:1), zero); por(em(V524, 2), pmin(fim, 4)); por(em(V524, 3), pmin(4 + fim, 8)); por(em(V524, 4), fim)
      por(em(V524, 5:6), pmin(8 + fim, 11)); por(em(V524, 7), pmin(11 + fim, 15)); por(em(V524, 8), zero + 15)
      data.table(id = V0300, idade = fifelse(V606 == 999, NA_real_, V606), estudo = e, sem = !em(V528, c(1, 5)) | em(V533, 0),
                 prot = em(V534, c(2, 4, 6)) | em(V529, 3) | (!is.na(V610) & V610 > 0 & V610 < 9999999), vale = TRUE,
                 conj = em(V503, 2), filho = em(V503, 3), outro = em(V503, 4:6)) }),
    '1991' = with(pn, data.table(id = V0300, idade = V3072, estudo = fcase(em(V3241, 0:17), V3241, em(V3241, 30), 0), sem = !em(V0345, 1:2) | em(V0349, 11),
                 prot = em(V0353, 1) | em(V0359, 1:3), vale = !em(V0353, 2) & !is.na(V0359),
                 conj = em(V0302, 2), filho = em(V0302, 3:4), outro = em(V0302, 5:13))),
    '2000' = with(pn, data.table(id = V0300, idade = V4752, estudo = fcase(em(V4300, 0:17), V4300, em(V4300, 30), 0), sem = !(em(V0439, 1) | em(V0440, 1)) | em(V0447, 7:9),
                 prot = em(V0447, c(1, 3)) | em(V0448, 1) | em(V0450, 1) | em(V0456, 1) | (!is.na(V4573) & V4573 > 0), vale = !(is.na(V0450) & is.na(V0456) & is.na(V4573)),
                 conj = em(V0402, 2), filho = em(V0402, 3), outro = em(V0402, 4:8))),
    '2010' = with(pn, data.table(id = V0300, idade = V6036,
                 estudo = fcase(em(V0629, 1:4), 0, em(V0629, 5) & em(V0630, 1:9), pmax(V0630 - 2, 0), em(V0629, 5:6), NA_real_, em(V0629, 7:12), 8,
                                is.na(V0633) | em(V0633, 1:2), 0, em(V0633, 9:14) | (em(V0633, c(4, 7, 8)) & em(V0634, 1)), 8,
                                em(V0633, 5), 2, em(V0633, 6), 4, em(V0633, 3) & em(V0634, 1), 4, em(V0633, 3), 2, em(V0633, c(4, 7, 8)), 6),
                 sem = !(em(V0641, 1) | em(V0642, 1)) | em(V0648, 7),
                 prot = em(V0648, 1:3) | em(V0650, 1:2) | em(V0656, 1), vale = !(is.na(V0650) & !em(V0656, 0:1)),
                 conj = em(V0502, 2:3), filho = em(V0502, 4:6), outro = em(V0502, 7:16),
                 baixa = ifelse(V6036 >= 60 & !is.na(V0633), em(V0633, c(1, 2, 5)) | (em(V0633, 3) & !em(V0634, 1)), em(V6400, 1)))),
    '2022' = with(pn, data.table(id = V0300, idade = P0181, estudo = P0790, sem = !em(P0960, 1) | em(P1020, 10), fora = !em(P0650, 1),
                 prot = em(P0940, 1) | (em(P1090, 1) & !is.na(P1100) & P1100 >= 1212), vale = TRUE,
                 conj = em(P0170, 2:3), filho = em(P0170, 4:6), outro = em(P0170, 7:16))))
  # Em 2022, entrada aos 6 anos e nove anos de fundamental: um ano a mais em cada mínimo
  nove <- as.integer(a == 2022)
  if (a != 2010) m[, baixa := is.na(estudo) | estudo < ifelse(idade >= 60, 4, 8) + nove]
  m[, atraso := idade %in% 6:17 & (is.na(estudo) | idade - 7 + nove - estudo > 2)]
  casa <- m[, .(d42 = any(atraso), d43 = any(idade >= 20, na.rm = TRUE) && all(baixa[which(idade >= 20)]), d51 = any(sem & idade %in% 15:65),
                d52 = any(vale | prot) && !any(prot),
                tipo = if (any(conj) || any(filho)) paste0(if (any(conj)) 'S' else 'N', if (any(filho)) 'S' else 'N') else if (any(outro)) 'OU' else 'NN'), by = id]
  casa <- casa[match(x$V0300, id)]
  for (i in c('d42', 'd43', 'd51', 'd52')) g[[i]] <- casa[[i]]
  if (a == 1970) g$d52 <- rep(NA_integer_, nrow(x))
  if (a %in% c(1970, 2022)) g$d41 <- m[, .(d41 = any(fora & idade %in% 6:17)), by = id][match(x$V0300, id), d41]
  testar(paste('domicílios:', nrow(x)), nrow(x) > 50000 && nrow(x) == nrow(d))
  for (i in setdiff(names(g), 'bens')) testar(i, identical(as.integer(g[[i]]), x[[i]]))
  # Renda por pessoa, sem pensionistas, empregados domésticos e parentes deles
  papel  <- switch(as.character(a), '1970' = em(pn$V025, 7:8), '1980' = em(pn$V503, 7:9), '1991' = em(pn$V0302, 14:16), '2000' = em(pn$V0402, 9:11), '2010' = em(pn$V0502, 17:19), '2022' = em(pn$P0170, 17:19))
  gente  <- data.table(id = pn$V0300, dentro = !papel)[, .(n = sum(dentro)), by = id]
  total  <- switch(as.character(a), '1970' = D$hh_income, '1980' = D$V002M, '1991' = ifelse(D$V2012 < 999999998, D$V2012, NA),
                   '2000' = ifelse(D$V7616 < 999998, D$V7616, NA), '2010' = ifelse(D$V6529 < 9999998, D$V6529, NA), '2022' = D$D0350)
  testar('renda por pessoa', isTRUE(all.equal(total / gente$n[match(x$V0300, gente$id)], x$rpc)))
  testar('abaixo da linha', identical(as.integer(x$rpc * fator_real(a) < 403.8856), x$d31))
  testar('arranjo', identical(casa$tipo, x$arranjo2))
  testar('número de bens', if (a == 2022) all(is.na(x$n_bens)) else all(g$bens == x$n_bens))
  pontos <- as.matrix(x[names(PESOS)]); if (a == 2022) pontos[, c('d23', 'd32')] <- 0; if (a == 1970) pontos[, 'd52'] <- 0   # não contam, e os pesos não mudam
  testar('score', all(abs(x$score - pontos %*% PESOS / 27) < 1e-12, na.rm = TRUE) && (!a %in% c(1970, 2022) || !anyNA(x$score)))

  # Só as variáveis de código; as de dois dígitos ganham o zero à esquerda
  texto <- function(t, codigos) {
    for (v in names(codigos)) t[[v]] <- ifelse(is.na(t[[v]]), NA, if (is.character(codigos[[v]])) sprintf('%02d', as.integer(t[[v]])) else as.character(t[[v]]))
    t
  }
  # Em pessoas, 1991 e 2000 sempre vieram em número
  if (a != 2022) {
  dt <- texto(dn, dicionario(a)$codigos$dom)
  pt <- if (a %in% c(1980, 2010)) texto(pn, dicionario(a)$codigos$pes) else pn
  stopifnot(is.character(dt[[names(dicionario(a)$codigos$dom)[1]]]))
  gravar(dt, pt)
  conferir_codigos(con, a)
  y <- DBI::dbGetQuery(con, paste(sql_indice(a), 'ORDER BY V0300'))
  testar('códigos em número ou em texto dão o mesmo resultado', isTRUE(all.equal(x[c(names(PESOS), 'arranjo', 'raca', 'score')], y[c(names(PESOS), 'arranjo', 'raca', 'score')])))
  }

  v <- names(dicionario(a)$codigos$dom)[1]
  ruim <- d; ruim[[v]][1] <- '77'; gravar(ruim, p); testar('código desconhecido interrompe', erra(conferir_codigos(con, a)))
  ruim <- d; ruim[[v]] <- NULL;    gravar(ruim, p); testar('coluna ausente interrompe', erra(conferir_codigos(con, a)))
  if (a == 2022) {
    # Sem as pastas registradas, para provar cada nome, e não o que está instalado nesta máquina
    recusa <- function(p, registradas = character(0)) erra(conferir_pasta_controlada(p, registradas))
    testar('recusa a pasta do projeto', recusa(getwd()) && recusa(file.path(getwd(), 'data')))
    for (p in c('D:/OneDrive', 'D:/OneDrive - Empresa', 'D:/Dropbox', 'D:/Google Drive', 'D:/GoogleDrive', 'G:/Meu Drive', 'G:/My Drive', 'G:/Drives compartilhados',
                'G:/Shared drives', 'D:/iCloudDrive', 'D:/Box', 'D:/Box Sync', 'D:/MEGA', 'D:/MEGAsync', 'D:/pCloud Drive', 'D:/Nextcloud', 'D:/ownCloud', 'D:/Proton Drive', 'D:/Sync')) {
      testar(paste('recusa', p), recusa(p) && recusa(file.path(p, 'IBGE')))
    }
    testar('recusa nuvem registrada no Windows com outro nome', recusa('D:/Arquivos/IBGE', 'D:\\Arquivos') && !recusa('D:/Arquivos2/IBGE', 'D:\\Arquivos'))
    testar('aceita pastas comuns de nome parecido', !any(vapply(c('D:/Dados_Controlados/IBGE_Censo2022', 'D:/Caixa_box/x', 'D:/Omega/x', 'D:/Sincronia/x', 'D:/sync_dados/x'), recusa, TRUE)))
    testar('arquivos de 2022 fora do projeto', all(startsWith(c(arquivo_bruto('dom', a), arquivo_bruto('pes', a), arquivo_indice(a), arquivo_amostra(a)), PASTA_CONTROLADA)))
  }
  unlink(pasta, recursive = TRUE)
}
desconectar(con)
if (FALHAS > 0) { cat(FALHAS, 'falha(s)\n'); quit(status = 1) }
