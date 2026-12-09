// Cuenta → "Mi día en la pantalla de inicio" (widget de iPhone con Scriptable) y resumen semanal.
import { useEffect, useState } from 'react'
import Icono from './Icono'
import { Interruptor } from './ui'
import { rpc } from '../lib/datos'

const URL_BASE = import.meta.env.VITE_SUPABASE_URL
const LLAVE = import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY

// Código para la app Scriptable (gratis en App Store). Solo lee el turno del día con tu enlace personal.
export function codigoWidget(token) {
  return `// Chambea · Mi día (widget). Pégalo en Scriptable y agrégalo a tu pantalla de inicio.
const API = "${URL_BASE}/rest/v1/rpc/widget_dia";
const LLAVE = "${LLAVE}";
const TOKEN = "${token}";
const VERDE = new Color("#0f6e56"), MORADO = new Color("#5b4bc4");

const r = new Request(API);
r.method = "POST";
r.headers = { apikey: LLAVE, "Content-Type": "application/json" };
r.body = JSON.stringify({ p_token: TOKEN });
let d;
try { d = await r.loadJSON(); } catch (e) { d = { error: "Sin conexión" }; }

const w = new ListWidget();
w.backgroundColor = Color.dynamic(new Color("#ffffff"), new Color("#111827"));
w.setPadding(12, 14, 12, 14);
w.url = "${window.location.origin}/?vista=horario";
w.refreshAfterDate = new Date(Date.now() + 30 * 60 * 1000);
const tinta = Color.dynamic(new Color("#0f172a"), new Color("#f1f5f9"));
const suave = Color.dynamic(new Color("#64748b"), new Color("#94a3b8"));
const fila = (texto, tam, color, negrita) => { const t = w.addText(texto); t.font = negrita ? Font.boldSystemFont(tam) : Font.systemFont(tam); t.textColor = color; t.lineLimit = 1; t.minimumScaleFactor = 0.7; return t; };

if (d.error) {
  fila("Chambea", 13, VERDE, true); w.addSpacer(4); fila(d.error, 12, suave);
} else {
  const t = (d.turnos || [])[0];
  const hora = (iso) => new Date(iso).toLocaleTimeString("es-SV", { hour: "numeric", minute: "2-digit" });
  if (t) {
    const enCurso = new Date(t.inicio) <= new Date();
    fila((enCurso ? "EN TURNO · " : "HOY · ") + t.seccion.toUpperCase(), 11, t.seccion === "SP" ? MORADO : VERDE, true);
    w.addSpacer(2);
    fila(t.horario, 17, tinta, true);
    w.addSpacer(6);
    if (t.comida) fila("🍽 " + t.comida_tipo + " " + t.comida, 12, tinta);
    if (t.descanso) fila("☕ Descanso " + t.descanso, 12, tinta);
    if (!t.comida && !t.descanso) fila("Sin pausas en la hoja", 11, suave);
    if (enCurso) { w.addSpacer(4); fila("Sales " + hora(t.fin), 11, suave); }
    if ((d.turnos || []).length > 1) fila("+ " + d.turnos[1].seccion + " " + d.turnos[1].horario, 11, suave);
  } else {
    fila("HOY", 11, VERDE, true); w.addSpacer(2); fila(d.termino_hoy ? "Turno terminado ✓" : "Libre 😌", d.termino_hoy ? 15 : 17, tinta, true);
    if (d.proximo) {
      w.addSpacer(6);
      const f = new Date(d.proximo.fecha + "T12:00:00");
      fila("Próximo: " + f.toLocaleDateString("es-SV", { weekday: "short", day: "numeric" }), 11, suave);
      fila(d.proximo.seccion + " · " + d.proximo.horario, 12, tinta);
    }
  }
  w.addSpacer();
  const pie = w.addText("Chambea · " + new Date().toLocaleTimeString("es-SV", { hour: "numeric", minute: "2-digit" }));
  pie.font = Font.systemFont(9); pie.textColor = suave;
}
if (config.runsInWidget) Script.setWidget(w); else await w.presentSmall();
Script.complete();
`
}

export default function WidgetDia({ avisar }) {
  const [d, setD] = useState(null)
  const [abierto, setAbierto] = useState(false)
  useEffect(() => { rpc('mi_widget').then(setD, () => setD(false)) }, [])

  const copiar = async (nuevo = false) => {
    try {
      const token = await rpc('crear_token_widget', { p_nuevo: nuevo })
      setD((x) => ({ ...(x || {}), token }))
      await navigator.clipboard.writeText(codigoWidget(token))
      avisar(nuevo ? 'Enlace nuevo copiado. Pégalo otra vez en Scriptable.' : 'Código copiado. Ahora pégalo en Scriptable.')
    } catch (e) { avisar(e.message || 'No se pudo copiar', 'error') }
  }
  const cambiarResumen = async (v) => {
    setD((x) => ({ ...(x || {}), resumen_semanal: v }))
    try { await rpc('guardar_resumen_semanal', { p_activo: v }) } catch (e) { avisar(e.message, 'error'); setD((x) => ({ ...x, resumen_semanal: !v })) }
  }
  if (d === false) return null // la base aún no tiene esta función

  return (
    <section className="tarjeta space-y-4">
      <h3 className="flex items-center gap-2 font-bold text-slate-900"><Icono n="semana" size={20} />Mi semana y mi día</h3>
      <Interruptor activo={d?.resumen_semanal !== false} etiqueta="Resumen de la semana"
        ayuda="El domingo a las 6 p. m. te llega un aviso con tus turnos y horas de la semana que viene."
        onCambio={cambiarResumen} />

      <div className="rounded-2xl bg-slate-50 p-3 ring-1 ring-slate-200 dark:bg-slate-100">
        <button className="flex w-full items-center gap-3 text-left" onClick={() => setAbierto((v) => !v)} aria-expanded={abierto}>
          <span className="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-marca-claro text-marca-texto"><Icono n="celular" size={22} /></span>
          <span className="min-w-0 flex-1">
            <b className="block text-slate-900">Mi día en la pantalla de inicio</b>
            <span className="text-sm text-slate-600">Widget de iPhone con tu turno, comida y descanso de hoy.</span>
          </span>
          <Icono n="abajo" size={16} className={`shrink-0 text-slate-400 transition-transform ${abierto ? 'rotate-180' : ''}`} />
        </button>
        {abierto && (
          <div className="animar-entrada mt-3 space-y-3 border-t border-slate-200 pt-3">
            <ol className="list-decimal space-y-1.5 pl-5 text-sm text-slate-700">
              <li>Instala <a className="font-semibold text-marca-texto underline" href="https://apps.apple.com/app/scriptable/id1405459188" target="_blank" rel="noreferrer">Scriptable</a> (gratis) desde App Store.</li>
              <li>Toca <b>Copiar código</b> aquí abajo.</li>
              <li>En Scriptable toca <b>+</b>, pega el código y ponle de nombre <b>Chambea</b>.</li>
              <li>Mantén presionada tu pantalla de inicio → <b>+</b> → <b>Scriptable</b> → tamaño pequeño → <b>Agregar</b>.</li>
              <li>Mantén presionado el widget → <b>Editar widget</b> → Script: <b>Chambea</b>.</li>
            </ol>
            <button className="btn-primario flex w-full items-center justify-center gap-2" onClick={() => copiar(false)}>
              <Icono n="copiar" size={18} />Copiar código del widget
            </button>
            <p className="text-xs text-slate-500">
              El código lleva un enlace personal que solo muestra tu turno del día. Si lo compartiste por error,{' '}
              <button className="font-semibold text-marca-texto underline" onClick={() => copiar(true)}>crea uno nuevo</button> y el anterior deja de funcionar.
            </p>
          </div>
        )}
      </div>
    </section>
  )
}
