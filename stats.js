// ══════════════════════════════════════════════
//  ESTADÍSTICAS
// ══════════════════════════════════════════════
let statsTab = 'general';
let statsSemana = '';   // lunes de la semana elegida (YYYY-MM-DD), 'total' o '' = la última con vacantes
function switchStatsTab(tab, btn) {
    statsTab = tab;
    document.querySelectorAll('#view-stats .page-tab').forEach(b => b.classList.toggle('active', b === btn));
    renderStats(tab);
}
function elegirSemanaStats(sem) { statsSemana = sem; renderStats(statsTab); }

// Semana de una vacante = lunes a domingo en que se cargó en el portal
function semanaDe(b) {
    const d = b.creado ? new Date(b.creado) : b.inicio ? new Date(b.inicio + 'T12:00:00') : null;
    if (!d || isNaN(d)) return '';
    const lunes = new Date(d.getFullYear(), d.getMonth(), d.getDate() - (d.getDay() + 6) % 7);
    return fechaLocalISO(lunes);
}
function etiquetaSemana(lunes) {
    const [y, m, d] = lunes.split('-').map(Number);
    return `${fmtFechaCorta(lunes)} al ${fmtFechaCorta(fechaLocalISO(new Date(y, m - 1, d + 6)))}`;
}

// Cumplimiento = cubiertas (Cerrada/Finalizada) sobre el total, sin contar las Canceladas
function metricas(lista) {
    const validas = lista.filter(b => b.status !== 'Cancelada' && cuentaComoActiva(b));
    const cub = validas.filter(cubierta).length;
    return { total: validas.length, cubiertas: cub, pendientes: validas.length - cub, pct: validas.length ? Math.round(cub / validas.length * 100) : 0 };
}
function agrupar(lista, key) {
    const m = {};
    lista.forEach(b => { const k = (typeof key === 'function' ? key(b) : b[key]) || 'Sin dato'; (m[k] = m[k] || []).push(b); });
    return m;
}
// extra: { clave: [hechas, total] } que se suma a lo del portal (meses de la planilla de cumplimiento)
function barrasCumplimiento(grupos, claseFill = '', conFoto = false, extra = {}) {
    const claves = [...new Set([...Object.keys(grupos), ...Object.keys(extra)])];
    const filas = claves.map(k => {
        const m = metricas(grupos[k] || []), x = extra[k] || [0, 0];
        const total = m.total + x[1], cubiertas = m.cubiertas + x[0];
        return { k, total, cubiertas, pendientes: total - cubiertas, pct: total ? Math.round(cubiertas / total * 100) : 0 };
    }).filter(f => f.total)
        .sort((a, b) => b.pendientes - a.pendientes || a.k.localeCompare(b.k));
    return filas.length ? filas.map(f => `
        <div class="bar-row"><div class="bar-row-top"><span>${conFoto && equipo.some(e => e.nombre === f.k) ? avatarHtml(f.k, 'avatar-barra') : ''}${esc(f.k)}</span>
            <span>${f.cubiertas}/${f.total} · ${f.pct}%${f.pendientes ? ` · <span style="color:var(--red)">${f.pendientes} pend.</span>` : ''}</span></div>
            <div class="bar-track"><div class="bar-fill ${claseFill}" style="width:${f.pct}%${conFoto && equipo.some(e => e.nombre === f.k) ? ';background:' + colorDe(f.k) : ''}"></div></div></div>`).join('')
        : '<span class="tip">Sin datos</span>';
}

// ── Demora por selector (días hábiles) ──
//  Selección = tramo del selector: apertura → enviado al zonal (o ingreso). Total = todo el proceso.
//  Las abiertas cuentan hasta hoy; las cerradas sin fechas de envío ni ingreso no entran (no hay dato).
function demoraPorSelector(lista) {
    const filas = Object.entries(agrupar(lista.filter(b => b.status !== 'Cancelada' && cuentaComoActiva(b)), 'selector')).map(([k, l]) => {
        const ts = l.map(b => ({ b, t: tramosDemora(b) })).filter(x => !x.t.t1Run || vacanteAbierta(x.b));
        if (!ts.length) return null;
        const prom = f => Math.round(ts.reduce((a, x) => a + f(x.t), 0) / ts.length * 10) / 10;
        return { k, n: ts.length, sel: prom(t => t.t1), total: prom(t => t.total), max: Math.max(...ts.map(x => x.t.t1)),
            enCurso: ts.filter(x => x.t.t1Run).length };
    }).filter(Boolean).sort((a, b) => b.sel - a.sel || a.k.localeCompare(b.k));
    if (!filas.length) return '<span class="tip">Sin datos</span>';
    const tope = Math.max(...filas.map(f => f.sel), 1);
    return `<div class="tip" style="font-style:normal;margin-bottom:10px">Promedio en días hábiles desde la apertura hasta enviar al zonal. Las abiertas cuentan hasta hoy.</div>` +
        filas.map(f => { const conFoto = equipo.some(e => e.nombre === f.k); return `
        <div class="bar-row" title="${esc(f.k)}: ${f.n} vacantes · máx. ${f.max} hd en selección · ${f.total} hd de proceso total en promedio">
            <div class="bar-row-top"><span>${conFoto ? avatarHtml(f.k, 'avatar-barra') : ''}${esc(f.k)}</span>
                <span><span class="demora-badge ${demoraClass(f.sel, DEMORA_LIMITE_OTROS)}">${f.sel} hd</span> · total ${f.total} hd · ${f.n} vac.${f.enCurso ? ` · <span style="color:var(--red)">${f.enCurso} sin enviar</span>` : ''}</span></div>
            <div class="bar-track"><div class="bar-fill" style="width:${Math.max(2, f.sel / tope * 100)}%${conFoto ? ';background:' + colorDe(f.k) : ''}"></div></div></div>`; }).join('');
}

// ── Batería por marca: tres criterios ──
//  Completadas: ya COMUNICADO (la vacante quedó cubierta).
//  En proceso: confirmó asistencia al onboarding (o ya está en HUELLA).
//  Pendientes: todavía sin ese avance.
const SEGMENTOS_BATERIA = [
    { k: 'completadas', lbl: 'Completadas · comunicado', clase: 'seg-ok' },
    { k: 'proceso', lbl: 'En proceso · confirmó onboarding', clase: 'seg-ingresar' },
    { k: 'pendientes', lbl: 'Pendientes · sin avance', clase: 'seg-pend' }
];
const confirmoOnboarding = b => !!b.onb_confirmado || normTxt(b.altas_rrhh) === 'CONFIRMA ONB' || b.estado === 'HUELLA';
function partesBateria(lista) {
    const v = lista.filter(b => b.status !== 'Cancelada' && cuentaComoActiva(b));
    const r = { total: v.length, completadas: 0, proceso: 0, pendientes: 0 };
    v.forEach(b => {
        if (b.estado === 'COMUNICADO' || cubierta(b)) r.completadas++;
        else if (confirmoOnboarding(b)) r.proceso++;
        else r.pendientes++;
    });
    r.pct = r.total ? Math.round(r.completadas / r.total * 100) : 0;
    return r;
}
const pctDe = (n, t) => t ? Math.round(n / t * 100) : 0;

// Batería viva: se llena de abajo hacia arriba (completadas y en proceso), con ola y burbujas.
// Menos del 20% completado = carga baja (roja); con gente confirmada para onboarding aparece el rayo.
const EMOJI_MARCA = { 'Hamburguesas Extremas': '🍔', 'Sabores Express': '🥟' };
const BURBUJAS = [[14, 8, 0], [34, 5, 1.1], [52, 10, 2.2], [68, 6, .6], [82, 8, 1.7], [24, 4, 2.9]];
function estadoBateria(r) {
    if (!r.total) return ['Sin vacantes en el período', 'bat-chip-carga'];
    if (r.pct === 100) return ['✅ Completa', 'bat-chip-ok'];
    if (r.pct >= 80) return ['🔋 Casi llena', 'bat-chip-ok'];
    if (r.pct < 20) return [`🪫 Carga baja: faltan ${r.total - r.completadas}`, 'bat-chip-baja'];
    return ['🔋 Cargando', 'bat-chip-carga'];
}
function bateriaHtml(marca, lista) {
    const r = Array.isArray(lista) ? partesBateria(lista) : lista;   // lista de vacantes o partes ya calculadas
    const p = k => pctDe(r[k], r.total);
    const [estado, claseEstado] = estadoBateria(r);
    const baja = r.total && r.pct < 20;
    // Cada capa arranca donde termina la de abajo (con un respiro entre capas)
    const capa = (k, clase, base, extra = '') => r[k] ? `<div class="bat-capa ${clase}" data-alto="${p(k)}" data-base="${base}" style="height:0;bottom:0">${extra}</div>` : '';
    const ola = '<svg class="bat-ola" viewBox="0 0 320 12" preserveAspectRatio="none" aria-hidden="true"><path d="M0 6 Q20 0 40 6 T80 6 T120 6 T160 6 T200 6 T240 6 T280 6 T320 6 V12 H0 Z"></path></svg>';
    const burbujas = BURBUJAS.map(([x, t, d]) => `<span class="bat-burbuja" style="left:${x}%;width:${t}px;height:${t}px;animation-delay:${d}s"></span>`).join('');
    const baseProc = r.completadas ? `calc(${p('completadas')}% + 8px)` : '0px';
    return `<div class="bat-card">
        <div class="bat-viva ${baja ? 'bat-baja' : ''}" role="img" aria-label="${esc(marca)}: ${r.pct}% cubierto, ${r.completadas} de ${r.total} vacantes">
            <div class="bat-viva-polo"></div>
            <div class="bat-viva-cuerpo"><div class="bat-viva-interior">
                ${capa('proceso', 'bat-capa-ingresar', baseProc)}
                ${capa('completadas', 'bat-capa-ok', '0px', ola + `<div class="bat-burbujas">${burbujas}</div>`)}
            </div>${r.proceso ? '<div class="bat-rayo" aria-hidden="true">⚡</div>' : ''}</div>
        </div>
        <div class="bat-info">
            <div class="bat-card-titulo"><span class="bat-emoji" aria-hidden="true">${EMOJI_MARCA[marca] || '🍽️'}</span>${esc(marca)}</div>
            <div><div class="bat-num" data-pct="${r.pct}">${r.pct}%</div>
                <div class="bat-sub">${r.completadas} de ${r.total} vacantes completadas</div></div>
            <div class="bat-chips"><span class="bat-chip ${claseEstado}">${estado}</span>${r.proceso ? `<span class="bat-chip bat-chip-rayo">⚡ ${r.proceso} en proceso</span>` : ''}</div>
            <div class="bat-ref ${baja ? 'bat-baja' : ''}">${SEGMENTOS_BATERIA.map(s => `<div class="bat-ref-fila"><span><i class="bat-punto ${s.clase}"></i>${s.lbl}</span>
                <strong>${r[s.k]} · ${p(s.k)}%</strong></div>`).join('')}</div>
        </div>
    </div>`;
}

// ── Planilla de cumplimiento (tabla cumplimiento_planilla, la misma que lee el informe anual de Tortuguitas
//    con rpc/cumplimiento_vivo). Filas sin semana = meses anteriores al portal (ene-oct 2026); filas con
//    semana (lunes) = semanas cargadas en la planilla que se suman a lo del portal (p. ej. la del 23/11).
//    No separa por marca ni tiene "en proceso": cuando entra en el cálculo se muestra una sola batería.
let cumplPlanilla = null, _planillaCargando = false;
async function cargarPlanilla() {
    if (cumplPlanilla || _planillaCargando) return;
    _planillaCargando = true;
    try {
        const filas = await fetchTodo('cumplimiento_planilla', 'id, mes, semana, semana_txt, selector, enviados, total');
        cumplPlanilla = filas.map(x => ({ mes: x.mes, semana: x.semana || null, selector: x.selector, enviados: +x.enviados || 0, total: +x.total || 0 }));
    } catch (e) {
        console.warn('Planilla de cumplimiento:', msgError(e));
        cumplPlanilla = planillaRespaldo();
    }
    _planillaCargando = false;
    if (vistaActual === 'stats') renderStats(statsTab);
}
// Mientras carga (o sin red): el respaldo de cumplimiento-historico.js
const planillaRespaldo = () => (typeof CUMPLIMIENTO_HISTORICO !== 'undefined' ? CUMPLIMIENTO_HISTORICO : []).map(x => ({ ...x, semana: x.semana || null }));
const planilla = () => cumplPlanilla || planillaRespaldo();
const sumaPlanilla = filas => filas.reduce((a, x) => [a[0] + x.enviados, a[1] + x.total], [0, 0]);

// Tablas desplegables (por semana / por mes): se recuerda si quedaron abiertas en este navegador
// Arrancan cerradas (v2: descarta lo guardado cuando la de semanas venía abierta por defecto)
const _desplegado = { semanas: false, meses: false };
try { Object.assign(_desplegado, JSON.parse(localStorage.getItem('stats-desplegables-v2') || '{}')); } catch (e) { /* sin storage */ }
function toggleDesplegable(clave, el) {
    _desplegado[clave] = el.open;
    try { localStorage.setItem('stats-desplegables-v2', JSON.stringify(_desplegado)); } catch (e) { /* sin storage */ }
}
const resumenDesplegable = (hechas, total) => total ? `<span class="desp-res">${hechas}/${total} · <strong>${pctDe(hechas, total)}%</strong></span>` : '';

// Cumplimiento de cada semana por marca, con la fila Total al final (+ las semanas de la planilla en el Total)
const SEMANAS_EN_TABLA = 12;
function celdaSemana(lista, extra = [0, 0]) {
    const r = partesBateria(lista);
    const hechas = r.completadas + extra[0], total = r.total + extra[1], pct = pctDe(hechas, total);
    return total ? `<div class="sem-celda"><span>${hechas}/${total} · <strong>${pct}%</strong></span>
        <div class="bar-track"><div class="bar-fill" style="width:${pct}%"></div></div></div>` : '<span class="tip">—</span>';
}
function tablaSemanas(subset, semanas, marcas, elegida, plSem = []) {
    const fila = (clave, titulo, lista, extra) => `<tr class="${elegida === clave ? 'sem-fila-activa' : ''}" onclick="elegirSemanaStats('${clave}')">
        <td><strong>${titulo}</strong>${extra[1] ? ' <span class="tip">· + planilla</span>' : ''}</td>${marcas.length > 1 ? marcas.map(m => `<td>${celdaSemana(lista.filter(b => b.marca === m))}</td>`).join('') : ''}
        <td>${celdaSemana(lista, extra)}</td></tr>`;
    const rt = partesBateria(subset), et = sumaPlanilla(plSem);
    return `<details class="sem-tabla desp" ${_desplegado.semanas ? 'open' : ''} ontoggle="toggleDesplegable('semanas', this)">
        <summary class="sem-tabla-tit">Cumplimiento por semana ${resumenDesplegable(rt.completadas + et[0], rt.total + et[1])}</summary>
        <div class="table-wrap"><table class="tabla-informe"><thead><tr><th>Semana</th>${marcas.length > 1 ? marcas.map(m => `<th>${esc(m)}</th>`).join('') : ''}<th>${marcas.length > 1 ? 'Total' : 'Completadas'}</th></tr></thead>
        <tbody>${semanas.slice(0, SEMANAS_EN_TABLA).map(w => fila(w, etiquetaSemana(w), subset.filter(b => semanaDe(b) === w), sumaPlanilla(plSem.filter(x => x.semana === w)))).join('')}</tbody>
        <tfoot>${fila('total', 'Total', subset, sumaPlanilla(plSem))}</tfoot></table></div></details>`;
}

// Cumplimiento por mes: planilla (enviadas/total) + portal (completadas/total, por mes en que se cargó la vacante).
// Los meses que la planilla tiene enteros (sin semana) no suman portal. Solo en General.
const MESES_TXT = ['Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun', 'Jul', 'Ago', 'Sep', 'Oct', 'Nov', 'Dic'];
const etiquetaMes = m => `${MESES_TXT[Number(m.slice(5, 7)) - 1]} ${m.slice(0, 4)}`;
const nombreSelector = s => String(s || 'Sin dato').trim().toLowerCase().replace(/(^|\s)\S/g, c => c.toUpperCase());
// Mes de una vacante = el de su semana. Una semana que cruza de mes cuenta entera para el mes que tiene más
// días (el del jueves): la del 30/11 al 06/12 es de diciembre aunque las vacantes se hayan cargado el lunes 30/11.
const mesDeSemana = lunes => { const [y, m, d] = lunes.split('-').map(Number); return fechaLocalISO(new Date(y, m - 1, d + 3)).slice(0, 7); };
const mesDe = b => { const s = semanaDe(b); return s ? mesDeSemana(s) : ''; };
function tablaMeses(todas, pl) {
    const datos = {};   // mes → selector → [hechas, total]
    const sumar = (mes, sel, h, t) => { const m = datos[mes] = datos[mes] || {}; const x = m[sel] = m[sel] || [0, 0]; x[0] += h; x[1] += t; };
    pl.forEach(r => sumar(r.mes, nombreSelector(r.selector), r.enviados, r.total));
    const mesesPlanilla = new Set(pl.filter(r => !r.semana).map(r => r.mes));
    todas.filter(b => b.status !== 'Cancelada' && cuentaComoActiva(b)).forEach(b => {
        const mes = mesDe(b);
        if (!mes || mesesPlanilla.has(mes)) return;
        sumar(mes, nombreSelector(b.selector), b.estado === 'COMUNICADO' || cubierta(b) ? 1 : 0, 1);
    });
    const meses = Object.keys(datos).sort().reverse();
    if (!meses.length) return '';
    const celda = x => x && x[1] ? `<div class="sem-celda"><span>${x[0]}/${x[1]} · <strong>${pctDe(x[0], x[1])}%</strong></span>
        <div class="bar-track"><div class="bar-fill" style="width:${pctDe(x[0], x[1])}%"></div></div></div>` : '<span class="tip">—</span>';
    const total = m => Object.values(datos[m]).reduce((a, x) => [a[0] + x[0], a[1] + x[1]], [0, 0]);
    // Columnas: selectores con datos en los últimos 4 meses; los que ya no están suman solo en el Total
    const recientes = [...new Set(meses.slice(0, 4).flatMap(m => Object.keys(datos[m])))].sort();
    const semPlanilla = new Set(pl.filter(r => r.semana).map(r => r.mes));
    const ultimoHist = [...mesesPlanilla].sort().pop();
    const anual = meses.filter(m => m.startsWith(meses[0].slice(0, 4))).map(total).reduce((a, x) => [a[0] + x[0], a[1] + x[1]], [0, 0]);
    return `<details class="sem-tabla mes-tabla desp" ${_desplegado.meses ? 'open' : ''} ontoggle="toggleDesplegable('meses', this)">
        <summary class="sem-tabla-tit">Cumplimiento por mes <span class="desp-res">${meses[0].slice(0, 4)}: ${anual[0]}/${anual[1]} · <strong>${pctDe(anual[0], anual[1])}%</strong></span></summary>
        ${ultimoHist ? `<div class="tip" style="font-style:normal;margin-bottom:8px">Hasta ${etiquetaMes(ultimoHist)}: vacantes enviadas sobre el total (planilla de cumplimiento). Después: completadas (comunicado) sobre el total del portal, más las semanas cargadas en la planilla.</div>` : ''}
        <div class="table-wrap"><table class="tabla-informe"><thead><tr><th>Mes</th>${recientes.map(s => `<th>${esc(s)}</th>`).join('')}<th>Total</th></tr></thead>
        <tbody>${meses.map(m => `<tr><td><strong>${etiquetaMes(m)}</strong>${mesesPlanilla.has(m) ? '' : ` <span class="tip">· portal${semPlanilla.has(m) ? ' + planilla' : ''}</span>`}</td>
            ${recientes.map(s => `<td>${celda(datos[m][s])}</td>`).join('')}<td>${celda(total(m))}</td></tr>`).join('')}</tbody></table></div></details>`;
}

// La batería se llena y el número cuenta hasta su valor al entrar o al cambiar de marca o semana;
// si solo se refrescaron los datos, queda directo en su lugar (sin volver a animar).
let _ultimaBateria = '';
function cargarBaterias(box, clave) {
    const animar = clave !== _ultimaBateria && !window.matchMedia?.('(prefers-reduced-motion: reduce)').matches;
    _ultimaBateria = clave;
    const capas = box.querySelectorAll('.bat-capa');
    const llenar = () => capas.forEach(c => { c.style.height = c.dataset.alto + '%'; c.style.bottom = c.dataset.base; });
    if (!animar) {
        capas.forEach(c => { c.style.transition = 'none'; });
        llenar();
        void box.offsetHeight;
        capas.forEach(c => { c.style.transition = ''; });
        return;
    }
    const nums = [...box.querySelectorAll('.bat-num')];
    nums.forEach(n => { n.textContent = '0%'; });
    requestAnimationFrame(() => requestAnimationFrame(llenar));
    const t0 = performance.now(), DURA = 1600;
    const paso = ahora => {
        const k = Math.min(1, (ahora - t0) / DURA), e = 1 - Math.pow(1 - k, 3);
        nums.forEach(n => { n.textContent = Math.round(n.dataset.pct * e) + '%'; });
        if (k < 1) requestAnimationFrame(paso);
    };
    requestAnimationFrame(paso);
}

function renderStats(tab) {
    const csvSel = document.getElementById('stats-csv-selector');
    if (csvSel) csvSel.innerHTML = optionsHtml(selectores(), csvSel.value, 'CSV de todos los selectores');
    cargarPlanilla();
    // Incluye lo que sacó "Limpiar semana": las estadísticas cuentan todo
    const todas = todasLasBusquedas();
    const subset = tab === 'general' ? todas : todas.filter(b => b.marca === tab);
    const marcas = tab === 'general' ? MARCAS : [tab];
    // Planilla (sin marca): solo en General. Selección: lunes de una semana, 'total', 'mes:AAAA-MM' o 'anio:AAAA'
    const pl = tab === 'general' ? planilla() : [];
    const plMes = pl.filter(x => !x.semana), plSem = pl.filter(x => x.semana);
    const mesesHist = [...new Set(plMes.map(x => x.mes))].sort().reverse();
    const anios = [...new Set(pl.map(x => x.mes.slice(0, 4)))].sort().reverse();
    const semanas = [...new Set(subset.filter(b => b.status !== 'Cancelada' && cuentaComoActiva(b)).map(semanaDe).filter(Boolean)
        .concat(plSem.map(x => x.semana)))].sort().reverse();
    const esHist = k => (k.startsWith('mes:') && mesesHist.includes(k.slice(4))) || (k.startsWith('anio:') && anios.includes(k.slice(5)));
    const sem = statsSemana === 'total' || semanas.includes(statsSemana) || esHist(statsSemana) ? statsSemana : (semanas[0] || 'total');
    const anio = sem.startsWith('anio:') ? sem.slice(5) : '', mesSel = sem.startsWith('mes:') ? sem.slice(4) : '';
    // Lo del portal en el período elegido (Año: sin los meses que la planilla tiene enteros)
    const periodo = sem === 'total' ? subset : mesSel ? []
        : anio ? subset.filter(b => mesDe(b).startsWith(anio) && !mesesHist.includes(mesDe(b)))
        : subset.filter(b => semanaDe(b) === sem);
    // Lo de la planilla en el período elegido
    const extras = sem === 'total' ? plSem : mesSel ? plMes.filter(x => x.mes === mesSel)
        : anio ? pl.filter(x => x.mes.startsWith(anio)) : plSem.filter(x => x.semana === sem);
    const conPlanilla = extras.length > 0;
    let r = partesBateria(periodo);
    if (conPlanilla) {
        const [env, tot] = sumaPlanilla(extras);
        r = { total: r.total + tot, completadas: r.completadas + env, proceso: r.proceso, pendientes: r.pendientes + tot - env };
        r.pct = pctDe(r.completadas, r.total);
    }
    const etiquetaSel = sem === 'total' ? 'Resumen total' : mesSel ? 'Resumen mensual · ' + etiquetaMes(mesSel)
        : anio ? 'Resumen anual · ' + anio : 'Resumen semanal · ' + etiquetaSemana(sem);
    const notaPlanilla = !conPlanilla ? '' : anio ? `${mesesHist.some(m => m.startsWith(anio)) ? `Ene a ${etiquetaMes(mesesHist.filter(m => m.startsWith(anio))[0]).split(' ')[0]}: planilla de cumplimiento (enviadas sobre el total); después, lo del portal más las semanas cargadas en la planilla.` : 'Portal más las semanas cargadas en la planilla.'}`
        : mesSel ? 'Planilla de cumplimiento: vacantes enviadas sobre el total.'
        : sem === 'total' ? 'Portal más las semanas cargadas en la planilla.' : periodo.length ? 'Portal más lo cargado en la planilla para esta semana.' : 'Semana cargada en la planilla de cumplimiento.';
    const ahora = new Date();
    const corte = `${String(ahora.getDate()).padStart(2, '0')}/${String(ahora.getMonth() + 1).padStart(2, '0')}/${ahora.getFullYear()} ${String(ahora.getHours()).padStart(2, '0')}:${String(ahora.getMinutes()).padStart(2, '0')}`;

    // Las tarjetas de abajo siguen la semana / mes / año elegido arriba. De la planilla solo hay selector:
    // zona, regional, aperturas y locales muestran lo del portal de ese período.
    const extraSel = {};
    const nombres = Object.keys(agrupar(periodo, 'selector'));
    extras.forEach(x => {
        const k = nombres.find(n => normTxt(n) === normTxt(x.selector)) || nombreSelector(x.selector);
        const v = extraSel[k] = extraSel[k] || [0, 0]; v[0] += x.enviados; v[1] += x.total;
    });
    const notaPortal = conPlanilla ? `<div class="tip" style="font-style:normal">${periodo.length ? 'Solo lo cargado en el portal (la planilla no tiene este dato)' : 'Sin datos: la planilla solo tiene selector'}</div>` : '';
    // Locales más críticos: más vacantes pendientes (como el Resumen de Tareas grupales)
    const porLocal = Object.entries(agrupar(periodo.filter(cuentaComoActiva), 'local')).map(([k, l]) => ({ k, marca: l[0].marca, ...metricas(l) }))
        .filter(x => x.pendientes > 0).sort((a, b) => b.pendientes - a.pendientes).slice(0, 8);

    const box = document.getElementById('stats-content');
    const tablero = tab === 'general' ? busquedas : busquedas.filter(b => b.marca === tab);
    box.innerHTML = `
        <div class="kpi-row">${kpisBusquedasHtml(tablero)}</div>
        <div class="cob-card">
            <div class="cob-titulo">Nivel de cobertura</div>
            <div class="cob-sub">Cada batería representa las vacantes de la marca cargadas en la semana elegida (sin locales excedidos). Total suma todas las semanas.</div>
            <div class="sem-chips" role="group" aria-label="Semana">
                ${semanas.slice(0, SEMANAS_EN_TABLA).map(w => `<button class="sem-chip ${sem === w ? 'active' : ''}" onclick="elegirSemanaStats('${w}')">Semana ${etiquetaSemana(w)}</button>`).join('')}
                <button class="sem-chip ${sem === 'total' ? 'active' : ''}" onclick="elegirSemanaStats('total')">Total</button>
            </div>
            ${anios.length ? `<div class="sem-chips" role="group" aria-label="Año y meses anteriores">
                ${anios.map(a => `<button class="sem-chip ${sem === 'anio:' + a ? 'active' : ''}" onclick="elegirSemanaStats('anio:${a}')">Año ${a}</button>`).join('')}
                ${mesesHist.map(m => `<button class="sem-chip ${sem === 'mes:' + m ? 'active' : ''}" onclick="elegirSemanaStats('mes:${m}')">${etiquetaMes(m)}</button>`).join('')}
            </div>` : ''}
            ${notaPlanilla ? `<div class="tip" style="font-style:normal;margin:4px 0 10px">${notaPlanilla} La planilla no separa por marca ni tiene "en proceso".</div>` : ''}
            <div class="cob-kpis">
                ${kpiHtml(r.total, 'Total', 'violeta', conPlanilla ? 'Vacantes del período' : 'Vacantes activas')}
                ${kpiHtml(r.completadas, 'Completadas', 'violeta', `${conPlanilla ? 'Enviadas / comunicado' : 'Comunicado'} · ${r.pct}% de cobertura`)}
                ${kpiHtml(r.proceso, 'En proceso', 'violeta', 'Confirmaron onboarding')}
                ${kpiHtml(r.pendientes, 'Pendientes', 'violeta', 'Sin avance')}
            </div>
            <div class="bat-grid ${marcas.length === 1 || conPlanilla ? 'bat-grid-una' : ''}">${conPlanilla ? bateriaHtml('Sabores + Extremas', r)
                : marcas.map(m => bateriaHtml(m, periodo.filter(b => b.marca === m))).join('')}</div>
            ${semanas.length ? tablaSemanas(subset, semanas, marcas, sem, plSem) : ''}
            ${tab === 'general' ? tablaMeses(todas, pl) : ''}
            <div class="cob-resumen">
                <div><div class="cob-resumen-tag">${etiquetaSel} · ${marcas.length === 1 ? esc(marcas[0]) : 'Sabores + Extremas'}</div>
                    <div class="cob-resumen-tit">Estado consolidado del equipo</div>
                    <div class="tip" style="font-style:normal">Corte actualizado: ${corte}</div></div>
                <div class="cob-resumen-num"><strong>${r.completadas} / ${r.total}</strong><span>${r.pct}% de cobertura</span></div>
            </div>
        </div>
        <div class="stats-grid">
            <div class="stat-card"><div class="stat-card-title">Cumplimiento por zona</div>${notaPortal}${barrasCumplimiento(agrupar(periodo, 'zona'))}</div>
            <div class="stat-card"><div class="stat-card-title">Cumplimiento por selector</div>${barrasCumplimiento(agrupar(periodo, 'selector'), '', true, extraSel)}</div>
            <div class="stat-card"><div class="stat-card-title">Demora por selector</div>${notaPortal}${demoraPorSelector(periodo)}</div>
            <div class="stat-card"><div class="stat-card-title">Cumplimiento por regional</div>${notaPortal}${barrasCumplimiento(agrupar(periodo, 'regional'))}</div>
            <div class="stat-card"><div class="stat-card-title">Aperturas vs resto</div>${notaPortal}${barrasCumplimiento(agrupar(periodo, b => b.motivo === 'Apertura' ? 'Locales en apertura' : 'Locales sin apertura'))}</div>
            <div class="stat-card"><div class="stat-card-title">Locales más críticos</div>
                ${porLocal.length ? porLocal.map(x => `<div class="rank-row"><span class="rank-name">${esc(x.k)} <span style="font-size:11px;color:var(--muted)">· ${esc(x.marca)}</span></span><span class="rank-stat">${x.pendientes} pend.</span><span style="font-size:11px;color:var(--muted);margin-left:6px">${x.pct}%</span></div>`).join('') : '<span class="tip">Sin vacantes pendientes</span>'}
            </div>
        </div>`;
    cargarBaterias(box, tab + '|' + sem);
}

// Mismas columnas que la hoja Solicitudes (para pegar en la planilla) + datos del portal
// Columnas de la hoja Solicitudes + datos del portal (CSV de Estadísticas y Excel de "Limpiar semana")
function tablaVacantes(base) {
    const headers = ['N°', 'Marca', ...COLUMNAS.map(c => c.t.toUpperCase()), 'Zona', 'Motivo', 'Estado de la vacante', 'Apertura',
        'Enviado al zonal', 'Aprobado por el zonal', 'Fecha de baja', 'Tramo Selección (hd)', 'Tramo Zonal (hd)', 'Espera inicio (hd)', 'Total (hd)',
        'Alerta 72hs zonal', 'Fuera de plazo', 'Reapertura de', 'Nómina del local', 'Detalle de nómina'];
    const rows = base.map(b => {
        const t = tramosDemora(b);
        return [b.numero, b.marca, ...COLUMNAS.map(c => b[c.f]), b.zona, b.motivo, b.status, b.inicio,
            b.enviado_zonal, b.decision_zonal, b.fecha_baja, t.t1, t.t2NA ? '' : t.t2, t.t3NA ? '' : t.t3, t.total,
            alertaZonalVencida(b) ? 'Sí' : 'No', fueraDePlazo(b) ? 'Sí' : 'No', b.reopened_from, b.estado_nomina, b.nomina_detalle];
    });
    return { headers, rows };
}
function descargarInformeCSV() {
    const selector = document.getElementById('stats-csv-selector').value;
    const { headers, rows } = tablaVacantes(todasLasBusquedas().filter(b => !selector || b.selector === selector));
    descargarCSV(`vacantes${selector ? '_' + selector.toLowerCase().replace(/\s+/g, '-') : ''}_${today()}.csv`, headers, rows);
    toast('CSV descargado ✓');
}

// Copia en Excel de lo que se limpia: una hoja con todas y una por marca
async function descargarExcelSemana(lista) {
    const XLSX = await cargarXLSX();
    const libro = XLSX.utils.book_new();
    const hoja = l => { const { headers, rows } = tablaVacantes(l); const h = XLSX.utils.aoa_to_sheet([headers, ...rows.map(r => r.map(v => v ?? ''))]);
        h['!cols'] = headers.map(t => ({ wch: Math.min(Math.max(String(t).length + 2, 10), 34) })); return h; };
    XLSX.utils.book_append_sheet(libro, hoja(lista), 'Todas');
    MARCAS.forEach(m => { const l = lista.filter(b => b.marca === m); if (l.length) XLSX.utils.book_append_sheet(libro, hoja(l), m.slice(0, 31)); });
    XLSX.writeFile(libro, `vacantes_semana_${today()}.xlsx`);
}

function descargarBaseCSV() {
    const headers = ['Nombre', 'Apellido', 'DNI', 'Teléfono', 'Email', 'Fecha nacimiento', 'Zona', 'Localidad', 'Sede entrevista', 'Fecha entrevista',
        'Puesto de interés', 'Horario', 'Curso manipulación', 'Antecedentes', 'Estado', 'Disponibilidad', 'Vacantes', 'Observaciones', 'ID postulante',
        'CUIL', 'Nacionalidad', 'Tel. emergencia', 'Sugerido para', 'Origen'];
    const rows = postulantes.map(p => [p.nombre, p.apellido, p.dni, p.telefono, p.email, p.fecha_nacimiento, p.zona, p.localidad, p.sede_entrevista, p.fecha_entrevista,
        p.puesto_interes, p.horario, p.curso_manipulacion, p.antecedentes, p.estado, disponibilidad(p),
        vacantesDe(p.id).map(b => `${b.numero} ${b.local} (${b.estado || 'sin estado'})`).join(' | '), p.observaciones, p.id_postulante,
        p.cuil, p.nacionalidad, p.tel_emergencia, p.sugerido_para, p.origen]);
    descargarCSV(`base_postulantes_${today()}.csv`, headers, rows);
    toast('Base descargada ✓');
}
