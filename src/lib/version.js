// Versión visible en Ajustes y notas de "Novedades" (se muestran una vez por versión)
// Un punto puede ser texto (para todos) o { texto, admin: true } (solo lo ve la administración).
// Una versión sin puntos para alguien no se le muestra.
export const VERSION = '0.9.0'

export const NOVEDADES = [
  {
    version: '0.9.0',
    titulo: 'Tu día y tu semana, a la mano',
    portada: true,
    puntos: [
      { icono: 'celular', titulo: 'Widget en tu iPhone', texto: 'Tu turno de hoy con comida, cena y descanso en la pantalla de inicio. Actívalo en Cuenta → Mi semana y mi día.' },
      { icono: 'calendarioOk', titulo: 'Resumen de tu semana', texto: 'El domingo a las 6 p. m. te llega un aviso con tus turnos y horas de la semana que viene. Lo puedes apagar en Cuenta.' },
      { admin: true, icono: 'cuentaAtras', titulo: 'Cuenta regresiva de pago', texto: 'En Inicio ves cuánto falta para tu siguiente pago: días, horas y minutos. En SP la fecha es estimada.' },
      { admin: true, icono: 'dinero', titulo: '¡Hoy es día de pago!', texto: 'Un aviso a las 7 a. m. cada día de pago, para que no se te pase.' },
      { icono: 'cohete', titulo: 'Se siente mejor', texto: 'Nuevas animaciones al tocar y en las listas. Y ahora puedes jalar hacia abajo para actualizar.' },
    ],
  },
  {
    version: '0.7.0',
    titulo: 'Avisos más seguros',
    puntos: [
      { admin: true, texto: 'Los avisos al teléfono ahora se reintentan solos si no llegan a la primera.' },
      { admin: true, texto: 'Al abrir Chambea se renueva tu registro de avisos, para que no se pierdan.' },
      { admin: true, texto: 'Si todavía no los tienes, actívalos en Cuenta → Notificaciones (en iPhone, primero agrega Chambea a inicio).' },
      { admin: true, texto: 'Panel: actividad (en línea, entradas por día, última vez de cada persona) y quién no tiene avisos, con recordatorio por WhatsApp.' },
      { admin: true, texto: 'Panel: revisión automática de salud cada hora, con reparación de lo que se puede arreglar solo.' },
    ],
  },
  {
    version: '0.6.9',
    titulo: 'Gerencia médica y grupos',
    puntos: [
      { admin: true, texto: 'Nueva categoría Gerencia médica: agrega sus turnos a mano y no participa en permutas.' },
      'En planilla, referencias permuta solo con referencias, triaje con triaje y supervisor con supervisor.',
      '¿Quién está de turno? muestra a Gerencia con su etiqueta, sin sumarla al conteo de médicos.',
      { admin: true, texto: 'En Horario puedes ver (y completar) el horario de cualquier persona.' },
    ],
  },
  {
    version: '0.6.8',
    titulo: 'Permutas más claras',
    puntos: [
      'Ya no aparecen turnos del mismo día ni opciones que dejen choques a alguno de los dos.',
      'Después de una noche no se trabaja ese mismo día (planilla ni SP).',
      'Planilla: un turno por día y 12 h de descanso. SP: puedes juntar turnos, salvo dos de 12 h seguidos.',
      'Al publicar, las fechas que aceptas también se revisan, y antes de aplicar un cambio revisamos a las dos personas.',
      'Buscar con quién cambiar ahora muestra todo el mes de una vez.',
      'Desliza con el dedo: en Horario cambias de semana o mes, y en Permutas de sección.',
    ],
  },
  {
    version: '0.6.7',
    titulo: 'Más avisos a tu medida',
    puntos: [
      'Referencias: recordatorio para enviar el reporte en turnos de planilla de día (7:15 AM, o la hora que elijas).',
      'Marcar salida: elige si el aviso llega a la hora exacta o 5, 10, 15, 20 o 30 minutos después.',
      'Nueva pantalla de entrada: Chambea ahora es tu app de gestión de turnos.',
    ],
  },
  {
    version: '0.6.6',
    titulo: 'Avisos de entrada y salida',
    puntos: [
      'Planilla: te recordamos marcar la entrada y también la salida en GeoVictoria.',
      'Servicios Profesionales: te recordamos firmar la hoja de asistencia al entrar.',
      '“¿Quién está de turno?” más compacto y sin las noches del día anterior después de las 5 AM.',
      'Arreglos: la confirmación ya no queda detrás de otras ventanas y la barra inferior ya no se mueve.',
    ],
  },
  {
    version: '0.6.5',
    titulo: 'Horario siempre al día',
    puntos: [
      'Chambea se sincroniza cada hora con la hoja oficial de horarios.',
      'Si cambia tu almuerzo, cena o descanso, te llega un aviso.',
      'Si cambia tu horario, también te avisamos. Las permutas hechas en Chambea se conservan.',
    ],
  },
  {
    version: '0.6.4',
    titulo: 'Avisos al empezar tu turno',
    puntos: [
      'Al empezar tu turno te avisamos tu hora de almuerzo o cena y de descanso.',
      'Te guiamos para activar los avisos (en iPhone, primero agrega la app a la pantalla de inicio).',
      'Vista Mes: elige ver solo P / SP o también la hora corta (7–7, 7–3, 3–11).',
    ],
  },
  {
    version: '0.6.3',
    titulo: 'Detalles',
    puntos: [
      'Máximo 24 h de trabajo seguidas sumando planilla y Servicios Profesionales.',
      'Mensajes de WhatsApp más amables y claros para proponer, responder y compartir.',
      'En Inicio, “Cambiar este turno” solo aparece cuando aún no empieza; si estás en turno, ves tu próximo turno para cambiarlo.',
      'El ícono de la pantalla de inicio sigue al logo que elige la administración.',
    ],
  },
  {
    version: '0.6.2',
    titulo: 'Permutas más claras y con reglas',
    puntos: [
      'Cada permuta muestra el día en grande y las fechas que le sirven a quien la publica.',
      '“Puedes permutar” o “Te sirve”: ofrécete con un toque desde la tarjeta.',
      'Solo se permuta el mismo horario (7–3 por 7–3, 6–6 por 6–6, día por día, noche por noche).',
      'No se permiten dos turnos de planilla seguidos ni dos de 12 h de Servicios Profesionales seguidos. Planilla + Servicios Profesionales sí.',
      'Lo que no puedes tomar aparece al final, en gris, con el motivo.',
    ],
  },
  {
    version: '0.6.1',
    titulo: 'Ajustes rápidos',
    puntos: [
      'Horario más compacto: vista, filtro P / SP y botón para mostrar u ocultar las pausas en una sola línea.',
      'En los turnos de noche la comida ahora dice Cena.',
      'Arreglado: ya se ve quién más está de turno.',
      'Permutas: nuevo botón “Agregar solicitud” para publicar uno de tus turnos.',
    ],
  },
  {
    version: '0.6.0',
    titulo: 'Nueva pantalla de Inicio',
    puntos: [
      'Inicio: tu turno de hoy o el próximo, con cuenta regresiva y horario de comida y descanso.',
      'Un vistazo a mañana y lo que te toca responder, todo en la primera pantalla.',
      'Recordatorio para marcar en GeoVictoria 15 minutos antes de cada turno de planilla.',
      '¿Quién está de turno? Toca un día para ver al equipo de planilla y SP.',
      'La Bolsa ahora se llama Permutas: en planilla solo permutas; en Servicios Profesionales, permutas y donaciones. Te marcamos qué turnos te sirven sin choques.',
      'Resumen del mes: turnos, horas, noches, días libres y cambios.',
      'Horario más claro: AM/PM completo, día y noche con ícono, P y S en el mes.',
      'Más ajustes en Cuenta: color, letra, formato de hora, pantalla inicial y avisos a tu gusto.',
      '¿Un turno vino mal en la hoja? Ábrelo y toca “Corregir”.',
      'Nuevo ícono de la app.',
    ],
  },
  {
    version: '0.5.0',
    titulo: 'Tu horario y la bolsa de cambios',
    puntos: [
      'Mi horario en vista Agenda, Semana o Mes, con filtro Planilla / SP.',
      'Toca un turno para buscar con quién cambiar: te sugerimos personas y días sin turnos de planilla pegados.',
      'Propón el cambio directo a esa persona; si acepta, queda hecho 🔁.',
      'Bolsa de cambios para regalar, pedir cobertura o buscar turnos extra.',
      'Campanita de avisos, compartir a WhatsApp y exportar tu horario a Google Calendar o Excel.',
      'Modo oscuro, nueva tipografía y la app se puede instalar en el celular.',
      'Botón de WhatsApp para escribirle directo a quien te propone o acepta un cambio.',
      'Avisos en el celular (actívalos en Cuenta) y deshacer un cambio si jefatura no lo aprueba.',
    ],
  },
]

const CLAVE = 'chambea.version.vista'
const leerVista = () => { try { return localStorage.getItem(CLAVE) } catch { return null } }
// '0.6.10' > '0.6.9'
const mayor = (a, b) => {
  const x = a.split('.').map(Number), y = (b || '0').split('.').map(Number)
  for (let i = 0; i < 3; i++) if ((x[i] || 0) !== (y[i] || 0)) return (x[i] || 0) > (y[i] || 0)
  return false
}
// Solo las versiones que esta persona todavía no ha visto
// Filtra los puntos solo para administración
const textoPunto = (p) => (typeof p === 'string' ? p : p.texto)
export const paraCuenta = (lista, admin = false) => lista
  .map((n) => ({ ...n, puntos: n.puntos.filter((p) => admin || typeof p === 'string' || !p.admin).map((p) => (typeof p === 'string' || !p.titulo ? textoPunto(p) : p)) }))
  .filter((n) => n.puntos.length > 0)
export const novedadesPendientes = (admin = false) => {
  const vista = leerVista()
  return vista ? paraCuenta(NOVEDADES.filter((n) => mayor(n.version, vista)), admin) : []
}
export const hayNovedades = (admin = false) => novedadesPendientes(admin).length > 0
// La primera vez (cuenta nueva o celular nuevo) no se muestra el historial: solo se marca como visto
export const primeraVez = () => leerVista() == null
export function marcarNovedadesVistas() {
  try { localStorage.setItem(CLAVE, VERSION) } catch { /* sin almacenamiento */ }
}
