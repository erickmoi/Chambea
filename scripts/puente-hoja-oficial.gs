/**
 * Puente Chambea ← hoja oficial de horarios (Google Apps Script)
 * Lee la hoja oficial con tu permiso de lectura y cada 10 minutos revisa si cambió.
 * Solo si cambió algo se la manda a Chambea, que actualiza lo nuevo (almuerzos, cenas, descansos y turnos)
 * y avisa a cada persona afectada.
 *
 * Uso: pega este código en script.google.com (con tu cuenta de DoctorSV), deja tu CLAVE,
 * elige la función "instalar" y toca Ejecutar. Acepta los permisos. Listo.
 */
const HOJA_ID = '1_pYREvrzuIIgYNpOndiCKpn5eMp7LxDuY60KCq18_r4'; // diciembre 2026
const CHAMBEA_URL = 'https://yqjuqzmgzydfdaygafgq.supabase.co/functions/v1/chambea-sincronizar';
const CLAVE = 'PEGAR_AQUI_LA_CLAVE'; // te la paso por el chat; no la compartas

const CADA_MINUTOS = 10; // 1, 5, 10, 15 o 30
const ENVIO_FORZADO_HORAS = 1; // aunque no cambie nada, se manda una vez por hora (Chambea sabe que el puente sigue vivo)

// Una sola vez: crea la revisión automática y hace la primera
function instalar() {
  ScriptApp.getProjectTriggers()
    .filter((t) => t.getHandlerFunction() === 'sincronizar')
    .forEach((t) => ScriptApp.deleteTrigger(t));
  ScriptApp.newTrigger('sincronizar').timeBased().everyMinutes(CADA_MINUTOS).create();
  PropertiesService.getScriptProperties().deleteProperty('huella');
  sincronizar();
}

// Se ejecuta sola cada 10 minutos (también puedes ejecutarla a mano)
function sincronizar() {
  const libro = SpreadsheetApp.openById(HOJA_ID);
  const zona = libro.getSpreadsheetTimeZone();
  const hojas = libro.getSheets()
    .filter((h) => !h.isSheetHidden() && esHojaDeHorario(h))
    .map((h) => ({ nombre: h.getName(), filas: leerFilas(h, zona) }));

  if (!hojas.length) {
    console.warn('No encontré hojas de PLANILLA ni de SP visibles.');
    return;
  }
  // ¿Cambió algo desde el último envío? (huella de todo el contenido)
  const props = PropertiesService.getScriptProperties();
  const cuerpo = JSON.stringify(hojas);
  const huella = Utilities.base64Encode(Utilities.computeDigest(Utilities.DigestAlgorithm.MD5, cuerpo, Utilities.Charset.UTF_8));
  const ultimoEnvio = Number(props.getProperty('enviado') || 0);
  const vieja = Date.now() - ultimoEnvio > ENVIO_FORZADO_HORAS * 3600 * 1000;
  if (huella === props.getProperty('huella') && !vieja) {
    console.log('Sin cambios en la hoja.');
    return;
  }

  const respuesta = UrlFetchApp.fetch(CHAMBEA_URL, {
    method: 'post',
    contentType: 'application/json',
    payload: JSON.stringify({ token: CLAVE, hojas: hojas }),
    muteHttpExceptions: true,
  });
  console.log(respuesta.getResponseCode() + ' ' + respuesta.getContentText().slice(0, 800));
  if (respuesta.getResponseCode() === 200) {
    props.setProperty('huella', huella);
    props.setProperty('enviado', String(Date.now()));
  }
}

// Hojas de planilla o de SP: por nombre o por su encabezado
function esHojaDeHorario(hoja) {
  if (/PLANILLA|\bSP\b|SERVICIOS/i.test(hoja.getName())) return true;
  const filas = Math.min(6, hoja.getLastRow());
  const cols = Math.min(10, hoja.getLastColumn());
  if (filas < 1 || cols < 1) return false;
  const cabecera = hoja.getRange(1, 1, filas, cols).getDisplayValues().flat().join('|').toUpperCase();
  return /MEDICO \/ FECHA/.test(cabecera) || (/NOMBRE/.test(cabecera) && (/AREA/.test(cabecera) || /GRUPOS/.test(cabecera)));
}

// Valores de la hoja; las fechas viajan como 'D:AAAA-MM-DD' y se quitan las celdas vacías del final.
// Un turno con fondo GRIS es una permuta recibida: se le agrega "P - " si no lo trae escrito.
function leerFilas(hoja, zona) {
  const rango = hoja.getDataRange();
  const valores = rango.getValues();
  const fondos = rango.getBackgrounds();
  const esGris = (hex) => {
    const m = /^#([0-9a-f]{2})([0-9a-f]{2})([0-9a-f]{2})$/i.exec(hex || '');
    if (!m) return false;
    const [r, g, b] = [m[1], m[2], m[3]].map((x) => parseInt(x, 16));
    return r === g && g === b && r >= 0x60 && r <= 0xc8;
  };
  const filas = valores.map((fila, i) => {
    const f = fila.map((v, j) => {
      if (v instanceof Date) return 'D:' + Utilities.formatDate(v, zona, 'yyyy-MM-dd');
      if (typeof v === 'string' && /\d:\d\d\s*(am|pm)\s*-/i.test(v) && !/^\s*P\s*[-–]/i.test(v) && esGris(fondos[i][j])) return 'P - ' + v;
      return v;
    });
    let fin = f.length;
    while (fin > 0 && (f[fin - 1] === '' || f[fin - 1] === null)) fin--;
    return f.slice(0, fin);
  });
  let ultima = filas.length;
  while (ultima > 0 && filas[ultima - 1].length === 0) ultima--;
  return filas.slice(0, ultima);
}
