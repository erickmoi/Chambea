// Ventana de Novedades. Las versiones con "portada" se presentan con encabezado ilustrado y tarjetas;
// las anteriores, como lista simple.
import { Hoja } from './ui'
import Icono from './Icono'

const textoDe = (p) => (typeof p === 'string' ? p : p.texto)

function Portada({ n }) {
  return (
    <div className="space-y-4">
      <div className="relative overflow-hidden rounded-3xl p-5 text-white animar-entrada" style={{ background: 'linear-gradient(135deg, #0f6e56 0%, #0a4d3c 55%, #3f3291 130%)' }}>
        <span aria-hidden="true" className="absolute -right-6 -top-6 h-28 w-28 rounded-full bg-white/10" />
        <span aria-hidden="true" className="absolute -bottom-10 right-10 h-24 w-24 rounded-full bg-white/5" />
        <span aria-hidden="true" className="animar-latido absolute right-5 top-5 flex h-12 w-12 items-center justify-center rounded-2xl bg-white/15"><Icono n="novedades" size={26} /></span>
        <p className="text-xs font-semibold uppercase tracking-widest opacity-80">Nuevo en Chambea · v{n.version}</p>
        <p className="mt-1 pr-14 text-2xl font-bold leading-tight">{n.titulo}</p>
      </div>
      <ul className="escalonado space-y-2">
        {n.puntos.map((p) => (typeof p === 'string' ? (
          <li key={p} className="rounded-2xl bg-slate-50 p-3 text-sm text-slate-700 ring-1 ring-slate-200">{p}</li>
        ) : (
          <li key={p.titulo || p.texto} className="flex gap-3 rounded-2xl bg-superficie p-3 ring-1 ring-slate-200">
            <span className="flex h-11 w-11 shrink-0 items-center justify-center rounded-xl bg-marca-claro text-marca-texto"><Icono n={p.icono || 'novedades'} size={24} /></span>
            <span className="min-w-0">
              {p.titulo && <b className="block text-slate-900">{p.titulo}</b>}
              <span className="text-sm text-slate-600">{p.texto}</span>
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
      <div className="space-y-5">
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
