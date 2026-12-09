// Panel → "Invitar a nuevos usuarios": imagen con el resumen de funciones + mensaje con el enlace para crear cuenta e instalar.
import { useEffect, useState } from 'react'
import Icono from '../../components/Icono'
import { Hoja } from '../../components/ui'
import { crearImagenInvitacion, mensajeInvitacion, enlaceInvitacion } from '../../lib/invitacion'

export function TarjetaInvitar({ avisar }) {
  const [abierta, setAbierta] = useState(false)
  return (
    <>
      <button onClick={() => setAbierta(true)} className="tarjeta flex w-full items-center gap-3 text-left">
        <span className="flex h-11 w-11 shrink-0 items-center justify-center rounded-xl bg-marca-claro text-marca-texto"><Icono n="compartir" size={24} /></span>
        <span className="min-w-0 flex-1">
          <b className="block text-slate-900">Invitar a nuevos usuarios</b>
          <span className="text-sm text-slate-600">Imagen con lo que hace Chambea y el enlace para crear cuenta e instalar.</span>
        </span>
        <Icono n="siguiente" size={18} className="shrink-0 text-slate-400" />
      </button>
      {abierta && <HojaInvitar avisar={avisar} onCerrar={() => setAbierta(false)} />}
    </>
  )
}

function HojaInvitar({ avisar, onCerrar }) {
  const [blob, setBlob] = useState(null)
  const [url, setUrl] = useState(null)
  const [texto, setTexto] = useState(() => mensajeInvitacion())
  const [enviando, setEnviando] = useState(false)
  useEffect(() => {
    let u
    crearImagenInvitacion().then((b) => { setBlob(b); u = URL.createObjectURL(b); setUrl(u) }, (e) => avisar(e.message || 'No se pudo crear la imagen', 'error'))
    return () => { if (u) URL.revokeObjectURL(u) }
  }, []) // eslint-disable-line react-hooks/exhaustive-deps

  const archivo = () => new File([blob], 'Chambea-invitacion.png', { type: 'image/png' })
  const puedeCompartirImagen = typeof navigator !== 'undefined' && navigator.canShare && blob && navigator.canShare({ files: [archivo()] })

  const compartir = async () => {
    setEnviando(true)
    try {
      if (puedeCompartirImagen) await navigator.share({ files: [archivo()], text: texto, title: 'Chambea' })
      else if (navigator.share) await navigator.share({ text: texto, title: 'Chambea' })
      else { await navigator.clipboard.writeText(texto); avisar('Mensaje copiado. Descarga la imagen y envíala junto al mensaje.') }
    } catch (e) { if (e?.name !== 'AbortError') avisar(e.message || 'No se pudo compartir', 'error') }
    setEnviando(false)
  }
  const descargar = () => {
    const a = document.createElement('a'); a.href = url; a.download = 'Chambea-invitacion.png'; a.click()
  }
  const copiar = async () => { try { await navigator.clipboard.writeText(texto); avisar('Mensaje copiado') } catch { avisar('No se pudo copiar', 'error') } }

  return (
    <Hoja titulo="Invitar a nuevos usuarios" icono="compartir" onCerrar={onCerrar}>
      <div className="space-y-3">
        <div className="overflow-hidden rounded-2xl ring-1 ring-slate-200">
          {url ? <img src={url} alt="Imagen de invitación con las funciones de Chambea y un código QR" className="block w-full animar-entrada" />
            : <div className="esqueleto aspect-[4/5] w-full rounded-none" />}
        </div>
        <label className="etiqueta" htmlFor="msj-invitar">Mensaje (puedes editarlo)</label>
        <textarea id="msj-invitar" className="input min-h-40 text-sm" value={texto} onChange={(e) => setTexto(e.target.value)} />
        <p className="text-xs text-slate-500">Enlace: <span className="mono">{enlaceInvitacion()}</span> · abre Chambea en "Crear cuenta" con los pasos para instalar.</p>
        <button className="btn-primario flex w-full items-center justify-center gap-2" onClick={compartir} disabled={!blob || enviando}>
          <Icono n="compartir" size={18} />{enviando ? 'Abriendo…' : 'Compartir imagen y mensaje'}
        </button>
        <div className="grid grid-cols-2 gap-2">
          <button className="btn-secundario flex items-center justify-center gap-1.5 text-sm" onClick={descargar} disabled={!url}><Icono n="descargar" size={16} />Descargar imagen</button>
          <button className="btn-secundario flex items-center justify-center gap-1.5 text-sm" onClick={copiar}><Icono n="copiar" size={16} />Copiar mensaje</button>
        </div>
        {blob && !puedeCompartirImagen && (
          <p className="text-xs text-slate-500">En esta computadora no se puede adjuntar la imagen al compartir: descárgala y envíala junto al mensaje.</p>
        )}
      </div>
    </Hoja>
  )
}
