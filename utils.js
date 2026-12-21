// ══════════════════════════════════════════════
//  UTILIDADES Y HELPERS
// ══════════════════════════════════════════════
// Con el código del equipo todos pueden todo (como la cuenta compartida del panel de Staff)
function isAdmin() { return true; }

// Fecha local (AAAA-MM-DD). toISOString() da la fecha UTC: en Argentina,
// después de las 21 hs devolvía el día de mañana.
function fechaLocalISO(d = new Date()) {
    return new Date(d.getTime() - d.getTimezoneOffset() * 60000).toISOString().slice(0, 10);
}
function today() { return fechaLocalISO(); }

// Escapa texto cargado por usuarios antes de meterlo en el HTML.
function esc(v) {
    if (v === null || v === undefined) return '';
    return String(v).replace(/[&<>"']/g, ch => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[ch]));
}

// No guardar fechas con año inválido (scroll accidental sobre el input, edición a medias).
// desde/hasta: rango de años aceptado (por defecto, fechas de gestión 2000–2100).
function fechaValida(val, desde = 2000, hasta = 2100) {
    if (!val) return true;
    const m = /^(\d{4})-\d{2}-\d{2}$/.exec(val);
    if (!m) return true;
    return +m[1] >= desde && +m[1] <= hasta;
}
// Fecha de nacimiento: entre 1920 y el año actual (antes pedía desde 2000 y rechazaba a casi todos).
function nacimientoValido(val) {
    return fechaValida(val, 1920, new Date().getFullYear());
}

// El scroll del mouse sobre un input de fecha/número con foco le cambiaba el valor.
document.addEventListener('wheel', e => {
    const el = e.target;
    if (el && el.tagName === 'INPUT' && (el.type === 'date' || el.type === 'number') && document.activeElement === el) e.preventDefault();
}, { passive: false });

let toastTimer;
function toast(msg, isError = false) {
    const t = document.getElementById('toast');
    t.textContent = msg;
    t.className = 'show' + (isError ? ' error' : '');
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => t.className = '', isError ? 6000 : 3000);
}

// ── DÍAS HÁBILES ──
// Cuenta lunes a viernes entre (from, to]. Cálculo directo: con una fecha de año
// corrupto, iterar día por día colgaba la pestaña.
function workingDaysDiff(from, to = null) {
    if (!from || !fechaValida(from) || (to && !fechaValida(to))) return 0;
    const start = new Date(from + 'T00:00:00');
    const end   = to ? new Date(to + 'T00:00:00') : new Date();
    start.setHours(0, 0, 0, 0);
    end.setHours(0, 0, 0, 0);
    if (isNaN(start) || isNaN(end) || end <= start) return 0;
    const totalDias = Math.round((end - start) / 86400000);
    if (totalDias > 200000) return 0;
    let count = Math.floor(totalDias / 7) * 5;
    let dow = (start.getDay() + 1) % 7;
    for (let i = 0; i < totalDias % 7; i++) {
        if (dow !== 0 && dow !== 6) count++;
        dow = (dow + 1) % 7;
    }
    return count;
}
function daysDiff(from, to = null) { return workingDaysDiff(from, to); }

function fmtFechaCorta(iso) {
    if (!iso) return '';
    const [, m, d] = iso.split('-');
    return `${d}/${m}`;
}
function fmtFecha(iso) {
    if (!iso) return '';
    const [y, m, d] = iso.split('-');
    return `${d}/${m}/${y}`;
}
function edad(fechaNac) {
    if (!fechaNac) return '';
    const n = new Date(fechaNac + 'T00:00:00'), h = new Date();
    let e = h.getFullYear() - n.getFullYear();
    if (h.getMonth() < n.getMonth() || (h.getMonth() === n.getMonth() && h.getDate() < n.getDate())) e--;
    return e > 0 && e < 100 ? e : '';
}

// Link de WhatsApp a partir del teléfono como se carga en las planillas (1156458362, +54 9 11…, 011…)
function waLink(tel) {
    let d = String(tel || '').replace(/\D/g, '');
    if (!d) return '';
    if (!d.startsWith('54')) {
        d = d.replace(/^0/, '');
        if (d.length === 10) d = '549' + d;
    }
    return 'https://wa.me/' + d;
}

// ── EQUIPO ──
function selectores() { return equipo.filter(e => e.activo && e.es_selector).map(e => e.nombre); }
// Solo #rrggbb: el color va dentro de atributos style y se le suma transparencia ("…1a")
function colorDe(nombre) {
    const i = equipo.findIndex(e => e.nombre === nombre);
    if (i === -1) return '#7a7166';
    return /^#[0-9a-f]{6}$/i.test(equipo[i].color || '') ? equipo[i].color : COLORES_EQUIPO[i % COLORES_EQUIPO.length];
}
function iniciales(nombre) {
    return String(nombre || '?').trim().split(/\s+/).slice(0, 2).map(p => p[0]).join('').toUpperCase();
}
const normTxt = s => String(s || '').normalize('NFD').replace(/[\u0300-\u036f]/g, '').trim().toUpperCase().replace(/\s+/g, ' ');
// Mismo local con otro nombre: "SABORES EXPRESS ADROGUE" = "SABORES ADROGUE", "HAMBURGUESAS EXTREMAS X" = "EXTREMAS X"
// (y como en las hojas de asignaciones: "(PROVINCIA)", GENERAL = GRAL, "FLORES 1" = "FLORES")
const claveLocal = s => normTxt(s).replace(/\([^)]*\)/g, ' ').replace(/[.,]/g, ' ').replace(/\s+/g, ' ').trim()
    .replace(/^SABORES EXPRESS\s+/, 'SABORES ').replace(/^HAMBURGUESAS EXTREMAS\s+/, 'EXTREMAS ')
    .replace(/\bGENERAL\b/g, 'GRAL').replace(/\bPRESIDENTE\b/g, 'PTE').replace(/\bRAMOS MEJIA\b/g, 'RAMOS')
    .replace(/^(SABORES|EXTREMAS) EL\s+/, '$1 ').replace(/\s+1$/, '');

// ── LOCALES Y ZONAS ──
let _localesIdx = null, _zonasIdx = null, _localesExacto = null;
function indexarLocales() {
    // Primero los alias (otros nombres del local en las hojas); el nombre propio tiene prioridad
    _localesIdx = new Map([...locales.flatMap(l => (l.alias || []).map(a => [claveLocal(a), l])), ...locales.map(l => [claveLocal(l.local), l])]);
    // Nombre exacto primero: "SANTA FE 1" y "SANTA FE (PROVINCIA)" comparten clave
    _localesExacto = new Map([...locales.flatMap(l => (l.alias || []).map(a => [normTxt(a), l])), ...locales.map(l => [normTxt(l.local), l])]);
    _zonasIdx = new Map(zonasLocalidad.map(z => [normTxt(z.localidad), z]));
}
// Zona, localidad, dirección y razón social del local de una vacante. Una apertura
// ("APERTURA EXTREMAS QUILMES") toma zona y localidad del local, pero no dirección ni razón social.
function infoLocal(local) {
    if (!_localesIdx) indexarLocales();
    const n = claveLocal(local);
    const sinAper = claveLocal(n.replace(/^(APERTURA|APER)\.?\s+/, ''));
    const l = _localesExacto.get(normTxt(local)) || _localesIdx.get(n) || _localesIdx.get(sinAper);
    if (!l) return null;
    const apertura = sinAper !== n;
    return { zona: l.zona, localidad: l.localidad, direccion: apertura ? '' : l.direccion, razon_social: apertura ? '' : l.razon_social, apertura };
}
// Registro del local en el Mapa de equipos (selector, regional, zonal y nómina asignados)
function localDe(local) {
    if (!_localesIdx) indexarLocales();
    const n = claveLocal(local);
    return _localesExacto.get(normTxt(local)) || _localesIdx.get(n) || _localesIdx.get(claveLocal(n.replace(/^(APERTURA|APER)\.?\s+/, ''))) || null;
}
function zonaDeLocalidad(localidad) {
    if (!_zonasIdx) indexarLocales();
    return _zonasIdx.get(normTxt(localidad)) || null;
}

// Como Automayus.gs: los textos de la vacante se guardan en mayúsculas, salvo el email
const CAMPOS_SIN_MAYUS = ['email', 'selector', 'marca', 'zona', 'motivo', 'status', 'puesto', 'jornada', 'hora_citacion', 'estado', 'sexo', 'estado_nomina', 'nomina_detalle'];
function mayus(field, val) {
    return typeof val === 'string' && !CAMPOS_SIN_MAYUS.includes(field) ? val.toUpperCase() : val;
}
// "M - Masculino" → "M"
function sexoDe(v) {
    const t = normTxt(v);
    if (/^(M\b|MASC)/.test(t)) return 'M';
    if (/^(F\b|FEM)/.test(t)) return 'F';
    if (/^X\b|NO BINARI/.test(t)) return 'X';
    return null;
}

// Foto del miembro del equipo (link en Equipo); si no hay o no carga, quedan las iniciales
function fotoDe(nombre) {
    const url = equipo.find(e => e.nombre === nombre)?.foto_url || '';
    return /^https:\/\//i.test(url) ? url : '';
}
function avatarHtml(nombre, clase = '') {
    const foto = fotoDe(nombre);
    return `<span class="avatar ${clase}" style="background:${colorDe(nombre)}" aria-hidden="true">${esc(iniciales(nombre))}${foto
        ? `<img src="${esc(foto)}" alt="" referrerpolicy="no-referrer" onerror="this.remove()">` : ''}</span>`;
}

// Texto de la planilla → valor de ESTADOS_NOMINA ('' si no se reconoce)
function nominaDe(texto) {
    const t = String(texto || '').normalize('NFD').replace(/[\u0300-\u036f]/g, '').toUpperCase();
    if (/EXCED|EXCESO|SOBRA/.test(t)) return 'EXCEDIDO';
    if (/DEBE|FALTA|PEND|INCOMPLET|A COMPLETAR/.test(t)) return 'DEBE COMPLETAR';
    if (/COMPLET|CUBIERT|\bOK\b/.test(t)) return 'COMPLETO';
    return '';
}
function nominaHtml(b) {
    const info = NOMINA_INFO[b.estado_nomina];
    if (!info) return '';
    const titulo = `Nómina del local (SOLICITUDES DE PERSONAL): ${info.lbl}${b.nomina_detalle ? ' · ' + b.nomina_detalle : ''}`;
    return `<span class="nomina nomina-${info.clase}" title="${esc(titulo)}"><i></i>${info.lbl}</span>`;
}

function nombrePostulante(p) { return p ? [p.nombre, p.apellido].filter(Boolean).join(' ') : '(postulante borrado)'; }

// ── CLASES DE ESTILO ──
function limiteDe(b) { return DEMORA_LIMITE[b.puesto] || DEMORA_LIMITE_OTROS; }
// Hasta 2 días hábiles: en término · más de 2: con demora (amarillo) · más del límite del puesto: muy tarde (rojo)
function demoraClass(dias, lim) {
    if (dias <= 2) return 'demora-ok';
    if (dias <= lim) return 'demora-warn';
    return 'demora-danger';
}
function motivoClass(m) {
    if (m === 'Expansión') return 'motivo-expansion';
    if (m === 'Rotación') return 'motivo-rotacion';
    if (m === 'Apertura') return 'motivo-apertura';
    return 'motivo-pdf';
}
function tagClass(s) {
    if (s === 'Proceso') return 'tag-proceso';
    if (s === 'Cerrada') return 'tag-cerrada';
    if (s === 'Cancelada') return 'tag-cancelada';
    if (s === 'Finalizada') return 'tag-finalizada';
    return 'tag-pausada';
}
// Color del ESTADO de la planilla
function estadoClass(e) {
    return { 'ENVIADO A ZONAL': 'est-enviado', 'APROBADO ZONAL': 'est-aprobado', 'RECHAZADO ZONAL': 'est-rechazado',
        'CITADO': 'est-citado', 'HUELLA': 'est-huella', 'COMUNICADO': 'est-comunicado' }[e] || 'est-vacio';
}
function marcaClass(m) {
    if (m === 'Sabores Express') return 'marca-sabores';
    if (m === 'Hamburguesas Extremas') return 'marca-extremas';
    return '';
}
// Empanada Mania va dentro de Sabores (misma pestaña, regional y onboarding), con su propia etiqueta
function esMania(local) { return /\bMANIA\b/.test(normTxt(local)); }
function marcaCorta(marca, local) {
    if (marca === 'Sabores Express') return esMania(local) ? 'MAN' : 'SAB';
    return marca === 'Hamburguesas Extremas' ? 'EXT' : '';
}
function marcaMiniHtml(marca, local) {
    const c = marcaCorta(marca, local);
    return c ? `<span class="marca-mini ${marcaClass(marca)}${c === 'MAN' ? ' marca-mania' : ''}" title="${c === 'MAN' ? 'Empanada Mania' : esc(marca)}">${c}</span>` : '';
}
// Tarjeta de número con barra de color (mismo estilo que el Contador de Vacantes)
function kpiHtml(num, lbl, tono = 'violeta', sub = '') {
    return `<div class="kpi kpi--${tono}"><div class="kpi-num">${num}</div><div class="kpi-lbl">${lbl}</div>${sub ? `<div class="kpi-sub">${sub}</div>` : ''}</div>`;
}
function docClass(v) {
    if (v === 'Sí') return 'doc-ok';
    if (v === 'En trámite') return 'doc-warn';
    return 'doc-no';
}

// ── HTML chico reutilizado ──
function optionsHtml(lista, actual, vacio = null) {
    // Si el valor guardado no está en la lista (dato viejo), se agrega para no perderlo
    const ops = actual && !lista.includes(actual) ? [...lista, actual] : lista;
    return (vacio !== null ? `<option value="">${esc(vacio)}</option>` : '')
        + ops.map(o => `<option value="${esc(o)}" ${o === actual ? 'selected' : ''}>${esc(o)}</option>`).join('');
}
// Valores ya usados + sugeridos, para los datalist (local, regional, zonal, puesto…)
function valoresUsados(campo, extra = []) {
    return [...new Set([...extra, ...busquedas.map(b => b[campo]).filter(Boolean)])].sort((a, b) => a.localeCompare(b));
}

function csvEscape(val) {
    if (val === null || val === undefined) return '';
    const s = String(val);
    return /[",;\n]/.test(s) ? '"' + s.replace(/"/g, '""') + '"' : s;
}
function descargarCSV(nombre, headers, rows) {
    const csv = [headers, ...rows].map(r => r.map(csvEscape).join(';')).join('\r\n');
    const blob = new Blob(['﻿' + csv], { type: 'text/csv;charset=utf-8;' });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url; a.download = nombre;
    document.body.appendChild(a); a.click(); document.body.removeChild(a);
    URL.revokeObjectURL(url);
}

// Lector y escritor de Excel (SheetJS): se carga solo cuando hace falta (importar solicitudes, bajar iCheck)
let _cargaXLSX = null;
function cargarXLSX() {
    if (window.XLSX) return Promise.resolve(window.XLSX);
    if (!_cargaXLSX) _cargaXLSX = new Promise((res, rej) => {
        const s = document.createElement('script');
        s.src = 'https://cdnjs.cloudflare.com/ajax/libs/xlsx/0.18.5/xlsx.full.min.js';
        s.onload = () => window.XLSX ? res(window.XLSX) : rej(new Error('No se pudo cargar el lector de Excel'));
        s.onerror = () => { _cargaXLSX = null; rej(new Error('No se pudo cargar el lector de Excel: revisá tu conexión')); };
        document.head.appendChild(s);
    });
    return _cargaXLSX;
}

// ── MODALES ──
// Menús desplegables (<details class="menu">): se cierran al elegir una opción, al tocar afuera o con Esc
document.addEventListener('click', e => {
    document.querySelectorAll('details.menu[open]').forEach(m => {
        const enLista = e.target.closest('.menu-lista');
        if (!m.contains(e.target) || (enLista && m.contains(enLista) && e.target.closest('button, a'))) m.removeAttribute('open');
    });
});
document.addEventListener('keydown', e => { if (e.key === 'Escape') document.querySelectorAll('details.menu[open]').forEach(m => m.removeAttribute('open')); });
function openModal(id) { document.getElementById(id).classList.remove('hidden'); }
function closeModal(id) { document.getElementById(id).classList.add('hidden'); }
document.querySelectorAll('.modal-bg').forEach(m => m.addEventListener('click', e => { if (e.target === m) m.classList.add('hidden'); }));

// ── DIÁLOGOS PROPIOS (reemplazan confirm() / prompt()) ──
// Embebida en Google Sites el navegador bloquea confirm()/prompt() y devuelven
// "Cancelar" sin mostrar nada. Este diálogo es HTML de la página y funciona igual.
function dialogo({ mensaje, okTexto = 'Aceptar', noTexto = 'Cancelar', peligro = false, input = null }) {
    return new Promise(resolve => {
        const bg = document.createElement('div');
        bg.className = 'modal-bg';
        bg.style.zIndex = 200;
        bg.innerHTML = `
            <div class="modal-box" style="max-width:440px" role="dialog" aria-modal="true">
                <div style="font-size:14px;line-height:1.5;white-space:pre-line">${esc(mensaje)}</div>
                ${input !== null ? `<input class="form-input" style="margin-top:12px" value="${esc(input)}">` : ''}
                <div class="modal-footer">
                    <button class="btn-cancel" data-r="no">${esc(noTexto)}</button>
                    <button class="btn-primary${peligro ? ' btn-danger-solid' : ''}" data-r="si">${esc(okTexto)}</button>
                </div>
            </div>`;
        const inp = bg.querySelector('input');
        const cerrar = ok => {
            document.removeEventListener('keydown', onKey);
            bg.remove();
            resolve(input !== null ? (ok ? inp.value : null) : ok);
        };
        const onKey = e => { if (e.key === 'Escape') cerrar(false); if (e.key === 'Enter') cerrar(true); };
        bg.addEventListener('click', e => {
            if (e.target === bg) cerrar(false);
            const r = e.target.closest('[data-r]')?.dataset.r;
            if (r) cerrar(r === 'si');
        });
        document.addEventListener('keydown', onKey);
        document.body.appendChild(bg);
        (inp || bg.querySelector('[data-r="si"]')).focus();
    });
}
function confirmar(mensaje, okTexto = 'Confirmar', noTexto = 'Cancelar') {
    return dialogo({ mensaje, okTexto, noTexto, peligro: /eliminar|borrar|quitar/i.test(mensaje) });
}
function pedirTexto(mensaje, valorInicial = '') {
    return dialogo({ mensaje, input: valorInicial });
}
