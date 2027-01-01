/* ==============================================================================
   Painel do MPI-Censo: abas Explorar, Comparar e Regiões
   Dados: painel_dados.js, gerado por R/processamento/06_painel.R, e ../mapas.js. Sem bibliotecas.
   ============================================================================== */
(() => {
const D = window.PAINEL, M = window.MAPAS, $ = i => document.getElementById(i);
if (!D || !M) { document.querySelector('main').textContent = 'Os dados não carregaram. Recarregue a página.'; return; }
const ANOS = D.anos, U = ANOS.length - 1, I80 = ANOS.indexOf(1980), I70 = ANOS.indexOf(1970);
const el = (t, p = {}, ...f) => { const e = document.createElement(t); Object.assign(e, p); e.append(...f); return e; };
const sv = (t, a) => { const e = document.createElementNS('http://www.w3.org/2000/svg', t); for (const k in a) e.setAttribute(k, a[k]); return e; };
const num = (v, c = 1) => v == null ? '–' : (v < 0 && +Math.abs(v).toFixed(c) ? '−' : '') + Math.abs(v).toFixed(c).replace('.', ',');
const pct = (v, c = 1) => v == null ? '–' : num(100 * v, c) + '%';
const dica = $('dica'), sumir = () => dica.style.display = 'none';
const mostrar = (e, t, ls) => { dica.replaceChildren(el('div', { className: 't', textContent: t }), ...ls.map(([v, n]) => el('div', { className: 'l' }, el('b', { textContent: v }), n))); dica.style.display = 'block'; const r = dica.getBoundingClientRect(); dica.style.left = Math.max(8, Math.min(innerWidth - r.width - 8, e.clientX + 14)) + 'px'; dica.style.top = Math.max(8, e.clientY - r.height - 12) + 'px'; };
const comDica = (n, t, ls) => { n.addEventListener('pointermove', e => mostrar(e, t, ls)); n.addEventListener('pointerleave', sumir); };
addEventListener('scroll', sumir, { passive: true });
// Claro ou escuro: na primeira visita vale a configuração do aparelho; depois, a escolha da pessoa
const raiz = document.documentElement, sistema = matchMedia('(prefers-color-scheme: dark)'), escuro = () => raiz.dataset.tema ? raiz.dataset.tema === 'escuro' : sistema.matches;
const rotular = () => { $('tema').textContent = escuro() ? 'Modo claro' : 'Modo escuro'; };
$('tema').onclick = () => { raiz.dataset.tema = escuro() ? 'claro' : 'escuro'; try { localStorage.setItem('mpi-tema', raiz.dataset.tema); } catch (e) {} rotular(); };
sistema.addEventListener('change', rotular); rotular();
$('edicao').textContent = D.edicao.split('-').reverse().join('/');
const botoes = (id, itens, atual, f) => { const c = $(id); c.replaceChildren(...itens.map(([v, n]) => { const b = el('button', { type: 'button', textContent: n }); b.setAttribute('aria-pressed', v === atual); b.onclick = () => { c.querySelectorAll('button').forEach(x => x.setAttribute('aria-pressed', x === b)); f(v); }; return b; })); };

/* Quadro com eixo do tempo proporcional */
function quadro(L, A, min, max, passo, marca) {
  const m = { t: 12, r: 40, b: 24, l: 38 }, x = a => m.l + (a - ANOS[0]) / (ANOS[U] - ANOS[0]) * (L - m.l - m.r), y = v => m.t + (max - v) / (max - min) * (A - m.t - m.b), s = sv('svg', { viewBox: `0 0 ${L} ${A}`, height: A });
  const t = (px, py, tx, at = {}) => { const e = sv('text', { x: px, y: py, ...at }); e.textContent = tx; s.append(e); };
  for (let v = min; v <= max + 1e-9; v += passo) { s.append(sv('line', { x1: m.l, x2: L - m.r, y1: y(v), y2: y(v), stroke: Math.abs(v) < 1e-9 ? 'var(--eixo)' : 'var(--grade)' })); t(m.l - 6, y(v) + 4, marca(v), { 'text-anchor': 'end' }); }
  return { s, x, y, t, m, L, A };
}
const linha = (q, d, cor, larg = 2) => { let p = '', novo = true; ANOS.forEach((a, i) => { if (d[i] == null) { novo = true; return; } if (i === 1 && I70 === 0 && !novo) { q.s.append(sv('path', { d: `M${q.x(ANOS[0])} ${q.y(d[0])}L${q.x(a)} ${q.y(d[i])}`, fill: 'none', stroke: cor, 'stroke-width': larg, 'stroke-dasharray': '1 5', 'stroke-linecap': 'round' })); novo = true; } p += (novo ? 'M' : 'L') + q.x(a) + ' ' + q.y(d[i]); novo = false; }); q.s.append(sv('path', { d: p, fill: 'none', stroke: cor, 'stroke-width': larg })); ANOS.forEach((a, i) => d[i] != null && q.s.append(sv('circle', { cx: q.x(a), cy: q.y(d[i]), r: 4, fill: i === I70 ? 'var(--sup)' : cor, stroke: i === I70 ? cor : 'var(--sup)', 'stroke-width': 2 }))); };

/* ---------- Comparar ---------- */
const VARS = [...new Set(D.efeitos.map(e => e.variavel))]; let v0 = 'Cor ou raça';
$('c-var').append(...VARS.map(v => el('option', { value: v, textContent: v, selected: v === v0 })));
$('c-var').onchange = e => { v0 = e.target.value; comparar(); };
// Percentual de cada categoria, para mostrar os dois lados da comparação
const nivel = (v, c, i) => D.nivel[v] && D.nivel[v][c] ? D.nivel[v][c][i] : null;
const QUEM = { 'Região': c => `dos domicílios do ${c}`, 'Situação': c => `dos domicílios ${c === 'Rural' ? 'rurais' : 'urbanos'}`, 'Sexo do responsável': c => 'dos domicílios com responsável ' + c.toLowerCase(), 'Cor ou raça': c => 'dos domicílios com responsável de cor ' + c.toLowerCase(), 'Arranjo': c => ({ 'Casal com filhos': 'dos casais com filhos', 'Casal sem filhos': 'dos casais sem filhos', Monoparental: 'das famílias monoparentais', Unipessoal: 'de quem mora só', Outros: 'dos outros arranjos' })[c] };
const EXEMPLO = { 'Região': 'Norte', 'Situação': 'Rural', 'Sexo do responsável': 'Mulher', 'Cor ou raça': 'Parda', 'Arranjo': 'Monoparental' };
const MULHER = `${pct(D.mulher[I80], 0)} dos domicílios em 1980 e em ${pct(D.mulher[U], 0)} em 2022`;
const MAIS = { 'Região': 'Quando as duas linhas ficam juntas, como no Sul em 2022, a diferença não vem da população: domicílios iguais também têm pobreza diferente nas duas regiões.', 'Situação': 'A maior parte da desvantagem rural permanece com o resto igual. O que resta vem, sobretudo, de a área rural pesar mais no Norte e no Nordeste.', 'Sexo do responsável': 'Leia como “domicílios com responsável mulher”, e não como “mulheres”. Mais casais passaram a declarar a mulher: ela era responsável em ' + MULHER + '.', 'Cor ou raça': 'Entre os indígenas, as linhas ficam muito separadas: boa parte da diferença vem de viverem mais no Norte e na área rural. A parte azul, porém, não cai desde 2000.', 'Arranjo': 'As duas linhas quase não mudam em 40 anos: ter filhos em casa continua associado a mais pobreza.' };
const lado2 = d => Math.abs(d) < .05 ? 'igual' : `${num(Math.abs(d))} ponto${Math.abs(d) >= 2 ? 's' : ''} a ${d > 0 ? 'mais' : 'menos'}`;
const li = (...f) => el('li', {}, ...f), neg = t => el('b', { textContent: t });
function explicar(e, ref) {
  const c = EXEMPLO[v0], x = e.find(z => z.ano === 2022 && z.categoria === c), p = nivel(v0, c, U), q = nivel(v0, ref, U), comp = x.obs - x.efeito;
  $('c-frase').replaceChildren(el('p', {}, neg('Como ler. '), `Em 2022, eram pobres ${pct(p)} ${QUEM[v0](c)}, contra ${pct(q)} ${QUEM[v0](ref)}.`), el('ul', {},
    li(neg('Linha cinza: '), `a diferença entre esses dois números, ${lado2(x.obs)}.`),
    li(neg('Linha azul: '), `a diferença entre domicílios iguais em todo o resto, ${lado2(x.efeito)}. A margem vai de ${num(x.inf)} a ${num(x.sup)}.`),
    li(neg('Distância entre as linhas: '), Math.abs(comp) < 1 ? 'quase nenhuma. A diferença não vem de os grupos terem perfis distintos.' : `${num(Math.abs(comp))} pontos, que vêm de os dois grupos terem perfis distintos.`),
    li(MAIS[v0])));
}
function comparar() {
  const e = D.efeitos.filter(x => x.variavel === v0), cats = [...new Set(e.map(x => x.categoria))].filter(c => c !== 'Amarela'), ref = e[0].referencia;
  $('c-titulo').textContent = `${v0}: quem é mais pobre?`; $('c-sub').textContent = `Quantos pontos a mais ou a menos de domicílios pobres (H), em relação a “${ref}”, que é a linha do zero. A faixa azul é a margem de 95%.`; explicar(e, ref);
  const vs = e.filter(x => cats.includes(x.categoria)).flatMap(x => [x.obs, x.sup, x.inf]), max = Math.ceil(Math.max(...vs) / 10) * 10, min = Math.min(0, Math.floor(Math.min(...vs) / 10) * 10);
  $('c-graf').replaceChildren(...cats.map(c => { const g = el('div', { className: 'graf' }); return el('div', {}, el('h3', { textContent: c }), g); }));
  cats.forEach((c, k) => {
    const g = $('c-graf').children[k].lastChild, q = quadro(g.clientWidth || 300, 190, min, max, max - min > 30 ? 10 : 5, v => num(v, 0)), de = f => ANOS.map(a => { const x = e.find(z => z.ano === a && z.categoria === c); return x ? x[f] : null; });
    const inf = de('inf'), sup = de('sup'), ob = de('obs'), ef = de('efeito'), com = ANOS.map((a, i) => i).filter(i => ef[i] != null);
    q.s.append(sv('path', { d: 'M' + com.map(i => q.x(ANOS[i]) + ' ' + q.y(sup[i])).join('L') + 'L' + [...com].reverse().map(i => q.x(ANOS[i]) + ' ' + q.y(inf[i])).join('L') + 'Z', fill: 'var(--s1)', 'fill-opacity': .14 }));
    linha(q, ob, 'var(--fundo)'); linha(q, ef, 'var(--s1)'); ANOS.forEach(a => q.t(q.x(a), q.A - 6, a, { 'text-anchor': 'middle' }));
    const y1 = q.y(ob[U]), y2 = q.y(ef[U]), sep = Math.abs(y1 - y2) < 13 ? (y1 < y2 ? -5 : 5) : 0; q.t(q.x(2022) + 9, y2 + 4 - sep, num(ef[U], 0), { class: 'fim' }); q.t(q.x(2022) + 9, y1 + 4 + sep, num(ob[U], 0));
    q.s.addEventListener('pointermove', v => { const px = v.clientX - q.s.getBoundingClientRect().left, i = ANOS.reduce((b, a, j) => Math.abs(q.x(a) - px) < Math.abs(q.x(ANOS[b]) - px) ? j : b, 0); mostrar(v, `${c}, ${ANOS[i]}`, ef[i] == null ? [['Sem dado', '']] : [[pct(nivel(v0, c, i)), 'de domicílios pobres'], [pct(nivel(v0, ref, i)), `em “${ref}”`], [lado2(ob[i]), 'na diferença observada'], [lado2(ef[i]), 'com o resto igual']]); });
    q.s.addEventListener('pointerleave', sumir); g.replaceChildren(q.s);
  });
  $('c-tab').replaceChildren(el('thead', {}, el('tr', {}, ...['Categoria', ...ANOS.flatMap(a => [a + ', observada', a + ', resto igual'])].map(t => el('th', { textContent: t })))), el('tbody', {}, ...[...new Set(e.map(x => x.categoria))].map(c => el('tr', {}, el('td', { textContent: c }), ...ANOS.flatMap(a => { const x = e.find(z => z.ano === a && z.categoria === c); return [el('td', { textContent: num(x && x.obs) }), el('td', { textContent: num(x && x.efeito) })]; })))));
}
const COMP = ['Negros e brancos', ...new Set(D.dif.map(d => d.par).filter(p => p !== 'Negros e brancos'))]; let c0 = COMP[0], i0 = U;
const G = {
  'Negros e brancos': { a: 'Responsável negro', b: 'Responsável branco', da: 'dos domicílios com responsável negro', db: 'dos domicílios com responsável branco', os: 'os domicílios com responsável negro' },
  'Rural e urbano': { a: 'Rural', b: 'Urbano', da: 'dos domicílios rurais', db: 'dos domicílios urbanos', os: 'os domicílios rurais' },
  'Responsável mulher e homem': { a: 'Responsável mulher', b: 'Responsável homem', da: 'dos domicílios com responsável mulher', db: 'dos domicílios com responsável homem', os: 'os domicílios com responsável mulher' },
  'Monoparental e casal com filhos': { a: 'Monoparental', b: 'Casal com filhos', da: 'das famílias monoparentais', db: 'dos casais com filhos', os: 'as famílias monoparentais' },
  'Casal com filhos e sem filhos': { a: 'Casal com filhos', b: 'Casal sem filhos', da: 'dos casais com filhos', db: 'dos casais sem filhos', os: 'os casais com filhos' } };
const FATOR = { regiao: 'vivem no Norte ou no Nordeste', situacao: 'vivem na área rural', sexo: 'têm responsável mulher', cor: 'têm responsável negro', arranjo: 'têm filhos em casa' };
const pts = v => `${num(Math.abs(v))} ponto${Math.abs(v) >= 2 ? 's' : ''}`;
function diferenca() {
  const g = G[c0], S = ANOS.map(a => D.dif.find(x => x.ano === a && x.par === c0)); if (!S[i0]) i0 = U;      // 1970 não tem cor
  botoes('d-ano', ANOS.map((a, i) => [i, a]).filter(([i]) => S[i]), i0, i => { i0 = i; diferenca(); });
  const x = S[i0], ano = ANOS[i0], igual = x.b + x.resto, max = Math.max(...S.filter(Boolean).flatMap(z => [z.a, z.b, z.b + z.resto])), esc = max > 60 ? 100 : max > 40 ? 80 : 60;
  const barra = (n, v, cor, sub) => { const f = el('i'); f.style.width = 100 * v / esc + '%'; f.style.background = cor; return el('div', { className: 'lin' }, el('div', {}, neg(n), el('small', { textContent: sub })), el('div', { className: 'tri' }, f, el('span', { textContent: num(v) + '%' }))); };
  $('d-barras').replaceChildren(barra(g.a, x.a, 'var(--c2)', `como é em ${ano}`), barra(g.a, igual, 'var(--c1)', `se tivesse o mesmo perfil do grupo “${g.b.toLowerCase()}”`), barra(g.b, x.b, 'var(--fundo)', `como é em ${ano}`));
  const d = x.a - x.b, forte = Object.entries(x.partes).filter(([, v]) => v != null && Math.sign(v) === Math.sign(x.perfil)).sort((p, q) => Math.abs(q[1]) - Math.abs(p[1]))[0], itens = [];
  const parte = v => v < 1 ? 'menos de 1' : num(v, 0), peso = forte ? ` O que mais pesa: ${parte(x.pa[forte[0]])}% ${FATOR[forte[0]]}, contra ${parte(x.pb[forte[0]])}% no outro grupo.` : '';
  if (Math.abs(x.perfil) < .5) itens.push(li(neg('O perfil quase não conta. '), 'Os dois grupos têm perfis parecidos, ou as diferenças entre eles se anulam.'));
  else itens.push(li(neg(`O perfil ${x.perfil > 0 ? 'aumenta' : 'reduz'} a pobreza em ${pts(x.perfil)}. `), `É a passagem da barra azul para a laranja, de ${num(igual)}% para ${num(x.a)}%.` + peso));
  if (Math.abs(x.resto) < .5) itens.push(li(neg('Com o mesmo perfil, a pobreza seria igual. '), 'As barras azul e cinza têm quase o mesmo tamanho.'));
  else itens.push(li(neg(`Com o mesmo perfil, ${x.resto * d > 0 ? 'ainda haveria' : 'haveria'} ${pts(x.resto)} a ${x.resto > 0 ? 'mais' : 'menos'}. `), `É a distância entre a barra azul (${num(igual)}%) e a cinza (${num(x.b)}%).`));
  if (x.perfil * x.resto < 0 && Math.min(Math.abs(x.perfil), Math.abs(x.resto)) >= .5) itens.push(li(neg('As duas coisas puxam para lados opostos. '), x.perfil < 0 ? `O perfil protege ${g.os}. Sem essa proteção, seriam mais pobres que o outro grupo; com ela, ${Math.abs(d) < .5 ? 'os dois empatam' : d < 0 ? 'são menos pobres' : 'a diferença diminui'}.` : `O perfil prejudica ${g.os}. Sem isso, seriam menos pobres que o outro grupo.`));
  $('d-frase').replaceChildren(el('p', {}, neg(`Em ${ano}: `), `${num(x.a)}% ${g.da} eram pobres, contra ${num(x.b)}% ${g.db}${Math.abs(d) < .05 ? '. Não há diferença.' : `: ${pts(d)} a ${d > 0 ? 'mais' : 'menos'}.`}`), el('ul', {}, ...itens), el('p', { className: 'sec', textContent: 'O que permanece com o mesmo perfil não mede, sozinho, discriminação: reúne tudo o que não foi observado, como escolaridade e patrimônio.' }));
  const n = [[`${g.a}, como é`, 'var(--c2)'], [`${g.a}, com o perfil do outro grupo`, 'var(--c1)'], [g.b, 'var(--fundo)']];
  $('d-leg').replaceChildren(...n.map(([t, c]) => { const q = el('i', { className: 'traco' }); q.style.background = c; return el('span', {}, q, t); }));
  const cx = $('d-graf'), q = quadro(cx.clientWidth || 800, 260, 0, esc, 20, v => v + '%'); q.s.append(sv('line', { x1: q.x(ano), x2: q.x(ano), y1: q.m.t, y2: q.A - q.m.b, stroke: 'var(--eixo)', 'stroke-dasharray': '3 4' }));
  linha(q, S.map(z => z && z.b), 'var(--fundo)'); linha(q, S.map(z => z && z.b + z.resto), 'var(--c1)'); linha(q, S.map(z => z && z.a), 'var(--c2)'); ANOS.forEach(a => q.t(q.x(a), q.A - 6, a, { 'text-anchor': 'middle' }));
  q.s.addEventListener('pointermove', v => { const px = v.clientX - q.s.getBoundingClientRect().left, i = ANOS.reduce((b, a, j) => Math.abs(q.x(a) - px) < Math.abs(q.x(ANOS[b]) - px) ? j : b, 0), z = S[i]; mostrar(v, String(ANOS[i]), !z ? [['Sem dado', '']] : [[num(z.a) + '%', g.a], [num(z.b + z.resto) + '%', 'com o perfil do outro grupo'], [num(z.b) + '%', g.b]]); });
  q.s.addEventListener('pointerleave', sumir); q.s.style.cursor = 'pointer'; cx.replaceChildren(q.s);
  $('d-tab').replaceChildren(el('thead', {}, el('tr', {}, ...['Ano', g.a, 'Com o perfil do outro grupo', g.b, 'Diferença', 'Vem do perfil', 'Permanece'].map(t => el('th', { textContent: t })))), el('tbody', {}, ...S.filter(Boolean).map(z => el('tr', {}, ...[z.ano, num(z.a) + '%', num(z.b + z.resto) + '%', num(z.b) + '%', num(z.a - z.b), num(z.perfil), num(z.resto)].map(t => el('td', { textContent: t }))))));
}

/* ---------- Regiões ---------- */
const TIPO = ['', ...D.tipos], CT = ['', ...[1, 2, 3, 4, 5, 6, 7].map(i => `var(--g${i})`)];
const REGRA = ['', '80% ou mais de domicílios pobres, e um terço ou mais com moradia precária', '80% ou mais de domicílios pobres, com moradia melhor', 'de 60% a menos de 80% de domicílios pobres', 'de 45% a menos de 60%', 'de 30% a menos de 45%', 'de 15% a menos de 30%', 'menos de 15%'];
const FX = ['menos de 0,05', '0,05 a menos de 0,10', '0,10 a menos de 0,20', '0,20 a menos de 0,33', '0,33 a menos de 0,50', '0,50 ou mais'], IDS = Object.keys(D.rim), nome = r => `${D.rim[r].nome} (${D.rim[r].uf})`;
let ano = U, vista = 'mpi', sel = null; const formas = {};
const mapa = sv('svg', { viewBox: `-3 -3 ${M.largura + 6} ${M.altura + 6}` }); IDS.forEach(r => { const p = formas[r] = sv('path', { d: M.rim[r], 'fill-rule': 'evenodd' }); p.dataset.r = r; mapa.append(p); });
mapa.append(sv('path', { d: Object.values(M.uf).join(''), class: 'uf' })); const realce = sv('path', { class: 'realce' }); mapa.append(realce); $('r-mapa').append(mapa);
const conc = r => { const f = D.rim[r].f[ano], t = D.rim[r].c[ano]; if (t == null) return 'var(--vazio)'; if (t === 0) return 'var(--vazio)'; if (t >= 3) return 'var(--roxo)'; const k = Math.round(35 + 65 * Math.min(1, (Math.abs(f) - 2) / 4)); return `color-mix(in oklab, ${t === 1 ? 'var(--alta)' : 'var(--baixa)'} ${k}%, var(--sup))`; };
const cor = r => { const d = D.rim[r]; return vista === 'mpi' ? (d.b[ano] ? `var(--p${d.b[ano]})` : 'var(--vazio)') : vista === 'tipo' ? (d.t[ano] ? CT[d.t[ano]] : 'var(--vazio)') : conc(r); };
const CONC = ['Sem concentração', 'Bloco de pobreza alta', 'Bloco de pobreza baixa', 'Menos pobre que as vizinhas', 'Mais pobre que as vizinhas'];
const partesMpi = d => [[num(d.m[ano], 3), 'de MPI comparável'], [pct(d.hc[ano]), 'de domicílios pobres (H)'], [pct(d.m[ano] / d.hc[ano]), 'das privações, em média, entre os pobres (A)']];
const texto = r => { const d = D.rim[r]; return d.m[ano] == null ? [['Sem dado', '']] : vista === 'mpi' ? partesMpi(d) : vista === 'tipo' ? [[TIPO[d.t[ano]], ''], [pct(d.hc[ano]), 'de domicílios pobres']] : [[CONC[d.c[ano]], d.c[ano] === 1 || d.c[ano] === 2 ? `(força ${num(Math.abs(d.f[ano]))})` : ''], [num(d.m[ano], 3), 'de MPI comparável']]; };
mapa.addEventListener('pointermove', e => { const r = e.target.dataset && e.target.dataset.r; if (!r) return sumir(); realce.setAttribute('d', M.rim[r]); mostrar(e, `${nome(r)}, ${ANOS[ano]}`, texto(r)); });
mapa.addEventListener('pointerleave', () => { sumir(); realce.setAttribute('d', sel ? M.rim[sel] : ''); }); mapa.addEventListener('click', e => { const r = e.target.dataset && e.target.dataset.r; if (r) { sel = r; lado(); } });
const T = { mpi: ['MPI comparável', 'Quanta pobreza há em cada região: junta quantos domicílios são pobres e quantas privações eles acumulam. Vai de 0 a 1.'], tipo: ['Tipos de região', 'Pela % de domicílios pobres e pela qualidade da moradia. A regra é a mesma em todos os anos.'], concentracao: ['Onde a pobreza se concentra', 'Blocos de regiões vizinhas com pobreza alta ou baixa. Quanto mais forte a cor, mais distante do acaso.'] };
function pintar() {
  IDS.forEach(r => { formas[r].style.fill = cor(r); }); $('r-titulo').textContent = `${T[vista][0]}, ${ANOS[ano]}`; $('r-sub').textContent = T[vista][1];
  const it = vista === 'mpi' ? FX.map((n, i) => [n, `var(--p${i + 1})`]) : vista === 'tipo' ? TIPO.slice(1).map((n, i) => [n, CT[i + 1]]) : [['Pobreza alta', 'linear-gradient(90deg, color-mix(in oklab, var(--alta) 35%, var(--sup)), var(--alta))'], ['Pobreza baixa', 'linear-gradient(90deg, color-mix(in oklab, var(--baixa) 35%, var(--sup)), var(--baixa))'], ['Menos pobre que as vizinhas', 'var(--roxo)'], ['Sem concentração', 'var(--vazio)']];
  $('r-desc').hidden = vista !== 'tipo'; $('r-desc').replaceChildren(...TIPO.slice(1).map((n, i) => { const q = el('i', { className: 'quad' }); q.style.background = CT[i + 1]; return el('li', {}, q, el('span', {}, el('b', { textContent: n + ': ' }), REGRA[i + 1])); }));
  $('r-leg').replaceChildren(...it.map(([n, c], i) => { const q = el('i', { className: 'quad' }); q.style.background = c; if (vista === 'concentracao' && i < 2) q.style.width = '54px'; return el('span', {}, q, n); })); lado();
}
function lado() {
  const mpi = vista !== 'tipo', c = mpi ? 'm' : 'hc', com = IDS.filter(r => D.rim[r][c][ano] != null).sort((a, b) => D.rim[b][c][ano] - D.rim[a][c][ano]), p = []; let g;
  if (sel) { const d = D.rim[sel], k = com.indexOf(sel) + 1; g = el('div', { className: 'graf' }); realce.setAttribute('d', M.rim[sel]);
    p.push(el('div', { className: 'ficha' }, el('h3', { textContent: nome(sel) }), el('p', { className: 'sec', textContent: k ? `${mpi ? 'MPI comparável de ' + num(d.m[ano], 3) : pct(d.hc[ano]) + ' de domicílios pobres'} em ${ANOS[ano]}: ${k <= com.length / 2 ? k + 'ª mais pobre' : com.length - k + 1 + 'ª menos pobre'} entre ${com.length}. Em cinza, o Brasil.` : 'Sem dado neste ano.' }), g,
      el('table', { className: 'regua' }, el('thead', {}, el('tr', {}, ...[ANOS[ano], 'MPI', 'H', 'A'].map(x => el('th', { textContent: x })))), el('tbody', {}, ...(ano === U ? [['Comparável e completo', d.m, d.hc]] : [['Comparável', d.m, d.hc], ['Completo', d.mp, d.h]]).map(([n, x, y]) => el('tr', {}, ...[n, num(x[ano], 3), pct(y[ano]), x[ano] == null ? '–' : pct(x[ano] / y[ano])].map(z => el('td', { textContent: z })))))),
      el('div', { className: 'sec', textContent: 'Tipo em cada Censo' }), el('div', { className: 'faixa' }, ...ANOS.map((a, i) => { const q = el('span', { textContent: d.t[i] || '–' }); q.style.background = d.t[i] ? CT[d.t[i]] : 'var(--vazio)'; q.className = 'q' + (d.t[i] || 0); const b = el('div', {}, q, el('small', { textContent: a })); comDica(b, String(a), [[d.t[i] ? TIPO[d.t[i]] : 'Sem dado', '']]); return b; })), el('p', { className: 'sec', textContent: d.c[ano] != null ? CONC[d.c[ano]] + ' em ' + ANOS[ano] + '.' : '' }))); }
  if (vista === 'tipo') p.push(el('h3', { textContent: 'Regiões em cada tipo' }), ...[1, 2, 3, 4, 5, 6, 7].map(t => el('div', { className: 'item' }, el('span', { textContent: TIPO[t] }), el('b', { textContent: IDS.filter(r => D.rim[r].t[ano] === t).length }))));
  else { const l = vista === 'mpi' ? com.slice(0, sel ? 5 : 10) : IDS.filter(r => D.rim[r].c[ano] === 1).sort((a, b) => D.rim[b].f[ano] - D.rim[a].f[ano]).slice(0, sel ? 5 : 10);
    p.push(el('h3', { textContent: vista === 'mpi' ? `Maior MPI em ${ANOS[ano]}` : 'Concentração mais forte' }), ...l.map(r => { const b = el('button', { className: 'item' }, el('span', { textContent: nome(r) }), el('b', { textContent: vista === 'mpi' ? num(D.rim[r].m[ano], 3) : num(D.rim[r].f[ano]) })); b.onclick = () => { sel = r; lado(); }; return b; })); }
  $('r-lado').replaceChildren(...p);
  if (g) { const f = mpi ? 1 : 100, x = D.rim[sel][c], q = mpi ? quadro(g.clientWidth || 300, 160, 0, .8, .2, v => num(v, 1)) : quadro(g.clientWidth || 300, 160, 0, 100, 25, v => num(v, 0) + '%'); linha(q, D.brasil[c].map(v => f * v), 'var(--fundo)', 1.5); linha(q, x.map(v => v == null ? null : f * v), 'var(--s1)'); ANOS.forEach(a => q.t(q.x(a), q.A - 6, a, { 'text-anchor': 'middle' })); q.t(q.x(2022) + 9, q.y(f * x[U]) + 4, mpi ? num(x[U], 2) : pct(x[U], 0), { class: 'fim' }); g.replaceChildren(q.s); }
}
const porNome = {}; IDS.forEach(r => porNome[nome(r).toLowerCase()] = r); $('r-lista').append(...IDS.map(nome).sort((a, b) => a.localeCompare(b, 'pt')).map(n => el('option', { value: n })));
$('r-busca').oninput = e => { const t = e.target.value.trim().toLowerCase(), u = IDS.filter(r => D.rim[r].nome.toLowerCase() === t), r = porNome[t] || (u.length === 1 && u[0]); if (r) { sel = r; lado(); } };
$('r-perfil').replaceChildren(el('thead', {}, el('tr', {}, el('th', { textContent: '' }), ...[1, 2, 3, 4, 5, 6, 7].map(t => { const h = el('th', { textContent: TIPO[t] }); return h; }))), el('tbody', {}, ...D.perfil.map(l => el('tr', {}, el('td', { textContent: l.i }), ...l.v.map(v => { const c = el('td', { textContent: pct(v, 0) }); c.style.background = `color-mix(in oklab, var(--s1) ${Math.round(75 * v)}%, var(--sup))`; return c; })))));
const pf = (i, t) => pct(D.perfil.find(l => l.i === i).v[t - 1], 0);
$('r-perfil-ler').replaceChildren(el('p', {}, neg('Como ler. '), `Cada coluna é um tipo de região, e cada linha, uma privação. Quanto mais forte a cor, mais domicílios têm aquela privação.`), el('ul', {},
  li(neg('Moradia: '), `é o que separa Extrema de Crítica. Paredes ou cobertura precárias (linha “Material”) atingem ${pf('Material', 1)} dos domicílios em uma e ${pf('Material', 2)} na outra.`),
  li(neg('Saneamento e renda: '), `são as que mais caem. Vão de ${pf('Saneamento', 1)} e ${pf('Renda', 1)} em Extrema para ${pf('Saneamento', 7)} e ${pf('Renda', 7)} em Residual.`),
  li(neg('Emprego: '), `é a que menos cede. Ainda atinge ${pf('Emprego', 7)} dos domicílios em Residual.`)));
function convergencia() {
  const { mais, menos } = D.alcance, g = $('r-conv'), q = quadro(g.clientWidth || 400, 250, 0, .6, .1, v => num(v, 1)), dist = mais.map((v, i) => v - menos[i]), vezes = mais.map((v, i) => v / menos[i]), queda = x => num(100 * (1 - x[U] / x[I80]), 0) + '%';
  linha(q, mais, 'var(--c2)'); linha(q, menos, 'var(--c1)'); ANOS.forEach(a => q.t(q.x(a), q.A - 6, a, { 'text-anchor': 'middle' }));
  [mais, menos].forEach(x => q.t(q.x(2022) + 9, q.y(x[U]) + 4, num(x[U], 2), { class: 'fim' }));
  q.s.addEventListener('pointermove', v => { const px = v.clientX - q.s.getBoundingClientRect().left, i = ANOS.reduce((b, a, j) => Math.abs(q.x(a) - px) < Math.abs(q.x(ANOS[b]) - px) ? j : b, 0); mostrar(v, String(ANOS[i]), [[num(mais[i], 3), 'nas mais pobres em 1980'], [num(menos[i], 3), 'nas menos pobres em 1980'], [num(dist[i], 3), 'de distância'], [num(vezes[i]) + ' vezes', 'maior nas mais pobres']]); });
  q.s.addEventListener('pointerleave', sumir); g.replaceChildren(q.s);
  $('r-conv-ler').replaceChildren(el('p', {}, neg('Como ler. '), `Os dois grupos melhoraram, mas o mais pobre melhorou em ritmo mais lento: de 1980 a 2022, o MPI caiu ${queda(mais)} nele e ${queda(menos)} no outro.`), el('ul', {},
    li(neg('A distância diminuiu: '), `de ${num(dist[I80], 3)} em 1980 para ${num(dist[U], 3)} em 2022. Antes, de 1970 a 1980, tinha aumentado: era ${num(dist[0], 3)}.`),
    li(neg('A proporção aumentou: '), `em 1980, o MPI das mais pobres era ${num(vezes[I80])} vezes o das menos pobres. Em 2022, era ${num(vezes[U])} vezes.`)), el('p', { className: 'sec', textContent: 'Cada região conta igual na média, seja qual for a sua população.' }));
  $('r-conv-tab').replaceChildren(el('thead', {}, el('tr', {}, ...['Ano', 'Mais pobres', 'Menos pobres', 'Distância', 'Vezes'].map(x => el('th', { textContent: x })))), el('tbody', {}, ...ANOS.map((a, i) => el('tr', {}, ...[a, num(mais[i], 3), num(menos[i], 3), num(dist[i], 3), num(vezes[i])].map(x => el('td', { textContent: x }))))));
}
/* ---------- Explorar ---------- */
const X = D.explorar, UFS = { AC: 'Acre', AL: 'Alagoas', AM: 'Amazonas', AP: 'Amapá', BA: 'Bahia', CE: 'Ceará', DF: 'Distrito Federal', ES: 'Espírito Santo', GO: 'Goiás', MA: 'Maranhão', MG: 'Minas Gerais', MS: 'Mato Grosso do Sul', MT: 'Mato Grosso', PA: 'Pará', PB: 'Paraíba', PE: 'Pernambuco', PI: 'Piauí', PR: 'Paraná', RJ: 'Rio de Janeiro', RN: 'Rio Grande do Norte', RO: 'Rondônia', RR: 'Roraima', RS: 'Rio Grande do Sul', SC: 'Santa Catarina', SE: 'Sergipe', SP: 'São Paulo', TO: 'Tocantins' }, KS = X.cortes, AREA = ['Urbana', 'Rural'], min0 = t => t.toLowerCase();
// Atributos: nome, 'todos' no gênero certo, categorias, como aparecem no título e na frase, e aviso
const AT = [null,
  { id: 'sexo', n: 'Sexo do responsável', t: 'Todos', c: ['Homem', 'Mulher'], curto: c => 'responsável ' + min0(c), frase: c => ' com responsável ' + min0(c), nota: 'Leia “domicílios com responsável mulher”, e não “mulheres”. Mais casais passaram a declarar a mulher: ela era responsável em ' + MULHER + '.' },
  { id: 'cor', n: 'Cor ou raça do responsável', t: 'Todas', c: ['Branca', 'Preta', 'Parda', 'Amarela', 'Indígena'], curto: c => 'cor ou raça ' + min0(c), frase: c => ' com responsável de cor ou raça ' + min0(c), nota: 'O Censo de 1970 não traz cor ou raça, e o de 1980 não tinha a categoria indígena. Amarelos e indígenas são grupos pequenos: em muitos estados, não aparecem.' },
  { id: 'arranjo', n: 'Arranjo do domicílio', t: 'Todos', c: ['Casal com filhos', 'Casal sem filhos', 'Monoparental', 'Unipessoal', 'Outros'], curto: c => c === 'Outros' ? 'outros arranjos' : min0(c), frase: (c, i) => [' formados por casal com filhos', ' formados por casal sem filhos', ' monoparentais', ' de uma pessoa só', ' de outros arranjos'][i] },
  { id: 'idade', n: 'Idade do responsável', t: 'Todas', c: ['Até 29 anos', '30 a 44 anos', '45 a 59 anos', '60 anos ou mais'], curto: c => 'responsável de ' + min0(c), frase: c => ' com responsável de ' + min0(c) },
  { id: 'moradores', n: 'Número de moradores', t: 'Todos', c: ['1', '2', '3', '4', '5 ou mais'], curto: (c, i) => c + (i ? ' moradores' : ' morador'), frase: (c, i) => ' com ' + (i === 4 ? '5 moradores ou mais' : c + (i ? ' moradores' : ' morador')) }];
const MED = { H: ['% de pobres (H)', 'Domicílios pobres'], A: ['Intensidade (A)', 'Privações de quem é pobre'], M: ['MPI', 'MPI'] };
const PADRAO = () => ({ l: 'Brasil', a: U, s: 0, t: 0, c: 0, k: KS.indexOf(25), m: 'H' }), E = PADRAO();
const PREP = { AC: 'no', AL: 'em', AM: 'no', AP: 'no', BA: 'na', CE: 'no', DF: 'no', ES: 'no', GO: 'em', MA: 'no', MG: 'em', MS: 'em', MT: 'em', PA: 'no', PB: 'na', PE: 'em', PI: 'no', PR: 'no', RJ: 'no', RN: 'no', RO: 'em', RR: 'em', RS: 'no', SC: 'em', SE: 'em', SP: 'em', TO: 'no' };
const nomeLocal = l => UFS[l] || (l === 'RM Total' ? 'Nove metrópoles' : l.startsWith('RM ') ? 'Metrópole: ' + l.slice(3) : l);
const emLocal = l => UFS[l] ? `${PREP[l]} ${UFS[l]}` : l === 'RM Total' ? 'nas nove metrópoles' : l.startsWith('RM ') ? `na metrópole ${l === 'RM Rio de Janeiro' ? 'do' : 'de'} ${l.slice(3)}` : 'no ' + l;
// Cada recorte publicado é um texto curto: amostra, H e MPI por corte e os 13 indicadores. O que não está aqui está oculto
const p36 = (t, i, n) => { const x = t.slice(i, i + n); return x[0] === '-' ? null : parseInt(x, 36); }, NK = KS.length;
const celula = (l, a, f) => X.recortes[l] && X.recortes[l][a + f.join('')] || null;
const valor = (l, a, f, m = E.m, k = E.k) => { const t = celula(l, a, f); if (!t) return null; const h = p36(t, 4 + 4 * k, 4) / 1e5, i = p36(t, 4 + 4 * (NK + k), 4) / 1e5; return m === 'H' ? h : m === 'M' ? i : h ? i / h : null; };
const privado = (l, a, f, i) => { const t = celula(l, a, f), v = t ? p36(t, 4 + 8 * NK + 2 * i, 2) : null; return v == null ? null : v / 1000; }, amostra = (l, a, f) => { const t = celula(l, a, f); return t ? p36(t, 0, 4) * 100 : null; };
const Z = [0, 0, 0], F = () => E.c ? [E.s, E.t, E.c] : [E.s, 0, 0], mostraMed = (v, m = E.m) => m === 'M' ? num(v, 3) : pct(v), milhar = v => String(v).replace(/\B(?=(\d{3})+$)/g, '.');
const filtrado = () => E.s || E.c, soBrasil = () => E.l === 'Brasil' && !filtrado(), abre = () => E.t && !E.c;
const descrever = () => `domicílios${['', ' urbanos', ' rurais'][E.s]}${E.c ? AT[E.t].frase(AT[E.t].c[E.c - 1], E.c - 1) : ''}`;
const curto = () => [nomeLocal(E.l), E.s && min0(AREA[E.s - 1]), E.c && AT[E.t].curto(AT[E.t].c[E.c - 1], E.c - 1)].filter(Boolean).join(', ');
const corteTxt = k => KS[k] === 33 ? 'um terço' : KS[k] === 67 ? 'dois terços' : KS[k] + '%';
// Faixas de cor do mapa, fixas em todos os anos
const FXE = { H: [[.15, .3, .45, .6, .8], ['menos de 15%', '15% a menos de 30%', '30% a menos de 45%', '45% a menos de 60%', '60% a menos de 80%', '80% ou mais']], A: [[.3, .35, .4, .45, .5], ['menos de 30%', '30% a menos de 35%', '35% a menos de 40%', '40% a menos de 45%', '45% a menos de 50%', '50% ou mais']], M: [[.05, .1, .2, .33, .5], FX] };
const faixa = v => FXE[E.m][0].filter(c => v >= c).length + 1, SEM = 'Oculto ou sem dado';
const eMapa = sv('svg', { viewBox: `-3 -3 ${M.largura + 6} ${M.altura + 6}` }), eForma = {}; Object.keys(M.uf).forEach(u => { const p = eForma[u] = sv('path', { d: M.uf[u], 'fill-rule': 'evenodd' }); eMapa.append(p); p.addEventListener('pointermove', e => { const v = valor(u, E.a, F()); mostrar(e, `${UFS[u]}, ${ANOS[E.a]}`, v == null ? [[SEM, '']] : [[pct(valor(u, E.a, F(), 'H')), 'de domicílios pobres (H)'], [pct(valor(u, E.a, F(), 'A')), 'das privações, entre os pobres (A)'], [num(valor(u, E.a, F(), 'M'), 3), 'de MPI']]); }); p.addEventListener('pointerleave', sumir); p.addEventListener('click', () => { E.l = u; sumir(); explorar(); }); });
const eReal = sv('path', { class: 'realce' }); eMapa.append(eReal); $('e-mapa').append(eMapa);
const opc = (v, n) => el('option', { value: v, textContent: n });
{ const g = (n, ls) => { const o = el('optgroup', { label: n }); o.append(...ls.map(l => opc(l, l.startsWith('RM ') && l !== 'RM Total' ? l.slice(3) : nomeLocal(l)))); return o; }, ord = (a, b) => nomeLocal(a).localeCompare(nomeLocal(b), 'pt');
  $('e-l').append(opc('Brasil', 'Brasil'), g('Regiões', ['Norte', 'Nordeste', 'Sudeste', 'Sul', 'Centro-Oeste']), g('Estados', Object.keys(UFS).sort(ord)), g('Metrópoles', ['RM Total', ...Object.keys(X.recortes).filter(l => l.startsWith('RM ') && l !== 'RM Total').sort(ord)]));
  $('e-l').onchange = e => { E.l = e.target.value; explorar(); }; $('e-s').append(opc(0, 'Todas'), ...AREA.map((n, i) => opc(i + 1, n))); $('e-s').onchange = e => { E.s = +e.target.value; explorar(); };
  $('e-t').append(opc(0, 'Escolha uma característica'), ...AT.slice(1).map((x, i) => opc(i + 1, x.n))); $('e-t').onchange = e => { E.t = +e.target.value; E.c = 0; explorar(); }; $('e-c').onchange = e => { E.c = +e.target.value; explorar(); };
  $('e-k').append(...KS.map((k, i) => opc(i, `${corteTxt(i)} das privações${k === 25 ? ' (padrão)' : ''}`))); $('e-k').onchange = e => { E.k = +e.target.value; explorar(); };
  $('e-limpar').onclick = () => { Object.assign(E, PADRAO()); explorar(); }; }
const aviso = (b, t) => { const o = b.textContent; b.textContent = t; setTimeout(() => { b.textContent = o; }, 1800); };
$('e-link').onclick = async e => { const b = e.currentTarget; if (b.textContent !== 'Copiar link') return; try { await navigator.clipboard.writeText(location.href); aviso(b, 'Link copiado'); } catch (x) { aviso(b, 'Copie da barra de endereço'); } };
$('e-csv').onclick = () => { const v = (x, c) => x == null ? '' : x.toFixed(c).replace('.', ','), ls = [['recorte', 'ano', 'corte', 'H', 'A', 'MPI', 'domicilios_na_amostra', ...X.indicadores.map(i => i[0])], ...ANOS.map((a, i) => [curto(), a, KS[E.k] + '%', v(valor(E.l, i, F(), 'H'), 4), v(valor(E.l, i, F(), 'A'), 4), v(valor(E.l, i, F(), 'M'), 4), amostra(E.l, i, F()) ?? '', ...X.indicadores.map((_, j) => v(privado(E.l, i, F(), j), 3))])];
  const u = URL.createObjectURL(new Blob(['\ufeff' + ls.map(l => l.map(c => /[;"\n]/.test(c) ? `"${c}"` : c).join(';')).join('\r\n')], { type: 'text/csv;charset=utf-8' })), a = el('a', { href: u, download: 'mpi_censo_recorte.csv' }); a.click(); setTimeout(() => URL.revokeObjectURL(u), 2000); };
function lerLink() { location.hash.slice(1).split(';').slice(1).forEach(p => { const [c, v] = p.split('=').map(decodeURIComponent); if (c === 'l' && X.recortes[v]) E.l = v; if (c === 'a' && ANOS.includes(+v)) E.a = ANOS.indexOf(+v); if (c === 's' && /^[0-2]$/.test(v)) E.s = +v; if (c === 'por') { const i = AT.findIndex(x => x && x.id === v); if (i > 0) E.t = i; } if (c === 'c' && E.t && /^[0-9]$/.test(v) && +v <= AT[E.t].c.length) E.c = +v; if (c === 'k' && KS.includes(+v)) E.k = KS.indexOf(+v); if (c === 'm' && MED[v]) E.m = v; }); }
function gravarLink() { try { history.replaceState(null, '', `#explorar;l=${encodeURIComponent(E.l)};a=${ANOS[E.a]};s=${E.s}${E.t ? `;por=${AT[E.t].id};c=${E.c}` : ''};k=${KS[E.k]};m=${E.m}`); } catch (e) {} }
const escala = (vs, m) => { const x = Math.max(...vs.filter(v => v != null), m === 'M' ? .05 : .1), p = m === 'M' ? (x > .3 ? .1 : x > .1 ? .05 : .02) : (x > .5 ? .2 : x > .2 ? .1 : .05); return [Math.min(m === 'M' ? 1 : 1, Math.ceil(x / p - 1e-9) * p), p]; };
const legendaE = id => $(id).replaceChildren(...[[curto(), 'var(--s1)'], ...(soBrasil() ? [] : [['Brasil, todos os domicílios', 'var(--fundo)']])].map(([t, c]) => { const q = el('i', { className: 'traco' }); q.style.background = c; return el('span', {}, q, t); }));
const perto = (q, n, x, v) => { const r = q.s.getBoundingClientRect(), px = (v.clientX - r.left) * q.L / r.width; return [...Array(n).keys()].reduce((b, j) => Math.abs(x(j) - px) < Math.abs(x(b) - px) ? j : b, 0); };
$('e-lacuna').textContent = `Em 1970, o índice tende a subestimar a pobreza, porque faltam proteção social e telefone. Até 2010, o índice conta energia e bens, que o Censo de 2022 não mediu. Uma pequena parte da queda de 2010 a 2022 vem daí: no Brasil, ${num(D.lacuna_2010)} ponto da % de pobres.`;
function explorar() {
  gravarLink(); $('e-l').value = E.l; $('e-s').value = E.s; $('e-t').value = E.t; const at = AT[E.t], cs = $('e-c'); cs.replaceChildren(...(at ? [opc(0, at.t), ...at.c.map((n, i) => opc(i + 1, n))] : [opc(0, '–')])); cs.value = E.c; cs.disabled = !at; $('e-crot').classList.toggle('apagado', !at); $('e-cnome').textContent = at ? at.n : 'Categoria'; $('e-nota').textContent = at && at.nota || ''; $('e-nota').hidden = !(at && at.nota); $('e-k').value = E.k;
  botoes('e-ano', ANOS.map((a, i) => [i, a]), E.a, i => { E.a = i; explorar(); }); botoes('e-med', Object.entries(MED).map(([k, v]) => [k, v[0]]), E.m, m => { E.m = m; explorar(); });
  const ano = ANOS[E.a], h = valor(E.l, E.a, F(), 'H'), a = valor(E.l, E.a, F(), 'A'), i = valor(E.l, E.a, F(), 'M'), n = amostra(E.l, E.a, F()), hb = valor('Brasil', E.a, Z, 'H'), ab = valor('Brasil', E.a, Z, 'A'), ib = valor('Brasil', E.a, Z, 'M');
  $('e-titulo').textContent = `${curto()}, ${ano}`; $('e-sub').textContent = n == null ? 'Sem resultado para este recorte.' : `Cerca de ${milhar(n)} domicílios na amostra.${n < 400 ? ' Amostra pequena: a margem típica de H é de 7 pontos.' : n < 1000 ? ' A margem típica de H é de 4 pontos.' : ''}`;
  const br = v => soBrasil() ? '' : `Brasil: ${v}`, tile = (r, v, s) => el('div', {}, el('div', { className: 'rot', textContent: r }), el('div', { className: 'valor', textContent: v }), el('div', { className: 'rot', textContent: s }));
  $('e-num').replaceChildren(tile('Domicílios pobres (H)', pct(h), br(pct(hb))), tile('Intensidade (A)', pct(a), br(pct(ab))), tile('MPI = H × A', num(i, 3), br(num(ib, 3))));
  if (n == null) $('e-frase').replaceChildren(el('p', {}, neg('Por que não aparece? '), E.t === 2 && E.c && E.a === I70 ? 'O Censo de 1970 não traz cor ou raça. Escolha outro ano.' : E.t === 2 && E.c === 5 && E.a === I80 ? "O Censo de 1980 não tinha a categoria indígena. Escolha outro ano." : "A amostra tem menos de 200 domicílios, ou o recorte está oculto por sigilo. Escolha Todos ou um local maior."));
  else { const dif = (Math.round(1000 * h) - Math.round(1000 * hb)) / 10; $('e-frase').replaceChildren(el('p', {}, neg('Como ler. '), `Em ${ano}, ${emLocal(E.l)}, entre ${filtrado() ? 'os ' + descrever() : 'todos os domicílios'}:`), el('ul', {},
    li(neg('Quantos são pobres (H): '), `${pct(h)} têm ao menos ${corteTxt(E.k)} das privações.${soBrasil() ? '' : Math.abs(dif) < .05 ? ' É o mesmo que no Brasil.' : ` São ${pts(dif)} a ${dif > 0 ? 'mais' : 'menos'} que no Brasil.`}`),
    li(neg('O quanto são pobres (A): '), a == null ? 'não há pobres neste recorte.' : `quem é pobre tem, em média, ${pct(a)} das privações.`),
    li(neg('As duas coisas juntas (MPI): '), `${num(i, 3)}. Vai de 0, sem pobreza, a 1, com todos os domicílios privados de tudo.`))); }
  // Evolução: com “Todos”, uma linha por categoria
  const S = ANOS.map((_, j) => valor(E.l, j, F())), B = ANOS.map((_, j) => valor('Brasil', j, Z)), varias = abre(), G = varias ? at.c.map((n, i) => ({ n: AT[E.t].id === 'moradores' ? at.curto(n, i) : n, cor: `var(--c${i + 1})`, v: ANOS.map((_, j) => valor(E.l, j, [E.s, E.t, i + 1])) })) : [{ n: curto(), cor: 'var(--s1)', v: S }];
  if (varias) G.unshift({ n: `Total: ${curto()}`, cor: 'var(--fundo)', v: S }); else if (!soBrasil()) G.unshift({ n: 'Brasil, todos os domicílios', cor: 'var(--fundo)', v: B });
  const [max, passo] = escala(G.flatMap(g => g.v), E.m), c1 = $('e-evo'), q = quadro(c1.clientWidth || 900, 300, 0, max, passo, v => E.m === 'M' ? num(v, 2) : num(100 * v, 0) + '%');
  $('e-t1').textContent = `${MED[E.m][1]}: como mudou?`; $('e-s1').textContent = varias ? `Uma linha para cada grupo, ${emLocal(E.l)}${E.s ? ', área ' + min0(AREA[E.s - 1]) : ''}. Escolha uma categoria para ver só ela, ao lado do Brasil.` : 'Os seis Censos. O círculo vazio, em 1970, é aproximado. O Brasil aparece com todos os domicílios, sem filtros.';
  $('e-leg').replaceChildren(...G.map(g => { const k = el('i', { className: 'traco' }); k.style.background = g.cor; return el('span', {}, k, g.n); }));
  q.s.append(sv('line', { x1: q.x(ano), x2: q.x(ano), y1: q.m.t, y2: q.A - q.m.b, stroke: 'var(--eixo)', 'stroke-dasharray': '3 4' })); G.forEach(g => linha(q, g.v, g.cor, g.cor === 'var(--fundo)' ? 2 : 2.5)); ANOS.forEach(x => q.t(q.x(x), q.A - 6, x, { 'text-anchor': 'middle' }));
  if (!varias && S[U] != null) q.t(q.x(2022) + 9, q.y(S[U]) + 4, E.m === 'M' ? num(S[U], 2) : pct(S[U], 0), { class: 'fim' });
  q.s.addEventListener('pointermove', v => { const j = perto(q, ANOS.length, k => q.x(ANOS[k]), v); mostrar(v, String(ANOS[j]), G.map(g => [g.v[j] == null ? 'Oculto' : mostraMed(g.v[j]), g.n])); }); q.s.addEventListener('pointerleave', sumir); c1.replaceChildren(q.s);
  $('e-tab').replaceChildren(...(varias ? [el('thead', {}, el('tr', {}, ...['Grupo', ...ANOS].map(t => el('th', { textContent: t })))), el('tbody', {}, ...G.map(g => el('tr', {}, el('td', { textContent: g.n }), ...g.v.map(v => el('td', { textContent: v == null ? 'oculto' : mostraMed(v) })))))]
    : [el('thead', {}, el('tr', {}, ...['Ano', 'H', 'A', 'MPI', 'Amostra', 'H, Brasil', 'A, Brasil', 'MPI, Brasil'].map(t => el('th', { textContent: t })))), el('tbody', {}, ...ANOS.map((x, j) => el('tr', {}, ...[x, pct(valor(E.l, j, F(), 'H')), pct(valor(E.l, j, F(), 'A')), num(valor(E.l, j, F(), 'M'), 3), amostra(E.l, j, F()) == null ? '–' : milhar(amostra(E.l, j, F())), pct(valor('Brasil', j, Z, 'H')), pct(valor('Brasil', j, Z, 'A')), num(valor('Brasil', j, Z, 'M'), 3)].map(t => el('td', { textContent: t })))))]));
  // Mapa dos estados
  $('e-t2').textContent = `${MED[E.m][1]} em cada estado, ${ano}`; Object.keys(eForma).forEach(u => { const v = valor(u, E.a, F()); eForma[u].style.fill = v == null ? 'var(--vazio)' : `var(--p${faixa(v)})`; }); eReal.setAttribute('d', UFS[E.l] ? M.uf[E.l] : '');
  $('e-mleg').replaceChildren(...[...FXE[E.m][1].map((t, j) => [t, `var(--p${j + 1})`]), [SEM, 'var(--vazio)']].map(([t, c]) => { const k = el('i', { className: 'quad' }); k.style.background = c; return el('span', {}, k, t); }));
  const us = Object.keys(UFS).map(u => [u, valor(u, E.a, F())]), com = us.filter(u => u[1] != null).sort((x, y) => y[1] - x[1]), item = ([u, v]) => { const b = el('button', { type: 'button', className: 'item' }, el('span', { textContent: UFS[u] }), el('b', { textContent: mostraMed(v) })); if (u === E.l) b.style.background = 'var(--lavagem)'; b.onclick = () => { E.l = u; explorar(); }; return b; };
  $('e-lado').replaceChildren(...(com.length > 10 ? [el('h3', { textContent: 'Mais altos' }), ...com.slice(0, 5).map(item), el('h3', { textContent: 'Mais baixos', style: 'margin-top:14px' }), ...com.slice(-5).map(item)] : [el('h3', { textContent: 'Do mais alto ao mais baixo' }), ...com.map(item)]), el('p', { className: 'sec', textContent: com.length < 27 ? `${27 - com.length} ${com.length === 26 ? 'estado oculto ou sem dado' : 'estados ocultos ou sem dado'}.` : '' }));
  // Grupos
  $('e-t3').textContent = `${MED[E.m][1]} entre os grupos, ${emLocal(E.l)}${E.s ? ', área ' + min0(AREA[E.s - 1]) : ''}, ${ano}`; const QD = [0, ...AT.slice(1).map((_, i) => i + 1)].sort((x, y) => (y === E.t) - (x === E.t) || x - y), G4 = QD.map(d => d ? { n: AT[d].n, on: E.t === d ? E.c : 0, g: AT[d].c.map((t, j) => [t, [E.s, d, j + 1]]) } : { n: 'Área', on: E.s, g: AREA.map((t, j) => [t, E.c ? [j + 1, E.t, E.c] : [j + 1, 0, 0]]) }).map(b => ({ ...b, g: b.g.map(([t, f]) => [t, valor(E.l, E.a, f), amostra(E.l, E.a, f)]) })), mg = E.m === 'M' ? escala(G4.flatMap(b => b.g).map(x => x[1]), 'M')[0] : E.m === 'H' ? 1 : .8;
  $('e-gru').replaceChildren(...G4.map(({ n, on, g }) => el('div', {}, el('h3', { textContent: n }), ...g.map(([t, v, k], j) => { const b = el('i'); b.style.width = v == null ? 0 : Math.max(.5, 100 * v / mg) + '%'; b.style.opacity = on && on !== j + 1 ? .4 : 1; const r = el('div', { className: 'gru' }, el('span', { textContent: t }), el('div', {}, b), v == null ? el('span', { className: 'rot', textContent: E.a === I70 && n.startsWith('Cor') ? 'não há' : 'oculto' }) : el('b', { textContent: mostraMed(v) })); comDica(r, t, v == null ? [[SEM, '']] : [[mostraMed(v), MED[E.m][0]], [milhar(k), 'domicílios na amostra, cerca de']]); return r; }))));
  // Indicadores
  $('e-t4').textContent = `Do que os domicílios são privados: ${curto()}, ${ano}`; const dims = [...new Set(X.indicadores.map(x => x[1]))]; $('e-ind').replaceChildren(...dims.map(d => el('div', {}, el('h3', { textContent: d }), ...X.indicadores.map((x, j) => [...x, j]).filter(x => x[1] === d).map(([t, , j]) => { const v = privado(E.l, E.a, F(), j), w = privado('Brasil', E.a, Z, j), falta = E.a === U && (t === 'Energia' || t === 'Bens') || E.a === I70 && t === 'Proteção social', p = el('div', { className: 'pista cheia' });
    if (v != null) { const b = el('i', { className: 'bar' }); b.style.width = 100 * v + '%'; p.append(b); } if (w != null && !soBrasil()) { const m = el('i', { className: 'marca' }); m.style.left = 100 * w + '%'; p.append(m); }
    const r = el('div', { className: 'ind' }, el('span', { textContent: t }), p, el('span', {}, falta ? 'não medido' : v == null ? 'oculto' : el('b', { textContent: pct(v) }))); comDica(r, t, falta ? [['Não medido', 'em ' + ano]] : [[v == null ? SEM : pct(v), v == null ? '' : 'no recorte'], [pct(w), 'no Brasil']]); return r; }))));
  // Corte
  const K = KS.map((_, k) => valor(E.l, E.a, F(), 'H', k)), KB = KS.map((_, k) => valor('Brasil', E.a, Z, 'H', k)), c2 = $('e-cor'), z = quadro(c2.clientWidth || 900, 250, 0, 1, .2, v => num(100 * v, 0) + '%'), xk = k => z.m.l + 14 + (KS[k] - 10) / 57 * (z.L - z.m.l - z.m.r - 14); legendaE('e-kleg');
  z.s.append(sv('line', { x1: xk(E.k), x2: xk(E.k), y1: z.m.t, y2: z.A - z.m.b, stroke: 'var(--eixo)', 'stroke-dasharray': '3 4' })); [...(soBrasil() ? [] : [[KB, 'var(--fundo)']]), [K, 'var(--s1)']].forEach(([v, c]) => { if (v[0] == null) return; z.s.append(sv('path', { d: 'M' + v.map((y, k) => xk(k) + ' ' + z.y(y)).join('L'), fill: 'none', stroke: c, 'stroke-width': 2.5 }), ...v.map((y, k) => sv('circle', { cx: xk(k), cy: z.y(y), r: 4, fill: c, stroke: 'var(--sup)', 'stroke-width': 2 }))); });
  KS.forEach((k, j) => z.t(xk(j), z.A - 6, k + '%', { 'text-anchor': 'middle' })); z.s.addEventListener('pointermove', v => { const j = perto(z, NK, xk, v); mostrar(v, `Ao menos ${corteTxt(j)} das privações`, [[K[j] == null ? SEM : pct(K[j]), K[j] == null ? '' : 'de pobres no recorte'], ...(soBrasil() ? [] : [[pct(KB[j]), 'no Brasil']])]); }); z.s.addEventListener('pointerleave', sumir); c2.replaceChildren(z.s);
}
botoes('d-op', COMP.map(c => [c, c]), c0, c => { c0 = c; diferenca(); }); botoes('r-vista', [['mpi', 'MPI comparável'], ['tipo', 'Tipos'], ['concentracao', 'Concentração']], vista, v => { vista = v; pintar(); }); botoes('r-ano', ANOS.map((a, i) => [i, a]), ano, i => { ano = i; pintar(); });
const desenhar = a => { if (a === 'explorar') explorar(); if (a === 'comparar') { comparar(); diferenca(); } if (a === 'regioes') { pintar(); convergencia(); } };
lerLink(); let aba = location.hash.slice(1).split(';')[0]; if (!['explorar', 'comparar', 'regioes'].includes(aba)) aba = 'explorar';
const abrir = a => { aba = a; try { history.replaceState(null, '', '#' + a); } catch (e) {} document.querySelectorAll('[data-painel]').forEach(p => p.hidden = p.dataset.painel !== a); document.querySelectorAll('[data-aba]').forEach(b => b.setAttribute('aria-selected', b.dataset.aba === a)); desenhar(a); };
document.querySelectorAll('[data-aba]').forEach(b => b.onclick = () => abrir(b.dataset.aba)); let L = 0; addEventListener('resize', () => { if (innerWidth !== L) { L = innerWidth; desenhar(aba); } }); abrir(aba);
})();
