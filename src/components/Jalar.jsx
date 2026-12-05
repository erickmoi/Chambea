// Jalar hacia abajo para actualizar: estando al inicio de la pantalla, se jala hacia abajo y se suelta.
// No se activa con una ventana abierta, ni al deslizar de lado (gráficas, calendario).
import { useEffect, useRef, useState } from 'react'
import Icono from './Icono'

const UMBRAL = 72 // px que hay que jalar
const MAXIMO = 110

export default function Jalar({ onActualizar }) {
  const [dist, setDist] = useState(0)
  const [cargando, setCargando] = useState(false)
  const g = useRef(null) // gesto en curso

  useEffect(() => {
    const inicio = (e) => {
      if (cargando || e.touches.length !== 1) return
      if (window.scrollY > 0 || document.querySelector('[aria-modal="true"]')) return
      if (e.target.closest?.('[data-sin-jalar], [data-sin-deslizar], input, textarea, select')) return
      g.current = { x: e.touches[0].clientX, y: e.touches[0].clientY, vertical: null }
    }
    const mover = (e) => {
      const s = g.current
      if (!s) return
      const dx = e.touches[0].clientX - s.x
      const dy = e.touches[0].clientY - s.y
      if (s.vertical == null && (Math.abs(dx) > 8 || Math.abs(dy) > 8)) s.vertical = Math.abs(dy) > Math.abs(dx) && dy > 0
      if (!s.vertical || window.scrollY > 0) { if (s.vertical === false) g.current = null; setDist(0); return }
      setDist(Math.min(MAXIMO, dy * 0.55)) // resistencia: se jala más de lo que se mueve
    }
    const fin = async () => {
      const s = g.current
      g.current = null
      if (!s) return
      setDist((d) => {
        if (d >= UMBRAL) {
          setCargando(true)
          Promise.resolve(onActualizar()).finally(() => setTimeout(() => { setCargando(false); setDist(0) }, 350))
          return UMBRAL
        }
        return 0
      })
    }
    window.addEventListener('touchstart', inicio, { passive: true })
    window.addEventListener('touchmove', mover, { passive: true })
    window.addEventListener('touchend', fin)
    window.addEventListener('touchcancel', fin)
    return () => {
      window.removeEventListener('touchstart', inicio)
      window.removeEventListener('touchmove', mover)
      window.removeEventListener('touchend', fin)
      window.removeEventListener('touchcancel', fin)
    }
  }, [cargando, onActualizar])

  const listo = dist >= UMBRAL
  const visible = dist > 4 || cargando
  return (
    <div aria-live="polite" className="pointer-events-none fixed inset-x-0 top-0 z-40 flex justify-center"
      style={{ transform: `translateY(${visible ? Math.max(dist, cargando ? UMBRAL : 0) - 44 : -60}px)`, transition: g.current ? 'none' : 'transform 220ms ease' }}>
      <span className={`mt-[env(safe-area-inset-top)] flex h-10 w-10 items-center justify-center rounded-full bg-superficie shadow-lg ring-1 ring-slate-200 ${listo || cargando ? 'text-marca-texto' : 'text-slate-500'}`}
        style={{ opacity: visible ? Math.min(1, dist / 40 + (cargando ? 1 : 0)) : 0 }}>
        {cargando
          ? <Icono n="recargar" size={20} className="animate-spin" />
          : <span style={{ transform: `rotate(${(dist / UMBRAL) * 270}deg)`, transition: 'transform 60ms linear' }}><Icono n="recargar" size={20} /></span>}
      </span>
      <span className="sr-only">{cargando ? 'Actualizando…' : listo ? 'Suelta para actualizar' : ''}</span>
    </div>
  )
}
