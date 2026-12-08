// Contador del siguiente pago para Inicio: compacto, con anillo de días y monto que se puede ocultar.
// Usa el mismo cálculo que la pestaña Salario (planilla quincenal y SP mensual).
import { useEffect, useMemo, useState } from 'react'
import Icono from './Icono'
import { supabase } from '../lib/supabase'
import { rpc } from '../lib/datos'
import { fechaCorta, hoy, sumarDias } from '../lib/fechas'
import { unirConfig, pagosPlanilla, pagosSP, dinero } from '../lib/salario'

const dias = (a, b) => Math.round((Date.parse(`${b}T12:00:00Z`) - Date.parse(`${a}T12:00:00Z`)) / 864e5)
const leerVer = () => { try { return localStorage.getItem('chambea.contador.ver') !== '0' } catch { return true } }
const NOMBRE = { planilla: 'Planilla', sp: 'Servicios Profesionales' }
const CORTO = { planilla: 'Planilla', sp: 'SP' }

export default function ContadorPago({ personaId, recarga = 0, onAbrir }) {
  const [datos, setDatos] = useState(null)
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

  if (datos === null) return <div className="esqueleto h-[92px] rounded-2xl" />
  if (!prox) return null
  const { sig, faltan, avance, luego } = prox
  const esHoy = faltan === 0
  const R = 26, C = 2 * Math.PI * R
  const color = sig.tipo === 'sp' ? '#5b4bc4' : '#0f6e56'
  const monto = (v) => (ver ? dinero(v) : '$ •••')

  return (
    <section aria-label="Siguiente pago" className={`relative overflow-hidden rounded-2xl ring-1 transition ${esHoy ? 'bg-amber-50 ring-amber-200' : 'bg-superficie ring-slate-200'}`}>
      <div className="flex items-center gap-3 p-3">
        <button onClick={onAbrir} className="flex min-w-0 flex-1 items-center gap-3 text-left active:scale-[0.99]" aria-label={`Siguiente pago de ${NOMBRE[sig.tipo]}: ${esHoy ? 'hoy' : `en ${faltan} días`}, ${fechaCorta(sig.fechaPago)}. Abrir Salario`}>
          {/* Anillo: se llena conforme se acerca el pago */}
          <span className="relative h-16 w-16 shrink-0">
            <svg viewBox="0 0 64 64" className="h-16 w-16 -rotate-90">
              <circle cx="32" cy="32" r={R} fill="none" stroke="currentColor" strokeWidth="6" className="text-slate-100" />
              <circle cx="32" cy="32" r={R} fill="none" stroke={esHoy ? '#d97706' : color} strokeWidth="6" strokeLinecap="round"
                strokeDasharray={C} strokeDashoffset={C * (1 - (esHoy ? 1 : avance))} style={{ transition: 'stroke-dashoffset 900ms ease' }} />
            </svg>
            <span className="absolute inset-0 flex flex-col items-center justify-center leading-none">
              {esHoy ? <Icono n="dinero" size={22} className="text-amber-600" /> : (
                <>
                  <span className="mono text-lg font-bold text-slate-900">{faltan}</span>
                  <span className="text-[10px] font-semibold text-slate-500">{faltan === 1 ? 'día' : 'días'}</span>
                </>
              )}
            </span>
          </span>
          <span className="min-w-0">
            <span className="block text-[11px] font-semibold uppercase tracking-wide text-slate-500">
              {esHoy ? '¡Hoy es día de pago!' : faltan === 1 ? 'Mañana te pagan' : 'Siguiente pago'} · <span style={{ color }}>{CORTO[sig.tipo]}</span>
            </span>
            <span className="mono block text-2xl font-bold leading-tight text-slate-900">{monto(sig.neto)}</span>
            <span className="block text-xs text-slate-600 first-letter:uppercase">{fechaCorta(sig.fechaPago)}{sig.fechaPago > hoy() ? ' · estimado' : ''}</span>
          </span>
        </button>
        <button onClick={() => setVer((v) => !v)} className="boton-icono h-10 w-10 shrink-0 text-slate-500" aria-label={ver ? 'Ocultar montos' : 'Mostrar montos'} aria-pressed={!ver}>
          <Icono n={ver ? 'ver' : 'ocultar'} size={20} />
        </button>
      </div>
      {luego && (
        <p className="flex items-center gap-1.5 border-t border-slate-100 px-3 py-2 text-xs text-slate-600">
          <Icono n="calendario" size={14} className="text-slate-400" />
          {luego.fechaPago === sig.fechaPago
            ? <>Ese mismo día también: <b className="font-semibold text-slate-700">{CORTO[luego.tipo]}</b> · <span className="mono">{monto(luego.neto)}</span></>
            : <>Después: <b className="font-semibold text-slate-700">{CORTO[luego.tipo]}</b> · {fechaCorta(luego.fechaPago)} · <span className="mono">{monto(luego.neto)}</span></>}
        </p>
      )}
    </section>
  )
}
