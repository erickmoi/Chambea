// Contador del siguiente pago para Inicio: compacto, con anillo de días y monto que se puede ocultar.
// Usa el mismo cálculo que la pestaña Salario (planilla quincenal y SP mensual).
import { useEffect, useMemo, useState } from 'react'
import Icono from './Icono'
import { supabase } from '../lib/supabase'
import { rpc } from '../lib/datos'
import { fechaCorta, hoy, sumarDias } from '../lib/fechas'
import { unirConfig, pagosPlanilla, pagosSP, dinero } from '../lib/salario'
import { useContar } from '../lib/movimiento'

const dias = (a, b) => Math.round((Date.parse(`${b}T12:00:00Z`) - Date.parse(`${a}T12:00:00Z`)) / 864e5)
const leerVer = () => { try { return localStorage.getItem('chambea.contador.ver') !== '0' } catch { return true } }
const NOMBRE = { planilla: 'Planilla', sp: 'Servicios Profesionales' }
const CORTO = { planilla: 'Planilla', sp: 'SP' }

// Medianoche (hora de El Salvador, UTC−6) del día de pago
const inicioDia = (iso) => Date.parse(`${iso}T06:00:00Z`)
function partes(ms) {
  const seg = Math.max(0, Math.floor(ms / 1000))
  return { d: Math.floor(seg / 86400), h: Math.floor((seg % 86400) / 3600), m: Math.floor((seg % 3600) / 60), s: seg % 60 }
}
const dos = (n) => String(n).padStart(2, '0')

export default function ContadorPago({ personaId, recarga = 0, onAbrir }) {
  const [datos, setDatos] = useState(null)
  const [ahora, setAhora] = useState(() => Date.now())
  useEffect(() => { const id = setInterval(() => setAhora(Date.now()), 1000); return () => clearInterval(id) }, [])
  const [ver, setVer] = useState(leerVer)
  useEffect(() => {
    if (!personaId) return
    let vivo = true
    const desde = `${sumarDias(hoy(), -95).slice(0, 7)}-01` // lo necesario para extras e ISSS del pago anterior
    Promise.all([
      rpc('salario_datos', { p_persona: personaId }),
      supabase.from('turnos').select('id, seccion, fecha, inicio, fin, etiqueta, anulado, observacion, es_cambio')
        .eq('persona_id', personaId).gte('fecha', desde).order('inicio').then(({ data, error }) => { if (error) throw error; return data }),
    ]).then(([d, t]) => { if (vivo) setDatos({ d, t }) }, () => { if (vivo) setDatos(false) })
    return () => { vivo = false }
  }, [personaId, recarga])
  useEffect(() => { try { localStorage.setItem('chambea.contador.ver', ver ? '1' : '0') } catch { /* nada */ } }, [ver])

  const prox = useMemo(() => {
    if (!datos) return null
    const cfg = unirConfig(datos.d?.general, datos.d?.personal)
    const g = { planilla: {}, sp: {} }
    for (const x of datos.d?.guardados || []) g[x.tipo][x.clave] = x
    const hoyIso = hoy()
    const lista = [
      ...pagosPlanilla(datos.t, cfg, g.planilla).map((p) => ({ ...p, tipo: 'planilla' })),
      ...pagosSP(datos.t, cfg, g.sp).map((p) => ({ ...p, tipo: 'sp' })),
    ].sort((a, b) => a.fechaPago.localeCompare(b.fechaPago))
    const futuros = lista.filter((p) => p.fechaPago >= hoyIso && p.neto > 0)
    if (!futuros.length) return null
    const sig = futuros[0]
    const anterior = [...lista].reverse().find((p) => p.fechaPago < hoyIso && p.tipo === sig.tipo)
    const inicio = anterior?.fechaPago || sumarDias(sig.fechaPago, sig.tipo === 'sp' ? -30 : -15)
    const total = Math.max(1, dias(inicio, sig.fechaPago))
    const faltan = dias(hoyIso, sig.fechaPago)
    return { sig, faltan, avance: Math.min(1, Math.max(0.04, 1 - faltan / total)), luego: futuros.find((p) => p.tipo !== sig.tipo) || futuros[1] }
  }, [datos])

  if (datos === null) return <div className="esqueleto h-[76px] rounded-2xl" />
  if (!prox) return null
  const { sig, faltan, avance, luego } = prox
  const esHoy = faltan === 0
  const esSP = sig.tipo === 'sp'
  const r = partes(inicioDia(sig.fechaPago) - ahora)
  const R = 19, C = 2 * Math.PI * R
  const color = esSP ? '#5b4bc4' : '#0f6e56'
  const monto = (v) => (ver ? dinero(v) : '$ •••')

  return (
    <section aria-label="Siguiente pago" className={`overflow-hidden rounded-2xl ring-1 ${esHoy ? 'bg-amber-50 ring-amber-200' : 'bg-superficie ring-slate-200'}`}>
      <div className="flex items-center gap-2.5 px-3 py-2.5">
        <button onClick={onAbrir} disabled={!onAbrir} className="flex min-w-0 flex-1 items-center gap-2.5 text-left disabled:cursor-default"
          aria-label={`Siguiente pago de ${NOMBRE[sig.tipo]}: ${esHoy ? 'hoy' : `en ${faltan} días`}, ${fechaCorta(sig.fechaPago)}${onAbrir ? '. Abrir Salario' : ''}`}>
          {/* Anillo: se llena conforme se acerca el pago */}
          <span className="relative h-11 w-11 shrink-0">
            <svg viewBox="0 0 44 44" className="h-11 w-11 -rotate-90">
              <circle cx="22" cy="22" r={R} fill="none" stroke="currentColor" strokeWidth="4.5" className="text-slate-100" />
              <circle cx="22" cy="22" r={R} fill="none" stroke={esHoy ? '#d97706' : color} strokeWidth="4.5" strokeLinecap="round"
                strokeDasharray={C} strokeDashoffset={C * (1 - (esHoy ? 1 : avance))} style={{ transition: 'stroke-dashoffset 900ms ease' }} />
            </svg>
            <span className="absolute inset-0 flex flex-col items-center justify-center leading-none">
              {esHoy ? <Icono n="dinero" size={18} className="text-amber-600" /> : (
                <>
                  <span className="mono text-sm font-bold text-slate-900">{r.d > 0 ? r.d : r.h}</span>
                  <span className="text-[8px] font-semibold uppercase text-slate-500">{r.d > 0 ? (r.d === 1 ? 'día' : 'días') : 'h'}</span>
                </>
              )}
            </span>
          </span>
          <span className="min-w-0 flex-1">
            <span className="flex items-center gap-1 text-[10px] font-semibold uppercase tracking-wide text-slate-500">
              {esHoy ? '¡Hoy es día de pago!' : 'Siguiente pago'} · <span style={{ color }}>{CORTO[sig.tipo]}</span>
              {esSP && <span className="rounded-full bg-sp/10 px-1.5 text-[9px] normal-case tracking-normal text-sp">estimada</span>}
            </span>
            <span className="flex items-baseline gap-2">
              <span className="mono text-xl font-bold leading-tight text-slate-900"><MontoContando valor={sig.neto} ver={ver} /></span>
              <span className="truncate text-xs text-slate-500 first-letter:uppercase">{fechaCorta(sig.fechaPago)}</span>
            </span>
            {!esHoy && (
              <span className="mono flex items-center gap-1 text-[11px] font-semibold tabular-nums" style={{ color }} aria-hidden="true">
                <Icono n="reloj" size={11} />
                <span>{r.d > 0 ? `${r.d}d ` : ''}{dos(r.h)}:{dos(r.m)}:<span key={r.s} className="animar-numero">{dos(r.s)}</span></span>
              </span>
            )}
          </span>
        </button>
        <button onClick={() => setVer((v) => !v)} className="boton-icono h-9 min-h-9 w-9 min-w-9 shrink-0 text-slate-500" aria-label={ver ? 'Ocultar montos' : 'Mostrar montos'} aria-pressed={!ver}>
          <Icono n={ver ? 'ver' : 'ocultar'} size={18} />
        </button>
      </div>
      {luego && (
        <p className="truncate border-t border-slate-100 px-3 py-1.5 text-[11px] text-slate-600">
          {luego.fechaPago === sig.fechaPago ? 'Ese día también' : `Después · ${fechaCorta(luego.fechaPago)}`}:{' '}
          <b className="font-semibold text-slate-700">{CORTO[luego.tipo]}</b>{luego.tipo === 'sp' ? ' (estimada)' : ''} · <span className="mono">{monto(luego.neto)}</span>
        </p>
      )}
    </section>
  )
}

// El monto sube contando al aparecer
function MontoContando({ valor, ver }) {
  const v = useContar(valor)
  return ver ? dinero(v) : '$ •••'
}
