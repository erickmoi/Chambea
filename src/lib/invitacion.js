// Imagen de invitación para nuevos usuarios: resumen de funciones + QR al enlace para crear cuenta e instalar.
import QRCode from 'qrcode'
import { svgIcono } from '../components/Icono'

export const enlaceInvitacion = () => `${window.location.origin}/?crear=1`

export const FUNCIONES_INVITACION = [
  { icono: 'calendario', titulo: 'Tu horario en el celular', texto: 'Planilla y SP del mes, con comida y descanso.' },
  { icono: 'equipo', titulo: '¿Quién está de turno?', texto: 'Hoy o cualquier día, por grupo.' },
  { icono: 'huella', titulo: 'Avisos para marcar', texto: 'Entrada y salida en GeoVictoria; firma en SP.' },
  { icono: 'comida', titulo: 'Cambios de pausas al instante', texto: 'Si cambia tu comida o descanso, te avisa.' },
  { icono: 'calendarioOk', titulo: 'Resumen de tu semana', texto: 'Cada domingo, tus turnos y horas.' },
  { icono: 'dinero', titulo: 'Tu siguiente pago', texto: 'Cuenta regresiva y aviso el día de pago.' },
]

export const mensajeInvitacion = (enlace = enlaceInvitacion()) =>
  `¡Hola! Te invito a Chambea, la app de turnos de triaje 📅\n\n` +
  `Ves tu horario del mes, quién está de turno, tus pausas, y te avisa para marcar entrada y salida.\n\n` +
  `Crea tu cuenta aquí 👉 ${enlace}\n\n` +
  `Luego agrégala a tu pantalla de inicio:\n• iPhone: ábrela en Safari → Compartir → "Agregar a inicio".\n• Android: menú ⋮ → "Instalar app".`

const cargarImagen = (src) => new Promise((ok, mal) => { const i = new Image(); i.onload = () => ok(i); i.onerror = mal; i.src = src })
const iconoComoImagen = (n, color) => {
  const svg = (svgIcono(n) || '').replace(/currentColor/g, color).replace('<svg ', '<svg width="96" height="96" ')
  return cargarImagen(`data:image/svg+xml;charset=utf-8,${encodeURIComponent(svg)}`)
}
function redondeado(ctx, x, y, w, h, r) {
  ctx.beginPath(); ctx.moveTo(x + r, y); ctx.arcTo(x + w, y, x + w, y + h, r); ctx.arcTo(x + w, y + h, x, y + h, r)
  ctx.arcTo(x, y + h, x, y, r); ctx.arcTo(x, y, x + w, y, r); ctx.closePath()
}
function partirTexto(ctx, texto, ancho) {
  const palabras = texto.split(' '), lineas = []
  let l = ''
  for (const p of palabras) { const t = l ? `${l} ${p}` : p; if (ctx.measureText(t).width > ancho && l) { lineas.push(l); l = p } else l = t }
  if (l) lineas.push(l)
  return lineas
}

// Devuelve un Blob PNG de 1080 × 1350 (formato vertical que WhatsApp e Instagram muestran completo)
export async function crearImagenInvitacion({ enlace = enlaceInvitacion(), funciones = FUNCIONES_INVITACION } = {}) {
  await document.fonts?.ready
  const W = 1080, H = 1350
  const c = document.createElement('canvas'); c.width = W; c.height = H
  const ctx = c.getContext('2d')
  const SANS = '"Bricolage Grotesque", system-ui, sans-serif'
  const VERDE = '#0f6e56', VERDE_OSC = '#0a4d3c', MORADO = '#3f3291'

  // Fondo
  ctx.fillStyle = '#f6f8f7'; ctx.fillRect(0, 0, W, H)
  // Encabezado con degradado
  const g = ctx.createLinearGradient(0, 0, W, 420)
  g.addColorStop(0, VERDE); g.addColorStop(0.6, VERDE_OSC); g.addColorStop(1, MORADO)
  ctx.fillStyle = g; redondeado(ctx, 0, 0, W, 430, 0); ctx.fill()
  ctx.fillStyle = 'rgba(255,255,255,0.08)'; ctx.beginPath(); ctx.arc(W - 90, 70, 190, 0, Math.PI * 2); ctx.fill()
  ctx.beginPath(); ctx.arc(W - 260, 400, 120, 0, Math.PI * 2); ctx.fill()

  // Logo (ícono de la app) + nombre
  try {
    const logo = await cargarImagen('/icons/icono-192.png')
    ctx.save(); redondeado(ctx, 80, 80, 120, 120, 30); ctx.clip(); ctx.drawImage(logo, 80, 80, 120, 120); ctx.restore()
  } catch { /* sin logo */ }
  ctx.fillStyle = '#fff'
  ctx.font = `800 88px ${SANS}`; ctx.fillText('Chambea', 230, 168)
  ctx.font = `600 30px ${SANS}`; ctx.globalAlpha = 0.85; ctx.fillText('TUS TURNOS DE TRIAJE', 84, 270); ctx.globalAlpha = 1
  ctx.font = `700 50px ${SANS}`; ctx.fillText('Todo tu horario, en tu celular.', 84, 340)

  // Funciones (2 columnas × 3 filas)
  const iconos = await Promise.all(funciones.map((f) => iconoComoImagen(f.icono, VERDE).catch(() => null)))
  const col = 2, mX = 60, gap = 22, top = 450, cw = (W - mX * 2 - gap) / col, ch = 188
  funciones.forEach((f, i) => {
    const x = mX + (i % col) * (cw + gap), y = top + Math.floor(i / col) * (ch + gap)
    ctx.fillStyle = '#fff'; redondeado(ctx, x, y, cw, ch, 30); ctx.fill()
    ctx.strokeStyle = '#e2e8f0'; ctx.lineWidth = 2; ctx.stroke()
    ctx.fillStyle = '#e3f2ec'; redondeado(ctx, x + 24, y + 24, 68, 68, 20); ctx.fill()
    if (iconos[i]) ctx.drawImage(iconos[i], x + 34, y + 34, 48, 48)
    ctx.fillStyle = '#0f172a'; ctx.font = `700 30px ${SANS}`
    partirTexto(ctx, f.titulo, cw - 132).slice(0, 2).forEach((l, k) => ctx.fillText(l, x + 108, y + 52 + k * 34))
    ctx.fillStyle = '#475569'; ctx.font = `500 25px ${SANS}`
    partirTexto(ctx, f.texto, cw - 48).slice(0, 2).forEach((l, k) => ctx.fillText(l, x + 24, y + 132 + k * 31))
  })

  // Pie: QR + instrucciones
  const pieY = top + 3 * (ch + gap) + 4, pieH = H - pieY - 44
  ctx.fillStyle = '#fff'; redondeado(ctx, mX, pieY, W - mX * 2, pieH, 30); ctx.fill()
  ctx.strokeStyle = '#e2e8f0'; ctx.stroke()
  const lado = pieH - 40
  const qr = await cargarImagen(await QRCode.toDataURL(enlace, { margin: 1, width: 300, color: { dark: '#0a4d3c', light: '#ffffff' } }))
  ctx.drawImage(qr, mX + 22, pieY + 20, lado, lado)
  const tx = mX + 22 + lado + 30
  ctx.fillStyle = VERDE; ctx.font = `800 42px ${SANS}`; ctx.fillText('Crea tu cuenta', tx, pieY + 66)
  ctx.fillStyle = '#334155'; ctx.font = `500 26px ${SANS}`
  ;['Escanea o abre el enlace del mensaje.', 'Luego toca "Agregar a inicio" (iPhone)', 'o "Instalar app" (Android).']
    .forEach((l, k) => ctx.fillText(l, tx, pieY + 110 + k * 36))

  return new Promise((ok) => c.toBlob(ok, 'image/png'))
}
