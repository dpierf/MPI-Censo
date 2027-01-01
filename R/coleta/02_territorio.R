# ==============================================================================
# MPI-Censo: tabelas de território e a série do MPI-PNAD
#
#   config/municipio_rim.parquet   município x região imediata (RIM) em cada Censo
#   config/nomes_rim.csv           nome e UF das 510 RIMs
#   config/vizinhos_rim.csv        pares de RIMs com divisa
#   config/municipio_rm.csv        municípios das nove regiões metropolitanas (RMs)
#   config/mpi_pnad.csv            série publicada do MPI-PNAD, para comparação
#
# As cinco já vêm com o projeto, e o cálculo não roda este arquivo. Ele serve para refazê-las:
#   source('R/carregar.R', encoding = 'UTF-8'); gerar_territorio(); atualizar_pnad()
# Usa a internet e os pacotes geobr, sf e readxl. Fontes públicas: mapas do IBGE (geobr) e a
# tabela de municípios de 2022 que acompanha o dicionário do censobr.
# ==============================================================================

.TABELA_2022 <- 'https://github.com/ipea/censobr_prep_data/releases/download/censo_docs/2022_dictionary_microdata.xlsx'
.LAGOAS      <- c(437777, 438888)      # Mirim e dos Patos: estão no mapa, mas não são regiões

# Municípios das Leis Complementares 14/1973 e 20/1974, com o nome atual. O primeiro é a sede
.RMS_LEI <- list(
  'São Paulo' = c(35, 'São Paulo;Arujá;Barueri;Biritiba Mirim;Caieiras;Cajamar;Carapicuíba;Cotia;Diadema;Embu das Artes;Embu-Guaçu;Ferraz de Vasconcelos;Francisco Morato;Franco da Rocha;Guararema;Guarulhos;Itapecerica da Serra;Itapevi;Itaquaquecetuba;Jandira;Juquitiba;Mairiporã;Mauá;Mogi das Cruzes;Osasco;Pirapora do Bom Jesus;Poá;Ribeirão Pires;Rio Grande da Serra;Salesópolis;Santa Isabel;Santana de Parnaíba;Santo André;São Bernardo do Campo;São Caetano do Sul;Suzano;Taboão da Serra'),
  'Belo Horizonte' = c(31, 'Belo Horizonte;Betim;Caeté;Contagem;Ibirité;Lagoa Santa;Nova Lima;Pedro Leopoldo;Raposos;Ribeirão das Neves;Rio Acima;Sabará;Santa Luzia;Vespasiano'),
  'Porto Alegre' = c(43, 'Porto Alegre;Alvorada;Cachoeirinha;Campo Bom;Canoas;Estância Velha;Esteio;Gravataí;Guaíba;Novo Hamburgo;São Leopoldo;Sapiranga;Sapucaia do Sul;Viamão'),
  'Recife' = c(26, 'Recife;Cabo de Santo Agostinho;Igarassu;Ilha de Itamaracá;Jaboatão dos Guararapes;Moreno;Olinda;Paulista;São Lourenço da Mata'),
  'Salvador' = c(29, 'Salvador;Camaçari;Candeias;Itaparica;Lauro de Freitas;São Francisco do Conde;Simões Filho;Vera Cruz'),
  'Curitiba' = c(41, 'Curitiba;Almirante Tamandaré;Araucária;Bocaiúva do Sul;Campo Largo;Colombo;Contenda;Piraquara;São José dos Pinhais;Rio Branco do Sul;Campina Grande do Sul;Quatro Barras;Mandirituba;Balsa Nova'),
  'Belém' = c(15, 'Belém;Ananindeua'),
  'Fortaleza' = c(23, 'Fortaleza;Caucaia;Maranguape;Pacatuba;Aquiraz'),
  'Rio de Janeiro' = c(33, 'Rio de Janeiro;Niterói;Duque de Caxias;Itaboraí;Itaguaí;Magé;Maricá;Nilópolis;Nova Iguaçu;Paracambi;Petrópolis;São Gonçalo;São João de Meriti;Mangaratiba'))

# Um ponto dentro de cada município, em projeção plana
.pontos <- function(m) suppressWarnings(sf::st_point_on_surface(sf::st_transform(m, 5880)))

# Municípios de 2022, com região imediata e metropolitana, na tabela do IBGE
.municipios_2022 <- function() {
  arquivo <- tempfile(fileext = '.xlsx'); on.exit(unlink(arquivo))
  utils::download.file(.TABELA_2022, arquivo, mode = 'wb', quiet = TRUE)
  for (aba in readxl::excel_sheets(arquivo)) {
    inicio <- suppressMessages(readxl::read_excel(arquivo, aba, col_names = FALSE, col_types = 'text', n_max = 15))
    linha  <- which(apply(inicio, 1, function(x) 'code_metro' %in% x))
    if (length(linha) == 0) next
    x <- as.data.table(suppressMessages(readxl::read_excel(arquivo, aba, skip = linha[1] - 1, col_types = 'text')))
    x <- x[, .(muni = as.integer(code_muni), municipio = name_muni, rim = as.integer(code_immediate), nome_rim = name_immediate, metro = code_metro)]
    return(x[!is.na(muni) & !is.na(rim)])
  }
  stop('A tabela de municípios não foi encontrada em ', .TABELA_2022)
}

# Município x RIM: a região em que o município está hoje, na tabela do IBGE. O código acompanha a sede, e
# é nela que mora a maior parte das pessoas. Um ponto no mapa erra nos municípios muito extensos que depois
# se dividiram: o de Boa Vista em 1991 cai na região de Pacaraima. O ponto só vale para códigos que não
# existem mais. Limite do método: os moradores de um município antigo ficam todos na região da sede
.municipio_rim <- function(tabela) {
  regioes <- geobr::read_immediate_region(year = 2019, showProgress = FALSE)
  regioes <- sf::st_transform(regioes['code_immediate'], 5880)
  um_ano  <- function(ano) {
    p <- .pontos(geobr::read_municipality(year = ano, showProgress = FALSE)['code_muni'])
    i <- sf::st_within(p, regioes); i <- vapply(i, function(x) if (length(x)) x[1] else NA_integer_, 1L)
    sem <- which(is.na(i)); if (length(sem)) i[sem] <- sf::st_nearest_feature(p[sem, ], regioes)       # litoral e ilhas
    muni <- as.integer(p$code_muni)
    muni[muni == 2306045] <- 2306405L              # Itapipoca (CE): código trocado no mapa de 1991
    x <- data.table(ano = ano, code_muni = muni, rim = as.integer(regioes$code_immediate[i]))
    x <- x[code_muni %/% 100000 %in% as.integer(names(NOMES$uf)) | code_muni %/% 100000 == 20]   # fora lagoas e áreas em litígio; 20 = Fernando de Noronha
    x <- x[!code_muni %in% c(4300001, 4300002)]    # lagoas, em outro código
    # Em 1980, o Censo traz o código sem o dígito final
    if (ano == 1980) x[, code_muni := code_muni %/% 10L]
    unique(x)                                      # o mapa de 2000 traz Cananéia (SP) em dois pedaços
  }
  x <- rbindlist(lapply(c(1980, 1991, 2000, 2010), um_ano))
  # O mapa de 2000 tem erro no Espírito Santo: vale o de 2010
  es <- x[ano == 2010 & code_muni %/% 100000 == 32][, ano := 2000]
  x  <- rbind(x[!(ano == 2000 & code_muni %/% 100000 == 32)], es)
  # Pelos seis primeiros dígitos do código, porque o Censo de 1980 não traz o último
  hoje <- tabela$rim[match(x[, fifelse(ano == 1980, code_muni, code_muni %/% 10L)], tabela$muni %/% 10L)]
  x[!is.na(hoje), rim := hoje[!is.na(hoje)]]
  # 1970: o censobr já traz os códigos atuais, mesmo em Mato Grosso do Sul e no Tocantins, criados depois. Por
  # isso vale a lista de 2010, que tem municípios a mais, e os códigos daquele ano que não existem mais
  antigos <- um_ano(1970)[!code_muni %in% x[ano == 2010, code_muni] & !code_muni %/% 10L %in% (tabela$muni %/% 10L)]
  x <- rbind(x, x[ano == 2010][, ano := 1970], antigos)
  # 2022: os municípios de 2010 e os criados depois
  novo <- x[ano == 2010][, ano := 2022]
  # A tabela traz também as lagoas e outros códigos sem moradores
  criados <- tabela[!muni %in% novo$code_muni & !rim %in% .LAGOAS & muni %in% .MUNICIPIOS_NOVOS]
  rbind(x, novo, criados[, .(ano = 2022, code_muni = muni, rim)])
}
# Instalados depois de 2010: Mojuí dos Campos, Pescaria Brava, Balneário Rincão, Pinto Bandeira e Paraíso das Águas
.MUNICIPIOS_NOVOS <- c(1504752, 4212650, 4220000, 4314548, 5006275)

# Regiões com divisa. A folga de 200 metros evita que uma falha no desenho do mapa separe vizinhas
.vizinhos_rim <- function() {
  m <- geobr::read_immediate_region(year = 2019, showProgress = FALSE); m$rim <- as.integer(m$code_immediate)
  m <- sf::st_transform(sf::st_make_valid(m[!m$rim %in% .LAGOAS, ]), 5880)
  v <- sf::st_intersects(sf::st_buffer(m, 200))
  x <- data.table(rim = rep(m$rim, lengths(v)), vizinha = m$rim[unlist(v)])
  x[rim != vizinha][order(rim, vizinha)]
}

.municipio_rm <- function(tabela) {
  chave <- function(s) gsub('[^a-z]', '', tolower(iconv(s, 'UTF-8', 'ASCII//TRANSLIT')))
  lei <- rbindlist(lapply(names(.RMS_LEI), function(r) {
    d <- .RMS_LEI[[r]]; do_estado <- tabela[muni %/% 100000 == as.integer(d[1])]
    i <- match(chave(strsplit(d[2], ';')[[1]]), chave(do_estado$municipio))
    if (anyNA(i)) stop('Município da lei sem par na tabela de 2022: ', r)
    do_estado[i, .(rm = r, muni, sede = seq_along(i) == 1)]
  }))
  sedes <- lei[(sede)][tabela, metro := i.metro, on = 'muni']
  lista <- tabela[!is.na(metro)][sedes, on = 'metro', .(rm = i.rm, muni = x.muni)]

  # Quem não existia em 1980: em que município daquele ano fica
  sf::sf_use_s2(FALSE); ufs <- as.integer(vapply(.RMS_LEI, `[`, '', 1))
  mapa <- function(ano) { m <- geobr::read_municipality(year = ano, simplified = FALSE, showProgress = FALSE); m$c6 <- as.integer(m$code_muni) %/% 10L; sf::st_make_valid(sf::st_transform(m[m$c6 %/% 10000 %in% ufs, 'c6'], 5880)) }
  antes <- mapa(1980); depois <- mapa(2020)
  novos <- .pontos(depois[!depois$c6 %in% antes$c6, ])
  onde  <- vapply(sf::st_within(novos, antes), function(x) if (length(x)) x[1] else NA_integer_, 1L)
  novos <- data.table(c6 = novos$c6, origem = antes$c6[onde])
  novos[, muni := tabela$muni[match(c6, tabela$muni %/% 10L)]]
  # Charqueadas (RS) saiu de São Jerônimo, mas o mapa de 1980 a desenha quase toda em Guaíba
  novos[muni == 4305355, origem := 431840L]
  da_lei  <- novos[lei[, .(rm, origem = muni %/% 10L)], on = 'origem', nomatch = NULL]
  de_fora <- novos[lista[, .(rm, origem = muni %/% 10L)], on = 'origem', nomatch = NULL][!muni %in% lista$muni]

  x <- unique(rbind(lista, lei[, .(rm, muni)], da_lei[, .(rm, muni)], de_fora[, .(rm, muni)]))
  x[, .(rm, code_muni = muni, municipio = tabela$municipio[match(muni, tabela$muni)],
        lista_2022    = as.integer(muni %in% lista$muni),                       # composição oficial, usada no projeto
        leis_1973_74  = as.integer(muni %in% c(lei$muni, da_lei$muni)),         # os 117 das leis e os que se separaram deles
        separado_fora = as.integer(muni %in% de_fora$muni))][order(rm, code_muni)]
}

gerar_territorio <- function(pasta = 'config') {
  faltam <- Filter(function(p) !requireNamespace(p, quietly = TRUE), c('geobr', 'sf', 'readxl'))
  if (length(faltam) > 0) stop('Instale antes: ', paste(faltam, collapse = ', '))
  tabela <- .municipios_2022()
  rim <- .municipio_rim(tabela)
  nomes <- unique(tabela[!rim %in% .LAGOAS, .(rim, nome = nome_rim)])[order(rim)][, uf := NOMES$uf[as.character(rim %/% 10000)]]
  rm  <- .municipio_rm(tabela)
  viz <- .vizinhos_rim()
  # Só grava se tudo saiu completo
  if (anyDuplicated(rim[, .(ano, code_muni)]) || nrow(nomes) != 510 || nrow(rim[ano == 2022]) != 5570 || anyNA(rim) || sum(rm$lista_2022) != 211 || uniqueN(viz$rim) != 510 || !fsetequal(viz, viz[, .(rim = vizinha, vizinha = rim)]) || anyNA(rm)) stop('Tabelas de território incompletas: nada foi gravado')
  setindex(rim, NULL)      # sem isso, o arquivo leva junto os índices internos do R
  arrow::write_parquet(as.data.frame(rim), file.path(pasta, 'municipio_rim.parquet'))
  fwrite(nomes, file.path(pasta, 'nomes_rim.csv'), encoding = 'UTF-8')
  fwrite(rm, file.path(pasta, 'municipio_rm.csv'), encoding = 'UTF-8')
  fwrite(viz, file.path(pasta, 'vizinhos_rim.csv'))
  message('Tabelas de território em ', pasta)
  invisible(TRUE)
}

# Uma edição nova do MPI-PNAD pode mudar a série: rode quando quiser atualizá-la na página
atualizar_pnad <- function(pasta = 'config') {
  x <- fread('https://dpierf.github.io/MPI-PNAD/mpi_brasil.csv', showProgress = FALSE)[k == 0.25][order(ano), .(ano, H)]
  if (nrow(x) < 39 || anyNA(x)) stop('Série do MPI-PNAD incompleta: nada foi gravado')
  fwrite(x, file.path(pasta, 'mpi_pnad.csv'))
  invisible(TRUE)
}
