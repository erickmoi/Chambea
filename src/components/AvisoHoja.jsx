// Aviso para administradores: cambiar la hoja oficial del puente cada mes.
// Sale el último día del mes y cualquier día en que la hoja ya no traiga los días de hoy.
import { useEffect, useState } from 'react'
import { rpc } from '../lib/datos'
import Icono from './Icono'

const leerCerrado = () => { try { return localStorage.getItem('chambea.avisoHoja.cerrado') } catch { return null } }

export default function AvisoHoja({ className = '' }) {
  const [a, setA] = useState(null)
  const [pasos, setPasos] = useState(false)
  const [cerrado, setCerrado] = useState(leerCerrado)
  useEffect(() => { rpc('aviso_hoja').then(setA, () => setA(null)) }, [])
  if (!a) return null
  const clave = `${a.hoy}:${a.tipo}`
  const vencida = a.tipo === 'vencida'
  if (!vencida && cerrado === clave) return null // el de fin de mes se puede cerrar; el de hoja vencida no
  const cerrar = () => { try { localStorage.setItem('chambea.avisoHoja.cerrado', clave) } catch { /* nada */ } setCerrado(clave) }
  const mes = vencida ? a.mes_actual : a.mes_proximo
  return (
    <section role="note" className={`rounded-2xl p-3 ring-1 animar-entrada ${vencida ? 'bg-red-50 ring-red-200' : 'bg-amber-50 ring-amber-200'} ${className}`}>
      <div className="flex items-start gap-3">
        <Icono n={vencida ? 'alerta' : 'calendario'} size={24} className={`mt-0.5 shrink-0 ${vencida ? 'text-red-700' : 'text-amber-700'}`} />
        <div className="min-w-0 flex-1">
          <p className={`font-semibold ${vencida ? 'text-red-800' : 'text-amber-900'}`}>
            {vencida ? `La hoja oficial sigue en el mes anterior` : `Mañana empieza ${mes}: actualiza el puente`}
          </p>
          <p className={`mt-0.5 text-sm ${vencida ? 'text-red-800' : 'text-amber-900'}`}>
            {vencida
              ? <>Chambea solo recibe turnos hasta el <b>{a.hasta?.slice(8)}/{a.hasta?.slice(5, 7)}</b>. Cambia la hoja del puente por la de <b>{mes}</b>.</>
              : <>Cuando salga la hoja de <b>{mes}</b>, cambia su ID en el puente para que los turnos sigan llegando solos.</>}
          </p>
          <button onClick={() => setPasos((v) => !v)} aria-expanded={pasos}
            className={`mt-1 inline-flex min-h-8 items-center gap-1 text-sm font-semibold underline-offset-2 hover:underline ${vencida ? 'text-red-800' : 'text-amber-900'}`}>
            <Icono n="abajo" size={14} className={`transition-transform ${pasos ? 'rotate-180' : ''}`} />{pasos ? 'Ocultar pasos' : 'Ver los pasos'}
          </button>
          {pasos && (
            <ol className="mt-1 list-decimal space-y-1 pl-5 text-sm text-slate-800 animar-entrada">
              <li>Abre la hoja de <b>{mes}</b> y copia su ID: lo que va entre <code className="rounded bg-white/70 px-1">/d/</code> y <code className="rounded bg-white/70 px-1">/edit</code> en el link.</li>
              <li>En <a className="font-semibold text-marca-texto underline" href="https://script.google.com/home" target="_blank" rel="noreferrer">script.google.com</a>, abre el proyecto del puente.</li>
              <li>Cambia la línea <code className="rounded bg-white/70 px-1">const HOJA_ID = '…'</code> por el ID nuevo (deja la CLAVE igual).</li>
              <li>Guarda, elige <b>instalar</b> y toca <b>Ejecutar</b>. En 1 minuto los turnos aparecen en Chambea.</li>
            </ol>
          )}
        </div>
        {!vencida && (
          <button className="boton-icono h-8 min-h-8 w-8 min-w-8 shrink-0 text-amber-800" aria-label="Ya lo hice / recordarme mañana" onClick={cerrar}>
            <Icono n="cerrar" size={16} />
          </button>
        )}
      </div>
    </section>
  )
}
