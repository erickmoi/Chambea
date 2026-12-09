import { useEffect, useState } from 'react'
import Icono from './Icono'
import { Interruptor } from './ui'
import { rpc } from '../lib/datos'

// Cuenta → "Mi semana": resumen pre-semanal (el widget se quitó: iPhone y Android no permiten widgets de apps web)
export default function WidgetDia({ avisar }) {
  const [d, setD] = useState(null)
  useEffect(() => { rpc('mi_widget').then(setD, () => setD(false)) }, [])
  const cambiarResumen = async (v) => {
    setD((x) => ({ ...(x || {}), resumen_semanal: v }))
    try { await rpc('guardar_resumen_semanal', { p_activo: v }) } catch (e) { avisar(e.message, 'error'); setD((x) => ({ ...x, resumen_semanal: !v })) }
  }
  if (d === false) return null // la base aún no tiene esta función

  return (
    <section className="tarjeta space-y-4">
      <h3 className="flex items-center gap-2 font-bold text-slate-900"><Icono n="calendarioOk" size={20} />Mi semana</h3>
      <Interruptor activo={d?.resumen_semanal !== false} etiqueta="Resumen de la semana"
        ayuda="El domingo a las 6 p. m. te llega un aviso con tus turnos y horas de la semana que viene."
        onCambio={cambiarResumen} />
    </section>
  )
}
