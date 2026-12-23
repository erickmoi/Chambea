// @ts-nocheck
// Recibe la hoja oficial desde el puente de Google Apps Script y la aplica en Chambea.
// Solo cambia lo necesario (pausas, turnos nuevos y quitados) con public.sincronizar_hoja.
// El lector de la hoja es el mismo de la app (src/lib/importador.js).
// deno-lint-ignore-file no-explicit-any
const ZONA = '-06:00' // El Salvador: UTC-6 todo el año (sin horario de verano)
const RE_TURNO = /(\d{1,2}):(\d{2})\s*(am|pm)\s*-\s*(\d{1,2}):(\d{2})\s*(am|pm)/i
const RE_REFERENCIAS = /REFERENCIAS|RERERENCIAS/i
// Textos que se sabe que NO son turno (no se avisan como "no reconocidos")
const RE_SIN_TURNO = /^(libre|vacaci[oó]n(es)?|permiso.*|incapacidad.*|-|)$/i
const ETIQUETAS_SP = new Set(['COMIDA', 'DESCANSO', 'TURNO NOCTURNO', 'TOTAL', 'MEDICO / FECHA'])

const texto = (v: any) => (v == null ? '' : String(v).replace(/\s+/g, ' ').trim())
const dos = (n: any) => String(n).padStart(2, '0')

const normalizar = (s: any) =>
  texto(s).normalize('NFKD').replace(/[\u0300-\u036f]/g, '').toUpperCase()

const esFecha = (v: any) => v instanceof Date && !Number.isNaN(v.getTime())
const isoFecha = (d: Date) => `${d.getUTCFullYear()}-${dos(d.getUTCMonth() + 1)}-${dos(d.getUTCDate())}`

function sumarDia(iso: any) {
  const d = new Date(`${iso}T00:00:00Z`)
  d.setUTCDate(d.getUTCDate() + 1)
  return isoFecha(d)
}

// '07:00pm-07:00am' → { hi: '19:00', hf: '07:00' } · null si no es un horario
function leerHorario(valor: any) {
  const m = RE_TURNO.exec(texto(valor))
  if (!m) return null
  const h = (hh, mm, ap) => `${dos((Number(hh) % 12) + (ap.toLowerCase() === 'pm' ? 12 : 0))}:${mm}`
  return { hi: h(m[1], m[2], m[3]), hf: h(m[4], m[5], m[6]) }
}

// '1:30 - 2:30 pm' → '13:30–14:30'. El AM/PM solo viene al final: se deduce el del inicio
// (la pausa más corta que tenga sentido, máximo 5 horas).
const RE_PAUSA = /(\d{1,2}):(\d{2})\s*-\s*(\d{1,2}):(\d{2})\s*(am|pm)/i
function leerPausa(valor: any) {
  const m = RE_PAUSA.exec(texto(valor))
  if (!m) return null
  const fin = ((Number(m[3]) % 12) + (m[5].toLowerCase() === 'pm' ? 12 : 0)) * 60 + Number(m[4])
  const base = (Number(m[1]) % 12) * 60 + Number(m[2])
  let mejor = null
  for (const ini of [base, base + 720]) {
    const dur = (fin - ini + 1440) % 1440
    if (dur > 0 && dur <= 300 && (mejor == null || dur < mejor.dur)) mejor = { ini, dur }
  }
  if (!mejor) return null
  const hm = (min) => `${dos(Math.floor(min / 60) % 24)}:${dos(min % 60)}`
  return `${hm(mejor.ini)}–${hm(fin)}`
}

// Solo estas marcas se muestran (otras notas como SUPERVISOR o REFUERZO no)
const RE_OBSERVACION = /PERMUTA|PERMISO|CAMBIO DE TURNO|INCAPACIDAD|COMPENSATORIO/i
// Observación escrita en las filas de notas (PERMUTA, PERMISO PERSONAL…): no es pausa ni referencias
function leerObservacion(...celdas: any[]) {
  for (const c of celdas) {
    const t = texto(c)
    if (!t || leerPausa(t) || leerHorario(t) || !RE_OBSERVACION.test(t)) continue
    const s = t.slice(0, 40).toLowerCase()
    return s.charAt(0).toUpperCase() + s.slice(1)
  }
  return null
}
// Turno RECIBIDO por permuta: la hoja lo escribe 'P - 06:00am-06:00pm' (fondo gris). Sí se trabaja.
const RE_RECIBIDO = /^\s*P\s*[-–]/i
const conObs = (t: any, a: any, b: any, celda: any = null) =>
  ({ ...t, observacion: RE_RECIBIDO.test(texto(celda)) ? 'Permuta recibida' : leerObservacion(a, b) })

function armarTurno(nombre: any, fecha: any, horario: any, funcion: any, supervisor: any, comida: any = null, descanso: any = null) {
  const fechaFin = horario.hf <= horario.hi ? sumarDia(fecha) : fecha
  return {
    comida,
    descanso,
    nombre: texto(nombre),
    fecha,
    inicio: `${fecha}T${horario.hi}:00${ZONA}`,
    fin: `${fechaFin}T${horario.hf}:00${ZONA}`,
    funcion,
    etiqueta: `${horario.hi}–${horario.hf}`,
    supervisor,
  }
}

// Copiado de src/lib/importador.js (mismo lector que la app)
// ---------------------------------------------------------------- fechas
// Las hojas viejas traen la fecha de muchas formas: celda de fecha, número de Excel sin formato,
// texto "01/02/2026" o "2 de febrero", o solo el día ("1", "LUN 1") con el mes en el título o en el nombre.
const MESES = ['ENERO', 'FEBRERO', 'MARZO', 'ABRIL', 'MAYO', 'JUNIO', 'JULIO', 'AGOSTO', 'SEPTIEMBRE', 'OCTUBRE', 'NOVIEMBRE', 'DICIEMBRE']
const RE_MES = /\b(ENE(?:RO)?|FEB(?:RERO)?|MAR(?:ZO)?|ABR(?:IL)?|MAY(?:O)?|JUN(?:IO)?|JUL(?:IO)?|AGO(?:STO)?|SEP(?:T(?:IEMBRE)?)?|SET(?:IEMBRE)?|OCT(?:UBRE)?|NOV(?:IEMBRE)?|DIC(?:IEMBRE)?)\b/
const RE_MES_LARGO = new RegExp(`\\b(${MESES.join('|')}|SETIEMBRE)\\b`)
const numMes = (t) => { const k = t.slice(0, 3) === 'SET' ? 'SEP' : t.slice(0, 3); return MESES.findIndex((m) => m.startsWith(k)) + 1 }
const isoDe = (a, m, d) => {
  const f = new Date(Date.UTC(a, m - 1, d))
  return f.getUTCMonth() === m - 1 && f.getUTCDate() === d ? isoFecha(f) : null
}

// Mes y año que aparecen en el nombre de la hoja/archivo o en las primeras filas (títulos)
function contextoFechas(data, ...nombres) {
  // En nombres se aceptan abreviaturas (feb, abr…); en las celdas solo el nombre completo,
  // porque "MAR 3" o "MIE 4" son días de la semana, no meses
  const limpio = (t) => normalizar(t).replace(/[_\-.]+/g, ' ')
  const textos = [...nombres.map((n) => [limpio(n), RE_MES]), ...data.slice(0, 12).flat().filter((v) => typeof v === 'string').map((t) => [limpio(t), RE_MES_LARGO])]
  let mes = null, anio = null
  for (const [t, re] of textos) {
    if (!mes) { const m = re.exec(t); if (m) mes = numMes(m[1]) }
    if (!anio) { const a = /\b(20\d{2})\b/.exec(t); if (a) anio = Number(a[1]) }
    if (mes && anio) break
  }
  if (!anio) {
    // Sin año escrito: el más cercano a hoy (en diciembre, "enero" es del año que viene; en enero, "diciembre" del anterior)
    const hoy = new Date(), a = hoy.getFullYear(), m = hoy.getMonth() + 1
    anio = !mes ? a : mes - m > 6 ? a - 1 : m - mes > 6 ? a + 1 : a
  }
  return { mes, anio }
}

// Devuelve { iso } para fechas completas o { dia } si la celda solo trae el número de día
function leerFecha(v, ctx) {
  if (esFecha(v)) return { iso: isoFecha(v) }
  if (typeof v === 'number') {
    if (v > 20000 && v < 80000 && Number.isInteger(v)) return { iso: isoFecha(new Date(Date.UTC(1899, 11, 30) + v * 86400000)) }
    if (Number.isInteger(v) && v >= 1 && v <= 31) return { dia: v }
    return null
  }
  const t = normalizar(v)
  if (!t || leerHorario(t)) return null
  let m = /^(?:[A-Z]+\.?\s*)?(\d{1,2})[/\-.](\d{1,2})[/\-.](\d{2,4})$/.exec(t) // 01/02/2026 · LUN 01-02-26
  if (m) { const a = Number(m[3]) < 100 ? 2000 + Number(m[3]) : Number(m[3]); const iso = isoDe(a, Number(m[2]), Number(m[1])); return iso ? { iso } : null }
  m = /^(?:[A-Z]+\.?,?\s*)?([A-Z]{3,10})\.?,?\s*(\d{1,2}),?\s*(?:DE\s*)?(\d{4})?$/.exec(t) // VIERNES, ENERO 01, 2027 · viernes,enero01,2027
  if (m && RE_MES.test(m[1])) { const iso = isoDe(m[3] ? +m[3] : ctx.anio, numMes(m[1]), +m[2]); return iso ? { iso } : null }
  m = /^(\d{4})-(\d{1,2})-(\d{1,2})/.exec(t)
  if (m) { const iso = isoDe(+m[1], +m[2], +m[3]); return iso ? { iso } : null }
  m = /^(?:[A-Z]+\.?,?\s*)?(\d{1,2})\s*(?:DE\s*)?([A-Z]{3,10})\.?(?:\s*(?:DE\s*|DEL\s*)?(\d{4}))?$/.exec(t) // 2 de febrero (de 2026) · LUNES 2 FEB
  if (m && RE_MES.test(m[2])) { const iso = isoDe(m[3] ? +m[3] : ctx.anio, numMes(m[2]), +m[1]); return iso ? { iso } : null }
  m = /^(?:(?:LUN|MAR|MIE|JUE|VIE|SAB|DOM)[A-Z]*\.?\s*)?(\d{1,2})$/.exec(t) // 1 · LUNES 1 · L 1
  if (m && +m[1] >= 1 && +m[1] <= 31) return { dia: +m[1] }
  m = /^(\d{1,2})\s*(?:LUN|MAR|MIE|JUE|VIE|SAB|DOM)[A-Z]*$/.exec(t) // 1 LUNES
  if (m && +m[1] >= 1 && +m[1] <= 31) return { dia: +m[1] }
  return null
}

// Primera racha de columnas con fechas consecutivas (ignora columnas sueltas de otros meses)
function columnasDeFechas(fila, desdeCol, ctx = { mes: null, anio: new Date().getFullYear() }) {
  const cols = []
  let mes = ctx.mes, anio = ctx.anio, ultimoDia = 0
  for (let c = desdeCol; c < fila.length; c++) {
    const f = leerFecha(fila[c], ctx)
    let iso = f?.iso || null
    if (f?.dia != null) {
      if (!mes) { if (cols.length) break; continue } // solo el día y no se sabe el mes
      if (cols.length && f.dia < ultimoDia) { mes += 1; if (mes > 12) { mes = 1; anio += 1 } } // pasa al mes siguiente
      iso = isoDe(anio, mes, f.dia)
      ultimoDia = f.dia
    }
    if (!iso) {
      if (cols.length) break
      continue
    }
    if (cols.length && iso !== sumarDia(cols[cols.length - 1].fecha)) {
      if (cols.length >= 7) break
      cols.length = 0; ultimoDia = f?.dia ?? 0; mes = ctx.mes; anio = ctx.anio // la racha anterior era corta: empezar de nuevo
      if (f?.dia != null) iso = isoDe(anio, mes, f.dia)
      if (!iso) continue
    }
    cols.push({ col: c, fecha: iso })
  }
  return cols
}

// Mensaje útil cuando no se encuentra la fila de fechas
function sinFechas(data, hoja, ctx) {
  const muestra = data.slice(0, 8).map((f) => f.slice(0, 8).map((v) => (esFecha(v) ? isoFecha(v) : texto(v))).filter(Boolean).slice(0, 5).join(' | ')).filter(Boolean).slice(0, 4)
  const sinMes = !ctx.mes ? ' Si la fila solo trae el número de día, escribe el mes en el nombre de la hoja o del archivo (por ejemplo «Planilla febrero 2026»).' : ''
  return new Error(`No encontré la fila de fechas en la hoja de ${hoja}.${sinMes} Primeras filas: ${muestra.join(' · ') || '(vacías)'}`)
}

// ---------------------------------------------------------------- PLANILLA
// Formato completo: bloques de 3 filas (turno · nota 1 · nota 2), nombre en B y AREA en C.
// Formato simple (hoja de incidencias): GRUPOS | NOMBRE | fechas…, una fila por persona y sin notas.
function leerPlanilla(data, ctx) {
  const filaFechas = data.findIndex((f) => columnasDeFechas(f, 2, ctx).length >= 7)
  if (filaFechas < 0) throw sinFechas(data, 'planilla', ctx)
  const dias = columnasDeFechas(data[filaFechas], 2, ctx)
  // Formato simple (una fila por persona, sin filas de comida/descanso): sin columna de área,
  // o con área pero la fila de abajo ya es otra persona (ej. hoja de enero 2027)
  const personas = []
  for (let i = filaFechas + 1; i < data.length; i++) {
    const n = texto(data[i][1]), ar = normalizar(data[i][2])
    if (n && !leerHorario(n) && ar && !leerHorario(ar)) personas.push(i)
  }
  const seguidas = personas.filter((i, k) => personas[k + 1] === i + 1).length
  const unaFila = personas.length > 3 && seguidas / personas.length > 0.5
  const simple = dias[0].col === 2 || unaFila
  const turnos = []
  const raros = []
  for (let i = filaFechas + 1; i < data.length; i++) {
    const f = data[i]
    const nombre = texto(f[1])
    if (!nombre || leerHorario(nombre)) continue
    const area = dias[0].col === 2 ? 'TRIAJE' : normalizar(f[2])
    if (!area || leerHorario(area)) continue
    const supervisor = /SUPERVISOR/.test(area)
    for (const { col, fecha } of dias) {
      const horario = leerHorario(f[col])
      if (!horario) {
        if (!RE_SIN_TURNO.test(texto(f[col]))) raros.push({ nombre, fecha, valor: texto(f[col]) })
        continue
      }
      if (simple) {
        // Sin notas: la función (supervisor) la decide la base según la persona
        turnos.push(conObs(armarTurno(nombre, fecha, horario, supervisor ? 'supervisor' : 'triaje', supervisor), null, null, f[col]))
        continue
      }
      const notas = `${texto(data[i + 1]?.[col])} ${texto(data[i + 2]?.[col])}`
      const funcion = supervisor ? 'supervisor' : RE_REFERENCIAS.test(notas) ? 'referencias' : 'triaje'
      turnos.push(conObs(armarTurno(nombre, fecha, horario, funcion, supervisor,
        leerPausa(data[i + 1]?.[col]), leerPausa(data[i + 2]?.[col])), data[i + 1]?.[col], data[i + 2]?.[col], f[col]))
    }
  }
  return { turnos, raros, dias: dias.map((d) => d.fecha) }
}

// ---------------------------------------------------------------- SP
// Por persona: fila diurna (+COMIDA, DESCANSO) y opcional TURNO NOCTURNO (+COMIDA, DESCANSO).
function leerSP(data: any[][], ctx: any) {
  const filaFechas = data.findIndex((f) => columnasDeFechas(f, 1, ctx).length >= 7)
  if (filaFechas < 0) throw new Error('No encontré la fila de fechas en la hoja de SP.')
  const dias = columnasDeFechas(data[filaFechas], 1, ctx)
  const turnos: any[] = []
  const raros: any[] = []
  const etiqueta = (i: number) => normalizar(data[i]?.[0])
  for (let i = filaFechas + 1; i < data.length; i++) {
    const nombre = texto(data[i][0])
    const n = normalizar(nombre)
    if (!nombre || ETIQUETAS_SP.has(n) || leerHorario(nombre)) continue
    // Bloque del médico: desde su nombre hasta el siguiente nombre (sirve con 4 o 6 filas y sin etiquetas)
    let fin = i + 1
    while (fin < data.length && (!texto(data[fin]?.[0]) || ETIQUETAS_SP.has(etiqueta(fin)))) fin++
    if (!data.slice(i + 1, fin).some((_x, k) => etiqueta(i + 1 + k) === 'COMIDA')) continue // no es un médico
    const filas = [i]
    for (let r = i + 1; r < fin; r++) {
      const e = etiqueta(r)
      if (e !== 'COMIDA' && e !== 'DESCANSO' && data[r].some((v) => leerHorario(v))) filas.push(r)
    }
    for (const r of filas) {
      for (const { col, fecha } of dias) {
        const v = data[r][col]
        const horario = leerHorario(v)
        if (!horario) {
          if (!RE_SIN_TURNO.test(texto(v))) raros.push({ nombre, fecha, valor: texto(v) })
          continue
        }
        const com = etiqueta(r + 1) === 'COMIDA' ? data[r + 1]?.[col] : null
        const des = etiqueta(r + 2) === 'DESCANSO' ? data[r + 2]?.[col] : etiqueta(r + 1) === 'DESCANSO' ? data[r + 1]?.[col] : null
        const notas = `${texto(com)} ${texto(des)}`
        turnos.push(conObs(armarTurno(nombre, fecha, horario, RE_REFERENCIAS.test(notas) ? 'referencias' : 'general', false,
          leerPausa(com), leerPausa(des)), com, des, v))
      }
    }
  }
  return { turnos, raros, dias: dias.map((d) => d.fecha) }
}

// ¿Qué tipo de hoja es? Por nombre y, si no, por estructura.
function tipoDeHoja(nombreHoja: string, data: any[][]) {
  const n = normalizar(nombreHoja)
  if (/PLANILLA/.test(n)) return 'planilla'
  if (/\bSP\b|SERVICIOS/.test(n)) return 'sp'
  const cabecera = data.slice(0, 6).map((f) => f.map(normalizar).join('|')).join('|')
  if (/MEDICO \/ FECHA/.test(cabecera)) return 'sp'
  if (/NOMBRE/.test(cabecera) && /AREA/.test(cabecera)) return 'planilla'
  if (/GRUPOS/.test(cabecera) && /NOMBRE/.test(cabecera)) return 'planilla' // hoja de incidencias
  return null
}

function resumir(turnos: any[]) {
  const porFuncion = {}
  for (const t of turnos) porFuncion[t.funcion] = (porFuncion[t.funcion] || 0) + 1
  return { turnos: turnos.length, personas: new Set(turnos.map((t) => normalizar(t.nombre))).size, porFuncion }
}


// Las fechas llegan como 'D:2026-11-01' desde Apps Script
const celda = (v: any) => (typeof v === 'string' && /^D:\d{4}-\d{2}-\d{2}$/.test(v) ? new Date(`${v.slice(2)}T00:00:00Z`) : v)

Deno.serve(async (req) => {
  if (req.method !== 'POST') return new Response('Usa POST', { status: 405 })
  let cuerpo: any
  try { cuerpo = await req.json() } catch { return Response.json({ ok: false, error: 'JSON no válido' }, { status: 400 }) }
  const secciones: any[] = []
  const ignoradas: string[] = []
  for (const h of cuerpo.hojas ?? []) {
    const data = (h.filas ?? []).map((f: any[]) => f.map(celda))
    const seccion = tipoDeHoja(h.nombre ?? '', data)
    if (!seccion) { ignoradas.push(h.nombre); continue }
    try {
      const ctx = contextoFechas(data, h.nombre ?? '', cuerpo.archivo ?? '')
      const r = seccion === 'planilla' ? leerPlanilla(data, ctx) : leerSP(data, ctx)
      if (!r.turnos.length) { ignoradas.push(h.nombre); continue }
      secciones.push({ seccion, hoja: h.nombre, desde: r.dias[0], hasta: r.dias[r.dias.length - 1], turnos: r.turnos })
    } catch (e) {
      ignoradas.push(`${h.nombre} (${(e as Error).message})`)
    }
  }
  if (!secciones.length) return Response.json({ ok: false, error: 'No encontré hojas de PLANILLA ni de SP', ignoradas }, { status: 400 })

  const key = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? ''
  const r = await fetch(`${Deno.env.get('SUPABASE_URL')}/rest/v1/rpc/sincronizar_hoja`, {
    method: 'POST',
    headers: { apikey: key, Authorization: `Bearer ${key}`, 'Content-Type': 'application/json', 'Content-Profile': 'chambea' },
    body: JSON.stringify({ p_token: cuerpo.token ?? '', p_secciones: secciones }),
  })
  const res = await r.json()
  if (!r.ok) return Response.json({ ok: false, error: res?.message ?? 'Error al aplicar', ignoradas }, { status: r.status })
  return Response.json({ ...res, ignoradas })
})
