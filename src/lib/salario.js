// =====================================================================
// Cálculo de salario (El Salvador, UTC-6)
// · Planilla: pago quincenal = sueldo base de la quincena en curso + extras/recargos de la quincena anterior.
//   Fecha de pago = fin de la quincena de los turnos + 15 días (sábado/domingo → viernes).
//   Descuentos: AFP, ISSS (tope mensual), renta quincenal.
// · Servicios Profesionales: pago mensual por turno según su duración, 10 % de renta; se paga el 15 del mes siguiente.
// Todo (tarifas, porcentajes, tope, festivos extra) viene de la configuración: nada fijo aquí salvo los valores por defecto.
// =====================================================================

export const CONFIG_DEFECTO = {
  planilla: {
    base_quincena: 500,
    tarifas: {
      extra_diurna: 8.3333,
      nocturnidad: 1.0417,
      extra_nocturna: 10.4167,
      festivo_diurno: 4.1667,
      extra_festivo_diurno: 16.6667,
      festivo_nocturno: 6.25,
      extra_festivo_nocturno: 18.76,
    },
    afp: 7.25,
    isss: 3,
    isss_tope: 30,
    renta: [
      { hasta: 275, fijo: 0, pct: 0, sobre: 0 },
      { hasta: 447.62, fijo: 8.83, pct: 10, sobre: 275 },
      { hasta: 1019.05, fijo: 30, pct: 20, sobre: 447.62 },
      { hasta: null, fijo: 144.28, pct: 30, sobre: 1019.05 },
    ],
  },
  sp: { tarifas: { 12: 100, 8: 75, 6: 60, 4: 45 }, retencion: 10 },
  festivos_extra: [], // 'MM-DD'
}

export const CATEGORIAS = [
  { id: 'extra_diurna', texto: 'Extra diurna' },
  { id: 'nocturnidad', texto: 'Nocturnidad' },
  { id: 'extra_nocturna', texto: 'Extra nocturna' },
  { id: 'festivo_diurno', texto: 'Festivo diurno' },
  { id: 'extra_festivo_diurno', texto: 'Extra festivo diurno' },
  { id: 'festivo_nocturno', texto: 'Festivo nocturno' },
  { id: 'extra_festivo_nocturno', texto: 'Extra festivo nocturno' },
]

// Une la configuración general con la personal (la personal pisa lo que traiga)
export function unirConfig(general, personal) {
  const g = general || {}
  const p = personal || {}
  const base = CONFIG_DEFECTO
  return {
    planilla: {
      ...base.planilla, ...(g.planilla || {}), ...(p.planilla || {}),
      tarifas: { ...base.planilla.tarifas, ...(g.planilla?.tarifas || {}), ...(p.planilla?.tarifas || {}) },
      renta: p.planilla?.renta || g.planilla?.renta || base.planilla.renta,
    },
    sp: {
      ...base.sp, ...(g.sp || {}), ...(p.sp || {}),
      tarifas: { ...base.sp.tarifas, ...(g.sp?.tarifas || {}), ...(p.sp?.tarifas || {}) },
    },
    festivos_extra: [...new Set([...(g.festivos_extra || []), ...(p.festivos_extra || [])])],
  }
}

// ---------------------------------------------------------------- fechas
const dos = (n) => String(n).padStart(2, '0')
const aIso = (d) => `${d.getUTCFullYear()}-${dos(d.getUTCMonth() + 1)}-${dos(d.getUTCDate())}`
const deIso = (iso) => new Date(`${iso}T00:00:00Z`)
export const masDias = (iso, n) => { const d = deIso(iso); d.setUTCDate(d.getUTCDate() + n); return aIso(d) }
const finDeMes = (iso) => { const d = deIso(`${iso.slice(0, 7)}-01`); d.setUTCMonth(d.getUTCMonth() + 1); d.setUTCDate(0); return aIso(d) }
const diaSemana = (iso) => deIso(iso).getUTCDay() // 0 domingo · 6 sábado

// Sábado → viernes (−1) · domingo → viernes (−2)
export const ajustarFinde = (iso) => (diaSemana(iso) === 6 ? masDias(iso, -1) : diaSemana(iso) === 0 ? masDias(iso, -2) : iso)

export function quincenaDe(iso) {
  const dia = Number(iso.slice(8, 10))
  return dia <= 15
    ? { desde: `${iso.slice(0, 7)}-01`, hasta: `${iso.slice(0, 7)}-15` }
    : { desde: `${iso.slice(0, 7)}-16`, hasta: finDeMes(iso) }
}
export const siguienteQuincena = (q) => quincenaDe(masDias(q.hasta, 1))
// Extras del 1–15 → último pago del mismo mes (el 30, o el último día en febrero);
// extras del 16–fin → ≈ 15 del mes siguiente. Sábado o domingo pasa al viernes.
export const fechaPagoPlanilla = (q) => ajustarFinde(q.desde.endsWith('-01')
  ? `${q.desde.slice(0, 8)}${String(Math.min(30, Number(finDeMes(q.desde).slice(8)))).padStart(2, '0')}`
  : masDias(q.hasta, 15))
// Primer pago del mes (≈ día 15) si cae el 20 o antes; si no, segundo (≈ día 30)
export const esPrimerPago = (fechaPago) => Number(fechaPago.slice(8, 10)) <= 20

// ---------------------------------------------------------------- festivos (Código de Trabajo, art. 190)
function pascua(anio) {
  const a = anio % 19, b = Math.floor(anio / 100), c = anio % 100, d = Math.floor(b / 4), e = b % 4
  const f = Math.floor((b + 8) / 25), g = Math.floor((b - f + 1) / 3), h = (19 * a + b - d - g + 15) % 30
  const i = Math.floor(c / 4), k = c % 4, l = (32 + 2 * e + 2 * i - h - k) % 7, m = Math.floor((a + 11 * h + 22 * l) / 451)
  const mes = Math.floor((h + l - 7 * m + 114) / 31), dia = ((h + l - 7 * m + 114) % 31) + 1
  return `${anio}-${dos(mes)}-${dos(dia)}`
}
const cacheFestivos = new Map()
export function festivosDe(anio, extra = []) {
  const clave = `${anio}|${extra.join(',')}`
  if (cacheFestivos.has(clave)) return cacheFestivos.get(clave)
  const p = pascua(anio)
  const fijos = ['01-01', '05-01', '05-10', '06-17', '08-06', '09-15', '11-02', '12-25', ...extra]
  const s = new Set([...fijos.map((md) => `${anio}-${md}`), masDias(p, -3), masDias(p, -2), masDias(p, -1)])
  cacheFestivos.set(clave, s)
  return s
}
export const esFestivo = (iso, extra = []) => festivosDe(Number(iso.slice(0, 4)), extra).has(iso)
export function nombreFestivo(iso) {
  const md = iso.slice(5)
  const p = pascua(Number(iso.slice(0, 4)))
  if (iso === masDias(p, -3)) return 'Jueves Santo'
  if (iso === masDias(p, -2)) return 'Viernes Santo'
  if (iso === masDias(p, -1)) return 'Sábado Santo'
  return ({ '01-01': 'Año Nuevo', '05-01': 'Día del Trabajo', '05-10': 'Día de la Madre', '06-17': 'Día del Padre',
    '08-06': 'Fiestas agostinas', '09-15': 'Independencia', '11-02': 'Día de los Difuntos', '12-25': 'Navidad' })[md] || 'Festivo'
}

// ---------------------------------------------------------------- horas de un turno de planilla
const minutos = (hhmm) => Number(hhmm.slice(0, 2)) * 60 + Number(hhmm.slice(3, 5))
const PASO = 15 // minutos

// Duración del turno en horas (por la etiqueta 'HH:MM–HH:MM')
export function duracion(t) {
  const [a, b] = t.etiqueta.split(/[–-]/)
  const ini = minutos(a); let fin = minutos(b)
  if (fin <= ini) fin += 1440
  return (fin - ini) / 60
}

// Festivo al inicio / al fin (día siguiente) según el calendario
export function festivosDelTurno(t, extra = []) {
  return { festIni: esFestivo(t.fecha, extra), festFin: esFestivo(masDias(t.fecha, 1), extra) }
}

/**
 * Reparte las horas de un turno de planilla en categorías (solo lo que se paga aparte del sueldo base).
 * - Turno de día (empieza antes de las 6 PM): 8 h ordinarias + 1 h de comida si dura 9 h o más (en festivo la comida no se descuenta);
 *   el resto es extra. Las horas entre 7 PM y 6 AM son nocturnas.
 * - Turno de noche (empieza a las 6 PM o después): 7 h ordinarias nocturnas desde las 7 PM; antes y después, extra.
 * - Antes de medianoche manda el día de inicio y después el día siguiente para saber si es festivo.
 * - permisoHoras: se quitan las horas extra y recargos de las últimas N horas del turno (el sueldo base no cambia).
 */
export function horasTurno(t, { festIni = false, festFin = false, permisoHoras = 0 } = {}) {
  const [a, b] = t.etiqueta.split(/[–-]/)
  const ini = minutos(a); let fin = minutos(b)
  if (fin <= ini) fin += 1440
  const dur = fin - ini
  const nocturno = (m) => { const x = m % 1440; return x >= 19 * 60 || x < 6 * 60 }
  const festivo = (m) => (m < 1440 ? festIni : festFin)
  const turnoNoche = ini >= 18 * 60
  const comida = !turnoNoche && dur >= 9 * 60 && !festIni ? 60 : 0
  const res = Object.fromEntries(CATEGORIAS.map((c) => [c.id, 0]))
  const corte = fin - Math.max(0, permisoHoras) * 60 // desde aquí no se trabajó (permiso)
  let ordNoct = 0 // minutos ordinarios nocturnos usados (turno de noche)
  for (let m = ini; m < fin; m += PASO) {
    let tipo // 'ord' | 'comida' | 'extra'
    if (turnoNoche) {
      if (nocturno(m) && ordNoct < 7 * 60) { tipo = 'ord'; ordNoct += PASO } else tipo = 'extra'
    } else {
      const usado = m - ini
      tipo = usado < 480 ? 'ord' : usado < 480 + comida ? 'comida' : 'extra'
    }
    if (m >= corte || tipo === 'comida') continue
    const n = nocturno(m), f = festivo(m)
    let cat = null
    if (tipo === 'ord') cat = n ? (f ? 'festivo_nocturno' : 'nocturnidad') : (f ? 'festivo_diurno' : null)
    else cat = n ? (f ? 'extra_festivo_nocturno' : 'extra_nocturna') : (f ? 'extra_festivo_diurno' : 'extra_diurna')
    if (cat) res[cat] += PASO / 60
  }
  return res
}

const sumar = (a, b) => { const r = { ...a }; for (const k in b) r[k] = (r[k] || 0) + b[k]; return r }
const redondear = (n) => Math.round((n + Number.EPSILON) * 100) / 100

export function renta(gravable, tabla) {
  for (const t of tabla) {
    if (t.hasta == null || gravable <= t.hasta) return redondear(Math.max(0, t.fijo + (gravable - t.sobre) * (t.pct / 100)))
  }
  return 0
}

// ---------------------------------------------------------------- pagos de planilla
/**
 * turnos: turnos de planilla de la persona (con anulado/observacion).
 * guardados: { [fecha_pago_original]: { datos } } con ajustes del usuario:
 *   datos = { fecha_pago?, base?, isss_previo?, manual?: {cat: horas} | null, turnos?: { [id]: { festIni, festFin, permiso } } }
 * Devuelve la lista de pagos (del más antiguo al más nuevo).
 */
export function pagosPlanilla(turnos, cfg, guardados = {}, { desde = null } = {}) {
  const c = cfg.planilla
  const lista = (turnos || []).filter((t) => t.seccion === 'planilla')
  if (!lista.length) return []
  const fechas = lista.map((t) => t.fecha).sort()
  let q = quincenaDe(desde && desde > fechas[0] ? desde : fechas[0])
  const ultima = quincenaDe(fechas[fechas.length - 1])
  const pagos = []
  while (q.desde <= ultima.desde) {
    const clave = fechaPagoPlanilla(q)
    const g = guardados[clave]?.datos || {}
    const deQ = lista.filter((t) => t.fecha >= q.desde && t.fecha <= q.hasta).sort((x, y) => x.inicio.localeCompare(y.inicio))
    const detalle = deQ.map((t) => {
      const auto = festivosDelTurno(t, cfg.festivos_extra)
      const aj = g.turnos?.[t.id] || {}
      const opciones = { festIni: aj.festIni ?? auto.festIni, festFin: aj.festFin ?? auto.festFin, permisoHoras: Number(aj.permiso || 0) }
      const horas = t.anulado ? Object.fromEntries(CATEGORIAS.map((k) => [k.id, 0])) : horasTurno(t, opciones)
      return { turno: t, ...opciones, auto, horas, editado: !!g.turnos?.[t.id] }
    })
    const horas = g.manual || detalle.reduce((acc, d) => sumar(acc, d.horas), Object.fromEntries(CATEGORIAS.map((k) => [k.id, 0])))
    const fechaPago = g.fecha_pago || clave
    const base = g.base != null ? Number(g.base) : c.base_quincena
    pagos.push({ clave, fechaPago, quincena: q, primer: esPrimerPago(fechaPago), base, detalle, horas, manual: !!g.manual,
      isssPrevioGuardado: g.isss_previo, guardado: !!guardados[clave], nota: g.nota || '' })
    q = siguienteQuincena(q)
  }
  // Montos y descuentos (el ISSS del 2.º pago depende del 1.º del mismo mes)
  for (const p of pagos) {
    const extras = redondear(CATEGORIAS.reduce((s, k) => s + (p.horas[k.id] || 0) * (c.tarifas[k.id] || 0), 0))
    const total = redondear(p.base + extras)
    const tresPct = redondear(total * (c.isss / 100))
    let isssPrevio = 0
    let faltaIsssPrevio = false
    if (!p.primer) {
      const mes = p.fechaPago.slice(0, 7)
      const primero = pagos.find((x) => x !== p && x.primer && x.fechaPago.slice(0, 7) === mes)
      if (p.isssPrevioGuardado != null && p.isssPrevioGuardado !== '') isssPrevio = Number(p.isssPrevioGuardado)
      else if (primero?.isss != null) isssPrevio = primero.isss
      else faltaIsssPrevio = true
    }
    const isss = p.primer ? Math.min(tresPct, c.isss_tope) : Math.max(0, Math.min(tresPct, redondear(c.isss_tope - isssPrevio)))
    const afp = redondear(total * (c.afp / 100))
    const isr = renta(redondear(total - isss - afp), c.renta)
    const descuentos = redondear(isss + afp + isr)
    Object.assign(p, { extras, total, isss: redondear(isss), isssPrevio, faltaIsssPrevio, afp, isr, descuentos, neto: redondear(total - descuentos) })
  }
  return pagos
}

// ---------------------------------------------------------------- pagos de Servicios Profesionales
export function tarifaSP(horas, tarifas) {
  const h = Math.round(horas * 4) / 4
  if (tarifas[h] != null) return Number(tarifas[h])
  // Duraciones sin tarifa propia: proporcional a la de 12 h
  return redondear((Number(tarifas[12]) / 12) * h)
}
export const fechaPagoSP = (mes) => ajustarFinde(`${masDias(finDeMes(`${mes}-01`), 1).slice(0, 7)}-15`)

/**
 * guardados: { [fecha_pago_original]: { datos } } con datos = { fecha_pago?, extra?: {monto, nota}, otroValor?: [{horas, n, valor}] }
 */
export function pagosSP(turnos, cfg, guardados = {}) {
  const c = cfg.sp
  const lista = (turnos || []).filter((t) => t.seccion === 'sp' && !t.anulado)
  const meses = [...new Set(lista.map((t) => t.fecha.slice(0, 7)))].sort()
  return meses.map((mes) => {
    const clave = fechaPagoSP(mes)
    const g = guardados[clave]?.datos || {}
    const deMes = lista.filter((t) => t.fecha.slice(0, 7) === mes).sort((x, y) => x.inicio.localeCompare(y.inicio))
    const grupos = {}
    for (const t of deMes) {
      const h = duracion(t)
      grupos[h] ||= { horas: h, n: 0, tarifa: tarifaSP(h, c.tarifas) }
      grupos[h].n++
    }
    const filas = Object.values(grupos).sort((a, b) => b.horas - a.horas)
    let total = filas.reduce((s, f) => s + f.n * f.tarifa, 0)
    const otroValor = (g.otroValor || []).map((o) => {
      const fila = grupos[o.horas]
      const n = Math.min(Number(o.n || 0), fila?.n || 0)
      return { ...o, n, diferencia: redondear(n * (Number(o.valor || 0) - (fila?.tarifa || 0))) }
    })
    total += otroValor.reduce((s, o) => s + o.diferencia, 0)
    const extra = Number(g.extra?.monto || 0)
    total = redondear(total + extra)
    const retencion = redondear(total * (c.retencion / 100))
    return { clave, fechaPago: g.fecha_pago || clave, mes, turnos: deMes, filas, otroValor, extra: g.extra || null,
      total, retencion, neto: redondear(total - retencion), guardado: !!guardados[clave] }
  })
}

export const dinero = (n) => `$${(Number(n) || 0).toLocaleString('en-US', { minimumFractionDigits: 2, maximumFractionDigits: 2 })}`
