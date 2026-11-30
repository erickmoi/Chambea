// Cálculo de salario: reconoce los turnos del horario y calcula cada pago (planilla quincenal y SP mensual).
// Cada quien ve lo suyo; la administración puede elegir a cualquier persona. Todo se puede corregir a mano y guardar.
import { Fragment, useCallback, useEffect, useMemo, useRef, useState } from 'react'
import Icono from '../components/Icono'
import { Cargando, Hoja, Interruptor, confirmar } from '../components/ui'
import { Segmentado } from '../components/turnos'
import { ElegirPersona } from './Calendario'
import { supabase } from '../lib/supabase'
import { rpc, nombreBonito } from '../lib/datos'
import { esAdmin } from '../lib/auth'
import { fechaCorta, horario, hoy, mesLargo, mesCorto } from '../lib/fechas'
import { vibrar } from '../lib/tema'
import {
  CATEGORIAS, unirConfig, pagosPlanilla, pagosSP, dinero, nombreFestivo, masDias, duracion,
} from '../lib/salario'

const rango = (q) => `${Number(q.desde.slice(8))}–${Number(q.hasta.slice(8))} ${mesCorto(q.desde)}`
const horasTexto = (h) => (Number.isInteger(h) ? `${h} h` : `${h.toFixed(2).replace(/0$/, '')} h`)

export default function Salario({ cuenta, avisar }) {
  const admin = esAdmin(cuenta)
  const [persona, setPersona] = useState(null) // null = yo
  const [elegir, setElegir] = useState(false)
  const personaId = persona?.id ?? cuenta.persona_id
  const [datos, setDatos] = useState(null)
  const [turnos, setTurnos] = useState(null)
  const [error, setError] = useState('')
  const [tipo, setTipo] = useState(() => { try { return localStorage.getItem('chambea.salario.tipo') || 'planilla' } catch { return 'planilla' } })
  const [abierto, setAbierto] = useState(null) // clave del pago abierto
  const [tarifas, setTarifas] = useState(false)

  const cargar = useCallback(async () => {
    if (!personaId) return
    setError('')
    try {
      const [d, t] = await Promise.all([
        rpc('salario_datos', { p_persona: personaId }),
        supabase.from('turnos').select('id, seccion, fecha, inicio, fin, etiqueta, anulado, observacion, es_cambio')
          .eq('persona_id', personaId).order('inicio').limit(5000).then(({ data, error: e }) => { if (e) throw e; return data }),
      ])
      setDatos(d); setTurnos(t)
    } catch (e) { setError(e.message) }
  }, [personaId])
  useEffect(() => { setDatos(null); setTurnos(null); cargar() }, [cargar])
  useEffect(() => { try { localStorage.setItem('chambea.salario.tipo', tipo) } catch { /* nada */ } }, [tipo])

  const cfg = useMemo(() => unirConfig(datos?.general, datos?.personal), [datos])
  const guardados = useMemo(() => {
    const g = { planilla: {}, sp: {} }
    for (const x of datos?.guardados || []) g[x.tipo][x.clave] = x
    return g
  }, [datos])
  const planilla = useMemo(() => (turnos ? pagosPlanilla(turnos, cfg, guardados.planilla) : []), [turnos, cfg, guardados])
  const sp = useMemo(() => (turnos ? pagosSP(turnos, cfg, guardados.sp) : []), [turnos, cfg, guardados])
  const hayP = planilla.length > 0, haySP = sp.length > 0
  const tipoVisible = tipo === 'sp' ? (haySP ? 'sp' : 'planilla') : (hayP ? 'planilla' : 'sp')
  const todos = tipoVisible === 'sp' ? sp : planilla
  // Años con pagos (al subir horarios anteriores aparecen más); por defecto el año en curso o el último con pagos
  const anios = useMemo(() => [...new Set(todos.map((p) => p.fechaPago.slice(0, 4)))].sort(), [todos])
  const [anioElegido, setAnio] = useState(null)
  const anio = anios.includes(anioElegido) ? anioElegido : (anios.includes(hoy().slice(0, 4)) ? hoy().slice(0, 4) : anios[anios.length - 1])
  const lista = useMemo(() => todos.filter((p) => p.fechaPago.startsWith(anio || '')), [todos, anio])

  if (!personaId) return <div className="mx-auto max-w-lg p-6"><p className="tarjeta text-sm text-slate-600">Tu cuenta todavía no está enlazada a una persona del horario.</p></div>

  return (
    <div className="mx-auto max-w-3xl space-y-4 p-4">
      <div className="flex items-center gap-2">
        <h1 className="mr-auto text-xl font-bold tracking-tight text-slate-900">Mi salario</h1>
        {admin && (
          <button className="boton-icono text-slate-700" onClick={() => setElegir(true)} aria-label="Ver el salario de otra persona" title="Ver el salario de otra persona">
            <Icono n="usuarios" size={20} />
          </button>
        )}
        <button className="btn-secundario flex items-center gap-1.5 px-3 py-2 text-sm" onClick={() => setTarifas(true)}>
          <Icono n="calculadora" size={18} />Tarifas
        </button>
      </div>
      {persona && (
        <div className="animar-entrada flex items-center gap-2 rounded-xl bg-marca-claro px-3 py-2 text-sm text-marca-texto">
          <Icono n="usuarios" size={18} /><span className="min-w-0 flex-1 truncate">Viendo a <b>{nombreBonito(persona.nombre)}</b></span>
          <button className="shrink-0 rounded-lg px-2 py-1 text-xs font-bold ring-1 ring-current" onClick={() => setPersona(null)}>Volver al mío</button>
        </div>
      )}

      {error && <div className="flex items-center justify-between gap-2 rounded-xl bg-red-50 p-3 text-sm text-red-700">{error}<button className="btn-secundario px-3 py-1.5 text-sm" onClick={cargar}>Reintentar</button></div>}
      {!datos && !error && <Cargando filas={4} />}

      {datos && !hayP && !haySP && (
        <div className="tarjeta text-center"><Icono n="salario" size={40} className="mx-auto text-marca-texto" />
          <p className="mt-2 font-semibold text-slate-800">Todavía no hay turnos para calcular</p>
          <p className="mt-1 text-sm text-slate-600">Cuando tu horario esté cargado, aquí verás cada pago calculado.</p></div>
      )}

      {datos && (hayP || haySP) && (
        <>
          {hayP && haySP && (
            <Segmentado etiqueta="Tipo de pago" valor={tipoVisible} onCambio={setTipo} opciones={[
              { id: 'planilla', texto: 'Planilla' }, { id: 'sp', texto: 'Servicios Profesionales' },
            ]} />
          )}
          {anios.length > 1 && (
            <div className="flex gap-2 overflow-x-auto pb-1" role="group" aria-label="Año">
              {anios.map((a) => (
                <button key={a} onClick={() => setAnio(a)} aria-pressed={a === anio}
                  className={`min-h-9 shrink-0 rounded-full px-4 text-sm font-semibold transition active:scale-95 ${a === anio ? 'bg-marca text-sobre-marca shadow' : 'bg-superficie text-slate-600 ring-1 ring-slate-200'}`}>{a}</button>
              ))}
            </div>
          )}
          <Resumen key={tipoVisible + anio} pagos={lista} todos={todos} tipo={tipoVisible} anio={anio} onVer={setAbierto} />
          <section className="space-y-2" aria-label="Pagos">
            <h2 className="text-sm font-semibold uppercase tracking-wide text-slate-500">{tipoVisible === 'sp' ? 'Pagos de Servicios Profesionales (mensuales)' : 'Pagos de planilla (quincenales)'}</h2>
            {[...lista].reverse().map((p, i, arr) => {
              const mes = p.fechaPago.slice(0, 7)
              const nuevoMes = tipoVisible === 'planilla' && arr.length > 4 && (i === 0 || arr[i - 1].fechaPago.slice(0, 7) !== mes)
              return (
                <Fragment key={p.clave}>
                  {nuevoMes && <p className="px-1 pt-2 text-xs font-semibold capitalize text-slate-500">{mesLargo(`${mes}-01`)}</p>}
                  <TarjetaPago p={p} tipo={tipoVisible} onClick={() => setAbierto(p.clave)} />
                </Fragment>
              )
            })}
          </section>
          <p className="text-center text-xs text-slate-500">Cálculo estimado según tu horario y las tarifas configuradas. Revisa y corrige si tu boleta dice otra cosa.</p>
        </>
      )}

      {abierto && tipoVisible === 'planilla' && (
        <DetallePlanilla clave={abierto} turnos={turnos} cfg={cfg} guardados={guardados.planilla} personaId={personaId}
          onCerrar={() => setAbierto(null)} onListo={() => { setAbierto(null); cargar() }} avisar={avisar} />
      )}
      {abierto && tipoVisible === 'sp' && (
        <DetalleSP clave={abierto} turnos={turnos} cfg={cfg} guardados={guardados.sp} personaId={personaId}
          onCerrar={() => setAbierto(null)} onListo={() => { setAbierto(null); cargar() }} avisar={avisar} />
      )}
      {tarifas && datos && (
        <MisTarifas cfg={cfg} personal={datos.personal} general={datos.general} personaId={personaId} tieneCuenta={datos.tiene_cuenta}
          onCerrar={() => setTarifas(false)} onListo={() => { setTarifas(false); cargar() }} avisar={avisar} />
      )}
      {elegir && <ElegirPersona actual={persona?.id} onCerrar={() => setElegir(false)}
        onElegir={(p) => { setElegir(false); setPersona(p && p.id !== cuenta.persona_id ? p : null) }} />}
    </div>
  )
}

// ---------------------------------------------------------------- siguiente pago + evolución (por tipo: planilla quincenal o SP mensual)
const leerGrafica = () => { try { return localStorage.getItem('chambea.salario.grafica2') || 'barras' } catch { return 'barras' } }

function Resumen({ pagos, todos, tipo, anio, onVer }) {
  const hoyIso = hoy()
  const [forma, setForma] = useState(leerGrafica)
  const [sel, setSel] = useState(null) // pago señalado en la gráfica
  useEffect(() => { try { localStorage.setItem('chambea.salario.grafica2', forma) } catch { /* nada */ } }, [forma])
  const sp = tipo === 'sp'
  const color = sp ? 'var(--color-sp, #5b4bc4)' : 'var(--color-planilla, #0f6b55)'
  const siguiente = todos.filter((p) => p.fechaPago >= hoyIso).sort((a, b) => a.fechaPago.localeCompare(b.fechaPago))[0]
  const anterior = [...todos].filter((p) => p.fechaPago < hoyIso).sort((a, b) => b.fechaPago.localeCompare(a.fechaPago))[0]
  const serie = [...pagos].sort((a, b) => a.fechaPago.localeCompare(b.fechaPago))
  const bruto = pagos.reduce((x, p) => x + p.total, 0)
  const desc = pagos.reduce((x, p) => x + (sp ? p.retencion : p.descuentos), 0)
  const neto = pagos.reduce((x, p) => x + p.neto, 0)
  const diferencia = siguiente && anterior ? siguiente.neto - anterior.neto : null
  const etiqueta = (p) => (sp ? mesCorto(`${p.mes}-01`) : `${Number(p.fechaPago.slice(8))} ${mesCorto(p.fechaPago)}`)

  // Gráfica en SVG: un espacio fijo por pago (barras de grosor constante). Si no caben, se desliza de lado;
  // abre mostrando los más recientes y a la izquierda quedan los meses anteriores.
  // Medidas en píxeles reales: en computadora caben más pagos con el mismo tamaño (no se agrandan)
  const caja = useRef(null)
  const [anchoCaja, setAnchoCaja] = useState(320)
  useEffect(() => {
    const el = caja.current
    if (!el || typeof ResizeObserver === 'undefined') return
    const ro = new ResizeObserver(([e]) => setAnchoCaja(Math.max(240, Math.round(e.contentRect.width))))
    ro.observe(el)
    return () => ro.disconnect()
  }, [])
  const ESPACIO = 46, H = 172, IZQ = 6, DER = 6, ARR = 36, ABA = 22, BARRA = 28
  const ancho = Math.max(ESPACIO, Math.min(110, (anchoCaja - IZQ - DER) / Math.max(1, serie.length)))
  const W = Math.max(anchoCaja, IZQ + DER + ancho * serie.length)
  const desliza = W > anchoCaja + 1
  const max = Math.max(1, ...serie.map((p) => p.neto)) * 1.12
  const x = (i) => IZQ + ancho * i + ancho / 2
  const y = (v) => ARR + (H - ARR - ABA) * (1 - v / max)
  const puntos = serie.map((p, i) => [x(i), y(p.neto)])
  const futuro = (p) => p.fechaPago >= hoyIso
  const iPrimerFuturo = serie.findIndex(futuro)
  const tramo = (a, b) => puntos.slice(a, b).map(([px, py], k) => `${k ? 'L' : 'M'}${px.toFixed(1)},${py.toFixed(1)}`).join(' ')
  const corte = iPrimerFuturo < 0 ? serie.length : Math.max(1, iPrimerFuturo)
  const area = puntos.length > 1 ? `${tramo(0, puntos.length)} L${puntos[puntos.length - 1][0].toFixed(1)},${H - ABA} L${puntos[0][0].toFixed(1)},${H - ABA} Z` : ''
  const marcado = sel != null ? serie[sel] : null
  const bw = Math.min(BARRA, ancho * 0.66)
  const corto = (v) => (v >= 1000 ? `${(v / 1000).toFixed(1)}k` : `${Math.round(v)}`)
  const elegir = (i) => setSel(sel === i ? null : i)

  // Al abrir (o cambiar de año/tipo de gráfica) se muestra el final: lo más reciente
  useEffect(() => {
    const el = caja.current
    if (!el) return
    const n = iPrimerFuturo < 0 ? serie.length - 1 : iPrimerFuturo + 1
    el.scrollLeft = el.scrollWidth // los más recientes
    if (n < serie.length - 1) el.scrollLeft = Math.max(0, (x(n) / W) * el.scrollWidth - el.clientWidth + 40)
  }, [forma, serie.length, anchoCaja]) // eslint-disable-line react-hooks/exhaustive-deps
  const [alInicio, setAlInicio] = useState(false)
  const alDesplazar = (e) => setAlInicio(e.currentTarget.scrollLeft < 8)

  return (
    <>
      {siguiente && (
        <div role="button" tabIndex={0} onClick={() => onVer(siguiente.clave)} onKeyDown={(e) => { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); onVer(siguiente.clave) } }} aria-label={`Siguiente pago: ver el detalle del ${fechaCorta(siguiente.fechaPago)}`}
          className="relative block w-full cursor-pointer rounded-2xl p-4 text-left text-white shadow-sm transition hover:shadow-md active:scale-[0.99]"
          style={{ background: sp ? 'linear-gradient(135deg, #5b4bc4, #3f3291)' : 'linear-gradient(135deg, #0f6e56, #0a4d3c)' }}>
          <span className="absolute right-3 top-3 flex items-center gap-1 rounded-full bg-white/20 px-2 py-1 text-[11px] font-semibold"><Icono n="ver" size={14} />Ver detalle</span>
          <p className="pr-24 text-xs font-semibold uppercase tracking-wide opacity-85">Siguiente pago · {sp ? 'Servicios Profesionales' : 'Planilla'}</p>
          <div className="mt-1 flex items-end justify-between gap-3">
            <p className="mono text-3xl font-bold leading-none">{dinero(siguiente.neto)}</p>
            {diferencia != null && Math.abs(diferencia) >= 0.01 && (
              <span className="rounded-full bg-white/20 px-2 py-0.5 text-xs font-semibold">{diferencia > 0 ? '▲' : '▼'} {dinero(Math.abs(diferencia))} vs. el anterior</span>
            )}
          </div>
          <p className="mt-1 text-sm opacity-90 first-letter:uppercase">
            {fechaCorta(siguiente.fechaPago)}{siguiente.fechaPago === hoyIso ? ' · hoy' : ''} · {sp ? `turnos de ${mesLargo(`${siguiente.mes}-01`)}` : `extras del ${rango(siguiente.quincena)}`}
          </p>
          <dl className="mt-3 grid grid-cols-3 gap-2 border-t border-white/25 pt-2 text-center text-xs">
            <div><dt className="opacity-80">Devengado</dt><dd className="mono font-semibold">{dinero(siguiente.total)}</dd></div>
            <div><dt className="opacity-80">{sp ? 'Renta' : 'Descuentos'}</dt><dd className="mono font-semibold">−{dinero(sp ? siguiente.retencion : siguiente.descuentos)}</dd></div>
            <div><dt className="opacity-80">{sp ? 'Turnos' : 'Extras'}</dt><dd className="mono font-semibold">{sp ? siguiente.turnos.length : dinero(siguiente.extras)}</dd></div>
          </dl>
        </div>
      )}

      <section className="tarjeta space-y-3" aria-labelledby="t-evolucion">
        <div className="flex items-center justify-between gap-2">
          <h2 id="t-evolucion" className="flex items-center gap-2 font-bold text-slate-900">
            <Icono n="grafica" size={20} className={sp ? 'text-sp' : 'text-planilla'} />{sp ? 'Pagos mensuales' : 'Pagos quincenales'}
          </h2>
          <Segmentado compacto etiqueta="Tipo de gráfica" valor={forma} onCambio={setForma} className="w-36" opciones={[
            { id: 'linea', texto: 'Línea' }, { id: 'barras', texto: 'Barras' },
          ]} />
        </div>
        <p className="mono flex min-h-7 items-center justify-center text-center text-sm text-slate-700" aria-live="polite">
          {marcado ? (
            <span className="inline-flex items-center gap-2">
              <span>{fechaCorta(marcado.fechaPago)} · <b>{dinero(marcado.neto)}</b>{futuro(marcado) ? ' · estimado' : ''}</span>
              <button onClick={() => onVer(marcado.clave)} className="inline-flex min-h-7 items-center gap-1 rounded-full bg-slate-100 px-2.5 font-sans text-xs font-semibold text-slate-700 transition active:scale-95">
                <Icono n="ver" size={14} />Ver detalle
              </button>
            </span>
          ) : <span className="text-xs text-slate-500">Toca {forma === 'linea' ? 'un punto' : 'una barra'} para ver el pago</span>}
        </p>
        <div className="relative">
          <div ref={caja} onScroll={alDesplazar} data-sin-deslizar className={`${desliza ? 'overflow-x-auto overscroll-x-contain' : ''} [scrollbar-width:none] [&::-webkit-scrollbar]:hidden`} style={{ scrollBehavior: 'smooth' }}>
            <svg viewBox={`0 0 ${W} ${H}`} width={W} height={H} className="block" role="img"
              aria-label={`Neto por pago: ${serie.map((p) => `${etiqueta(p)} ${dinero(p.neto)}`).join(', ')}`}>
              <defs>
                <linearGradient id={`relleno-${tipo}`} x1="0" x2="0" y1="0" y2="1">
                  <stop offset="0%" stopColor={color} stopOpacity="0.25" /><stop offset="100%" stopColor={color} stopOpacity="0" />
                </linearGradient>
              </defs>
              {[0.25, 0.5, 0.75, 1].map((f) => <line key={f} x1={IZQ} x2={W - DER} y1={y(max * f / 1.12)} y2={y(max * f / 1.12)} stroke="currentColor" className="text-slate-200" strokeDasharray="2 3" />)}

              {/* Columna resaltada detrás del pago elegido */}
              {marcado && <rect x={x(sel) - ancho / 2 + 2} y={ARR - 26} width={ancho - 4} height={H - ARR + 24} rx="10" fill={color} opacity="0.09" className="animar-entrada" />}

              {forma === 'linea' ? (
                <>
                  {area && <path d={area} fill={`url(#relleno-${tipo})`} />}
                  <path d={tramo(0, corte)} fill="none" stroke={color} strokeWidth="2.5" strokeLinejoin="round" strokeLinecap="round" />
                  {corte < puntos.length && <path d={tramo(corte - 1, puntos.length)} fill="none" stroke={color} strokeWidth="2" strokeDasharray="4 4" />}
                  {marcado && <line x1={x(sel)} x2={x(sel)} y1={y(marcado.neto) + 8} y2={H - ABA} stroke={color} strokeWidth="1.5" strokeDasharray="3 3" />}
                  {serie.map((p, i) => (
                    <g key={p.clave} onClick={() => elegir(i)} className="cursor-pointer">
                      <rect x={x(i) - ancho / 2} y={0} width={ancho} height={H} fill="transparent" />
                      {sel === i && <circle cx={x(i)} cy={y(p.neto)} r="10" fill={color} opacity="0.2" />}
                      <circle cx={x(i)} cy={y(p.neto)} r={sel === i ? 6 : 4.5} fill={futuro(p) && sel !== i ? 'var(--color-superficie, #fff)' : color}
                        stroke={sel === i ? 'var(--color-superficie, #fff)' : color} strokeWidth="2" className="transition-all duration-200" />
                    </g>
                  ))}
                </>
              ) : serie.map((p, i) => {
                const elegida = sel === i
                const apagada = sel != null && !elegida
                return (
                  <g key={p.clave} onClick={() => elegir(i)} className="cursor-pointer">
                    <rect x={x(i) - ancho / 2} y={0} width={ancho} height={H} fill="transparent" />
                    <rect x={x(i) - bw / 2} y={y(p.neto)} width={bw} height={Math.max(2, H - ABA - y(p.neto))} rx="5"
                      fill={color} opacity={elegida ? 1 : apagada ? (futuro(p) ? 0.2 : 0.35) : futuro(p) ? 0.4 : 0.85}
                      stroke={elegida ? 'currentColor' : futuro(p) ? color : 'none'} strokeOpacity={elegida ? 0.35 : 1}
                      strokeWidth={elegida ? 2 : 1} strokeDasharray={futuro(p) && !elegida ? '3 3' : undefined}
                      className="text-slate-900 transition-all duration-200" />
                    {elegida && <rect x={x(i) - bw / 2 + 5} y={H - ABA - 4} width={bw - 10} height="3" rx="1.5" fill="var(--color-superficie, #fff)" opacity="0.8" />}
                  </g>
                )
              })}

              {/* Cifras: la del elegido va en una etiqueta destacada */}
              {serie.map((p, i) => (sel === i ? (
                <g key={p.clave} className="animar-entrada cursor-pointer" role="button" tabIndex={0} aria-label={`Ver el detalle del pago del ${fechaCorta(p.fechaPago)}`}
                  onClick={(e) => { e.stopPropagation(); onVer(p.clave) }} onKeyDown={(e) => { if (e.key === 'Enter') onVer(p.clave) }}>
                  <rect x={x(i) - 29} y={y(p.neto) - 29} width="58" height="21" rx="10.5" fill={color} />
                  <path d={`M${x(i) - 4},${y(p.neto) - 8.5} L${x(i)},${y(p.neto) - 4} L${x(i) + 4},${y(p.neto) - 8.5} Z`} fill={color} />
                  {/* ojo: abre el detalle */}
                  <g transform={`translate(${x(i) - 17},${y(p.neto) - 18.5})`} fill="none" stroke="#fff" strokeWidth="1.4">
                    <path d="M-6,0 Q0,-5.2 6,0 Q0,5.2 -6,0 Z" /><circle r="1.9" fill="#fff" stroke="none" />
                  </g>
                  <text x={x(i) + 7} y={y(p.neto) - 15} textAnchor="middle" className="mono" fill="#fff" fontSize="10" fontWeight="700">{corto(p.neto)}</text>
                </g>
              ) : (
                <text key={p.clave} x={x(i)} y={y(p.neto) - 9} textAnchor="middle" className="mono fill-slate-500" fontSize="8.5" opacity={sel != null ? 0.5 : 1} pointerEvents="none">{corto(p.neto)}</text>
              )))}
              {serie.map((p, i) => (
                <text key={p.clave} x={x(i)} y={H - 6} textAnchor="middle" pointerEvents="none"
                  fill={sel === i ? color : undefined} className={sel === i ? '' : futuro(p) ? 'fill-slate-400' : 'fill-slate-600'}
                  fontSize={sel === i ? 9.5 : 8.5} fontWeight={sel === i ? 800 : 600}>{etiqueta(p)}</text>
              ))}
            </svg>
          </div>
          {desliza && !alInicio && (
            <span className="pointer-events-none absolute inset-y-0 left-0 flex w-8 items-center bg-gradient-to-r from-[var(--color-superficie)] to-transparent text-slate-400" aria-hidden="true">
              <Icono n="anterior" size={16} />
            </span>
          )}
        </div>
        {desliza && <p className="-mt-1 text-center text-[11px] text-slate-500">Desliza la gráfica a la derecha para ver pagos anteriores</p>}
        <p className="flex items-center justify-center gap-3 text-[11px] text-slate-500">
          <span className="flex items-center gap-1"><span className="h-2.5 w-2.5 rounded-full" style={{ background: color }} />Pagado</span>
          <span className="flex items-center gap-1"><span className="h-2.5 w-2.5 rounded-full border-2 bg-superficie" style={{ borderColor: color }} />Estimado (aún no llega)</span>
        </p>
        <dl className="grid grid-cols-3 gap-2 border-t border-slate-100 pt-3 text-center">
          <div><dt className="text-xs text-slate-500">Devengado</dt><dd className="mono font-semibold text-slate-900">{dinero(bruto)}</dd></div>
          <div><dt className="text-xs text-slate-500">{sp ? 'Renta' : 'Descuentos'}</dt><dd className="mono font-semibold text-red-700">−{dinero(desc)}</dd></div>
          <div><dt className="text-xs text-slate-500">Neto</dt><dd className={`mono font-bold ${sp ? 'text-sp' : 'text-planilla'}`}>{dinero(neto)}</dd></div>
        </dl>
        <p className="-mt-1 text-center text-[11px] text-slate-500">Totales de {sp ? 'Servicios Profesionales' : 'planilla'} en {anio} · {pagos.length} {pagos.length === 1 ? 'pago' : 'pagos'}</p>
      </section>
    </>
  )
}

function TarjetaPago({ p, tipo, onClick }) {
  const pasado = p.fechaPago < hoy()
  return (
    <button onClick={onClick} className={`tarjeta flex w-full items-center gap-3 text-left transition active:scale-[0.99] ${pasado ? 'opacity-80' : ''}`}>
      <span className={`flex h-12 w-12 shrink-0 flex-col items-center justify-center rounded-xl ${tipo === 'sp' ? 'bg-sp-claro text-sp' : 'bg-planilla-claro text-planilla'}`}>
        <span className="mono text-lg font-bold leading-none">{Number(p.fechaPago.slice(8))}</span>
        <span className="text-[10px] font-bold uppercase">{mesCorto(p.fechaPago)}</span>
      </span>
      <span className="min-w-0 flex-1">
        <span className="block text-sm font-semibold text-slate-900">
          {tipo === 'sp' ? `Turnos de ${mesLargo(`${p.mes}-01`)}` : `${p.primer ? '1.er' : '2.º'} pago · extras del ${rango(p.quincena)}`}
        </span>
        <span className="mt-0.5 flex flex-wrap items-center gap-1.5 text-xs text-slate-500">
          {tipo === 'sp' ? `${p.turnos.length} turnos` : `Base ${dinero(p.base)} + extras ${dinero(p.extras)}`}
          {p.guardado && <span className="rounded-full bg-marca-claro px-1.5 font-semibold text-marca-texto">Revisado</span>}
          {p.faltaIsssPrevio && <span className="rounded-full bg-amber-100 px-1.5 font-semibold text-amber-800">Falta ISSS del 1.er pago</span>}
        </span>
      </span>
      <span className="text-right">
        <span className="mono block font-bold text-slate-900">{dinero(p.neto)}</span>
        <span className="text-[11px] text-slate-500">neto</span>
      </span>
    </button>
  )
}

// ---------------------------------------------------------------- detalle de un pago de planilla (editable)
function Fila({ texto, valor, fuerte, rojo }) {
  return (
    <div className={`flex items-center justify-between py-1 text-sm ${fuerte ? 'font-bold text-slate-900' : 'text-slate-700'}`}>
      <span>{texto}</span><span className={`mono ${rojo ? 'text-red-700' : ''}`}>{valor}</span>
    </div>
  )
}

function DetallePlanilla({ clave, turnos, cfg, guardados, personaId, onCerrar, onListo, avisar }) {
  const inicial = guardados[clave]?.datos || {}
  const [b, setB] = useState(() => ({ turnos: {}, ...inicial }))
  const [enviando, setEnviando] = useState(false)
  const p = useMemo(() => pagosPlanilla(turnos, cfg, { ...guardados, [clave]: { datos: b } }).find((x) => x.clave === clave), [turnos, cfg, guardados, clave, b])
  if (!p) return null
  const c = cfg.planilla
  const ajTurno = (id, campo, valor) => setB((x) => ({ ...x, turnos: { ...x.turnos, [id]: { ...(x.turnos?.[id] || {}), [campo]: valor } } }))
  const manual = !!b.manual

  const guardar = async () => {
    if (p.faltaIsssPrevio) return avisar('Escribe cuánto te descontaron de ISSS en el pago del 15.', 'error')
    setEnviando(true)
    try {
      await rpc('guardar_pago', { p_persona: personaId, p_tipo: 'planilla', p_clave: clave, p_fecha_pago: p.fechaPago,
        p_datos: b, p_resumen: { base: p.base, extras: p.extras, total: p.total, isss: p.isss, afp: p.afp, isr: p.isr, descuentos: p.descuentos, neto: p.neto } })
      vibrar(); avisar('Pago guardado'); onListo()
    } catch (e) { avisar(e.message, 'error') } finally { setEnviando(false) }
  }
  const restablecer = async () => {
    if (!(await confirmar({ titulo: 'Volver al cálculo automático', texto: 'Se borran tus correcciones de este pago.', boton: 'Restablecer' }))) return
    try { await rpc('borrar_pago', { p_persona: personaId, p_tipo: 'planilla', p_clave: clave }); avisar('Listo'); onListo() } catch (e) { avisar(e.message, 'error') }
  }

  return (
    <Hoja titulo={`Pago del ${fechaCorta(p.fechaPago)}`} icono="salario" onCerrar={onCerrar} ancho="max-w-2xl">
      <div className="space-y-4">
        <p className="text-sm text-slate-600">Sueldo base de la quincena en curso + extras y recargos de los turnos del <b>{rango(p.quincena)}</b>. Es el <b>{p.primer ? 'primer' : 'segundo'} pago</b> de {mesLargo(p.fechaPago)}.</p>

        <div className="grid grid-cols-2 gap-2">
          <label className="text-xs font-medium text-slate-600">Fecha de pago
            <input type="date" className="input mono mt-1" value={p.fechaPago} onChange={(e) => setB((x) => ({ ...x, fecha_pago: e.target.value || undefined }))} />
          </label>
          <label className="text-xs font-medium text-slate-600">Sueldo base
            <input type="number" inputMode="decimal" step="0.01" className="input mono mt-1" value={b.base ?? c.base_quincena}
              onChange={(e) => setB((x) => ({ ...x, base: e.target.value === '' ? undefined : Number(e.target.value) }))} />
          </label>
        </div>

        {!p.primer && (
          <label className={`block rounded-xl p-3 text-sm ${p.faltaIsssPrevio ? 'bg-amber-50 ring-1 ring-amber-300' : 'bg-slate-50'}`}>
            <span className="font-semibold text-slate-800">ISSS que te descontaron en el pago del 15</span>
            <span className="block text-xs text-slate-600">El ISSS tiene tope de {dinero(c.isss_tope)} al mes: en este pago solo se descuenta lo que falte.{!p.faltaIsssPrevio && b.isss_previo == null ? ' Lo tomamos de tu primer pago.' : ''}</span>
            <input type="number" inputMode="decimal" step="0.01" className="input mono mt-2" placeholder="Ej. 15.00"
              value={b.isss_previo ?? (p.faltaIsssPrevio ? '' : p.isssPrevio)} onChange={(e) => setB((x) => ({ ...x, isss_previo: e.target.value === '' ? undefined : Number(e.target.value) }))} />
          </label>
        )}

        <div className="rounded-2xl bg-slate-50 p-3">
          <h3 className="mb-1 font-bold text-slate-900">Desglose</h3>
          <Fila texto="Sueldo base" valor={dinero(p.base)} />
          {CATEGORIAS.map((k) => {
            const h = p.horas[k.id] || 0
            if (!manual && !h) return null
            return (
              <div key={k.id} className="flex items-center justify-between gap-2 py-1 text-sm text-slate-700">
                <span className="min-w-0 flex-1">{k.texto}</span>
                {manual ? (
                  <input type="number" inputMode="decimal" step="0.25" min="0" className="input mono w-20 py-1 text-right" value={b.manual?.[k.id] ?? 0}
                    onChange={(e) => setB((x) => ({ ...x, manual: { ...x.manual, [k.id]: Number(e.target.value || 0) } }))} aria-label={`Horas de ${k.texto}`} />
                ) : <span className="mono text-slate-500">{horasTexto(h)}</span>}
                <span className="mono w-16 whitespace-nowrap text-right text-[11px] text-slate-500">× ${Number(c.tarifas[k.id]).toFixed(2)}</span>
                <span className="mono w-20 text-right">{dinero(h * c.tarifas[k.id])}</span>
              </div>
            )
          })}
          <div className="my-1 border-t border-slate-200" />
          <Fila texto="Total devengado" valor={dinero(p.total)} fuerte />
          <Fila texto={`ISSS (${c.isss} %${p.primer ? '' : `, tope ${dinero(c.isss_tope)} al mes`})`} valor={`−${dinero(p.isss)}`} rojo />
          <Fila texto={`AFP (${c.afp} %)`} valor={`−${dinero(p.afp)}`} rojo />
          <Fila texto="Renta" valor={`−${dinero(p.isr)}`} rojo />
          <div className="my-1 border-t border-slate-200" />
          <Fila texto="Neto a recibir" valor={dinero(p.neto)} fuerte />
        </div>

        <Interruptor activo={manual} etiqueta="Escribir las horas a mano" ayuda="Si tu boleta trae otras horas, escríbelas directamente por categoría."
          onCambio={(v) => setB((x) => ({ ...x, manual: v ? { ...p.horas } : null }))} />

        <div>
          <div className="mb-2 flex items-center justify-between gap-2">
            <h3 className="font-bold text-slate-900">Turnos del {rango(p.quincena)}</h3>
          </div>
          {p.detalle.length === 0 && <p className="text-sm text-slate-500">Sin turnos de planilla en esa quincena.</p>}
          <ul className="space-y-2">
            {p.detalle.map((d) => <TurnoCalculado key={d.turno.id} d={d} manual={manual} onCambio={ajTurno} />)}
          </ul>
        </div>

        <div className="flex gap-2">
          {guardados[clave] && <button className="btn-secundario px-4" onClick={restablecer}>Restablecer</button>}
          <button className="btn-primario flex-1 py-3" disabled={enviando} onClick={guardar}>{enviando ? 'Guardando…' : 'Guardar'}</button>
        </div>
      </div>
    </Hoja>
  )
}

function TurnoCalculado({ d, manual, onCambio }) {
  const t = d.turno
  const noche = t.etiqueta.slice(0, 2) >= '18' || t.etiqueta.split(/[–-]/)[1] <= t.etiqueta.split(/[–-]/)[0]
  const chips = CATEGORIAS.filter((k) => d.horas[k.id])
  const Fest = ({ campo, texto, fecha }) => (
    <button onClick={() => onCambio(t.id, campo, !d[campo])} aria-pressed={d[campo]} disabled={manual || t.anulado}
      title={d.auto[campo] ? nombreFestivo(fecha) : undefined}
      className={`rounded-full px-2 py-0.5 text-[11px] font-semibold transition active:scale-95 disabled:opacity-50 ${d[campo] ? 'bg-amber-100 text-amber-900' : 'bg-slate-100 text-slate-500'}`}>
      {d[campo] ? '★ ' : ''}{texto}
    </button>
  )
  return (
    <li className={`rounded-xl p-2.5 ring-1 ring-slate-200 ${t.anulado ? 'bg-slate-50 opacity-70' : 'bg-superficie'}`}>
      <div className="flex flex-wrap items-center gap-x-2 gap-y-1">
        <span className="text-sm font-semibold capitalize text-slate-900">{fechaCorta(t.fecha)}</span>
        <span className={`mono text-sm ${t.anulado ? 'line-through text-slate-500' : 'text-slate-700'}`}>{horario(t.etiqueta)}</span>
        {t.observacion && <span className="rounded-full bg-slate-100 px-2 text-[11px] font-semibold text-slate-600">{t.observacion}</span>}
        <span className="ml-auto flex gap-1">
          {noche ? <><Fest campo="festIni" texto="Festivo inicio" fecha={t.fecha} /><Fest campo="festFin" texto="Festivo fin" fecha={masDias(t.fecha, 1)} /></>
            : <Fest campo="festIni" texto="Festivo" fecha={t.fecha} />}
        </span>
      </div>
      {t.anulado ? (
        <p className="mt-1 text-xs text-slate-500">No suma extras: {t.observacion?.toLowerCase()}. El sueldo base no cambia.</p>
      ) : (
        <div className="mt-1.5 flex flex-wrap items-center gap-1.5">
          {chips.length === 0 && <span className="text-xs text-slate-500">Sin extras ni recargos ({duracion(t)} h ordinarias)</span>}
          {chips.map((k) => <span key={k.id} className="rounded-full bg-marca-claro px-2 py-0.5 text-[11px] font-semibold text-marca-texto">{k.texto} {horasTexto(d.horas[k.id])}</span>)}
          <label className="ml-auto flex items-center gap-1 text-[11px] text-slate-600">Permiso
            <input type="number" inputMode="decimal" min="0" max="12" step="0.5" disabled={manual} className="input mono w-14 px-1.5 py-0.5 text-xs"
              value={d.permisoHoras || ''} placeholder="0" onChange={(e) => onCambio(t.id, 'permiso', Number(e.target.value || 0))} aria-label="Horas de permiso" /> h
          </label>
        </div>
      )}
    </li>
  )
}

// ---------------------------------------------------------------- detalle de un pago de SP (editable)
function DetalleSP({ clave, turnos, cfg, guardados, personaId, onCerrar, onListo, avisar }) {
  const [b, setB] = useState(() => ({ ...(guardados[clave]?.datos || {}) }))
  const [enviando, setEnviando] = useState(false)
  const p = useMemo(() => pagosSP(turnos, cfg, { ...guardados, [clave]: { datos: b } }).find((x) => x.clave === clave), [turnos, cfg, guardados, clave, b])
  if (!p) return null
  const otros = b.otroValor || []
  const ponerOtro = (i, campo, v) => setB((x) => ({ ...x, otroValor: (x.otroValor || []).map((o, k) => (k === i ? { ...o, [campo]: v } : o)) }))

  const guardar = async () => {
    setEnviando(true)
    try {
      await rpc('guardar_pago', { p_persona: personaId, p_tipo: 'sp', p_clave: clave, p_fecha_pago: p.fechaPago,
        p_datos: b, p_resumen: { total: p.total, retencion: p.retencion, neto: p.neto } })
      vibrar(); avisar('Pago guardado'); onListo()
    } catch (e) { avisar(e.message, 'error') } finally { setEnviando(false) }
  }
  const restablecer = async () => {
    if (!(await confirmar({ titulo: 'Volver al cálculo automático', texto: 'Se borran tus correcciones de este pago.', boton: 'Restablecer' }))) return
    try { await rpc('borrar_pago', { p_persona: personaId, p_tipo: 'sp', p_clave: clave }); avisar('Listo'); onListo() } catch (e) { avisar(e.message, 'error') }
  }

  return (
    <Hoja titulo={`Pago del ${fechaCorta(p.fechaPago)}`} icono="salario" onCerrar={onCerrar} ancho="max-w-2xl">
      <div className="space-y-4">
        <p className="text-sm text-slate-600">Turnos de Servicios Profesionales de <b>{mesLargo(`${p.mes}-01`)}</b>. Sin extras, nocturnidad ni recargo por festivo.</p>
        <label className="block text-xs font-medium text-slate-600">Fecha de pago
          <input type="date" className="input mono mt-1" value={p.fechaPago} onChange={(e) => setB((x) => ({ ...x, fecha_pago: e.target.value || undefined }))} />
        </label>
        <div className="rounded-2xl bg-slate-50 p-3">
          {p.filas.map((f) => <Fila key={f.horas} texto={`${f.n} × turno de ${f.horas} h`} valor={`${dinero(f.tarifa)} c/u · ${dinero(f.n * f.tarifa)}`} />)}
          {p.otroValor.filter((o) => o.diferencia).map((o, i) => <Fila key={i} texto={`${o.n} de ${o.horas} h a ${dinero(o.valor)}`} valor={`${o.diferencia > 0 ? '+' : ''}${dinero(o.diferencia)}`} />)}
          {p.extra?.monto ? <Fila texto={`Adicional${p.extra.nota ? `: ${p.extra.nota}` : ''}`} valor={dinero(p.extra.monto)} /> : null}
          <div className="my-1 border-t border-slate-200" />
          <Fila texto="Total" valor={dinero(p.total)} fuerte />
          <Fila texto={`Renta (${cfg.sp.retencion} %)`} valor={`−${dinero(p.retencion)}`} rojo />
          <div className="my-1 border-t border-slate-200" />
          <Fila texto="Neto a recibir" valor={dinero(p.neto)} fuerte />
        </div>

        <details className="rounded-xl ring-1 ring-slate-200">
          <summary className="cursor-pointer px-3 py-2.5 text-sm font-semibold text-slate-800">Turnos ({p.turnos.length})</summary>
          <ul className="divide-y divide-slate-100 px-3 pb-2">
            {p.turnos.map((t) => <li key={t.id} className="flex justify-between py-1.5 text-sm"><span className="capitalize">{fechaCorta(t.fecha)}</span><span className="mono text-slate-600">{horario(t.etiqueta)}</span></li>)}
          </ul>
        </details>

        <div className="space-y-2">
          <h3 className="font-bold text-slate-900">Ajustes</h3>
          <div className="grid grid-cols-[1fr_2fr] gap-2">
            <label className="text-xs font-medium text-slate-600">Monto adicional
              <input type="number" inputMode="decimal" step="0.01" className="input mono mt-1" value={b.extra?.monto ?? ''} placeholder="0.00"
                onChange={(e) => setB((x) => ({ ...x, extra: { ...(x.extra || {}), monto: e.target.value === '' ? 0 : Number(e.target.value) } }))} />
            </label>
            <label className="text-xs font-medium text-slate-600">Nota
              <input className="input mt-1" value={b.extra?.nota ?? ''} placeholder="Ej. bono, reintegro…" onChange={(e) => setB((x) => ({ ...x, extra: { ...(x.extra || {}), nota: e.target.value } }))} />
            </label>
          </div>
          {otros.map((o, i) => (
            <div key={i} className="flex flex-wrap items-end gap-2 rounded-xl bg-slate-50 p-2 text-xs text-slate-600">
              <label>Turnos<input type="number" min="0" className="input mono mt-1 w-16 py-1" value={o.n ?? ''} onChange={(e) => ponerOtro(i, 'n', Number(e.target.value || 0))} /></label>
              <label>de<select className="input mt-1 w-24 py-1" value={o.horas} onChange={(e) => ponerOtro(i, 'horas', Number(e.target.value))}>
                {p.filas.map((f) => <option key={f.horas} value={f.horas}>{f.horas} h</option>)}</select></label>
              <label>pagados a<input type="number" step="0.01" className="input mono mt-1 w-24 py-1" value={o.valor ?? ''} onChange={(e) => ponerOtro(i, 'valor', Number(e.target.value || 0))} /></label>
              <button className="ml-auto text-red-700" aria-label="Quitar" onClick={() => setB((x) => ({ ...x, otroValor: x.otroValor.filter((_, k) => k !== i) }))}><Icono n="cerrar" size={18} /></button>
            </div>
          ))}
          {p.filas.length > 0 && (
            <button className="text-sm font-semibold text-marca-texto" onClick={() => setB((x) => ({ ...x, otroValor: [...(x.otroValor || []), { horas: p.filas[0].horas, n: 1, valor: p.filas[0].tarifa }] }))}>
              + Turnos pagados a otro valor
            </button>
          )}
        </div>

        <div className="flex gap-2">
          {guardados[clave] && <button className="btn-secundario px-4" onClick={restablecer}>Restablecer</button>}
          <button className="btn-primario flex-1 py-3" disabled={enviando} onClick={guardar}>{enviando ? 'Guardando…' : 'Guardar'}</button>
        </div>
      </div>
    </Hoja>
  )
}

// ---------------------------------------------------------------- tarifas propias (sobre las de la administración)
function MisTarifas({ cfg, personal, general, personaId, tieneCuenta, onCerrar, onListo, avisar }) {
  const gen = unirConfig(general, null) // lo que pone la administración
  // Solo se guarda lo que la persona cambió: si Admin actualiza una tarifa, le sigue llegando la nueva
  const diferencias = (base, tp, ts) => {
    const r = { planilla: { tarifas: {} }, sp: { tarifas: {} } }
    if (Number(base) !== Number(gen.planilla.base_quincena)) r.planilla.base_quincena = Number(base)
    for (const k in tp) if (Number(tp[k]) !== Number(gen.planilla.tarifas[k])) r.planilla.tarifas[k] = Number(tp[k])
    for (const k in ts) if (Number(ts[k]) !== Number(gen.sp.tarifas[k])) r.sp.tarifas[k] = Number(ts[k])
    return r
  }
  const [base, setBase] = useState(cfg.planilla.base_quincena)
  const [tp, setTp] = useState({ ...cfg.planilla.tarifas })
  const [ts, setTs] = useState({ ...cfg.sp.tarifas })
  const [enviando, setEnviando] = useState(false)
  const propias = personal && Object.keys(personal).length > 0
  const guardar = async (config) => {
    setEnviando(true)
    try { await rpc('guardar_salario_personal', { p_persona: personaId, p_config: config }); vibrar(); avisar('Tarifas guardadas'); onListo() }
    catch (e) { avisar(e.message, 'error') } finally { setEnviando(false) }
  }
  const num = (v) => (v === '' ? 0 : Number(v))
  return (
    <Hoja titulo="Mis tarifas" icono="calculadora" onCerrar={onCerrar}>
      <div className="space-y-4">
        <p className="text-sm text-slate-600">Vienen de la administración. Cámbialas solo si a ti te pagan distinto (por ejemplo, otro sueldo base).</p>
        <div className="space-y-2">
          <h3 className="font-bold text-slate-900">Planilla</h3>
          <label className="flex items-center justify-between gap-2 text-sm text-slate-700">Sueldo base por quincena
            <input type="number" step="0.01" className="input mono w-28 text-right" value={base} onChange={(e) => setBase(num(e.target.value))} /></label>
          {CATEGORIAS.map((k) => (
            <label key={k.id} className="flex items-center justify-between gap-2 text-sm text-slate-700">{k.texto} ($/h)
              <input type="number" step="0.0001" className="input mono w-28 text-right" value={tp[k.id]} onChange={(e) => setTp((x) => ({ ...x, [k.id]: num(e.target.value) }))} /></label>
          ))}
        </div>
        <div className="space-y-2">
          <h3 className="font-bold text-slate-900">Servicios Profesionales (por turno)</h3>
          {Object.keys(ts).sort((a, b) => b - a).map((h) => (
            <label key={h} className="flex items-center justify-between gap-2 text-sm text-slate-700">Turno de {h} h
              <input type="number" step="0.01" className="input mono w-28 text-right" value={ts[h]} onChange={(e) => setTs((x) => ({ ...x, [h]: num(e.target.value) }))} /></label>
          ))}
        </div>
        {!tieneCuenta && <p className="rounded-xl bg-amber-50 p-3 text-sm text-amber-800">Esta persona aún no tiene cuenta: usa las tarifas generales de Admin.</p>}
        <div className="flex gap-2">
          {propias && <button className="btn-secundario px-4" disabled={enviando} onClick={() => guardar({})}>Usar las de Admin</button>}
          <button className="btn-primario flex-1 py-3" disabled={enviando || !tieneCuenta}
            onClick={() => guardar(diferencias(base, tp, ts))}>{enviando ? 'Guardando…' : 'Guardar'}</button>
        </div>
      </div>
    </Hoja>
  )
}
