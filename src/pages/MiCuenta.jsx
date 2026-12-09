// Cuenta y ajustes personales (solo para quien los cambia). Los ajustes generales del admin están en Admin → Ajustes.
import WidgetDia from '../components/WidgetDia'
import { CATEGORIAS, unirConfig, dinero } from '../lib/salario'
import { sonidoActivo, guardarSonido, sonar } from '../lib/sonido'
import { useCallback, useEffect, useState } from 'react'
import { supabase, mensajeError } from '../lib/supabase'
import { useAuth, esAdmin } from '../lib/auth'
import { rpc, telValido, limpiarTel, telBonito } from '../lib/datos'
import { pushSoportado, necesitaInstalar, estadoPush, activarPush, desactivarPush, probarPush } from '../lib/push'
import {
  aplicarModo, modoGuardado, aplicarLetra, letraGuardada, vibracionActiva, guardarVibracion, vibrar, ACENTOS, acentoGuardado, aplicarAcento,
  animacionesGuardadas, aplicarAnimaciones, pantallaInicial, guardarPantallaInicial, pausasVisibles, guardarPausasVisibles, detalleMes, guardarDetalleMes,
} from '../lib/tema'
import { es24h, usar24h } from '../lib/fechas'
import { LOGOS, aplicarLogo } from '../lib/logo'
import { plataforma, estaInstalada, puedeInstalarDirecto, instalarDirecto, alCambiarInstalable } from '../lib/instalar'
import { VERSION } from '../lib/version'
import CampoClave, { claveValida } from '../components/CampoClave'
import Icono from '../components/Icono'
import { Aviso, Interruptor } from '../components/ui'
import { Segmentado } from '../components/turnos'
import ActivarAvisos, { useEstadoAvisos, avisarEstado } from '../components/ActivarAvisos'

const ROLES = { superadmin: 'Superadministrador', admin: 'Administración', usuario: 'Compañero' }

export default function MiCuenta({ onNovedades, onRecorrido, onIr }) {
  const { cuenta, salir, recargarCuenta } = useAuth()
  const [pin, setPin] = useState('')
  const [pin2, setPin2] = useState('')
  const [guardando, setGuardando] = useState(false)
  const [aviso, setAviso] = useState(null)
  const cerrarAviso = useCallback(() => setAviso(null), [])

  const funciones = [
    cuenta.es_supervisor && 'Supervisor (planilla)',
    cuenta.referencias_planilla && 'Referencias (planilla)',
    cuenta.referencias_sp && 'Referencias (Servicios Profesionales)',
  ].filter(Boolean)

  const cambiarPin = async (e) => {
    e.preventDefault()
    const problema = claveValida(pin)
    if (problema) return setAviso({ tipo: 'error', texto: problema })
    if (pin !== pin2) return setAviso({ tipo: 'error', texto: 'Los PIN no coinciden.' })
    setGuardando(true)
    const { error } = await supabase.auth.updateUser({ password: pin })
    setGuardando(false)
    if (error) return setAviso({ tipo: 'error', texto: mensajeError(error) })
    setPin('')
    setPin2('')
    setAviso({ tipo: 'ok', texto: 'PIN actualizado' })
  }

  return (
    <div className="mx-auto max-w-lg space-y-4 p-4">
      <Aviso aviso={aviso} onCerrar={cerrarAviso} />
      <section className="tarjeta space-y-1">
        <h1 className="flex items-center gap-2 text-xl font-bold text-slate-900"><Icono n="cuenta" size={26} className="text-marca-texto" />{cuenta.nombre}</h1>
        <p className="text-sm text-slate-500">@{cuenta.usuario} · {ROLES[cuenta.rol]}</p>
        <p className="pt-2 text-sm text-slate-700">En el horario: <b>{cuenta.persona ?? '—'}</b></p>
        {funciones.length > 0 && <p className="text-sm text-slate-700">Funciones: {funciones.join(' · ')}</p>}
      </section>

      {esAdmin(cuenta) && (
        <button onClick={() => onIr('admin', { admin: 'ajustes' })}
          className="flex w-full items-center gap-3 rounded-2xl bg-marca-claro p-4 text-left ring-1 ring-marca/30">
          <Icono n="seguridad" size={26} className="text-marca-texto" />
          <span className="flex-1"><b className="block text-slate-900">Ajustes generales</b><span className="text-sm text-slate-700">Registro, reglas de permutas, GeoVictoria y anuncios para todo el equipo.</span></span>
          <Icono n="siguiente" size={18} className="text-marca-texto" />
        </button>
      )}

      <Grupo titulo="Mis ajustes" sub="Solo cambian la app para ti.">
        <Apariencia />
        <MiHorario />
        <Notificaciones avisar={(texto, tipo = 'ok') => setAviso({ texto, tipo })} />
        <WidgetDia avisar={(texto, tipo = 'ok') => setAviso({ texto, tipo })} />
        <AvisosPersonales cuenta={cuenta} recargar={recargarCuenta} avisar={(texto, tipo = 'ok') => setAviso({ texto, tipo })} />
        <WhatsApp cuenta={cuenta} recargar={recargarCuenta} avisar={(texto, tipo = 'ok') => setAviso({ texto, tipo })} />
        <Instalar />
      </Grupo>

      <Grupo titulo="Seguridad">
      <form onSubmit={cambiarPin} className="tarjeta space-y-3">
        <h3 className="flex items-center gap-2 font-bold text-slate-900"><Icono n="llave" size={20} />Cambiar mi PIN</h3>
        <CampoClave id="nuevo" autoComplete="new-password" placeholder="Nuevo PIN" value={pin} onChange={setPin} />
        <CampoClave id="nuevo2" autoComplete="new-password" placeholder="Repítelo" value={pin2} onChange={setPin2} />
        <button className="btn-primario w-full" disabled={guardando || !pin}>{guardando ? 'Guardando…' : 'Guardar PIN'}</button>
      </form>
      </Grupo>

      <button className="btn-secundario flex w-full items-center justify-center gap-2" onClick={onRecorrido}>
        <Icono n="info" size={18} />Ver otra vez cómo funciona Chambea
      </button>
      <button className="btn-peligro w-full" onClick={salir}><Icono n="salir" size={18} className="mr-1 -mt-0.5 align-middle" />Salir</button>
      <button className="mx-auto flex min-h-11 items-center gap-1.5 text-sm text-slate-600" onClick={onNovedades}>
        <Icono n="novedades" size={16} />Chambea v{VERSION} · Novedades
      </button>
    </div>
  )
}

function Grupo({ titulo, sub, children }) {
  return (
    <section className="space-y-3 pt-2">
      <header className="px-1">
        <h2 className="text-sm font-bold uppercase tracking-wide text-slate-600">{titulo}</h2>
        {sub && <p className="text-xs text-slate-500">{sub}</p>}
      </header>
      {children}
    </section>
  )
}

function Apariencia() {
  const [modo, setModo] = useState(modoGuardado)
  const [acento, setAcento] = useState(acentoGuardado)
  const [letra, setLetra] = useState(letraGuardada)
  const [anim, setAnim] = useState(animacionesGuardadas)
  const [vib, setVib] = useState(vibracionActiva)
  return (
    <section className="tarjeta space-y-4">
      <h3 className="flex items-center gap-2 font-bold text-slate-900"><Icono n={modo === 'oscuro' ? 'luna' : 'sol'} size={20} />Apariencia y accesibilidad</h3>
      <div>
        <span className="etiqueta">Tema</span>
        <Segmentado etiqueta="Tema" valor={modo} onCambio={(m) => { setModo(m); aplicarModo(m) }} opciones={[
          { id: 'sistema', texto: 'Sistema', icono: 'celular' }, { id: 'claro', texto: 'Claro', icono: 'sol' }, { id: 'oscuro', texto: 'Oscuro', icono: 'luna' },
        ]} />
      </div>
      <div>
        <span className="etiqueta" id="et-color">Color principal</span>
        <div role="radiogroup" aria-labelledby="et-color" className="flex flex-wrap gap-2">
          {ACENTOS.map((a) => (
            <button key={a.id} role="radio" aria-checked={acento === a.id} onClick={() => { setAcento(a.id); aplicarAcento(a.id) }}
              className={`flex min-h-10 items-center gap-2 rounded-full py-1.5 pr-3 pl-1.5 text-sm font-semibold ring-1 transition ${acento === a.id ? 'ring-2 ring-slate-900' : 'ring-slate-200'}`}>
              <span className="flex h-7 w-7 items-center justify-center rounded-full text-white" style={{ background: a.color }}>
                {acento === a.id && <Icono n="check" size={16} />}
              </span>{a.texto}
            </button>
          ))}
        </div>
      </div>
      <div>
        <span className="etiqueta">Tamaño de letra</span>
        <Segmentado etiqueta="Tamaño de letra" valor={letra} onCambio={(v) => { setLetra(v); aplicarLetra(v) }} opciones={[
          { id: 'normal', texto: 'Normal' }, { id: 'grande', texto: <span className="text-base">Grande</span> },
        ]} />
      </div>
      <Interruptor activo={anim} etiqueta="Animaciones" ayuda="Apágalas si prefieres que nada se mueva."
        onCambio={(v) => { setAnim(v); aplicarAnimaciones(v) }} />
      <Interruptor activo={vib} etiqueta="Vibrar al tocar" ayuda="Una vibración corta al confirmar acciones."
        onCambio={(v) => { setVib(v); guardarVibracion(v); if (v) vibrar(30) }} />
    </section>
  )
}

function MiHorario() {
  const [pantalla, setPantalla] = useState(pantallaInicial)
  const [h24, setH24] = useState(es24h)
  const [pausas, setPausas] = useState(pausasVisibles)
  const [mes, setMes] = useState(detalleMes)
  const [vista, setVista] = useState(() => { try { return localStorage.getItem('chambea.vista') || 'agenda' } catch { return 'agenda' } })
  return (
    <section className="tarjeta space-y-4">
      <h3 className="flex items-center gap-2 font-bold text-slate-900"><Icono n="calendario" size={20} />Mi horario</h3>
      <div>
        <span className="etiqueta">Al abrir la app, mostrar</span>
        <Segmentado etiqueta="Pantalla al abrir" valor={pantalla} onCambio={(v) => { setPantalla(v); guardarPantallaInicial(v) }} opciones={[
          { id: 'inicio', texto: 'Inicio' }, { id: 'horario', texto: 'Horario' }, { id: 'bolsa', texto: 'Permutas' },
        ]} />
      </div>
      <div>
        <span className="etiqueta">Vista del horario</span>
        <Segmentado etiqueta="Vista del horario" valor={vista} onCambio={(v) => { setVista(v); try { localStorage.setItem('chambea.vista', v) } catch { /* nada */ } }} opciones={[
          { id: 'agenda', texto: 'Agenda' }, { id: 'semana', texto: 'Semana' }, { id: 'mes', texto: 'Mes' },
        ]} />
      </div>
      <div>
        <span className="etiqueta">En la vista Mes, mostrar</span>
        <Segmentado etiqueta="Detalle del mes" valor={mes} onCambio={(v) => { setMes(v); guardarDetalleMes(v) }} opciones={[
          { id: 'letra', texto: 'Solo P / SP' }, { id: 'hora', texto: 'P / SP + hora (7–7)' },
        ]} />
      </div>
      <div>
        <span className="etiqueta">Formato de hora</span>
        <Segmentado etiqueta="Formato de hora" valor={h24 ? '24' : '12'} onCambio={(v) => { setH24(v === '24'); usar24h(v === '24') }} opciones={[
          { id: '12', texto: '7 AM – 7 PM' }, { id: '24', texto: '07:00 – 19:00' },
        ]} />
      </div>
      <Interruptor activo={pausas} etiqueta="Ver comida y descanso en el horario" ayuda="En Inicio siempre se muestran."
        onCambio={(v) => { setPausas(v); guardarPausasVisibles(v) }} />
    </section>
  )
}

function AvisosPersonales({ cuenta, recargar, avisar }) {
  const [p, setP] = useState({
    recordar_marcaje: cuenta.recordar_marcaje !== false,
    marcaje_min: cuenta.marcaje_min || 15,
    avisar_bolsa: cuenta.avisar_bolsa !== false,
    avisar_pausas: cuenta.avisar_pausas !== false,
    recordar_salida: cuenta.recordar_salida !== false,
    salida_min: cuenta.salida_min ?? 0,
    referencias_aviso: cuenta.referencias_aviso !== false,
    referencias_hora: cuenta.referencias_hora || '07:15',
  })
  const cambiar = async (campo, valor) => {
    const antes = p
    setP({ ...p, [campo]: valor })
    try { await rpc('guardar_preferencias', { p: { [campo]: valor } }); await recargar() }
    catch (e) { setP(antes); avisar(e.message, 'error') }
  }
  return (
    <section className="tarjeta space-y-4">
      <h3 className="flex items-center gap-2 font-bold text-slate-900"><Icono n="campanaSuena" size={20} />Qué me avisan</h3>
      <Interruptor activo={p.recordar_marcaje} onCambio={(v) => cambiar('recordar_marcaje', v)}
        etiqueta={<span className="flex items-center gap-2"><Icono n="huella" size={18} className="text-marca-texto" />Recordatorio de entrada</span>}
        ayuda="Planilla: marcar en GeoVictoria. Servicios Profesionales: firmar la hoja de asistencia." />
      {p.recordar_marcaje && (
        <div>
          <span className="etiqueta">¿Cuántos minutos antes?</span>
          <Segmentado etiqueta="Minutos antes" valor={String(p.marcaje_min)} onCambio={(v) => cambiar('marcaje_min', Number(v))}
            opciones={[5, 10, 15, 20, 30].map((m) => ({ id: String(m), texto: `${m}` }))} />
        </div>
      )}
      <Interruptor activo={p.recordar_salida} onCambio={(v) => cambiar('recordar_salida', v)}
        etiqueta={<span className="flex items-center gap-2"><Icono n="salir" size={18} className="text-marca-texto" />Marcar salida (planilla)</span>}
        ayuda="Cuando termina tu turno de planilla." />
      {p.recordar_salida && (
        <div>
          <span className="etiqueta">¿Cuándo?</span>
          <Segmentado compacto etiqueta="Minutos después de la salida" valor={String(p.salida_min)} onCambio={(v) => cambiar('salida_min', Number(v))}
            opciones={[0, 5, 10, 15, 20, 30].map((m) => ({ id: String(m), texto: m ? `+${m}` : 'A la hora', etiqueta: m ? `${m} minutos después` : 'A la hora de salida' }))} />
        </div>
      )}
      {cuenta.referencias_planilla && (
        <>
          <Interruptor activo={p.referencias_aviso} onCambio={(v) => cambiar('referencias_aviso', v)}
            etiqueta={<span className="flex items-center gap-2"><Icono n="proponer" size={18} className="text-marca-texto" />Reporte de referencias</span>}
            ayuda="En tus turnos de planilla de día (7 AM – 7 PM) con referencias." />
          {p.referencias_aviso && (
            <label className="flex items-center justify-between gap-3 text-sm text-slate-700">
              Hora del recordatorio
              <input type="time" className="input mono w-36" value={p.referencias_hora}
                onChange={(e) => e.target.value && cambiar('referencias_hora', e.target.value)} />
            </label>
          )}
        </>
      )}
      <Interruptor activo={p.avisar_pausas} onCambio={(v) => cambiar('avisar_pausas', v)}
        etiqueta={<span className="flex items-center gap-2"><Icono n="comida" size={18} className="text-marca-texto" />Al empezar mi turno</span>}
        ayuda="Te recordamos tu hora de almuerzo o cena y de descanso." />
      <Interruptor activo={p.avisar_bolsa} onCambio={(v) => cambiar('avisar_bolsa', v)}
        etiqueta="Nuevas permutas y donaciones" ayuda="Cuando un compañero publica un turno que puedes tomar. Las propuestas para ti siempre te llegan." />
    </section>
  )
}

function WhatsApp({ cuenta, recargar, avisar }) {
  const [tel, setTel] = useState(cuenta.telefono || '')
  const [guardando, setGuardando] = useState(false)
  const cambio = limpiarTel(tel) !== cuenta.telefono
  const guardar = async () => {
    if (!telValido(tel)) return avisar('Escribe un número de 8 dígitos que empiece con 6 o 7.', 'error')
    setGuardando(true)
    try { await rpc('guardar_telefono', { p_telefono: limpiarTel(tel) }); await recargar(); avisar('WhatsApp actualizado') }
    catch (e) { avisar(e.message, 'error') } finally { setGuardando(false) }
  }
  return (
    <section className="tarjeta space-y-3">
      <h3 className="flex items-center gap-2 font-bold text-slate-900"><Icono n="whatsapp" size={20} />Mi WhatsApp</h3>
      <div className="flex items-center gap-2">
        <span className="rounded-xl bg-slate-100 px-3 py-2.5 text-slate-600">+503</span>
        <input className="input mono" inputMode="tel" maxLength={9} placeholder={telBonito(cuenta.telefono) || '7000-0000'}
          value={tel} onChange={(e) => setTel(e.target.value.replace(/[^\d-]/g, ''))} />
      </div>
      {cambio && <button className="btn-primario w-full" disabled={guardando} onClick={guardar}>{guardando ? 'Guardando…' : 'Guardar número'}</button>}
      <p className="text-xs text-slate-500">Lo ven solo tus compañeros con cuenta, para escribirte sobre un cambio.</p>
    </section>
  )
}

function Notificaciones({ avisar }) {
  const [estado] = useEstadoAvisos()
  const [ocupado, setOcupado] = useState(false)
  if (!pushSoportado() && !necesitaInstalar()) return null
  const apagar = async () => {
    setOcupado(true)
    try { await desactivarPush(); avisarEstado('inactivo'); avisar('Avisos desactivados en este dispositivo') }
    finally { setOcupado(false) }
  }
  return (
    <section className="tarjeta space-y-3">
      <h3 className="flex items-center gap-2 font-bold text-slate-900"><Icono n="notificaciones" size={20} />Avisos en el celular</h3>
      <ActivarAvisos compacto={estado === 'activo'} avisar={avisar} />
      <SonidoApp />
      {estado === 'activo' && (
        <div className="flex gap-2">
          <button className="btn-secundario flex-1" disabled={ocupado} onClick={() => probarPush().then(() => avisar('Prueba enviada'), (e) => avisar(e.message, 'error'))}>Probar</button>
          <button className="btn-peligro flex-1" disabled={ocupado} onClick={apagar}>Desactivar</button>
        </div>
      )}
    </section>
  )
}

// Sonido de Chambea con la app abierta (con la app cerrada suena el tono del celular)
function SonidoApp() {
  const [si, setSi] = useState(sonidoActivo)
  return (
    <div className="space-y-1">
      <Interruptor activo={si} etiqueta="Sonido con la app abierta"
        ayuda="Un tono breve y una vibración cuando llega un aviso. Con la app cerrada suena el tono de tu celular."
        onCambio={(v) => { setSi(v); guardarSonido(v); if (v) sonar(true) }} />
      {si && <button className="text-sm font-semibold text-marca-texto" onClick={() => sonar(true)}>Escuchar</button>}
    </div>
  )
}

function Instalar() {
  const [directo, setDirecto] = useState(puedeInstalarDirecto)
  useEffect(() => alCambiarInstalable(setDirecto), [])
  if (estaInstalada()) return null
  const p = plataforma()
  return (
    <section className="tarjeta space-y-2">
      <h3 className="flex items-center gap-2 font-bold text-slate-900"><Icono n="celular" size={20} />Instalar la app</h3>
      {directo ? (
        <button className="btn-primario w-full" onClick={instalarDirecto}>Instalar Chambea</button>
      ) : p === 'ios' ? (
        <p className="text-sm text-slate-600">En Safari toca <b>Compartir</b> <Icono n="compartir" size={16} className="inline-block align-text-bottom" /> y luego <b>Agregar a inicio</b>. Quedará como una app más.</p>
      ) : p === 'android' ? (
        <p className="text-sm text-slate-600">En Chrome toca el menú <b>⋮</b> y luego <b>Instalar app</b> o <b>Agregar a la pantalla principal</b>.</p>
      ) : (
        <p className="text-sm text-slate-600">En Chrome o Edge, usa el ícono de instalar en la barra de direcciones.</p>
      )}
    </section>
  )
}

// Ajustes generales (solo admin): afectan a todo el equipo
// Qué pestañas ve el equipo (los admins las ven todas, marcadas si están ocultas). Se guarda al tocar.
const PESTANAS_CONTROL = [
  { id: 'permutas', texto: 'Permutas', icono: 'cambio', ayuda: 'Al ocultarla, el equipo no ve solicitudes, no puede publicar y no recibe avisos de permutas.' },
  { id: 'salario', texto: 'Cálculo de salario', icono: 'salario', ayuda: 'Cada quien ve solo sus pagos; la administración puede ver los de todos.' },
]
function PestanasVisibles({ inicial, avisar }) {
  const [p, setP] = useState({ permutas: true, salario: false, ...(inicial || {}) })
  const cambiar = async (id, v) => {
    const nuevo = { ...p, [id]: v }
    setP(nuevo)
    try {
      await rpc('guardar_pestanas', { p_pestanas: nuevo })
      try { localStorage.setItem('chambea.pestanas', JSON.stringify(nuevo)) } catch { /* nada */ }
      avisar(v ? 'Pestaña visible para el equipo' : 'Pestaña oculta para el equipo')
    } catch (e) { setP(p); avisar(e.message, 'error') }
  }
  return (
    <section className="tarjeta space-y-3">
      <h3 className="flex items-center gap-2 font-bold text-slate-900"><Icono n="ver" size={20} />Pestañas visibles</h3>
      <p className="text-xs text-slate-500">Inicio, Horario y Cuenta siempre se ven. Tú ves todas, con <Icono n="ocultar" size={13} className="inline" /> en las que el equipo no ve.</p>
      {PESTANAS_CONTROL.map((x) => (
        <Interruptor key={x.id} activo={!!p[x.id]} onCambio={(v) => cambiar(x.id, v)} etiqueta={x.texto} ayuda={x.ayuda} />
      ))}
    </section>
  )
}

// Campo numérico (fuera del componente para no perder el foco al escribir)
function Campo({ texto, valor, onCambio, paso = '0.01', sufijo }) {
  return (
    <label className="flex items-center justify-between gap-2 text-sm text-slate-700">{texto}
      <span className="flex items-center gap-1"><input type="number" step={paso} className="input mono w-28 text-right" value={valor} onChange={(e) => onCambio(e.target.value === '' ? 0 : Number(e.target.value))} />{sufijo}</span>
    </label>
  )
}

// Tarifas de salario por defecto (cada persona puede ajustar las suyas en Salario → Tarifas)
function TarifasGenerales({ inicial, avisar }) {
  const cfg = unirConfig(inicial, null)
  const [abierto, setAbierto] = useState(false)
  const [c, setC] = useState(cfg)
  const [festivos, setFestivos] = useState((cfg.festivos_extra || []).join(', '))
  const [guardando, setGuardando] = useState(false)
  const pl = (campo, v) => setC((x) => ({ ...x, planilla: { ...x.planilla, [campo]: v } }))
  const guardar = async () => {
    setGuardando(true)
    try {
      const fe = festivos.split(/[,\s]+/).map((x) => x.trim()).filter((x) => /^\d{2}-\d{2}$/.test(x))
      await rpc('guardar_salario_general', { p_config: { ...c, festivos_extra: fe } })
      avisar('Tarifas guardadas')
    } catch (e) { avisar(e.message, 'error') } finally { setGuardando(false) }
  }
  return (
    <section className="tarjeta space-y-3">
      <button className="flex w-full items-center justify-between" onClick={() => setAbierto(!abierto)}>
        <h3 className="flex items-center gap-2 font-bold text-slate-900"><Icono n="calculadora" size={20} />Tarifas de salario</h3>
        <Icono n={abierto ? 'cerrar' : 'siguiente'} size={18} className="text-slate-500" />
      </button>
      {!abierto ? <p className="text-xs text-slate-500">Sueldo base {dinero(cfg.planilla.base_quincena)} por quincena · AFP {cfg.planilla.afp} % · ISSS {cfg.planilla.isss} % (tope {dinero(cfg.planilla.isss_tope)}/mes) · SP 12 h {dinero(cfg.sp.tarifas[12])}</p> : (
        <div className="space-y-4">
          <div className="space-y-2">
            <p className="etiqueta">Planilla</p>
            <Campo texto="Sueldo base por quincena" valor={c.planilla.base_quincena} onCambio={(v) => pl('base_quincena', v)} />
            {CATEGORIAS.map((k) => (
              <Campo key={k.id} texto={`${k.texto} ($/h)`} paso="0.0001" valor={c.planilla.tarifas[k.id]}
                onCambio={(v) => setC((x) => ({ ...x, planilla: { ...x.planilla, tarifas: { ...x.planilla.tarifas, [k.id]: v } } }))} />
            ))}
            <Campo texto="AFP" valor={c.planilla.afp} onCambio={(v) => pl('afp', v)} sufijo="%" />
            <Campo texto="ISSS" valor={c.planilla.isss} onCambio={(v) => pl('isss', v)} sufijo="%" />
            <Campo texto="Tope de ISSS al mes" valor={c.planilla.isss_tope} onCambio={(v) => pl('isss_tope', v)} sufijo="$" />
            <details className="rounded-xl bg-slate-50 p-2 text-xs text-slate-600">
              <summary className="cursor-pointer font-semibold">Tabla de renta quincenal</summary>
              {c.planilla.renta.map((t, i) => (
                <div key={i} className="mt-2 grid grid-cols-4 gap-1">
                  {['hasta', 'fijo', 'pct', 'sobre'].map((f) => (
                    <label key={f}>{({ hasta: 'Hasta $', fijo: 'Cuota $', pct: '%', sobre: 'Sobre $' })[f]}
                      <input type="number" step="0.01" className="input mono mt-0.5 px-1 py-1 text-xs" value={t[f] ?? ''} placeholder={f === 'hasta' ? 'sin tope' : ''}
                        onChange={(e) => setC((x) => ({ ...x, planilla: { ...x.planilla, renta: x.planilla.renta.map((r, k) => (k === i ? { ...r, [f]: e.target.value === '' ? null : Number(e.target.value) } : r)) } }))} />
                    </label>
                  ))}
                </div>
              ))}
            </details>
          </div>
          <div className="space-y-2">
            <p className="etiqueta">Servicios Profesionales (por turno)</p>
            {Object.keys(c.sp.tarifas).sort((x, y) => y - x).map((h) => (
              <Campo key={h} texto={`Turno de ${h} h`} valor={c.sp.tarifas[h]} onCambio={(v) => setC((x) => ({ ...x, sp: { ...x.sp, tarifas: { ...x.sp.tarifas, [h]: v } } }))} />
            ))}
            <Campo texto="Retención de renta" valor={c.sp.retencion} onCambio={(v) => setC((x) => ({ ...x, sp: { ...x.sp, retencion: v } }))} sufijo="%" />
          </div>
          <label className="block text-sm text-slate-700">Festivos adicionales (MM-DD, separados por coma)
            <input className="input mono mt-1" value={festivos} placeholder="Ej. 08-03, 08-05" onChange={(e) => setFestivos(e.target.value)} />
            <span className="mt-1 block text-xs text-slate-500">Los del Código de Trabajo y la Semana Santa ya se calculan solos.</span>
          </label>
          <button className="btn-primario w-full" disabled={guardando} onClick={guardar}>{guardando ? 'Guardando…' : 'Guardar tarifas'}</button>
        </div>
      )}
    </section>
  )
}

export function AjustesAdmin({ avisar }) {
  const [a, setA] = useState(null)
  const [guardando, setGuardando] = useState(false)
  const [cambios, setCambios] = useState({})
  useEffect(() => {
    supabase.from('ajustes').select('*').eq('id', 1).single().then(({ data }) => setA(data))
  }, [])
  if (!a) return null
  const poner = (campo, valor) => { setA({ ...a, [campo]: valor }); setCambios({ ...cambios, [campo]: valor }) }
  const guardar = async () => {
    setGuardando(true)
    try {
      await rpc('guardar_ajustes_generales', { p: cambios })
      if (cambios.logo) aplicarLogo(cambios.logo)
      setCambios({})
      avisar('Ajustes generales guardados')
    } catch (e) {
      avisar(e.message, 'error')
    } finally {
      setGuardando(false)
    }
  }
  const hay = Object.keys(cambios).length > 0
  return (
    <div className="space-y-4 pb-20">
      <p className="text-sm text-slate-600">Estos ajustes aplican a <b>todo el equipo</b>. Cada quien tiene además sus ajustes personales en Cuenta.</p>

      <PestanasVisibles inicial={a.pestanas} avisar={avisar} />
      <TarifasGenerales inicial={a.salario_config} avisar={avisar} />

      <section className="tarjeta space-y-3">
        <h3 className="flex items-center gap-2 font-bold text-slate-900"><Icono n="novedades" size={20} />Logo de la app</h3>
        <p className="text-xs text-slate-500">Lo ve todo el equipo, también en el ícono de inicio. Quien ya instaló la app ve el nuevo ícono al quitarla y volver a agregarla (en iPhone) o al actualizarse sola (en Android).</p>
        <div role="radiogroup" aria-label="Logo de la app" className="grid grid-cols-5 gap-2">
          {LOGOS.map((l) => (
            <button key={l.id} role="radio" aria-checked={a.logo === l.id} aria-label={l.texto} onClick={() => poner('logo', l.id)}
              className={`flex flex-col items-center gap-1 rounded-2xl p-1.5 text-[11px] font-semibold leading-tight text-slate-700 transition active:scale-95 ${a.logo === l.id ? 'bg-marca-claro ring-2 ring-marca' : 'ring-1 ring-slate-200'}`}>
              <img src={`/icons/logos/${l.id}.svg`} alt="" className="aspect-square w-full rounded-xl" />
              <span className="line-clamp-2 text-center">{l.texto}</span>
            </button>
          ))}
        </div>
      </section>

      <section className="tarjeta space-y-4">
        <h3 className="flex items-center gap-2 font-bold text-slate-900"><Icono n="usuarios" size={20} />Cuentas</h3>
        <Interruptor activo={a.registro_abierto} onCambio={(v) => poner('registro_abierto', v)} etiqueta="Registro abierto"
          ayuda={a.registro_abierto ? 'Cualquiera con el enlace se registra y queda listo si su nombre está en el horario.' : 'Las cuentas nuevas esperan tu aprobación en Usuarios.'} />
        <div>
          <span className="etiqueta">¿Quién puede corregir turnos?</span>
          <Segmentado etiqueta="Quién corrige turnos" valor={a.edicion_turnos} onCambio={(v) => poner('edicion_turnos', v)} opciones={[
            { id: 'todos', texto: 'Cada quien los suyos' }, { id: 'admin', texto: 'Solo administración' },
          ]} />
          <p className="mt-1 text-xs text-slate-500">Cuando alguien corrige un turno te llega un aviso.</p>
        </div>
      </section>

      <section className="tarjeta space-y-4">
        <h3 className="flex items-center gap-2 font-bold text-slate-900"><Icono n="cambio" size={20} />Reglas de permutas</h3>
        <label className="block text-sm text-slate-700">
          Descanso mínimo entre turnos de planilla
          <span className="block text-xs text-slate-500">Con menos horas se consideran "pegados" y no se sugieren.</span>
          <span className="mt-1 flex items-center gap-2">
            <input type="number" inputMode="numeric" min={0} max={24} className="input w-24" value={a.min_descanso_planilla_h}
              onChange={(e) => poner('min_descanso_planilla_h', Number(e.target.value))} /> horas
          </span>
        </label>
        <label className="block text-sm text-slate-700">
          Avisar jornadas de más de
          <span className="mt-1 flex items-center gap-2">
            <input type="number" inputMode="numeric" min={8} max={72} className="input w-24" value={a.max_horas_continuas}
              onChange={(e) => poner('max_horas_continuas', Number(e.target.value))} /> horas seguidas
          </span>
        </label>
        <p className="text-xs text-slate-500">Planilla: solo permutas. Servicios Profesionales: permutas y donaciones.</p>
      </section>

      <section className="tarjeta space-y-4">
        <h3 className="flex items-center gap-2 font-bold text-slate-900"><Icono n="huella" size={20} />GeoVictoria y horario</h3>
        <Interruptor activo={a.geovictoria_activo} onCambio={(v) => poner('geovictoria_activo', v)} etiqueta="Recordatorio de GeoVictoria"
          ayuda="Si lo apagas aquí, nadie recibe el recordatorio aunque lo tenga activado." />
        <label className="block text-sm text-slate-700">
          Recordarme subir el horario
          <span className="mt-1 flex items-center gap-2">
            <input type="number" inputMode="numeric" min={1} max={15} className="input w-24" value={a.recordar_carga_dias}
              onChange={(e) => poner('recordar_carga_dias', Number(e.target.value))} /> días antes de que se acabe
          </span>
        </label>
      </section>

      <section className="tarjeta space-y-3">
        <h3 className="flex items-center gap-2 font-bold text-slate-900"><Icono n="campanaSuena" size={20} />Anuncio para todos</h3>
        <p className="text-xs text-slate-500">Aparece arriba en Inicio para todo el equipo. Déjalo vacío para quitarlo.</p>
        <textarea className="input" rows={2} maxLength={280} placeholder="Ej.: Ya está cargada la 2.ª quincena de SP."
          value={a.anuncio || ''} onChange={(e) => poner('anuncio', e.target.value)} />
        <label className="block text-sm text-slate-700">
          Mostrar hasta (opcional)
          <input type="date" className="input mt-1" value={a.anuncio_hasta || ''} onChange={(e) => poner('anuncio_hasta', e.target.value)} />
        </label>
      </section>

      {hay && (
        <div className="animar-entrada fixed inset-x-0 bottom-[calc(4.5rem+env(safe-area-inset-bottom))] z-20 px-4 md:bottom-6 md:left-60">
          <button className="btn-primario mx-auto flex w-full max-w-md items-center justify-center gap-2 py-3 shadow-lg" disabled={guardando} onClick={guardar}>
            <Icono n="check" size={18} />{guardando ? 'Guardando…' : 'Guardar ajustes generales'}
          </button>
        </div>
      )}
    </div>
  )
}
