import { useEffect, useRef, useState } from 'react'

// Pulso suave donde se toca: da respuesta visual a cualquier toque, sin cambiar el diseño de cada botón.
// Solo con dedo o lápiz (no con mouse), y nunca si se apagaron las animaciones o el celular pide reducir movimiento.
export function activarPulsoToque() {
  if (typeof window === 'undefined') return
  const reducir = window.matchMedia?.('(prefers-reduced-motion: reduce)')
  window.addEventListener('pointerdown', (e) => {
    if (e.pointerType === 'mouse' || reducir?.matches || document.documentElement.classList.contains('sin-animaciones')) return
    const objetivo = e.target.closest?.('button, a, [role="button"], input[type="checkbox"], label')
    if (!objetivo || objetivo.disabled) return
    const p = document.createElement('span')
    p.className = 'pulso-toque'
    p.style.left = `${e.clientX}px`
    p.style.top = `${e.clientY}px`
    document.body.appendChild(p)
    setTimeout(() => p.remove(), 450)
  }, { passive: true })
}

// Número que "cuenta" hasta su valor al aparecer (montos de pago)
export function useContar(valor, ms = 700) {
  const [v, setV] = useState(valor)
  const previo = useRef(0)
  useEffect(() => {
    const reducir = window.matchMedia?.('(prefers-reduced-motion: reduce)').matches || document.documentElement.classList.contains('sin-animaciones')
    const desde = previo.current, hasta = Number(valor) || 0
    previo.current = hasta
    if (reducir || desde === hasta) { setV(hasta); return }
    let raf, t0
    const paso = (t) => {
      t0 ??= t
      const k = Math.min(1, (t - t0) / ms)
      setV(desde + (hasta - desde) * (1 - Math.pow(1 - k, 3)))
      if (k < 1) raf = requestAnimationFrame(paso)
    }
    raf = requestAnimationFrame(paso)
    return () => cancelAnimationFrame(raf)
  }, [valor, ms])
  return v
}
