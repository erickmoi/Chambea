// Ventana de Novedades. Las versiones con "portada" se presentan con encabezado ilustrado y tarjetas;
// las anteriores, como lista simple.
import { Hoja } from './ui'
import Icono from './Icono'

const textoDe = (p) => (typeof p === 'string' ? p : p.texto)

function Portada({ n }) {
  return (
    <div className="space-y-2.5">
      <div className="relative overflow-hidden rounded-2xl px-4 py-3 text-white animar-entrada" style={{ background: 'linear-gradient(135deg, #0f6e56 0%, #0a4d3c 55%, #3f3291 130%)' }}>
        <span aria-hidden="true" className="absolute -right-5 -top-8 h-20 w-20 rounded-full bg-white/10" />
        <span aria-hidden="true" className="animar-latido absolute right-3 top-1/2 flex h-9 w-9 -translate-y-1/2 items-center justify-center rounded-xl bg-white/15"><Icono n="novedades" size={20} /></span>
        <p className="text-[11px] font-semibold uppercase tracking-widest opacity-80">Nuevo en Chambea</p>
        <p className="mono text-lg font-bold leading-tight">v{n.version}</p>
      </div>
      <ul className="escalonado space-y-1.5">
        {n.puntos.map((p) => (typeof p === 'string' ? (
          <li key={p} className="rounded-xl bg-slate-50 px-3 py-2 text-xs text-slate-700 ring-1 ring-slate-200">{p}</li>
        ) : (
          <li key={p.titulo || p.texto} className="flex items-center gap-2.5 rounded-xl bg-superficie px-2.5 py-2 ring-1 ring-slate-200">
            <span className="flex h-8 w-8 shrink-0 items-center justify-center rounded-lg bg-marca-claro text-marca-texto"><Icono n={p.icono || 'novedades'} size={18} /></span>
            <span className="min-w-0 leading-snug">
              {p.titulo && <b className="block text-sm text-slate-900">{p.titulo}</b>}
              <span className="block text-xs text-slate-600">{p.texto}</span>
            </span>
          </li>
        )))}
      </ul>
    </div>
  )
}

export default function NovedadesHoja({ lista, onCerrar }) {
  return (
    <Hoja titulo="Novedades" icono="novedades" onCerrar={onCerrar}>
      <div className="space-y-4">
        {lista.map((n) => (n.portada ? <Portada key={n.version} n={n} /> : (
          <div key={n.version}>
            <p className="font-semibold text-slate-900">{n.titulo} <span className="mono text-xs text-slate-500">v{n.version}</span></p>
            <ul className="mt-2 list-disc space-y-1 pl-5 text-sm text-slate-700">{n.puntos.map((p) => <li key={textoDe(p)}>{textoDe(p)}</li>)}</ul>
          </div>
        )))}
        <button className="btn-primario w-full" onClick={onCerrar}>¡Entendido!</button>
      </div>
    </Hoja>
  )
}
