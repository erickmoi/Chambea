-- =====================================================================
-- Chambea → Starfield Projects · esquema "chambea" (y "chambea_private")
-- Generado desde la base real de Chambea (solo estructura, sin datos).
-- =====================================================================
create schema if not exists chambea;
create schema if not exists chambea_private;
grant usage on schema chambea to anon, authenticated, service_role;
grant usage on schema chambea_private to service_role;
-- Los nombres sin esquema (FK, índices, políticas) se resuelven primero en chambea
set search_path = chambea, chambea_private, extensions, public;
set check_function_bodies = off;  -- las funciones se crean antes que las que llaman
create extension if not exists pg_trgm with schema extensions;
create extension if not exists pg_net;
create extension if not exists pg_cron;

create table chambea.personas (
  id bigint generated always as identity not null,
  nombre text not null,
  nombre_norm text not null,
  es_supervisor boolean default false not null,
  referencias_planilla boolean default false not null,
  referencias_sp boolean default false not null,
  activo boolean default true not null,
  creado timestamp with time zone default now() not null,
  gerencia boolean default false not null
);

create table chambea.alias_personas (
  alias_norm text not null,
  persona_id bigint not null,
  creado timestamp with time zone default now() not null
);

create table chambea.perfiles (
  id uuid not null,
  usuario text not null,
  nombre text not null,
  persona_id bigint,
  rol text default 'usuario'::text not null,
  activo boolean default true not null,
  aprobado boolean default false not null,
  tema text,
  creado timestamp with time zone default now() not null,
  persona_sugerida_id bigint,
  intentos_nombre integer default 0 not null,
  telefono text,
  recordar_marcaje boolean default true not null,
  marcaje_min integer default 15 not null,
  avisar_bolsa boolean default true not null,
  avisar_pausas boolean default true not null,
  recordar_salida boolean default true not null,
  referencias_aviso boolean default true not null,
  referencias_hora time without time zone default '07:15:00'::time without time zone not null,
  salida_min integer default 0 not null,
  ultima_vez timestamp with time zone,
  ultima_version text,
  instalada boolean,
  aperturas integer default 0 not null,
  salario_config jsonb default '{}'::jsonb not null,
  avisos_estado text,
  avisos_estado_fecha timestamp with time zone,
  widget_token text,
  resumen_semanal boolean default true not null
);

create table chambea.importaciones (
  id bigint generated always as identity not null,
  seccion text not null,
  desde date not null,
  hasta date not null,
  archivo text,
  subido_por uuid,
  resumen jsonb default '{}'::jsonb not null,
  creado timestamp with time zone default now() not null,
  archivo_path text
);

create table chambea.turnos (
  id bigint generated always as identity not null,
  persona_id bigint not null,
  seccion text not null,
  fecha date not null,
  inicio timestamp with time zone not null,
  fin timestamp with time zone not null,
  funcion text not null,
  etiqueta text not null,
  importacion_id bigint,
  es_cambio boolean default false not null,
  persona_original_id bigint,
  creado timestamp with time zone default now() not null,
  actualizado timestamp with time zone default now() not null,
  comida text,
  descanso text,
  marcaje_avisado boolean default false not null,
  corregido_por uuid,
  corregido timestamp with time zone,
  inicio_avisado boolean default false not null,
  salida_avisada boolean default false not null,
  referencias_avisado boolean default false not null,
  manual boolean default false not null,
  observacion text,
  anulado boolean generated always as (((observacion IS NOT NULL) AND (observacion !~* 'recibid'::text))) stored
);

create table chambea.solicitudes (
  id bigint generated always as identity not null,
  seccion text not null,
  tipo text not null,
  persona_id bigint not null,
  creado_por uuid,
  turno_id bigint,
  funcion text not null,
  fechas date[] default '{}'::date[] not null,
  nota text,
  estado text default 'abierta'::text not null,
  oferta_elegida_id bigint,
  creado timestamp with time zone default now() not null,
  actualizado timestamp with time zone default now() not null,
  destino_persona_id bigint
);

create table chambea.ofertas (
  id bigint generated always as identity not null,
  solicitud_id bigint not null,
  persona_id bigint not null,
  creado_por uuid,
  turno_id bigint,
  nota text,
  estado text default 'pendiente'::text not null,
  choques jsonb default '[]'::jsonb not null,
  creado timestamp with time zone default now() not null,
  actualizado timestamp with time zone default now() not null
);

create table chambea.cambios (
  id bigint generated always as identity not null,
  solicitud_id bigint,
  oferta_id bigint,
  turno_id bigint not null,
  de_persona_id bigint not null,
  a_persona_id bigint not null,
  revertido boolean default false not null,
  creado timestamp with time zone default now() not null
);

create table chambea.notificaciones (
  id bigint generated always as identity not null,
  perfil_id uuid not null,
  tipo text not null,
  titulo text not null,
  cuerpo text,
  url text,
  leida boolean default false not null,
  creado timestamp with time zone default now() not null,
  push_req bigint,
  push_intentos smallint default 0 not null,
  push_ok boolean,
  push_enviados integer
);

create table chambea.ajustes (
  id integer default 1 not null,
  max_horas_continuas integer default 24 not null,
  min_descanso_min integer default 60 not null,
  actualizado timestamp with time zone default now() not null,
  min_descanso_planilla_h integer default 8 not null,
  registro_abierto boolean default true not null,
  geovictoria_activo boolean default true not null,
  edicion_turnos text default 'todos'::text not null,
  recordar_carga_dias integer default 4 not null,
  anuncio text,
  anuncio_hasta date,
  logo text default 'A'::text not null,
  sync_ultima timestamp with time zone,
  sync_resumen jsonb,
  sync_alerta timestamp with time zone,
  salud jsonb,
  pestanas jsonb default '{"salario": false, "permutas": false}'::jsonb not null,
  salario_config jsonb default '{}'::jsonb not null,
  hoja_recordada date,
  resumen_semana date,
  pago_avisado date
);

create table chambea_private.intentos_login (
  usuario text not null,
  fallos integer default 0 not null,
  bloqueado_hasta timestamp with time zone,
  actualizado timestamp with time zone default now() not null
);

create table chambea.push_suscripciones (
  id bigint generated always as identity not null,
  perfil_id uuid not null,
  endpoint text not null,
  p256dh text not null,
  auth text not null,
  creado timestamp with time zone default now() not null
);

create table chambea_private.config_push (
  id integer default 1 not null,
  url text not null,
  token text not null,
  vapid_public text,
  vapid_private text
);

create table chambea_private.config_sync (
  id integer default 1 not null,
  token text not null
);

create table chambea.actividad_dias (
  perfil_id uuid not null,
  fecha date not null
);

create table chambea.pagos (
  id bigint generated always as identity not null,
  persona_id bigint not null,
  tipo text not null,
  clave date not null,
  fecha_pago date not null,
  datos jsonb default '{}'::jsonb not null,
  resumen jsonb default '{}'::jsonb not null,
  creado_por uuid,
  creado timestamp with time zone default now() not null,
  actualizado timestamp with time zone default now() not null
);

alter table chambea.actividad_dias add constraint actividad_dias_pkey PRIMARY KEY (perfil_id, fecha);

alter table chambea.pagos add constraint pagos_persona_id_tipo_clave_key UNIQUE (persona_id, tipo, clave);

alter table chambea.pagos add constraint pagos_pkey PRIMARY KEY (id);

alter table chambea.pagos add constraint pagos_tipo_check CHECK ((tipo = ANY (ARRAY['planilla'::text, 'sp'::text])));

alter table chambea.personas add constraint personas_nombre_norm_key UNIQUE (nombre_norm);

alter table chambea.personas add constraint personas_pkey PRIMARY KEY (id);

alter table chambea.solicitudes add constraint solicitudes_estado_check CHECK ((estado = ANY (ARRAY['abierta'::text, 'por_confirmar'::text, 'aplicada'::text, 'cancelada'::text, 'vencida'::text])));

alter table chambea.solicitudes add constraint solicitudes_nota_check CHECK ((char_length(nota) <= 300));

alter table chambea.solicitudes add constraint solicitudes_pkey PRIMARY KEY (id);

alter table chambea.solicitudes add constraint solicitudes_seccion_check CHECK ((seccion = ANY (ARRAY['planilla'::text, 'sp'::text])));

alter table chambea.solicitudes add constraint solicitudes_tipo_check CHECK ((tipo = ANY (ARRAY['permuta'::text, 'ceder'::text, 'cobertura'::text, 'busco'::text])));

alter table chambea.importaciones add constraint importaciones_check CHECK ((hasta >= desde));

alter table chambea.importaciones add constraint importaciones_pkey PRIMARY KEY (id);

alter table chambea.importaciones add constraint importaciones_seccion_check CHECK ((seccion = ANY (ARRAY['planilla'::text, 'sp'::text])));

alter table chambea.push_suscripciones add constraint push_suscripciones_endpoint_key UNIQUE (endpoint);

alter table chambea.push_suscripciones add constraint push_suscripciones_pkey PRIMARY KEY (id);

alter table chambea.alias_personas add constraint alias_personas_pkey PRIMARY KEY (alias_norm);

alter table chambea.turnos add constraint turnos_check CHECK ((fin > inicio));

alter table chambea.turnos add constraint turnos_check1 CHECK ((((seccion = 'planilla'::text) AND (funcion = ANY (ARRAY['triaje'::text, 'referencias'::text, 'supervisor'::text]))) OR ((seccion = 'sp'::text) AND (funcion = ANY (ARRAY['general'::text, 'referencias'::text])))));

alter table chambea.turnos add constraint turnos_persona_id_seccion_inicio_key UNIQUE (persona_id, seccion, inicio);

alter table chambea.turnos add constraint turnos_pkey PRIMARY KEY (id);

alter table chambea.turnos add constraint turnos_seccion_check CHECK ((seccion = ANY (ARRAY['planilla'::text, 'sp'::text])));

alter table chambea.ofertas add constraint ofertas_estado_check CHECK ((estado = ANY (ARRAY['pendiente'::text, 'elegida'::text, 'aceptada'::text, 'rechazada'::text, 'retirada'::text])));

alter table chambea.ofertas add constraint ofertas_nota_check CHECK ((char_length(nota) <= 300));

alter table chambea.ofertas add constraint ofertas_pkey PRIMARY KEY (id);

alter table chambea.cambios add constraint cambios_pkey PRIMARY KEY (id);

alter table chambea_private.config_push add constraint config_push_id_check CHECK ((id = 1));

alter table chambea_private.config_push add constraint config_push_pkey PRIMARY KEY (id);

alter table chambea.perfiles add constraint perfiles_marcaje_min_check CHECK ((marcaje_min = ANY (ARRAY[5, 10, 15, 20, 30])));

alter table chambea.perfiles add constraint perfiles_persona_id_key UNIQUE (persona_id);

alter table chambea.perfiles add constraint perfiles_pkey PRIMARY KEY (id);

alter table chambea.perfiles add constraint perfiles_rol_check CHECK ((rol = ANY (ARRAY['superadmin'::text, 'admin'::text, 'usuario'::text])));

alter table chambea.perfiles add constraint perfiles_salida_min_check CHECK ((salida_min = ANY (ARRAY[0, 5, 10, 15, 20, 30])));

alter table chambea.perfiles add constraint perfiles_telefono_check CHECK ((telefono ~ '^[0-9]{8}$'::text));

alter table chambea.perfiles add constraint perfiles_usuario_check CHECK ((usuario = lower(TRIM(BOTH FROM usuario))));

alter table chambea.perfiles add constraint perfiles_usuario_key UNIQUE (usuario);

alter table chambea.perfiles add constraint perfiles_widget_token_key UNIQUE (widget_token);

alter table chambea.notificaciones add constraint notificaciones_pkey PRIMARY KEY (id);

alter table chambea_private.config_sync add constraint config_sync_id_check CHECK ((id = 1));

alter table chambea_private.config_sync add constraint config_sync_pkey PRIMARY KEY (id);

alter table chambea_private.intentos_login add constraint intentos_login_pkey PRIMARY KEY (usuario);

alter table chambea.ajustes add constraint ajustes_anuncio_check CHECK ((char_length(anuncio) <= 280));

alter table chambea.ajustes add constraint ajustes_edicion_turnos_check CHECK ((edicion_turnos = ANY (ARRAY['todos'::text, 'admin'::text])));

alter table chambea.ajustes add constraint ajustes_id_check CHECK ((id = 1));

alter table chambea.ajustes add constraint ajustes_logo_check CHECK ((logo = ANY (ARRAY['A'::text, 'B'::text, 'C'::text, 'D'::text, 'E'::text])));

alter table chambea.ajustes add constraint ajustes_max_horas_continuas_check CHECK (((max_horas_continuas >= 8) AND (max_horas_continuas <= 72)));

alter table chambea.ajustes add constraint ajustes_min_descanso_min_check CHECK (((min_descanso_min >= 0) AND (min_descanso_min <= 720)));

alter table chambea.ajustes add constraint ajustes_min_descanso_planilla_h_check CHECK (((min_descanso_planilla_h >= 0) AND (min_descanso_planilla_h <= 24)));

alter table chambea.ajustes add constraint ajustes_pkey PRIMARY KEY (id);

alter table chambea.ajustes add constraint ajustes_recordar_carga_dias_check CHECK (((recordar_carga_dias >= 1) AND (recordar_carga_dias <= 15)));

alter table chambea.actividad_dias add constraint actividad_dias_perfil_id_fkey FOREIGN KEY (perfil_id) REFERENCES perfiles(id) ON DELETE CASCADE;

alter table chambea.pagos add constraint pagos_creado_por_fkey FOREIGN KEY (creado_por) REFERENCES perfiles(id) ON DELETE SET NULL;

alter table chambea.pagos add constraint pagos_persona_id_fkey FOREIGN KEY (persona_id) REFERENCES personas(id) ON DELETE CASCADE;

alter table chambea.solicitudes add constraint solicitudes_creado_por_fkey FOREIGN KEY (creado_por) REFERENCES perfiles(id) ON DELETE SET NULL;

alter table chambea.solicitudes add constraint solicitudes_destino_persona_id_fkey FOREIGN KEY (destino_persona_id) REFERENCES personas(id) ON DELETE CASCADE;

alter table chambea.solicitudes add constraint solicitudes_oferta_elegida_fk FOREIGN KEY (oferta_elegida_id) REFERENCES ofertas(id) ON DELETE SET NULL;

alter table chambea.solicitudes add constraint solicitudes_persona_id_fkey FOREIGN KEY (persona_id) REFERENCES personas(id) ON DELETE CASCADE;

alter table chambea.solicitudes add constraint solicitudes_turno_id_fkey FOREIGN KEY (turno_id) REFERENCES turnos(id) ON DELETE SET NULL;

alter table chambea.importaciones add constraint importaciones_subido_por_fkey FOREIGN KEY (subido_por) REFERENCES perfiles(id) ON DELETE SET NULL;

alter table chambea.push_suscripciones add constraint push_suscripciones_perfil_id_fkey FOREIGN KEY (perfil_id) REFERENCES perfiles(id) ON DELETE CASCADE;

alter table chambea.alias_personas add constraint alias_personas_persona_id_fkey FOREIGN KEY (persona_id) REFERENCES personas(id) ON DELETE CASCADE;

alter table chambea.turnos add constraint turnos_corregido_por_fkey FOREIGN KEY (corregido_por) REFERENCES perfiles(id) ON DELETE SET NULL;

alter table chambea.turnos add constraint turnos_importacion_id_fkey FOREIGN KEY (importacion_id) REFERENCES importaciones(id) ON DELETE SET NULL;

alter table chambea.turnos add constraint turnos_persona_id_fkey FOREIGN KEY (persona_id) REFERENCES personas(id) ON DELETE CASCADE;

alter table chambea.turnos add constraint turnos_persona_original_id_fkey FOREIGN KEY (persona_original_id) REFERENCES personas(id) ON DELETE SET NULL;

alter table chambea.ofertas add constraint ofertas_creado_por_fkey FOREIGN KEY (creado_por) REFERENCES perfiles(id) ON DELETE SET NULL;

alter table chambea.ofertas add constraint ofertas_persona_id_fkey FOREIGN KEY (persona_id) REFERENCES personas(id) ON DELETE CASCADE;

alter table chambea.ofertas add constraint ofertas_solicitud_id_fkey FOREIGN KEY (solicitud_id) REFERENCES solicitudes(id) ON DELETE CASCADE;

alter table chambea.ofertas add constraint ofertas_turno_id_fkey FOREIGN KEY (turno_id) REFERENCES turnos(id) ON DELETE SET NULL;

alter table chambea.cambios add constraint cambios_a_persona_id_fkey FOREIGN KEY (a_persona_id) REFERENCES personas(id) ON DELETE CASCADE;

alter table chambea.cambios add constraint cambios_de_persona_id_fkey FOREIGN KEY (de_persona_id) REFERENCES personas(id) ON DELETE CASCADE;

alter table chambea.cambios add constraint cambios_oferta_id_fkey FOREIGN KEY (oferta_id) REFERENCES ofertas(id) ON DELETE SET NULL;

alter table chambea.cambios add constraint cambios_solicitud_id_fkey FOREIGN KEY (solicitud_id) REFERENCES solicitudes(id) ON DELETE SET NULL;

alter table chambea.cambios add constraint cambios_turno_id_fkey FOREIGN KEY (turno_id) REFERENCES turnos(id) ON DELETE CASCADE;

alter table chambea.perfiles add constraint perfiles_id_fkey FOREIGN KEY (id) REFERENCES auth.users(id) ON DELETE CASCADE;

alter table chambea.perfiles add constraint perfiles_persona_id_fkey FOREIGN KEY (persona_id) REFERENCES personas(id) ON DELETE SET NULL;

alter table chambea.perfiles add constraint perfiles_persona_sugerida_id_fkey FOREIGN KEY (persona_sugerida_id) REFERENCES personas(id) ON DELETE SET NULL;

alter table chambea.notificaciones add constraint notificaciones_perfil_id_fkey FOREIGN KEY (perfil_id) REFERENCES perfiles(id) ON DELETE CASCADE;

CREATE INDEX turnos_persona_inicio_idx ON chambea.turnos USING btree (persona_id, inicio);

CREATE INDEX turnos_fecha_idx ON chambea.turnos USING btree (fecha);

CREATE INDEX cambios_solicitud_idx ON chambea.cambios USING btree (solicitud_id);

CREATE INDEX ofertas_turno_idx ON chambea.ofertas USING btree (turno_id);

CREATE INDEX solicitudes_estado_seccion_idx ON chambea.solicitudes USING btree (estado, seccion);

CREATE UNIQUE INDEX solicitudes_turno_viva_uq ON chambea.solicitudes USING btree (turno_id) WHERE (estado = ANY (ARRAY['abierta'::text, 'por_confirmar'::text]));

CREATE INDEX turnos_seccion_fecha_idx ON chambea.turnos USING btree (seccion, fecha);

CREATE INDEX cambios_de_idx ON chambea.cambios USING btree (de_persona_id);

CREATE INDEX perfiles_persona_sugerida_idx ON chambea.perfiles USING btree (persona_sugerida_id);

CREATE INDEX solicitudes_creado_por_idx ON chambea.solicitudes USING btree (creado_por);

CREATE INDEX push_suscripciones_perfil_idx ON chambea.push_suscripciones USING btree (perfil_id);

CREATE INDEX turnos_marcaje_idx ON chambea.turnos USING btree (inicio) WHERE (NOT marcaje_avisado);

CREATE UNIQUE INDEX ofertas_viva_uq ON chambea.ofertas USING btree (solicitud_id, persona_id) WHERE (estado = ANY (ARRAY['pendiente'::text, 'elegida'::text]));

CREATE INDEX solicitudes_persona_idx ON chambea.solicitudes USING btree (persona_id);

CREATE INDEX importaciones_subido_por_idx ON chambea.importaciones USING btree (subido_por);

CREATE INDEX notificaciones_perfil_idx ON chambea.notificaciones USING btree (perfil_id, leida, creado DESC);

CREATE INDEX alias_personas_persona_idx ON chambea.alias_personas USING btree (persona_id);

CREATE INDEX solicitudes_oferta_elegida_idx ON chambea.solicitudes USING btree (oferta_elegida_id);

CREATE INDEX solicitudes_destino_idx ON chambea.solicitudes USING btree (destino_persona_id);

CREATE INDEX cambios_a_idx ON chambea.cambios USING btree (a_persona_id);

CREATE INDEX turnos_referencias_idx ON chambea.turnos USING btree (fecha) WHERE (NOT referencias_avisado);

CREATE INDEX turnos_importacion_idx ON chambea.turnos USING btree (importacion_id);

CREATE INDEX solicitudes_turno_idx ON chambea.solicitudes USING btree (turno_id);

CREATE INDEX notificaciones_push_pend ON chambea.notificaciones USING btree (creado) WHERE ((push_req IS NOT NULL) AND (push_ok IS NULL));

CREATE INDEX turnos_inicio_aviso_idx ON chambea.turnos USING btree (inicio) WHERE (NOT inicio_avisado);

CREATE INDEX ofertas_creado_por_idx ON chambea.ofertas USING btree (creado_por);

CREATE INDEX cambios_oferta_idx ON chambea.cambios USING btree (oferta_id);

CREATE INDEX ofertas_solicitud_idx ON chambea.ofertas USING btree (solicitud_id);

CREATE INDEX turnos_salida_idx ON chambea.turnos USING btree (fin) WHERE ((seccion = 'planilla'::text) AND (NOT salida_avisada));

CREATE INDEX turnos_persona_original_idx ON chambea.turnos USING btree (persona_original_id);

CREATE INDEX cambios_turno_idx ON chambea.cambios USING btree (turno_id);

CREATE INDEX ofertas_persona_idx ON chambea.ofertas USING btree (persona_id);

CREATE OR REPLACE FUNCTION chambea.guardar_telefono(p_telefono text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v text := regexp_replace(coalesce(p_telefono, ''), '\D', '', 'g');
begin
  if v ~ '^503[0-9]{8}$' then v := substr(v, 4); end if;
  if v !~ '^[67][0-9]{7}$' then raise exception 'Escribe un número de WhatsApp de 8 dígitos (empieza con 6 o 7).'; end if;
  update chambea.perfiles set telefono = v where id = (select auth.uid());
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.usuarios_admin()
 RETURNS TABLE(id uuid, usuario text, nombre text, rol text, activo boolean, aprobado boolean, creado timestamp with time zone, persona_id bigint, persona text, sugerida_id bigint, sugerida text, telefono text)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not chambea_private.es_admin() then raise exception 'Solo la administración.'; end if;
  return query
  select p.id, p.usuario, p.nombre, p.rol, p.activo, p.aprobado, p.creado,
         p.persona_id, pe.nombre, p.persona_sugerida_id, ps.nombre, p.telefono
    from chambea.perfiles p
    left join chambea.personas pe on pe.id = p.persona_id
    left join chambea.personas ps on ps.id = p.persona_sugerida_id
   order by p.aprobado, p.creado desc;
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.login_estado(p_usuario text)
 RETURNS integer
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select coalesce((
    select greatest(0, ceil(extract(epoch from (bloqueado_hasta - now()))))::integer
      from chambea_private.intentos_login where usuario = lower(trim(p_usuario))), 0);
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.persona_de_nombre(p_nombre text)
 RETURNS bigint
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select coalesce(
    (select id from chambea.personas where nombre_norm = chambea_private.norm(p_nombre)),
    (select persona_id from chambea.alias_personas where alias_norm = chambea_private.norm(p_nombre)),
    chambea_private.similar_a(chambea_private.norm(p_nombre)));
$function$
;

CREATE OR REPLACE FUNCTION chambea.deshacer_cambio(p_cambio_id bigint)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_p bigint := chambea_private.mi_persona(); v_c chambea.cambios; v_x record; v_admin boolean := chambea_private.es_admin();
begin
  select * into v_c from chambea.cambios where id = p_cambio_id;
  if not found or v_c.revertido then raise exception 'Ese cambio ya no se puede deshacer.'; end if;
  if not v_admin and v_p is distinct from v_c.de_persona_id and v_p is distinct from v_c.a_persona_id then
    raise exception 'Ese cambio no es tuyo.';
  end if;
  perform 1 from chambea.turnos t join chambea.cambios c on c.turno_id = t.id
   where (c.id = v_c.id or (v_c.oferta_id is not null and c.oferta_id = v_c.oferta_id)) and not c.revertido
   order by t.id for update of t;

  for v_x in select c.*, t.persona_id as actual, t.inicio from chambea.cambios c join chambea.turnos t on t.id = c.turno_id
              where (c.id = v_c.id or (v_c.oferta_id is not null and c.oferta_id = v_c.oferta_id)) and not c.revertido
  loop
    if v_x.actual <> v_x.a_persona_id or v_x.inicio <= now() then
      raise exception 'Uno de los turnos ya empezó o se volvió a cambiar; no se puede deshacer.';
    end if;
    update chambea.turnos set persona_id = v_x.de_persona_id, actualizado = now() where id = v_x.turno_id;
    update chambea.turnos set es_cambio = false, persona_original_id = null
     where id = v_x.turno_id and persona_original_id = persona_id;
    update chambea.cambios set revertido = true where id = v_x.id;
  end loop;

  perform chambea_private.notificar_persona(v_c.de_persona_id, 'cambio_deshecho', '↩️ Cambio deshecho',
    'Se deshizo el cambio con ' || chambea_private.nombre_corto(v_c.a_persona_id) || '. Revisa tu horario.', '/?vista=horario');
  perform chambea_private.notificar_persona(v_c.a_persona_id, 'cambio_deshecho', '↩️ Cambio deshecho',
    'Se deshizo el cambio con ' || chambea_private.nombre_corto(v_c.de_persona_id) || '. Revisa tu horario.', '/?vista=horario');
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.guardar_suscripcion(p_endpoint text, p_p256dh text, p_auth text)
 RETURNS void
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
  insert into chambea.push_suscripciones (perfil_id, endpoint, p256dh, auth)
  values ((select auth.uid()), p_endpoint, p_p256dh, p_auth)
  on conflict (endpoint) do update set perfil_id = excluded.perfil_id, p256dh = excluded.p256dh, auth = excluded.auth;
$function$
;

CREATE OR REPLACE FUNCTION chambea.quitar_suscripcion(p_endpoint text)
 RETURNS void
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
  delete from chambea.push_suscripciones where endpoint = p_endpoint and perfil_id = (select auth.uid());
$function$
;

CREATE OR REPLACE FUNCTION chambea.revisar_nombres(p_nombres text[])
 RETURNS TABLE(nombre text, persona_id bigint, persona text, via text)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not chambea_private.es_admin() then raise exception 'Solo la administración.'; end if;
  return query
  with x as (select nm, chambea_private.norm(nm) n from unnest(p_nombres) as u(nm)),
  m as (
    select x.nm,
           (select p.id from chambea.personas p where p.nombre_norm = x.n) as por_nombre,
           (select a.persona_id from chambea.alias_personas a where a.alias_norm = x.n) as por_alias,
           chambea_private.similar_a(x.n) as por_parecido
      from x)
  select m.nm, coalesce(m.por_nombre, m.por_alias, m.por_parecido), p.nombre,
         case when m.por_nombre is not null then 'nombre' when m.por_alias is not null then 'alias'
              when m.por_parecido is not null then 'parecido' else 'nueva' end
    from m left join chambea.personas p on p.id = coalesce(m.por_nombre, m.por_alias, m.por_parecido);
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.guardar_alias(p_alias text, p_persona_id bigint)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not chambea_private.es_admin() then raise exception 'Solo la administración.'; end if;
  insert into chambea.alias_personas (alias_norm, persona_id) values (chambea_private.norm(p_alias), p_persona_id)
  on conflict (alias_norm) do update set persona_id = excluded.persona_id;
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.banderas_turno()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare v_anulado boolean := new.observacion is not null and new.observacion !~* 'recibid';
begin
  new.marcaje_avisado := v_anulado or new.inicio <= now();
  new.inicio_avisado := v_anulado or new.inicio <= now();
  new.salida_avisada := v_anulado or new.fin <= now();
  new.referencias_avisado := v_anulado or new.fin <= now() or not (new.seccion = 'planilla' and new.funcion = 'referencias');
  return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.permutas_activas()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select coalesce((select (pestanas ->> 'permutas')::boolean from chambea.ajustes where id = 1), true) or chambea_private.es_admin();
$function$
;

CREATE OR REPLACE FUNCTION chambea.guardar_pestanas(p_pestanas jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not chambea_private.es_admin() then raise exception 'Solo la administración.'; end if;
  update chambea.ajustes set pestanas = jsonb_build_object(
    'permutas', coalesce((p_pestanas ->> 'permutas')::boolean, true),
    'salario', coalesce((p_pestanas ->> 'salario')::boolean, false)) where id = 1;
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.mi_widget()
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select jsonb_build_object('token', widget_token, 'resumen_semanal', resumen_semanal)
    from chambea.perfiles where id = (select auth.uid());
$function$
;

CREATE OR REPLACE FUNCTION chambea.guardar_resumen_semanal(p_activo boolean)
 RETURNS void
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
  update chambea.perfiles set resumen_semanal = coalesce(p_activo, true) where id = (select auth.uid());
$function$
;

CREATE OR REPLACE FUNCTION chambea.cancelar_solicitud(p_id bigint)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_p bigint := chambea_private.exigir_persona(); v_s chambea.solicitudes; v_o record;
begin
  select * into v_s from chambea.solicitudes where id = p_id for update;
  if not found or v_s.persona_id <> v_p then raise exception 'Esa solicitud no es tuya.'; end if;
  if v_s.estado not in ('abierta', 'por_confirmar') then raise exception 'Esa solicitud ya está cerrada.'; end if;
  update chambea.solicitudes set estado = 'cancelada', actualizado = now() where id = p_id;
  for v_o in update chambea.ofertas set estado = 'rechazada', actualizado = now()
              where solicitud_id = p_id and estado in ('pendiente', 'elegida') returning persona_id
  loop
    perform chambea_private.notificar_persona(v_o.persona_id, 'solicitud_cancelada', 'Solicitud cancelada',
      chambea_private.nombre_corto(v_p) || ' canceló la solicitud a la que respondiste.', '/?solicitud=' || p_id);
  end loop;
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.choques_si_recibo(p_recibo bigint, p_entrego bigint DEFAULT NULL::bigint)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_p bigint := chambea_private.exigir_persona(); v_t chambea.turnos;
begin
  select * into v_t from chambea.turnos where id = p_recibo;
  if not found then raise exception 'Ese turno ya no existe.'; end if;
  return chambea_private.avisos(v_p, v_t.inicio, v_t.fin, v_t.seccion, array_remove(array[p_entrego, p_recibo], null));
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.norm(t text)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE PARALLEL SAFE
 SET search_path TO ''
AS $function$
  select upper(regexp_replace(trim(extensions.unaccent('extensions.unaccent'::regdictionary, coalesce(t, ''))), '\s+', ' ', 'g'));
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.es_admin()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select exists (select 1 from chambea.perfiles
                  where id = (select auth.uid()) and activo and rol in ('superadmin', 'admin'));
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.mi_persona()
 RETURNS bigint
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select persona_id from chambea.perfiles
   where id = (select auth.uid()) and activo and aprobado;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.es_activo()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select exists (select 1 from chambea.perfiles
                  where id = (select auth.uid()) and activo and aprobado
                    and (persona_id is not null or rol in ('superadmin', 'admin')));
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.similar_a(p_norm text)
 RETURNS bigint
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_a text[] := regexp_split_to_array(p_norm, ' '); v_ids bigint[];
begin
  if p_norm is null or p_norm = '' then return null; end if;
  if cardinality(v_a) >= 2 then
    select array_agg(p.id) into v_ids from chambea.personas p
     where p.nombre_norm <> p_norm
       and (v_a <@ regexp_split_to_array(p.nombre_norm, ' ')
         or regexp_split_to_array(p.nombre_norm, ' ') <@ v_a);
    if cardinality(v_ids) = 1 then return v_ids[1]; end if;
    if cardinality(v_ids) > 1 then return null; end if;
  end if;
  select array_agg(id order by s desc) into v_ids from (
    select p.id, extensions.similarity(p.nombre_norm, p_norm) s
      from chambea.personas p where extensions.similarity(p.nombre_norm, p_norm) >= 0.75) x;
  if cardinality(v_ids) = 1 then return v_ids[1]; end if;
  return null;
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.fusionar(p_origen bigint, p_destino bigint)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_o chambea.personas; v_d chambea.personas;
begin
  if p_origen = p_destino then return; end if;
  select * into v_o from chambea.personas where id = p_origen for update;
  select * into v_d from chambea.personas where id = p_destino for update;
  if v_o.id is null or v_d.id is null then raise exception 'Persona no encontrada.'; end if;
  if exists (select 1 from chambea.perfiles where persona_id = p_origen)
     and exists (select 1 from chambea.perfiles where persona_id = p_destino) then
    raise exception 'Las dos personas ya tienen cuenta; revisa a mano.';
  end if;

  delete from chambea.turnos o using chambea.turnos d
   where o.persona_id = p_origen and d.persona_id = p_destino
     and o.seccion = d.seccion and o.inicio = d.inicio;
  update chambea.turnos set persona_id = p_destino where persona_id = p_origen;
  update chambea.turnos set persona_original_id = p_destino where persona_original_id = p_origen;
  update chambea.turnos set es_cambio = false, persona_original_id = null
   where persona_id = p_destino and persona_original_id = p_destino;
  update chambea.solicitudes set persona_id = p_destino where persona_id = p_origen;
  update chambea.ofertas set persona_id = p_destino where persona_id = p_origen;
  update chambea.cambios set de_persona_id = p_destino where de_persona_id = p_origen;
  update chambea.cambios set a_persona_id = p_destino where a_persona_id = p_origen;
  update chambea.perfiles set persona_id = p_destino where persona_id = p_origen;

  update chambea.personas set
    es_supervisor = v_d.es_supervisor or v_o.es_supervisor,
    referencias_planilla = v_d.referencias_planilla or v_o.referencias_planilla,
    referencias_sp = v_d.referencias_sp or v_o.referencias_sp
   where id = p_destino;

  update chambea.alias_personas set persona_id = p_destino where persona_id = p_origen;
  delete from chambea.personas where id = p_origen;
  insert into chambea.alias_personas (alias_norm, persona_id) values (v_o.nombre_norm, p_destino)
  on conflict (alias_norm) do update set persona_id = excluded.persona_id;
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.fusionar_personas(p_origen bigint, p_destino bigint)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not chambea_private.es_admin() then raise exception 'Solo la administración.'; end if;
  perform chambea_private.fusionar(p_origen, p_destino);
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.importar(p_seccion text, p_desde date, p_hasta date, p_archivo text, p_filas jsonb, p_subido_por uuid, p_conservar_cambios boolean DEFAULT true)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_imp bigint; v_nuevas text[]; v_parecidos jsonb; v_borrados integer; v_insertados integer;
  v_total integer := jsonb_array_length(p_filas); v_cancel integer := 0; v_x record;
  v_habia boolean; v_avisados integer := 0;
begin
  if p_seccion not in ('planilla', 'sp') then raise exception 'Sección no válida.'; end if;
  if p_hasta < p_desde then raise exception 'Rango de fechas no válido.'; end if;

  create temp table _f on commit drop as
  select trim(regexp_replace(f ->> 'nombre', '\s+', ' ', 'g')) as nombre,
         chambea_private.norm(f ->> 'nombre') as n,
         (f ->> 'fecha')::date as fecha,
         (f ->> 'inicio')::timestamptz as inicio,
         (f ->> 'fin')::timestamptz as fin,
         f ->> 'funcion' as funcion,
         f ->> 'etiqueta' as etiqueta,
         nullif(f ->> 'comida', '') as comida,
         nullif(f ->> 'descanso', '') as descanso,
         coalesce((f ->> 'supervisor')::boolean, false) as supervisor,
         null::bigint as persona_id
    from jsonb_array_elements(p_filas) f;

  if exists (select 1 from _f where fecha < p_desde or fecha > p_hasta) then
    raise exception 'Hay filas fuera del rango % a %.', p_desde, p_hasta;
  end if;

  update _f set persona_id = p.id from chambea.personas p where p.nombre_norm = _f.n;
  update _f set persona_id = a.persona_id from chambea.alias_personas a
   where _f.persona_id is null and a.alias_norm = _f.n;

  create temp table _par on commit drop as
  select distinct _f.n, _f.nombre, chambea_private.similar_a(_f.n) as persona_id from _f where _f.persona_id is null;
  delete from _par where persona_id is null;
  insert into chambea.alias_personas (alias_norm, persona_id)
  select n, persona_id from _par on conflict (alias_norm) do nothing;
  update _f set persona_id = _par.persona_id from _par where _f.persona_id is null and _f.n = _par.n;
  select coalesce(jsonb_agg(jsonb_build_object('hoja', _par.nombre, 'persona', p.nombre)), '[]'::jsonb)
    into v_parecidos from _par join chambea.personas p on p.id = _par.persona_id;

  create temp table _dup on commit drop as
  select a.n as n_corto, min(b.n) as n_largo
    from (select distinct n from _f where persona_id is null) a
    join (select distinct n from _f where persona_id is null) b
      on a.n <> b.n and cardinality(regexp_split_to_array(a.n, ' ')) >= 2
     and regexp_split_to_array(a.n, ' ') <@ regexp_split_to_array(b.n, ' ')
   group by a.n having count(*) = 1;
  update _f set n = d.n_largo, nombre = (select f2.nombre from _f f2 where f2.n = d.n_largo limit 1)
    from _dup d where _f.n = d.n_corto;

  with nuevas as (
    insert into chambea.personas (nombre, nombre_norm)
    select distinct on (n) nombre, n from _f where persona_id is null order by n, nombre
    on conflict (nombre_norm) do nothing
    returning nombre)
  select coalesce(array_agg(nombre order by nombre), '{}') into v_nuevas from nuevas;
  update _f set persona_id = p.id from chambea.personas p where _f.persona_id is null and p.nombre_norm = _f.n;
  insert into chambea.alias_personas (alias_norm, persona_id)
  select d.n_corto, p.id from _dup d join chambea.personas p on p.nombre_norm = d.n_largo
  on conflict (alias_norm) do nothing;
  v_parecidos := v_parecidos || coalesce((select jsonb_agg(jsonb_build_object('hoja', d.n_corto, 'persona', p.nombre))
    from _dup d join chambea.personas p on p.nombre_norm = d.n_largo), '[]'::jsonb);

  update chambea.personas p set es_supervisor = true
   where p_seccion = 'planilla' and not p.es_supervisor
     and exists (select 1 from _f where _f.persona_id = p.id and _f.supervisor);
  update chambea.personas p set referencias_planilla = true
   where p_seccion = 'planilla' and not p.referencias_planilla
     and exists (select 1 from _f where _f.persona_id = p.id and _f.funcion = 'referencias');
  update chambea.personas p set referencias_sp = true
   where p_seccion = 'sp' and not p.referencias_sp
     and exists (select 1 from _f where _f.persona_id = p.id and _f.funcion = 'referencias');

  insert into chambea.importaciones (seccion, desde, hasta, archivo, subido_por)
  values (p_seccion, p_desde, p_hasta, p_archivo, p_subido_por) returning id into v_imp;

  create temp table _borrar on commit drop as
  select id from chambea.turnos
   where seccion = p_seccion and fecha between p_desde and p_hasta
     and not (p_conservar_cambios and es_cambio);

  for v_x in update chambea.solicitudes set estado = 'cancelada', actualizado = now()
              where turno_id in (select id from _borrar) and estado in ('abierta', 'por_confirmar')
              returning id, persona_id
  loop
    v_cancel := v_cancel + 1;
    update chambea.ofertas set estado = 'rechazada', actualizado = now()
     where solicitud_id = v_x.id and estado in ('pendiente', 'elegida');
    perform chambea_private.notificar_persona(v_x.persona_id, 'solicitud_cancelada', 'Horario actualizado',
      'Se cargó un horario nuevo y tu solicitud se canceló porque el turno cambió.', '/?solicitud=' || v_x.id);
  end loop;
  for v_x in update chambea.ofertas set estado = 'retirada', actualizado = now()
              where turno_id in (select id from _borrar) and estado in ('pendiente', 'elegida')
              returning solicitud_id
  loop
    update chambea.solicitudes set estado = 'abierta', oferta_elegida_id = null, actualizado = now()
     where id = v_x.solicitud_id and estado = 'por_confirmar';
  end loop;

  create temp table _antes on commit drop as
  select persona_id, inicio, fin from chambea.turnos where id in (select id from _borrar);
  v_habia := exists (select 1 from _antes);

  delete from chambea.turnos where id in (select id from _borrar);
  get diagnostics v_borrados = row_count;

  insert into chambea.turnos (persona_id, seccion, fecha, inicio, fin, funcion, etiqueta, comida, descanso, importacion_id, marcaje_avisado)
  select f.persona_id, p_seccion, f.fecha, f.inicio, f.fin, f.funcion, f.etiqueta, f.comida, f.descanso, v_imp, f.inicio <= now()
    from _f f
   where not exists (
     select 1 from chambea.turnos k
      where k.es_cambio and k.seccion = p_seccion and k.inicio = f.inicio and k.fin = f.fin
        and f.persona_id in (k.persona_id, k.persona_original_id))
  on conflict (persona_id, seccion, inicio) do nothing;
  get diagnostics v_insertados = row_count;

  if v_habia then
    for v_x in
      with nuevo as (select persona_id, inicio, fin from chambea.turnos where importacion_id = v_imp),
      dif as ((select * from _antes except select * from nuevo) union (select * from nuevo except select * from _antes))
      select persona_id, count(distinct (inicio at time zone 'America/El_Salvador')::date) as dias,
             string_agg(distinct to_char(inicio at time zone 'America/El_Salvador', 'DD/MM'), ', ') as fechas
        from dif group by persona_id
    loop
      v_avisados := v_avisados + 1;
      perform chambea_private.notificar_persona(v_x.persona_id, 'horario_cambiado',
        'Tu horario de ' || case p_seccion when 'sp' then 'Servicios Profesionales' else 'planilla' end || ' cambió',
        case when v_x.dias <= 6 then 'Revisa: ' || v_x.fechas || '.' else v_x.dias || ' días distintos. Revisa tu horario.' end,
        '/?vista=horario');
    end loop;
  end if;

  update chambea.importaciones set resumen = jsonb_build_object(
    'filas', v_total, 'insertados', v_insertados, 'reemplazados', v_borrados,
    'omitidos', v_total - v_insertados, 'personas_nuevas', to_jsonb(v_nuevas),
    'enlazados_por_parecido', v_parecidos, 'solicitudes_canceladas', v_cancel, 'personas_avisadas', v_avisados)
   where id = v_imp;

  return (select resumen || jsonb_build_object('importacion_id', id) from chambea.importaciones where id = v_imp);
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.puede_tomar(p_persona bigint, p_seccion text, p_funcion text)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select coalesce((
    select p.activo and not p.gerencia and case
      when p_seccion = 'planilla' and p_funcion = 'supervisor'  then p.es_supervisor
      when p_seccion = 'planilla' and p_funcion = 'referencias' then p.referencias_planilla and not p.es_supervisor
      when p_seccion = 'planilla' and p_funcion = 'triaje'      then not p.es_supervisor and not p.referencias_planilla
      when p_seccion = 'sp'       and p_funcion = 'referencias' then p.referencias_sp
      when p_seccion = 'sp'       and p_funcion = 'general'     then true
      else false end
    from chambea.personas p where p.id = p_persona), false);
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.notificar_persona(p_persona bigint, p_tipo text, p_titulo text, p_cuerpo text DEFAULT NULL::text, p_url text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
  insert into chambea.notificaciones (perfil_id, tipo, titulo, cuerpo, url)
  select id, p_tipo, p_titulo, p_cuerpo, p_url
    from chambea.perfiles where persona_id = p_persona and activo and aprobado;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.nombre_corto(p_persona bigint)
 RETURNS text
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select initcap(split_part(nombre, ' ', 1)) from chambea.personas where id = p_persona;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.texto_turno(p_turno bigint)
 RETURNS text
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select case seccion when 'sp' then 'SP ' else '' end || to_char(fecha, 'DD/MM') || ' ' || etiqueta
    from chambea.turnos where id = p_turno;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.exigir_persona()
 RETURNS bigint
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v bigint := chambea_private.mi_persona();
begin
  if v is null then
    raise exception 'Tu cuenta todavía no está habilitada o no está enlazada a tu nombre del horario.';
  end if;
  return v;
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.aplicar_acuerdo(p_oferta_id bigint)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_o chambea.ofertas; v_s chambea.solicitudes; v_a chambea.turnos; v_b chambea.turnos;
  v_mov record; v_x record;
begin
  select * into v_o from chambea.ofertas where id = p_oferta_id;
  select * into v_s from chambea.solicitudes where id = v_o.solicitud_id;

  perform 1 from chambea.turnos where id in (v_s.turno_id, v_o.turno_id) order by id for update;
  if v_s.turno_id is not null then select * into v_a from chambea.turnos where id = v_s.turno_id; end if;
  if v_o.turno_id is not null then select * into v_b from chambea.turnos where id = v_o.turno_id; end if;

  if v_s.tipo <> 'busco' and (v_a.id is null or v_a.persona_id <> v_s.persona_id or v_a.inicio <= now()) then
    raise exception 'El turno de la solicitud ya cambió; no se puede aplicar.';
  end if;
  if v_s.tipo in ('permuta', 'busco') and (v_b.id is null or v_b.persona_id <> v_o.persona_id or v_b.inicio <= now()) then
    raise exception 'El turno ofrecido ya cambió; no se puede aplicar.';
  end if;

  for v_mov in
    select v_a.id as turno, v_s.persona_id as de, v_o.persona_id as a where v_s.tipo <> 'busco'
    union all
    select v_b.id, v_o.persona_id, v_s.persona_id where v_s.tipo in ('permuta', 'busco')
  loop
    update chambea.turnos
       set persona_original_id = coalesce(persona_original_id, persona_id),
           persona_id = v_mov.a, es_cambio = true, actualizado = now()
     where id = v_mov.turno;
    update chambea.turnos set es_cambio = false, persona_original_id = null
     where id = v_mov.turno and persona_original_id = persona_id;
    insert into chambea.cambios (solicitud_id, oferta_id, turno_id, de_persona_id, a_persona_id)
    values (v_s.id, v_o.id, v_mov.turno, v_mov.de, v_mov.a);

    for v_x in update chambea.solicitudes set estado = 'cancelada', actualizado = now()
                where turno_id = v_mov.turno and id <> v_s.id and estado in ('abierta', 'por_confirmar')
                returning id, persona_id
    loop
      update chambea.ofertas set estado = 'rechazada', actualizado = now()
       where solicitud_id = v_x.id and estado in ('pendiente', 'elegida');
    end loop;
    for v_x in update chambea.ofertas set estado = 'retirada', actualizado = now()
                where turno_id = v_mov.turno and id <> v_o.id and estado in ('pendiente', 'elegida')
                returning solicitud_id, estado
    loop
      update chambea.solicitudes set estado = 'abierta', oferta_elegida_id = null, actualizado = now()
       where id = v_x.solicitud_id and estado = 'por_confirmar';
    end loop;
  end loop;

  update chambea.ofertas set estado = 'aceptada', actualizado = now() where id = v_o.id;
  update chambea.ofertas set estado = 'rechazada', actualizado = now()
   where solicitud_id = v_s.id and id <> v_o.id and estado in ('pendiente', 'elegida');
  update chambea.solicitudes set estado = 'aplicada', actualizado = now() where id = v_s.id;

  perform chambea_private.notificar_persona(v_s.persona_id, 'cambio_aplicado', '🔁 Cambio aplicado',
    'Con ' || chambea_private.nombre_corto(v_o.persona_id) || '. Recuerda tramitarlo con jefatura.', '/?vista=horario');
  perform chambea_private.notificar_persona(v_o.persona_id, 'cambio_aplicado', '🔁 Cambio aplicado',
    'Con ' || chambea_private.nombre_corto(v_s.persona_id) || '. Recuerda tramitarlo con jefatura.', '/?vista=horario');
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.choques(p_persona bigint, p_inicio timestamp with time zone, p_fin timestamp with time zone, p_excluir bigint[] DEFAULT '{}'::bigint[])
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_max integer; v_gap interval;
  v_cruces jsonb; v_s timestamptz := p_inicio; v_e timestamptz := p_fin;
  v_a timestamptz; v_b timestamptz; v_res jsonb;
begin
  select max_horas_continuas, make_interval(mins => min_descanso_min)
    into v_max, v_gap from chambea.ajustes where id = 1;

  select coalesce(jsonb_agg(jsonb_build_object(
           'tipo', 'cruce', 'turno_id', t.id, 'seccion', t.seccion,
           'fecha', t.fecha, 'etiqueta', t.etiqueta) order by t.inicio), '[]'::jsonb)
    into v_cruces
    from chambea.turnos t
   where t.persona_id = p_persona and not (t.id = any(p_excluir)) and not t.anulado
     and t.inicio < p_fin and t.fin > p_inicio;

  loop
    select least(min(t.inicio), v_s), greatest(max(t.fin), v_e) into v_a, v_b
      from chambea.turnos t
     where t.persona_id = p_persona and not (t.id = any(p_excluir)) and not t.anulado
       and t.inicio < v_e + v_gap and t.fin > v_s - v_gap;
    exit when v_a is null or (v_a = v_s and v_b = v_e);
    v_s := v_a; v_e := v_b;
  end loop;

  v_res := v_cruces;
  if v_e - v_s > make_interval(hours => v_max) then
    v_res := v_res || jsonb_build_array(jsonb_build_object(
      'tipo', 'jornada_larga',
      'horas', round(extract(epoch from (v_e - v_s)) / 3600.0, 1),
      'desde', v_s, 'hasta', v_e));
  end if;
  return v_res;
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.retirar_oferta(p_id bigint)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_p bigint := chambea_private.exigir_persona(); v_o chambea.ofertas; v_s chambea.solicitudes;
begin
  select * into v_o from chambea.ofertas where id = p_id;
  if not found or v_o.persona_id <> v_p then raise exception 'Esa respuesta no es tuya.'; end if;
  select * into v_s from chambea.solicitudes where id = v_o.solicitud_id for update;
  select * into v_o from chambea.ofertas where id = p_id for update;
  if v_o.estado not in ('pendiente', 'elegida') then raise exception 'Esa respuesta ya está cerrada.'; end if;
  update chambea.ofertas set estado = 'retirada', actualizado = now() where id = p_id;
  if v_o.estado = 'elegida' then
    update chambea.solicitudes set estado = 'abierta', oferta_elegida_id = null, actualizado = now()
     where id = v_s.id;
  end if;
  perform chambea_private.notificar_persona(v_s.persona_id, 'oferta_retirada', 'Retiraron una respuesta',
    chambea_private.nombre_corto(v_p) || ' ya no puede con tu solicitud.', '/?solicitud=' || v_s.id);
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.marcar_leidas(p_ids bigint[] DEFAULT NULL::bigint[])
 RETURNS void
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
  update chambea.notificaciones set leida = true
   where perfil_id = (select auth.uid()) and not leida and (p_ids is null or id = any(p_ids));
$function$
;

CREATE OR REPLACE FUNCTION chambea.importar_turnos(p_seccion text, p_desde date, p_hasta date, p_archivo text, p_filas jsonb, p_conservar_cambios boolean DEFAULT true)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not chambea_private.es_admin() then raise exception 'Solo la administración puede cargar horarios.'; end if;
  return chambea_private.actualizar_hoja(p_seccion, p_desde, p_hasta, p_filas, coalesce(p_archivo, 'Excel'), (select auth.uid()), true);
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.notificar_admins(p_tipo text, p_titulo text, p_cuerpo text, p_url text)
 RETURNS void
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
  insert into chambea.notificaciones (perfil_id, tipo, titulo, cuerpo, url)
  select id, p_tipo, p_titulo, p_cuerpo, p_url
    from chambea.perfiles where rol in ('superadmin', 'admin') and activo and aprobado;
$function$
;

CREATE OR REPLACE FUNCTION chambea.login_ok()
 RETURNS void
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
  delete from chambea_private.intentos_login
   where usuario = (select usuario from chambea.perfiles where id = (select auth.uid()));
$function$
;

CREATE OR REPLACE FUNCTION chambea.personas_sin_cuenta()
 RETURNS TABLE(id bigint, nombre text)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not chambea_private.es_admin() then raise exception 'Solo la administración.'; end if;
  return query
  select pe.id, pe.nombre from chambea.personas pe
   where pe.activo and not exists (select 1 from chambea.perfiles p where p.persona_id = pe.id)
   order by pe.nombre;
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.login_fallo(p_usuario text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_u text := lower(trim(p_usuario)); v_f chambea_private.intentos_login; v_nombre text;
begin
  select nombre into v_nombre from chambea.perfiles where usuario = v_u;
  if not found then return jsonb_build_object('restantes', null, 'bloqueado_seg', 0); end if;

  insert into chambea_private.intentos_login as i (usuario, fallos, actualizado) values (v_u, 1, now())
  on conflict (usuario) do update set
    fallos = case when i.actualizado < now() - interval '15 minutes'
                    or (i.bloqueado_hasta is not null and i.bloqueado_hasta <= now())
                  then 1 else i.fallos + 1 end,
    bloqueado_hasta = case when i.bloqueado_hasta > now() then i.bloqueado_hasta end,
    actualizado = now()
  returning * into v_f;

  if v_f.bloqueado_hasta is null and v_f.fallos >= 5 then
    update chambea_private.intentos_login set bloqueado_hasta = now() + interval '15 minutes', fallos = 0
     where usuario = v_u returning * into v_f;
    perform chambea_private.notificar_admins('seguridad', '🔒 Cuenta bloqueada 15 min',
      '5 intentos fallidos de PIN en la cuenta de ' || split_part(v_nombre, ' ', 1) || ' (@' || v_u || ').',
      '/?vista=usuarios');
  end if;

  return jsonb_build_object(
    'restantes', case when v_f.bloqueado_hasta is null then 5 - v_f.fallos end,
    'bloqueado_seg', coalesce(greatest(0, ceil(extract(epoch from (v_f.bloqueado_hasta - now()))))::integer, 0));
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.aprobar_usuario(p_perfil uuid, p_persona bigint)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_p chambea.perfiles;
begin
  if not chambea_private.es_admin() then raise exception 'Solo la administración.'; end if;
  select * into v_p from chambea.perfiles where id = p_perfil for update;
  if not found then raise exception 'Cuenta no encontrada.'; end if;
  if p_persona is null or not exists (select 1 from chambea.personas where id = p_persona) then
    raise exception 'Elige el nombre del horario de esta persona.';
  end if;
  if exists (select 1 from chambea.perfiles where persona_id = p_persona and id <> p_perfil) then
    raise exception 'Ese nombre del horario ya está enlazado a otra cuenta.';
  end if;
  update chambea.perfiles set persona_id = p_persona, persona_sugerida_id = null, aprobado = true, activo = true
   where id = p_perfil;
  if not v_p.aprobado then
    insert into chambea.notificaciones (perfil_id, tipo, titulo, cuerpo, url)
    values (p_perfil, 'cuenta_aprobada', '🎉 Tu cuenta fue aprobada', 'Ya puedes ver tu horario y la bolsa de cambios.', '/');
  end if;
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.cambiar_estado_usuario(p_perfil uuid, p_activo boolean)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_yo chambea.perfiles; v_d chambea.perfiles;
begin
  if not chambea_private.es_admin() then raise exception 'Solo la administración.'; end if;
  select * into v_yo from chambea.perfiles where id = (select auth.uid());
  select * into v_d from chambea.perfiles where id = p_perfil;
  if not found then raise exception 'Cuenta no encontrada.'; end if;
  if v_d.id = v_yo.id then raise exception 'No puedes desactivar tu propia cuenta.'; end if;
  if v_d.rol = 'superadmin' or (v_d.rol = 'admin' and v_yo.rol <> 'superadmin') then
    raise exception 'No tienes permiso para cambiar esta cuenta.';
  end if;
  update chambea.perfiles set activo = p_activo where id = p_perfil;
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.asignar_rol(p_perfil uuid, p_rol text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not exists (select 1 from chambea.perfiles where id = (select auth.uid()) and rol = 'superadmin' and activo) then
    raise exception 'Solo el superadministrador puede cambiar roles.';
  end if;
  if p_rol not in ('admin', 'usuario') then raise exception 'Rol no válido.'; end if;
  update chambea.perfiles set rol = p_rol where id = p_perfil and rol <> 'superadmin';
  if not found then raise exception 'No se puede cambiar el rol de esa cuenta.'; end if;
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.reclamar_nombre(p_nombre text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_yo chambea.perfiles; v_p bigint; v_persona text;
begin
  select * into v_yo from chambea.perfiles where id = (select auth.uid()) for update;
  if not found or not v_yo.activo then raise exception 'Tu cuenta no está activa.'; end if;
  if v_yo.persona_id is not null then return jsonb_build_object('ok', true); end if;
  if v_yo.intentos_nombre >= 5 then
    raise exception 'Ya intentaste varias veces. Pide a la administración que enlace tu cuenta.';
  end if;
  if coalesce(cardinality(regexp_split_to_array(trim(p_nombre), '\s+')), 0) < 2 then
    raise exception 'Escribe tu nombre completo, como aparece en el horario.';
  end if;

  update chambea.perfiles set intentos_nombre = intentos_nombre + 1 where id = v_yo.id;
  v_p := chambea_private.persona_de_nombre(p_nombre);
  if v_p is null then
    return jsonb_build_object('ok', false, 'motivo', 'no_encontrado', 'restantes', 4 - v_yo.intentos_nombre);
  end if;
  if exists (select 1 from chambea.perfiles where persona_id = v_p) then
    return jsonb_build_object('ok', false, 'motivo', 'ya_tiene_cuenta');
  end if;

  update chambea.perfiles set persona_id = v_p, aprobado = true, nombre = trim(p_nombre) where id = v_yo.id;
  select nombre into v_persona from chambea.personas where id = v_p;
  perform chambea_private.notificar_admins('cuenta_nueva', '👤 Cuenta enlazada',
    trim(p_nombre) || ' (@' || v_yo.usuario || ') quedó enlazado a ' || v_persona || '.', '/?vista=usuarios');
  return jsonb_build_object('ok', true, 'persona', v_persona);
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.avisos_graves(p_avisos jsonb, p_seccion text)
 RETURNS boolean
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
  select jsonb_array_length(coalesce(p_avisos, '[]'::jsonb)) > 0;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.telefono_de(p_persona bigint)
 RETURNS text
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select telefono from chambea.perfiles where persona_id = p_persona and activo and aprobado limit 1;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.json_turno(p_id bigint)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select jsonb_build_object('id', t.id, 'seccion', t.seccion, 'fecha', t.fecha, 'inicio', t.inicio, 'fin', t.fin,
           'etiqueta', t.etiqueta, 'funcion', t.funcion, 'es_cambio', t.es_cambio, 'persona_id', t.persona_id)
    from chambea.turnos t where t.id = p_id;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.avisos(p_persona bigint, p_inicio timestamp with time zone, p_fin timestamp with time zone, p_seccion text, p_excluir bigint[] DEFAULT '{}'::bigint[])
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_gap_p interval; v_gap_sp interval; v_res jsonb;
begin
  select make_interval(hours => min_descanso_planilla_h), make_interval(mins => min_descanso_min)
    into v_gap_p, v_gap_sp from chambea.ajustes where id = 1;

  select coalesce(jsonb_agg(jsonb_build_object('tipo', c.tipo, 'turno_id', c.id, 'seccion', c.seccion,
                                               'fecha', c.fecha, 'etiqueta', c.etiqueta) order by c.inicio), '[]'::jsonb)
    into v_res
    from (select t.*, chambea_private.choque_par(t.inicio, t.fin, t.seccion, p_inicio, p_fin, p_seccion, v_gap_p, v_gap_sp) as tipo
            from chambea.turnos t
           where t.persona_id = p_persona and not (t.id = any(p_excluir)) and not t.anulado
             and t.inicio < p_fin + interval '36 hours' and t.fin > p_inicio - interval '36 hours') c
   where c.tipo is not null;

  return v_res || coalesce((
    select jsonb_agg(x) from jsonb_array_elements(chambea_private.choques(p_persona, p_inicio, p_fin, p_excluir)) x
     where x ->> 'tipo' = 'jornada_larga'), '[]'::jsonb);
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.guardar_ajustes(p_max_horas integer, p_min_descanso_planilla_h integer)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not chambea_private.es_admin() then raise exception 'Solo la administración.'; end if;
  update chambea.ajustes set max_horas_continuas = p_max_horas, min_descanso_planilla_h = p_min_descanso_planilla_h,
         actualizado = now() where id = 1;
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.bolsa(p_seccion text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_p bigint := chambea_private.exigir_persona(); v_lee boolean := not chambea_private.en_permutas(v_p);
begin
  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'id', s.id, 'tipo', s.tipo, 'seccion', s.seccion, 'funcion', s.funcion, 'fechas', s.fechas, 'nota', s.nota,
      'creado', s.creado, 'mia', s.persona_id = v_p,
      'autor', chambea_private.nombre_corto(s.persona_id), 'autor_completo', pe.nombre, 'autor_tel', chambea_private.telefono_de(s.persona_id),
      'turno', chambea_private.json_turno(s.turno_id),
      'respuestas', (select count(*) from chambea.ofertas o where o.solicitud_id = s.id and o.estado in ('pendiente', 'elegida')),
      'mi_respuesta', (select o.estado from chambea.ofertas o where o.solicitud_id = s.id and o.persona_id = v_p
                        order by o.creado desc limit 1),
      'viabilidad', case when s.persona_id = v_p then null
                         when v_lee then jsonb_build_object('estado', 'no', 'motivo', 'Gerencia médica: solo lectura')
                         else chambea_private.viabilidad(v_p, s.id) end)
      order by coalesce((select t.inicio from chambea.turnos t where t.id = s.turno_id), s.fechas[1]::timestamptz))
      from chambea.solicitudes s join chambea.personas pe on pe.id = s.persona_id
     where s.seccion = p_seccion and s.estado = 'abierta' and s.destino_persona_id is null
       and (s.turno_id is null or exists (select 1 from chambea.turnos t where t.id = s.turno_id and t.inicio > now()))
       and (s.persona_id = v_p or v_lee or chambea_private.puede_tomar(v_p, s.seccion, s.funcion))), '[]'::jsonb);
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.detalle_solicitud(p_id bigint)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_p bigint := chambea_private.exigir_persona(); v_s chambea.solicitudes; v_rel boolean;
begin
  select * into v_s from chambea.solicitudes where id = p_id;
  if not found then raise exception 'Esa solicitud no existe.'; end if;
  v_rel := v_s.persona_id = v_p or v_s.destino_persona_id = v_p
        or exists (select 1 from chambea.ofertas o where o.solicitud_id = p_id and o.persona_id = v_p);
  if not v_rel and (v_s.destino_persona_id is not null or not chambea_private.puede_tomar(v_p, v_s.seccion, v_s.funcion)) then
    raise exception 'No tienes acceso a esa solicitud.';
  end if;
  return jsonb_build_object(
    'id', v_s.id, 'tipo', v_s.tipo, 'seccion', v_s.seccion, 'funcion', v_s.funcion, 'fechas', v_s.fechas,
    'nota', v_s.nota, 'estado', v_s.estado, 'creado', v_s.creado, 'directa', v_s.destino_persona_id is not null,
    'mia', v_s.persona_id = v_p, 'autor', chambea_private.nombre_corto(v_s.persona_id), 'autor_tel', chambea_private.telefono_de(v_s.persona_id),
    'autor_completo', (select nombre from chambea.personas where id = v_s.persona_id),
    'turno', chambea_private.json_turno(v_s.turno_id),
    'ofertas', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', o.id, 'estado', o.estado, 'nota', o.nota, 'choques', o.choques, 'creado', o.creado,
        'mia', o.persona_id = v_p, 'persona', chambea_private.nombre_corto(o.persona_id),
        'persona_completo', pe.nombre, 'telefono', chambea_private.telefono_de(o.persona_id), 'turno', chambea_private.json_turno(o.turno_id)) order by o.creado)
        from chambea.ofertas o join chambea.personas pe on pe.id = o.persona_id
       where o.solicitud_id = p_id and (v_s.persona_id = v_p or o.persona_id = v_p)), '[]'::jsonb),
    'respuestas', (select count(*) from chambea.ofertas o where o.solicitud_id = p_id and o.estado in ('pendiente', 'elegida')));
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.mis_movimientos()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_p bigint := chambea_private.exigir_persona();
begin
  return jsonb_build_object(
    'publicadas', coalesce((select jsonb_agg(jsonb_build_object(
        'id', s.id, 'tipo', s.tipo, 'seccion', s.seccion, 'estado', s.estado, 'creado', s.creado,
        'directa', s.destino_persona_id is not null,
        'destino', chambea_private.nombre_corto(s.destino_persona_id), 'destino_tel', chambea_private.telefono_de(s.destino_persona_id), 'turno', chambea_private.json_turno(s.turno_id), 'fechas', s.fechas,
        'respuestas', (select count(*) from chambea.ofertas o where o.solicitud_id = s.id and o.estado in ('pendiente', 'elegida')))
        order by s.creado desc)
      from chambea.solicitudes s where s.persona_id = v_p and s.creado > now() - interval '60 days'), '[]'::jsonb),
    'respondidas', coalesce((select jsonb_agg(jsonb_build_object(
        'oferta_id', o.id, 'estado', o.estado, 'solicitud_id', s.id, 'tipo', s.tipo, 'seccion', s.seccion,
        'directa', s.destino_persona_id is not null, 'solicitud_estado', s.estado,
        'autor', chambea_private.nombre_corto(s.persona_id), 'autor_tel', chambea_private.telefono_de(s.persona_id), 'turno', chambea_private.json_turno(s.turno_id),
        'mi_turno', chambea_private.json_turno(o.turno_id), 'creado', o.creado) order by o.creado desc)
      from chambea.ofertas o join chambea.solicitudes s on s.id = o.solicitud_id
     where o.persona_id = v_p and o.creado > now() - interval '60 days'), '[]'::jsonb),
    'cambios', coalesce((select jsonb_agg(jsonb_build_object(
        'id', c.id, 'creado', c.creado, 'recibi', c.a_persona_id = v_p, 'oferta_id', c.oferta_id,
        'se_puede_deshacer', exists (select 1 from chambea.turnos t where t.id = c.turno_id and t.persona_id = c.a_persona_id and t.inicio > now()),
        'con', chambea_private.nombre_corto(case when c.a_persona_id = v_p then c.de_persona_id else c.a_persona_id end),
        'turno', chambea_private.json_turno(c.turno_id)) order by c.creado desc)
      from chambea.cambios c where (c.a_persona_id = v_p or c.de_persona_id = v_p) and not c.revertido), '[]'::jsonb));
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.vencer()
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_n integer; v_hoy date := (now() at time zone 'America/El_Salvador')::date;
begin
  with v as (
    update chambea.solicitudes s set estado = 'vencida', actualizado = now()
     where s.estado in ('abierta', 'por_confirmar')
       and ((s.turno_id is not null and exists (select 1 from chambea.turnos t where t.id = s.turno_id and t.inicio <= now()))
         or (s.turno_id is null and s.tipo = 'busco' and not exists (select 1 from unnest(s.fechas) f where f >= v_hoy)))
    returning s.id)
  update chambea.ofertas o set estado = 'rechazada', actualizado = now()
    from v where o.solicitud_id = v.id and o.estado in ('pendiente', 'elegida');
  get diagnostics v_n = row_count;
  return v_n;
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.adjuntar_archivo(p_importaciones bigint[], p_path text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not chambea_private.es_admin() then raise exception 'Solo la administración.'; end if;
  update chambea.importaciones set archivo_path = p_path where id = any(p_importaciones);
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.notif_config()
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select jsonb_build_object('vapid_public', vapid_public, 'vapid_private', vapid_private, 'notif_token', token)
    from chambea_private.config_push where id = 1;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.enviar_push()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not exists (select 1 from chambea.push_suscripciones where perfil_id = new.perfil_id) then return null; end if;
  perform chambea_private.mandar_push(new.id);
  return null;
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.pendientes()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_p bigint := chambea_private.exigir_persona();
begin
  return coalesce((select jsonb_agg(x order by x->>'creado') from (
    select jsonb_build_object('tipo', 'confirmar', 'solicitud_id', s.id, 'tipo_solicitud', s.tipo,
             'seccion', s.seccion, 'directa', s.destino_persona_id is not null,
             'de', chambea_private.nombre_corto(s.persona_id), 'turno', chambea_private.json_turno(s.turno_id),
             'mi_turno', chambea_private.json_turno(o.turno_id), 'creado', o.actualizado) as x
      from chambea.ofertas o join chambea.solicitudes s on s.id = o.solicitud_id
     where o.persona_id = v_p and o.estado = 'elegida' and s.estado = 'por_confirmar'
    union all
    select jsonb_build_object('tipo', 'elegir', 'solicitud_id', s.id, 'tipo_solicitud', s.tipo,
             'seccion', s.seccion, 'turno', chambea_private.json_turno(s.turno_id), 'fechas', s.fechas,
             'respuestas', (select count(*) from chambea.ofertas o where o.solicitud_id = s.id and o.estado = 'pendiente'),
             'creado', s.actualizado)
      from chambea.solicitudes s
     where s.persona_id = v_p and s.estado = 'abierta'
       and exists (select 1 from chambea.ofertas o where o.solicitud_id = s.id and o.estado = 'pendiente')
  ) q), '[]'::jsonb);
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.corregir_turno(p_turno_id bigint, p_inicio text, p_fin text, p_comida text DEFAULT NULL::text, p_descanso text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_t chambea.turnos; v_ini timestamptz; v_fin timestamptz; v_fecha_fin date;
begin
  select * into v_t from chambea.turnos where id = p_turno_id for update;
  if not found then raise exception 'Ese turno no existe.'; end if;
  if not chambea_private.puede_editar_turno(v_t) then raise exception 'No puedes corregir este turno.'; end if;
  if p_inicio !~ '^\d{2}:\d{2}$' or p_fin !~ '^\d{2}:\d{2}$' then raise exception 'Hora no válida.'; end if;
  if exists (select 1 from chambea.solicitudes where turno_id = p_turno_id and estado in ('abierta', 'por_confirmar'))
     or exists (select 1 from chambea.ofertas where turno_id = p_turno_id and estado in ('pendiente', 'elegida')) then
    raise exception 'Este turno está en una permuta abierta. Cancélala primero.';
  end if;
  v_fecha_fin := case when p_fin <= p_inicio then v_t.fecha + 1 else v_t.fecha end;
  v_ini := (v_t.fecha::text || ' ' || p_inicio || ':00-06')::timestamptz;
  v_fin := (v_fecha_fin::text || ' ' || p_fin || ':00-06')::timestamptz;
  if exists (select 1 from chambea.turnos where persona_id = v_t.persona_id and seccion = v_t.seccion
              and inicio = v_ini and id <> v_t.id) then
    raise exception 'Ya tienes ese turno registrado ese día.';
  end if;
  update chambea.turnos set inicio = v_ini, fin = v_fin, etiqueta = p_inicio || '–' || p_fin,
         comida = nullif(p_comida, ''), descanso = nullif(p_descanso, ''),
         marcaje_avisado = v_ini <= now(), corregido_por = (select auth.uid()), corregido = now()
   where id = p_turno_id;
  if not chambea_private.es_admin() then
    perform chambea_private.notificar_admins('turno_corregido', 'Turno corregido',
      chambea_private.nombre_corto(v_t.persona_id) || ' corrigió su turno del ' || to_char(v_t.fecha, 'DD/MM') || ': '
        || v_t.etiqueta || ' → ' || p_inicio || '–' || p_fin || '.', '/?vista=admin');
  end if;
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.guardar_ajustes_generales(p jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not chambea_private.es_admin() then raise exception 'Solo la administración.'; end if;
  update chambea.ajustes set
    max_horas_continuas = coalesce((p ->> 'max_horas_continuas')::integer, max_horas_continuas),
    min_descanso_planilla_h = coalesce((p ->> 'min_descanso_planilla_h')::integer, min_descanso_planilla_h),
    registro_abierto = coalesce((p ->> 'registro_abierto')::boolean, registro_abierto),
    geovictoria_activo = coalesce((p ->> 'geovictoria_activo')::boolean, geovictoria_activo),
    edicion_turnos = coalesce(p ->> 'edicion_turnos', edicion_turnos),
    recordar_carga_dias = coalesce((p ->> 'recordar_carga_dias')::integer, recordar_carga_dias),
    anuncio = case when p ? 'anuncio' then nullif(trim(p ->> 'anuncio'), '') else anuncio end,
    anuncio_hasta = case when p ? 'anuncio_hasta' then (nullif(p ->> 'anuncio_hasta', ''))::date else anuncio_hasta end,
    logo = coalesce(p ->> 'logo', logo),
    actualizado = now()
   where id = 1;
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.guardar_preferencias(p jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  update chambea.perfiles set
    recordar_marcaje = coalesce((p ->> 'recordar_marcaje')::boolean, recordar_marcaje),
    recordar_salida = coalesce((p ->> 'recordar_salida')::boolean, recordar_salida),
    salida_min = coalesce((p ->> 'salida_min')::integer, salida_min),
    marcaje_min = coalesce((p ->> 'marcaje_min')::integer, marcaje_min),
    avisar_bolsa = coalesce((p ->> 'avisar_bolsa')::boolean, avisar_bolsa),
    avisar_pausas = coalesce((p ->> 'avisar_pausas')::boolean, avisar_pausas),
    referencias_aviso = coalesce((p ->> 'referencias_aviso')::boolean, referencias_aviso),
    referencias_hora = coalesce((p ->> 'referencias_hora')::time, referencias_hora)
   where id = (select auth.uid());
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.panel_admin()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_mes date := date_trunc('month', now() at time zone 'America/El_Salvador')::date;
begin
  if not chambea_private.es_admin() then raise exception 'Solo la administración.'; end if;
  return jsonb_build_object(
    'personas', (select count(*) from chambea.personas where activo),
    'con_cuenta', (select count(*) from chambea.personas pe where pe.activo
                     and exists (select 1 from chambea.perfiles p where p.persona_id = pe.id and p.activo)),
    'cuentas', (select count(*) from chambea.perfiles where activo),
    'sin_enlazar', (select count(*) from chambea.perfiles where activo and persona_id is null and rol = 'usuario'),
    'abiertas', (select count(*) from chambea.solicitudes where estado in ('abierta', 'por_confirmar')),
    'cambios_mes', (select count(*) from chambea.cambios where not revertido
                      and (creado at time zone 'America/El_Salvador')::date >= v_mes),
    'cambios_mes_planilla', (select count(*) from chambea.cambios c join chambea.turnos t on t.id = c.turno_id
                      where not c.revertido and t.seccion = 'planilla'
                        and (c.creado at time zone 'America/El_Salvador')::date >= v_mes),
    'hasta_planilla', (select max(fecha) from chambea.turnos where seccion = 'planilla'),
    'hasta_sp', (select max(fecha) from chambea.turnos where seccion = 'sp'),
    'ultima_carga', (select max(creado) from chambea.importaciones),
    'recordar_carga_dias', (select recordar_carga_dias from chambea.ajustes where id = 1));
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.nuevo_usuario()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_nombre text; v_usuario text; v_p bigint; v_tel text;
        v_abierto boolean := coalesce((select registro_abierto from chambea.ajustes where id = 1), true);
begin
  -- Proyecto compartido: solo las cuentas de Chambea crean perfil aquí
  if lower(split_part(coalesce(new.email, ''), '@', 2)) <> 'chambea.internal' then
    return new;
  end if;
  v_nombre := coalesce(nullif(trim(new.raw_user_meta_data ->> 'nombre'), ''), split_part(new.email, '@', 1));
  v_usuario := lower(trim(coalesce(new.raw_user_meta_data ->> 'usuario', split_part(new.email, '@', 1))));
  v_tel := regexp_replace(coalesce(new.raw_user_meta_data ->> 'telefono', ''), '\D', '', 'g');
  if v_tel ~ '^503[0-9]{8}$' then v_tel := substr(v_tel, 4); end if;
  if v_tel !~ '^[0-9]{8}$' then v_tel := null; end if;
  v_p := chambea_private.persona_de_nombre(v_nombre);
  if v_p is not null and exists (select 1 from chambea.perfiles where persona_id = v_p) then v_p := null; end if;

  insert into chambea.perfiles (id, usuario, nombre, persona_id, aprobado, telefono, persona_sugerida_id)
  values (new.id, v_usuario, v_nombre, case when v_abierto then v_p end, v_p is not null and v_abierto, v_tel,
          case when not v_abierto then v_p end);

  if v_p is not null and v_abierto then
    perform chambea_private.notificar_admins('cuenta_nueva', 'Cuenta nueva',
      v_nombre || ' (@' || v_usuario || ') quedó enlazado a ' || (select nombre from chambea.personas where id = v_p) || '.', '/?vista=admin');
  elsif not v_abierto then
    perform chambea_private.notificar_admins('cuenta_nueva', 'Cuenta por aprobar',
      v_nombre || ' (@' || v_usuario || ') se registró y espera tu aprobación (registro cerrado).', '/?vista=admin');
  else
    perform chambea_private.notificar_admins('cuenta_nueva', 'Cuenta sin enlazar',
      v_nombre || ' (@' || v_usuario || ') se registró, pero no encontré su nombre en el horario.', '/?vista=admin');
  end if;
  return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.recordar_marcaje()
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not coalesce((select geovictoria_activo from chambea.ajustes where id = 1), true) then
    update chambea.turnos set marcaje_avisado = true where not marcaje_avisado and inicio <= now() + interval '30 minutes';
    return;
  end if;
  with prox as (
    select t.id, t.inicio, t.seccion, pf.id as perfil
      from chambea.turnos t
      join chambea.perfiles pf on pf.persona_id = t.persona_id and pf.activo and pf.aprobado and pf.recordar_marcaje
     where not t.marcaje_avisado and t.inicio > now() and t.inicio <= now() + make_interval(mins => pf.marcaje_min)),
  marcados as (update chambea.turnos set marcaje_avisado = true where id in (select id from prox) returning id)
  insert into chambea.notificaciones (perfil_id, tipo, titulo, cuerpo, url)
  select p.perfil, 'marcaje',
         case p.seccion when 'sp' then 'Firma la hoja de asistencia' else 'Marca tu entrada en GeoVictoria' end,
         'Tu turno de ' || case p.seccion when 'sp' then 'Servicios Profesionales' else 'planilla' end || ' empieza a las '
           || ltrim(to_char(p.inicio at time zone 'America/El_Salvador', 'HH12:MI'), '0') || ' '
           || to_char(p.inicio at time zone 'America/El_Salvador', 'AM') || '.',
         '/?vista=inicio'
    from prox p where p.id in (select id from marcados);
  update chambea.turnos set marcaje_avisado = true where not marcaje_avisado and inicio <= now();
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.puede_editar_turno(v_t turnos)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select chambea_private.es_admin()
      or (v_t.persona_id = chambea_private.mi_persona()
          and (not chambea_private.en_permutas(v_t.persona_id)
               or coalesce((select edicion_turnos from chambea.ajustes where id = 1), 'todos') = 'todos'));
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.texto_horario(p_etiqueta text)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
  select string_agg(
           regexp_replace(ltrim(to_char(('2000-01-01 ' || x)::timestamp, 'HH12:MI'), '0'), ':00$', '') || ' ' || to_char(('2000-01-01 ' || x)::timestamp, 'AM'),
           ' – ' order by n)
    from unnest(regexp_split_to_array(p_etiqueta, '[–-]')) with ordinality as u(x, n);
$function$
;

CREATE OR REPLACE FUNCTION chambea.responder_eleccion(p_oferta_id bigint, p_acepta boolean, p_confirmo_choque boolean DEFAULT false)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_p bigint := chambea_private.exigir_persona();
  v_o chambea.ofertas; v_s chambea.solicitudes;
begin
  select * into v_o from chambea.ofertas where id = p_oferta_id;
  if not found or v_o.persona_id <> v_p then raise exception 'Esa respuesta no es tuya.'; end if;
  select * into v_s from chambea.solicitudes where id = v_o.solicitud_id for update;
  select * into v_o from chambea.ofertas where id = p_oferta_id for update;
  if v_o.estado <> 'elegida' or v_s.estado <> 'por_confirmar' then
    raise exception 'Ya no hay nada que confirmar aquí.';
  end if;

  if not p_acepta then
    if v_s.destino_persona_id is not null then
      update chambea.ofertas set estado = 'rechazada', actualizado = now() where id = p_oferta_id;
      update chambea.solicitudes set estado = 'cancelada', actualizado = now() where id = v_s.id;
      perform chambea_private.notificar_persona(v_s.persona_id, 'propuesta_rechazada', 'Propuesta rechazada',
        chambea_private.nombre_corto(v_p) || ' no aceptó tu propuesta de cambio.', '/?solicitud=' || v_s.id);
    else
      update chambea.ofertas set estado = 'retirada', actualizado = now() where id = p_oferta_id;
      update chambea.solicitudes set estado = 'abierta', oferta_elegida_id = null, actualizado = now()
       where id = v_s.id;
      perform chambea_private.notificar_persona(v_s.persona_id, 'eleccion_declinada', 'No se concretó',
        chambea_private.nombre_corto(v_p) || ' ya no puede. Tu solicitud volvió a estar abierta.', '/?solicitud=' || v_s.id);
    end if;
    return jsonb_build_object('ok', true, 'aplicado', false);
  end if;

  perform chambea_private.reglas_acuerdo(p_oferta_id);
  perform chambea_private.aplicar_acuerdo(p_oferta_id);
  return jsonb_build_object('ok', true, 'aplicado', true);
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.elegir_oferta(p_oferta_id bigint, p_confirmo_choque boolean DEFAULT false)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_p bigint := chambea_private.exigir_persona();
  v_o chambea.ofertas; v_s chambea.solicitudes; v_b chambea.turnos;
begin
  select * into v_o from chambea.ofertas where id = p_oferta_id;
  if not found then raise exception 'Esa respuesta ya no existe.'; end if;
  select * into v_s from chambea.solicitudes where id = v_o.solicitud_id for update;
  select * into v_o from chambea.ofertas where id = p_oferta_id for update;
  if v_s.persona_id <> v_p then raise exception 'Esa solicitud no es tuya.'; end if;
  if v_s.estado <> 'abierta' then raise exception 'Ya elegiste a alguien o la solicitud está cerrada.'; end if;
  if v_o.estado <> 'pendiente' then raise exception 'Esa respuesta ya no está disponible.'; end if;

  if v_s.tipo in ('permuta', 'busco') then
    select * into v_b from chambea.turnos where id = v_o.turno_id;
    if not found or v_b.inicio <= now() or v_b.persona_id <> v_o.persona_id then
      raise exception 'El turno ofrecido ya no está disponible.';
    end if;
  end if;
  perform chambea_private.reglas_acuerdo(p_oferta_id);

  update chambea.ofertas set estado = 'elegida', actualizado = now() where id = p_oferta_id;
  update chambea.solicitudes set estado = 'por_confirmar', oferta_elegida_id = p_oferta_id, actualizado = now()
   where id = v_s.id;

  perform chambea_private.notificar_persona(v_o.persona_id, 'te_eligieron', 'Te eligieron',
    chambea_private.nombre_corto(v_p) || ' aceptó tu respuesta. Confirma para aplicar el cambio.',
    '/?solicitud=' || v_s.id);
  return jsonb_build_object('ok', true, 'choques', '[]'::jsonb);
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.exigir_reglas(p_avisos jsonb, p_quien text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 STABLE
 SET search_path TO ''
AS $function$
declare v_a jsonb := p_avisos -> 0; v_sujeto text := coalesce(p_quien || ' quedaría', 'Te quedaría');
  v_cuando text;
begin
  if v_a is null then return; end if;
  v_cuando := to_char((v_a ->> 'fecha')::date, 'DD/MM') || ', ' || chambea_private.texto_horario(v_a ->> 'etiqueta');
  raise exception '%', case v_a ->> 'tipo'
    when 'cruce' then coalesce(p_quien || ': choca', 'Choca') || ' con un turno del ' || v_cuando || '.'
    when 'postnoche' then v_sujeto || ' un turno de día después de una noche (' || v_cuando
      || '). Después de una noche no se trabaja ese mismo día.'
    when 'pegado' then v_sujeto || ' con dos turnos de planilla muy juntos (' || v_cuando
      || '). En planilla: un turno por día y 12 h de descanso.'
    when 'jornada_larga' then coalesce(p_quien || ' tendría', 'Tendrías') || ' '
      || round((v_a ->> 'horas')::numeric) || ' horas de trabajo seguidas. El máximo es 24 h.'
    else v_sujeto || ' con dos turnos de 12 h de Servicios Profesionales seguidos (' || v_cuando || ').'
  end;
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.avisar_inicio_turno()
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  with por_avisar as (
    update chambea.turnos set inicio_avisado = true
     where not inicio_avisado and inicio <= now()
    returning id, persona_id, seccion, inicio, etiqueta, comida, descanso)
  insert into chambea.notificaciones (perfil_id, tipo, titulo, cuerpo, url)
  select pf.id, 'inicio_turno',
         'Empezó tu turno · ' || chambea_private.texto_horario(t.etiqueta),
         concat_ws(' · ',
           case when t.comida is not null then
             case when split_part(t.comida, ':', 1)::int >= 17 or split_part(t.comida, ':', 1)::int < 5
                  then 'Cena ' else 'Almuerzo ' end || chambea_private.texto_horario(t.comida) end,
           case when t.descanso is not null then 'Descanso ' || chambea_private.texto_horario(t.descanso) end),
         '/?vista=inicio'
    from por_avisar t
    join chambea.perfiles pf on pf.persona_id = t.persona_id and pf.activo and pf.aprobado and pf.avisar_pausas
   where t.inicio > now() - interval '15 minutes'
     and (t.comida is not null or t.descanso is not null);
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.actualizar_hoja(p_seccion text, p_desde date, p_hasta date, p_filas jsonb, p_origen text, p_por uuid DEFAULT NULL::uuid, p_incluir_pasado boolean DEFAULT true)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_desde_cambios date := case when p_incluir_pasado then p_desde
                               else greatest(p_desde, (now() at time zone 'America/El_Salvador')::date - 1) end;
  v_imp bigint; v_x record; v_cancel integer := 0; v_altas integer := 0; v_bajas integer := 0;
  v_pausas integer := 0; v_iguales integer := 0; v_avisados integer := 0; v_nuevas text[]; v_existentes integer;
begin
  if p_seccion not in ('planilla', 'sp') then raise exception 'Sección no válida.'; end if;
  drop table if exists _f, _par, _bajas, _altas, _pausas;

  create temp table _f on commit drop as
  select trim(regexp_replace(f ->> 'nombre', '\s+', ' ', 'g')) as nombre,
         (f ->> 'fecha')::date as fecha, (f ->> 'inicio')::timestamptz as inicio, (f ->> 'fin')::timestamptz as fin,
         f ->> 'funcion' as funcion, f ->> 'etiqueta' as etiqueta,
         nullif(f ->> 'comida', '') as comida, nullif(f ->> 'descanso', '') as descanso, nullif(f ->> 'observacion', '') as observacion,
         coalesce((f ->> 'supervisor')::boolean, false) as supervisor,
         chambea_private.persona_de_nombre(f ->> 'nombre') as persona_id
    from jsonb_array_elements(p_filas) f
   where (f ->> 'fecha')::date between p_desde and p_hasta;

  with nuevas as (
    insert into chambea.personas (nombre, nombre_norm)
    select distinct on (chambea_private.norm(nombre)) nombre, chambea_private.norm(nombre) from _f where persona_id is null
    on conflict (nombre_norm) do nothing returning nombre)
  select coalesce(array_agg(nombre), '{}') into v_nuevas from nuevas;
  update _f set persona_id = chambea_private.persona_de_nombre(nombre) where persona_id is null;
  delete from _f where persona_id is null;

  select count(*) into v_existentes from chambea.turnos
   where seccion = p_seccion and fecha between v_desde_cambios and p_hasta and not es_cambio and not manual;
  if v_existentes > 20 and (select count(*) from _f where fecha >= v_desde_cambios) < v_existentes * 0.5 then
    raise exception 'La hoja de % parece incompleta (% turnos contra % cargados). No se aplicó nada.',
      p_seccion, (select count(*) from _f where fecha >= v_desde_cambios), v_existentes;
  end if;

  update chambea.personas p set es_supervisor = true
   where p_seccion = 'planilla' and not p.es_supervisor and exists (select 1 from _f where _f.persona_id = p.id and _f.supervisor);
  update chambea.personas p set referencias_planilla = true
   where p_seccion = 'planilla' and not p.referencias_planilla and exists (select 1 from _f where _f.persona_id = p.id and _f.funcion = 'referencias');
  update chambea.personas p set referencias_sp = true
   where p_seccion = 'sp' and not p.referencias_sp and exists (select 1 from _f where _f.persona_id = p.id and _f.funcion = 'referencias');

  create temp table _par on commit drop as
  select distinct on (f.persona_id, f.inicio) f.*, t.id as turno_id, t.persona_id as titular,
         t.comida as comida_antes, t.descanso as descanso_antes, t.funcion as funcion_antes, t.observacion as obs_antes
    from _f f join chambea.turnos t
      on t.seccion = p_seccion and t.inicio = f.inicio and t.fin = f.fin
     and f.persona_id in (t.persona_id, t.persona_original_id)
   order by f.persona_id, f.inicio, t.es_cambio;

  select count(*) into v_iguales from _par
   where coalesce(comida, '') = coalesce(comida_antes, '') and coalesce(descanso, '') = coalesce(descanso_antes, '');

  update chambea.turnos t set observacion = p.observacion from _par p
   where t.id = p.turno_id and coalesce(p.observacion, '') <> coalesce(p.obs_antes, '');

  create temp table _pausas (persona_id bigint, fecha date, inicio timestamptz, comida text, descanso text) on commit drop;
  with upd as (
    update chambea.turnos t set comida = p.comida, descanso = p.descanso,
           funcion = case when t.es_cambio then t.funcion else p.funcion end
      from _par p
     where t.id = p.turno_id
       and (coalesce(p.comida, '') <> coalesce(p.comida_antes, '') or coalesce(p.descanso, '') <> coalesce(p.descanso_antes, ''))
    returning t.persona_id, t.fecha, t.inicio, t.comida, t.descanso)
  insert into _pausas select * from upd;
  select count(*) into v_pausas from _pausas;
  for v_x in
    select persona_id, count(*) as n, min(fecha) as primera,
           string_agg(to_char(fecha, 'DD/MM'), ', ' order by fecha) as fechas,
           (array_agg(comida order by fecha))[1] as comida, (array_agg(descanso order by fecha))[1] as descanso
      from _pausas where inicio > now()
       and not exists (select 1 from chambea.turnos x where x.persona_id = _pausas.persona_id and x.inicio = _pausas.inicio and x.anulado)
     group by persona_id
  loop
    perform chambea_private.notificar_persona(v_x.persona_id, 'pausas_cambiadas',
      case when v_x.n = 1 then 'Cambió tu almuerzo/cena o descanso del ' || to_char(v_x.primera, 'DD/MM')
           else 'Cambiaron tus pausas en ' || v_x.n || ' turnos' end,
      case when v_x.n = 1 then concat_ws(' · ',
             case when v_x.comida is not null then
               case when split_part(v_x.comida, ':', 1)::int >= 17 or split_part(v_x.comida, ':', 1)::int < 5
                    then 'Cena ' else 'Almuerzo ' end || chambea_private.texto_horario(v_x.comida) end,
             case when v_x.descanso is not null then 'Descanso ' || chambea_private.texto_horario(v_x.descanso) end)
           else 'Fechas: ' || v_x.fechas || '. Revísalas en tu horario.' end,
      '/?vista=horario');
  end loop;

  create temp table _bajas on commit drop as
  select t.id, t.persona_id, t.fecha, t.etiqueta from chambea.turnos t
   where t.seccion = p_seccion and t.fecha between v_desde_cambios and p_hasta and not t.es_cambio and not t.manual
     and not exists (select 1 from _par where _par.turno_id = t.id);

  for v_x in update chambea.solicitudes set estado = 'cancelada', actualizado = now()
              where turno_id in (select id from _bajas) and estado in ('abierta', 'por_confirmar')
              returning id, persona_id
  loop
    v_cancel := v_cancel + 1;
    update chambea.ofertas set estado = 'rechazada', actualizado = now()
     where solicitud_id = v_x.id and estado in ('pendiente', 'elegida');
    perform chambea_private.notificar_persona(v_x.persona_id, 'solicitud_cancelada', 'Horario actualizado',
      'Tu turno cambió en la hoja oficial y tu solicitud se canceló.', '/?solicitud=' || v_x.id);
  end loop;
  for v_x in update chambea.ofertas set estado = 'retirada', actualizado = now()
              where turno_id in (select id from _bajas) and estado in ('pendiente', 'elegida')
              returning solicitud_id
  loop
    update chambea.solicitudes set estado = 'abierta', oferta_elegida_id = null, actualizado = now()
     where id = v_x.solicitud_id and estado = 'por_confirmar';
  end loop;
  delete from chambea.turnos where id in (select id from _bajas);
  get diagnostics v_bajas = row_count;

  create temp table _altas on commit drop as
  select f.* from _f f
   where f.fecha >= v_desde_cambios
     and not exists (select 1 from _par where _par.persona_id = f.persona_id and _par.inicio = f.inicio);

  if v_bajas + (select count(*) from _altas) + v_pausas > 0 then
    insert into chambea.importaciones (seccion, desde, hasta, archivo, subido_por)
    values (p_seccion, p_desde, p_hasta, p_origen, p_por) returning id into v_imp;
  end if;

  insert into chambea.turnos (persona_id, seccion, fecha, inicio, fin, funcion, etiqueta, comida, descanso,
                             importacion_id, marcaje_avisado, inicio_avisado, observacion)
  select persona_id, p_seccion, fecha, inicio, fin, funcion, etiqueta, comida, descanso, v_imp, inicio <= now(), inicio <= now(), observacion
    from _altas
  on conflict (persona_id, seccion, inicio) do nothing;
  get diagnostics v_altas = row_count;

  for v_x in
    select persona_id, string_agg(distinct to_char(fecha, 'DD/MM'), ', ') as fechas from (
      select persona_id, fecha from _bajas where fecha >= (now() at time zone 'America/El_Salvador')::date
      union all
      select persona_id, fecha from _altas where inicio > now() and (observacion is null or observacion ~* 'recibid')) c
    group by persona_id
  loop
    v_avisados := v_avisados + 1;
    perform chambea_private.notificar_persona(v_x.persona_id, 'horario_cambiado',
      'Tu horario de ' || case p_seccion when 'sp' then 'Servicios Profesionales' else 'planilla' end || ' cambió',
      'Revisa: ' || v_x.fechas || '.', '/?vista=horario');
  end loop;

  if v_imp is not null then
    update chambea.importaciones set resumen = jsonb_build_object(
      'origen', p_origen, 'filas', (select count(*) from _f), 'insertados', v_altas, 'reemplazados', v_bajas,
      'pausas', v_pausas, 'omitidos', v_iguales, 'personas_nuevas', to_jsonb(v_nuevas),
      'enlazados_por_parecido', '[]'::jsonb, 'solicitudes_canceladas', v_cancel, 'personas_avisadas', v_avisados)
     where id = v_imp;
  end if;

  return jsonb_build_object('seccion', p_seccion, 'desde', p_desde, 'hasta', p_hasta, 'importacion_id', v_imp,
    'insertados', v_altas, 'reemplazados', v_bajas, 'pausas', v_pausas, 'omitidos', v_iguales,
    'personas_nuevas', to_jsonb(v_nuevas), 'enlazados_por_parecido', '[]'::jsonb,
    'solicitudes_canceladas', v_cancel, 'personas_avisadas', v_avisados);
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.fechas_invalidas(p_persona bigint, p_turno bigint, p_fechas date[])
 RETURNS text
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_t chambea.turnos; v_f date; v_av jsonb; v_malas text[] := '{}';
begin
  select * into v_t from chambea.turnos where id = p_turno;
  foreach v_f in array coalesce(p_fechas, '{}') loop
    if v_f = v_t.fecha then v_malas := v_malas || (to_char(v_f, 'DD/MM') || ' (es el mismo día)'); continue; end if;
    v_av := chambea_private.avisos(p_persona, v_t.inicio + (v_f - v_t.fecha) * interval '1 day',
                           v_t.fin + (v_f - v_t.fecha) * interval '1 day', v_t.seccion, array[v_t.id]);
    if jsonb_array_length(v_av) > 0 then
      v_malas := v_malas || (to_char(v_f, 'DD/MM') || ' (' || lower(chambea_private.texto_aviso(v_av -> 0)) || ')');
    end if;
  end loop;
  return nullif(array_to_string(v_malas, ', '), '');
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.viabilidad(p_yo bigint, p_solicitud bigint)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_s chambea.solicitudes; v_a chambea.turnos; v_op jsonb; v_av jsonb; v_hay_horario boolean; v_solo_mismo boolean;
begin
  select * into v_s from chambea.solicitudes where id = p_solicitud;
  select * into v_a from chambea.turnos where id = v_s.turno_id;
  if v_a.id is null then return jsonb_build_object('estado', 'no', 'motivo', 'El turno ya no está disponible.'); end if;

  if v_s.tipo <> 'permuta' then
    v_av := chambea_private.avisos(p_yo, v_a.inicio, v_a.fin, v_a.seccion, array[v_a.id]);
    if jsonb_array_length(v_av) = 0 then return jsonb_build_object('estado', 'sirve'); end if;
    return jsonb_build_object('estado', 'no', 'motivo', chambea_private.texto_aviso(v_av -> 0));
  end if;

  select coalesce(jsonb_agg(jsonb_build_object('id', b.id, 'fecha', b.fecha, 'etiqueta', b.etiqueta) order by b.inicio), '[]'::jsonb)
    into v_op
    from chambea.turnos b
   where b.persona_id = p_yo and b.seccion = v_a.seccion and b.funcion = v_a.funcion and b.etiqueta = v_a.etiqueta
     and b.inicio > now() and b.id <> v_a.id and b.fecha <> v_a.fecha and not b.anulado
     and (cardinality(v_s.fechas) = 0 and b.fecha <= v_a.fecha + 45 or b.fecha = any(v_s.fechas))
     and not exists (select 1 from chambea.solicitudes x where x.turno_id = b.id and x.estado in ('abierta', 'por_confirmar'))
     and jsonb_array_length(chambea_private.avisos(p_yo, v_a.inicio, v_a.fin, v_a.seccion, array[v_a.id, b.id])) = 0
     and jsonb_array_length(chambea_private.avisos(v_s.persona_id, b.inicio, b.fin, b.seccion, array[v_a.id, b.id])) = 0;

  if jsonb_array_length(v_op) > 0 then return jsonb_build_object('estado', 'permutar', 'opciones', v_op); end if;

  select exists (select 1 from chambea.turnos b where b.persona_id = p_yo and b.seccion = v_a.seccion
                   and b.funcion = v_a.funcion and b.etiqueta = v_a.etiqueta and b.inicio > now()
                   and (cardinality(v_s.fechas) = 0 or b.fecha = any(v_s.fechas))),
         exists (select 1 from chambea.turnos b where b.persona_id = p_yo and b.seccion = v_a.seccion
                   and b.funcion = v_a.funcion and b.etiqueta = v_a.etiqueta and b.inicio > now() and b.fecha = v_a.fecha)
         and not exists (select 1 from chambea.turnos b where b.persona_id = p_yo and b.seccion = v_a.seccion
                   and b.funcion = v_a.funcion and b.etiqueta = v_a.etiqueta and b.inicio > now() and b.fecha <> v_a.fecha
                   and (cardinality(v_s.fechas) = 0 or b.fecha = any(v_s.fechas)))
    into v_hay_horario, v_solo_mismo;
  return jsonb_build_object('estado', 'no', 'motivo', case
    when v_solo_mismo then 'Ya tienes ese mismo turno ese día'
    when not v_hay_horario and cardinality(v_s.fechas) > 0
      then 'No tienes turnos de ' || chambea_private.texto_horario(v_a.etiqueta) || ' en esas fechas'
    when not v_hay_horario then 'No tienes turnos de ' || chambea_private.texto_horario(v_a.etiqueta)
    else 'A alguno de los dos le quedarían turnos juntos, cruzados o después de una noche' end);
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.sincronizar_hoja(p_token text, p_secciones jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_s jsonb; v_res jsonb := '[]'::jsonb; v_r jsonb; v_cambios integer := 0;
begin
  if p_token is distinct from (select token from chambea_private.config_sync where id = 1) then
    raise exception 'Clave de sincronización no válida.';
  end if;
  for v_s in select * from jsonb_array_elements(p_secciones) loop
    begin
      v_r := chambea_private.actualizar_hoja(v_s ->> 'seccion', (v_s ->> 'desde')::date, (v_s ->> 'hasta')::date,
               v_s -> 'turnos', 'Hoja oficial (' || coalesce(v_s ->> 'hoja', '') || ')', null, false);
      v_cambios := v_cambios + (v_r ->> 'insertados')::int + (v_r ->> 'reemplazados')::int + (v_r ->> 'pausas')::int;
    exception when others then
      v_r := jsonb_build_object('seccion', v_s ->> 'seccion', 'hoja', v_s ->> 'hoja', 'error', sqlerrm);
    end;
    v_res := v_res || jsonb_build_array(v_r || jsonb_build_object('hoja', v_s ->> 'hoja'));
  end loop;
  update chambea.ajustes set sync_ultima = now(), sync_resumen = jsonb_build_object('secciones', v_res, 'cambios', v_cambios) where id = 1;
  if v_cambios > 0 then
    perform chambea_private.notificar_admins('sincronizacion', 'Horario sincronizado',
      (select string_agg(case r ->> 'seccion' when 'sp' then 'SP' else 'Planilla' end || ': '
         || (r ->> 'pausas') || ' pausas, ' || (r ->> 'insertados') || ' turnos nuevos, ' || (r ->> 'reemplazados') || ' quitados', ' · ')
         from jsonb_array_elements(v_res) r where r ? 'pausas'), '/?vista=admin');
  end if;
  return jsonb_build_object('ok', true, 'cambios', v_cambios, 'secciones', v_res);
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.tareas_hora()
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_a chambea.ajustes;
begin
  perform chambea_private.vencer();
  select * into v_a from chambea.ajustes where id = 1;
  if v_a.sync_ultima is not null and v_a.sync_ultima < now() - interval '3 hours'
     and (v_a.sync_alerta is null or v_a.sync_alerta < v_a.sync_ultima) then
    perform chambea_private.notificar_admins('sincronizacion', 'La hoja oficial no se sincroniza',
      'Han pasado más de 3 horas sin datos del puente. Revisa el proyecto en script.google.com.', '/?vista=admin');
    update chambea.ajustes set sync_alerta = now() where id = 1;
  end if;
  delete from chambea.notificaciones where leida and creado < now() - interval '60 days';
  delete from chambea.notificaciones where creado < now() - interval '120 days';
  perform chambea_private.recordar_hoja();
  perform chambea_private.tareas_extra();
  perform chambea_private.revisar_salud();
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.recordar_salida()
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  with listos as (
    select t.id, t.fin, pf.id as perfil, t.fin + make_interval(mins => pf.salida_min) as hora_aviso
      from chambea.turnos t
      join chambea.perfiles pf on pf.persona_id = t.persona_id and pf.activo and pf.aprobado and pf.recordar_salida
     where t.seccion = 'planilla' and not t.salida_avisada and t.fin <= now()),
  toca as (select * from listos where now() >= hora_aviso),
  marcados as (update chambea.turnos set salida_avisada = true where id in (select id from toca) returning id)
  insert into chambea.notificaciones (perfil_id, tipo, titulo, cuerpo, url)
  select perfil, 'salida', 'Marca tu salida en GeoVictoria',
         'Tu turno de planilla terminó a las ' || ltrim(to_char(fin at time zone 'America/El_Salvador', 'HH12:MI'), '0') || ' '
           || to_char(fin at time zone 'America/El_Salvador', 'AM') || '.',
         '/?vista=inicio'
    from toca
   where id in (select id from marcados) and now() < hora_aviso + interval '15 minutes'
     and coalesce((select geovictoria_activo from chambea.ajustes where id = 1), true);
  update chambea.turnos t set salida_avisada = true
   where not t.salida_avisada and t.fin <= now() - interval '45 minutes';
  update chambea.turnos set salida_avisada = true where seccion = 'sp' and not salida_avisada and fin <= now();
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.recordar_referencias()
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  with listos as (
    select t.id, pf.id as perfil, t.etiqueta,
           ((t.fecha + pf.referencias_hora)::timestamp at time zone 'America/El_Salvador') as hora_aviso
      from chambea.turnos t
      join chambea.perfiles pf on pf.persona_id = t.persona_id and pf.activo and pf.aprobado and pf.referencias_aviso
     where not t.referencias_avisado and t.seccion = 'planilla' and t.funcion = 'referencias'
       and extract(hour from t.inicio at time zone 'America/El_Salvador') between 5 and 11
       and t.fin - t.inicio >= interval '11 hours'
       and t.inicio <= now() + interval '2 hours'),
  toca as (
    select * from listos where now() >= hora_aviso),
  marcados as (
    update chambea.turnos set referencias_avisado = true where id in (select id from toca) returning id)
  insert into chambea.notificaciones (perfil_id, tipo, titulo, cuerpo, url)
  select perfil, 'referencias', 'Envía el reporte de referencias',
         'Turno de referencias ' || chambea_private.texto_horario(etiqueta) || '.', '/?vista=inicio'
    from toca where id in (select id from marcados) and now() < hora_aviso + interval '30 minutes';
  update chambea.turnos set referencias_avisado = true where not referencias_avisado and fin <= now();
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.es_noche(p_inicio timestamp with time zone)
 RETURNS boolean
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
  select extract(hour from (p_inicio at time zone 'America/El_Salvador')) >= 17
      or extract(hour from (p_inicio at time zone 'America/El_Salvador')) < 5;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.exigir_otro_dia(p_a bigint, p_b bigint)
 RETURNS void
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if p_a is null or p_b is null then return; end if;
  if (select fecha from chambea.turnos where id = p_a) = (select fecha from chambea.turnos where id = p_b) then
    raise exception 'Ese turno es del mismo día: con el mismo horario no hay nada que cambiar. Elige otra fecha.';
  end if;
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.tareas_minuto()
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  perform chambea_private.recordar_marcaje();
  perform chambea_private.avisar_inicio_turno();
  perform chambea_private.recordar_referencias();
  perform chambea_private.recordar_salida();
  perform chambea_private.reintentar_push();
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.reglas_acuerdo(p_oferta_id bigint)
 RETURNS void
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_o chambea.ofertas; v_s chambea.solicitudes; v_a chambea.turnos; v_b chambea.turnos;
begin
  select * into v_o from chambea.ofertas where id = p_oferta_id;
  select * into v_s from chambea.solicitudes where id = v_o.solicitud_id;
  if v_s.turno_id is not null then select * into v_a from chambea.turnos where id = v_s.turno_id; end if;
  if v_o.turno_id is not null then select * into v_b from chambea.turnos where id = v_o.turno_id; end if;

  if v_s.tipo = 'permuta' and v_a.id is not null and v_b.id is not null then
    perform chambea_private.exigir_otro_dia(v_a.id, v_b.id);
  end if;
  if v_a.id is not null and v_s.tipo <> 'busco' then
    perform chambea_private.exigir_reglas(chambea_private.avisos(v_o.persona_id, v_a.inicio, v_a.fin, v_a.seccion,
      array_remove(array[v_a.id, v_b.id], null)), chambea_private.nombre_corto(v_o.persona_id));
  end if;
  if v_b.id is not null and v_s.tipo in ('permuta', 'busco') then
    perform chambea_private.exigir_reglas(chambea_private.avisos(v_s.persona_id, v_b.inicio, v_b.fin, v_b.seccion,
      array_remove(array[v_a.id, v_b.id], null)), chambea_private.nombre_corto(v_s.persona_id));
  end if;
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.choque_par(a_ini timestamp with time zone, a_fin timestamp with time zone, a_sec text, b_ini timestamp with time zone, b_fin timestamp with time zone, b_sec text, p_gap_p interval, p_gap_sp interval)
 RETURNS text
 LANGUAGE plpgsql
 IMMUTABLE
 SET search_path TO ''
AS $function$
declare
  x_ini timestamptz; x_fin timestamptz; x_sec text; y_ini timestamptz; y_fin timestamptz; y_sec text;
  v_hueco interval; tz constant text := 'America/El_Salvador';
begin
  if a_ini < b_fin and a_fin > b_ini then return 'cruce'; end if;
  if a_ini <= b_ini then x_ini := a_ini; x_fin := a_fin; x_sec := a_sec; y_ini := b_ini; y_fin := b_fin; y_sec := b_sec;
  else x_ini := b_ini; x_fin := b_fin; x_sec := b_sec; y_ini := a_ini; y_fin := a_fin; y_sec := a_sec; end if;
  v_hueco := y_ini - x_fin;

  if (x_fin at time zone tz)::date > (x_ini at time zone tz)::date
     and (y_ini at time zone tz)::date = (x_fin at time zone tz)::date
     and extract(hour from (y_ini at time zone tz)) < 17 then
    return 'postnoche';
  end if;

  if x_sec = 'planilla' and y_sec = 'planilla' then
    if (x_ini at time zone tz)::date = (y_ini at time zone tz)::date then return 'pegado'; end if;
    if v_hueco < p_gap_p - interval '1 hour' then return 'pegado'; end if;
    return null;
  end if;

  if x_sec = 'sp' and y_sec = 'sp' and v_hueco < p_gap_sp
     and x_fin - x_ini >= interval '11 hours' and y_fin - y_ini >= interval '11 hours' then
    return 'pegado_sp';
  end if;
  return null;
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.texto_aviso(p_av jsonb)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
  select case p_av ->> 'tipo'
    when 'cruce' then 'Choca con tu turno del ' || to_char((p_av ->> 'fecha')::date, 'DD/MM')
    when 'postnoche' then 'Quedaría un turno de día después de una noche'
    when 'pegado' then 'Te quedarían dos turnos de planilla muy juntos'
    when 'jornada_larga' then 'Pasarías de 24 h de trabajo seguidas'
    else 'Te quedarían dos SP de 12 h seguidos' end;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.funcion_por_persona()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_sup boolean; v_ref boolean;
begin
  if new.seccion = 'planilla' and new.funcion in ('triaje', 'referencias', 'supervisor') then
    select es_supervisor, referencias_planilla into v_sup, v_ref from chambea.personas where id = new.persona_id;
    if v_sup then new.funcion := 'supervisor';
    elsif v_ref then new.funcion := 'referencias';
    else new.funcion := 'triaje';
    end if;
  end if;
  return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.funcion_al_cambiar_persona()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  update chambea.turnos set funcion = funcion
   where persona_id = new.id and seccion = 'planilla' and funcion in ('triaje', 'referencias', 'supervisor')
     and inicio > now();
  return null;
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.agregar_persona(p_nombre text, p_gerencia boolean DEFAULT false)
 RETURNS bigint
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_nombre text := upper(trim(regexp_replace(coalesce(p_nombre, ''), '\s+', ' ', 'g'))); v_id bigint;
begin
  if not chambea_private.es_admin() then raise exception 'Solo la administración.'; end if;
  if length(v_nombre) < 5 then raise exception 'Escribe el nombre completo.'; end if;
  insert into chambea.personas (nombre, nombre_norm, gerencia)
  values (v_nombre, chambea_private.norm(v_nombre), coalesce(p_gerencia, false))
  on conflict (nombre_norm) do nothing returning id into v_id;
  if v_id is null then raise exception 'Ya existe una persona con ese nombre.'; end if;
  return v_id;
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.en_permutas(p_persona bigint)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select coalesce((select not gerencia from chambea.personas where id = p_persona), true);
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.exigir_en_permutas(p_persona bigint, p_quien text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not chambea_private.en_permutas(p_persona) then
    raise exception '%', coalesce(p_quien || ' es de gerencia médica', 'Gerencia médica') || ' y no participa en permutas.';
  end if;
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.proponer_permuta(p_mi_turno bigint, p_su_turno bigint, p_nota text DEFAULT NULL::text, p_confirmo_choque boolean DEFAULT false)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_p bigint := chambea_private.exigir_persona(); v_a chambea.turnos; v_b chambea.turnos;
  v_sol bigint; v_of bigint;
begin
  select * into v_a from chambea.turnos where id = p_mi_turno for update;
  select * into v_b from chambea.turnos where id = p_su_turno for update;
  if v_a.id is null or v_a.persona_id <> v_p then raise exception 'Ese turno no es tuyo.'; end if;
  if v_b.id is null or v_b.persona_id = v_p then raise exception 'Elige un turno de otra persona.'; end if;
  if v_a.inicio <= now() or v_b.inicio <= now() then raise exception 'Uno de los turnos ya empezó o ya pasó.'; end if;
  if v_a.seccion <> v_b.seccion or v_a.funcion <> v_b.funcion then
    raise exception 'Los turnos no son compatibles (misma sección y función).';
  end if;
  if v_a.etiqueta <> v_b.etiqueta then
    raise exception 'Solo se permuta el mismo horario (%).', chambea_private.texto_horario(v_a.etiqueta);
  end if;
  perform chambea_private.exigir_otro_dia(v_a.id, v_b.id);
  perform chambea_private.exigir_en_permutas(v_p);
  perform chambea_private.exigir_en_permutas(v_b.persona_id, chambea_private.nombre_corto(v_b.persona_id));
  if not exists (select 1 from chambea.perfiles where persona_id = v_b.persona_id and activo and aprobado) then
    raise exception 'Esa persona todavía no tiene cuenta en Chambea.';
  end if;
  if exists (select 1 from chambea.solicitudes where turno_id = v_a.id and estado in ('abierta', 'por_confirmar')) then
    raise exception 'Tu turno ya está en otra solicitud. Cancélala primero.';
  end if;

  perform chambea_private.exigir_reglas(chambea_private.avisos(v_p, v_b.inicio, v_b.fin, v_b.seccion, array[v_a.id, v_b.id]), null);
  perform chambea_private.exigir_reglas(chambea_private.avisos(v_b.persona_id, v_a.inicio, v_a.fin, v_a.seccion, array[v_a.id, v_b.id]),
    chambea_private.nombre_corto(v_b.persona_id));

  insert into chambea.solicitudes (seccion, tipo, persona_id, creado_por, turno_id, funcion, fechas, nota, estado, destino_persona_id)
  values (v_a.seccion, 'permuta', v_p, (select auth.uid()), v_a.id, v_a.funcion, array[v_b.fecha],
          nullif(trim(p_nota), ''), 'por_confirmar', v_b.persona_id)
  returning id into v_sol;
  insert into chambea.ofertas (solicitud_id, persona_id, turno_id, estado)
  values (v_sol, v_b.persona_id, v_b.id, 'elegida') returning id into v_of;
  update chambea.solicitudes set oferta_elegida_id = v_of where id = v_sol;

  perform chambea_private.notificar_persona(v_b.persona_id, 'propuesta', 'Te proponen un cambio',
    chambea_private.nombre_corto(v_p) || ' te da su ' || chambea_private.texto_turno(v_a.id) || ' por tu ' || chambea_private.texto_turno(v_b.id) || '.',
    '/?solicitud=' || v_sol);
  return jsonb_build_object('ok', true, 'solicitud_id', v_sol);
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.agregar_turno(p_seccion text, p_fecha date, p_inicio text, p_fin text, p_comida text DEFAULT NULL::text, p_descanso text DEFAULT NULL::text, p_persona_id bigint DEFAULT NULL::bigint)
 RETURNS bigint
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_yo bigint := chambea_private.mi_persona(); v_p bigint := coalesce(p_persona_id, chambea_private.mi_persona());
  v_ini timestamptz; v_fin timestamptz; v_id bigint; v_ch record;
begin
  if v_p is null then raise exception 'Tu cuenta no está enlazada a una persona del horario.'; end if;
  if not (chambea_private.es_admin() or (v_p = v_yo and not chambea_private.en_permutas(v_yo))) then
    raise exception 'Solo gerencia médica o la administración pueden agregar turnos a mano.';
  end if;
  if p_seccion not in ('planilla', 'sp') then raise exception 'Elige Planilla o Servicios Profesionales.'; end if;
  if p_fecha is null then raise exception 'Elige la fecha.'; end if;
  if p_inicio !~ '^\d{2}:\d{2}$' or p_fin !~ '^\d{2}:\d{2}$' then raise exception 'Hora no válida.'; end if;
  v_ini := (p_fecha::text || ' ' || p_inicio || ':00-06')::timestamptz;
  v_fin := ((case when p_fin <= p_inicio then p_fecha + 1 else p_fecha end)::text || ' ' || p_fin || ':00-06')::timestamptz;

  select t.fecha, t.etiqueta into v_ch from chambea.turnos t
   where t.persona_id = v_p and t.inicio < v_fin and t.fin > v_ini limit 1;
  if found then
    raise exception 'Choca con el turno del % (%).', to_char(v_ch.fecha, 'DD/MM'), chambea_private.texto_horario(v_ch.etiqueta);
  end if;

  insert into chambea.turnos (persona_id, seccion, fecha, inicio, fin, funcion, etiqueta, comida, descanso, manual,
                             corregido_por, corregido)
  values (v_p, p_seccion, p_fecha, v_ini, v_fin, case p_seccion when 'sp' then 'general' else 'triaje' end,
          p_inicio || '–' || p_fin, nullif(p_comida, ''), nullif(p_descanso, ''), true, (select auth.uid()), now())
  returning id into v_id;
  return v_id;
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.actualizar_persona(p_id bigint, p_es_supervisor boolean, p_referencias_planilla boolean, p_referencias_sp boolean, p_activo boolean, p_gerencia boolean DEFAULT false)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not chambea_private.es_admin() then raise exception 'Solo la administración.'; end if;
  update chambea.personas set es_supervisor = p_es_supervisor, referencias_planilla = p_referencias_planilla,
         referencias_sp = p_referencias_sp, activo = p_activo, gerencia = coalesce(p_gerencia, false)
   where id = p_id;
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.mi_cuenta()
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select jsonb_build_object(
    'id', p.id, 'usuario', p.usuario, 'nombre', p.nombre, 'rol', p.rol, 'telefono', p.telefono,
    'activo', p.activo, 'aprobado', p.aprobado, 'tema', p.tema,
    'recordar_marcaje', p.recordar_marcaje, 'recordar_salida', p.recordar_salida, 'salida_min', p.salida_min,
    'marcaje_min', p.marcaje_min, 'avisar_bolsa', p.avisar_bolsa, 'avisar_pausas', p.avisar_pausas,
    'referencias_aviso', p.referencias_aviso, 'referencias_hora', to_char(p.referencias_hora, 'HH24:MI'),
    'puede_corregir', p.rol in ('admin', 'superadmin') or coalesce(pe.gerencia, false)
                      or coalesce((select edicion_turnos from chambea.ajustes where id = 1), 'todos') = 'todos',
    'persona_id', p.persona_id, 'persona', pe.nombre,
    'es_supervisor', coalesce(pe.es_supervisor, false),
    'referencias_planilla', coalesce(pe.referencias_planilla, false),
    'referencias_sp', coalesce(pe.referencias_sp, false),
    'gerencia', coalesce(pe.gerencia, false),
    'en_permutas', not coalesce(pe.gerencia, false),
    'agrega_turnos', p.rol in ('admin', 'superadmin') or coalesce(pe.gerencia, false))
    from chambea.perfiles p left join chambea.personas pe on pe.id = p.persona_id
   where p.id = (select auth.uid());
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.mandar_push(p_id bigint)
 RETURNS bigint
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_n chambea.notificaciones; v_cfg chambea_private.config_push; v_req bigint;
begin
  select * into v_n from chambea.notificaciones where id = p_id;
  select * into v_cfg from chambea_private.config_push where id = 1;
  if v_n.id is null or v_cfg.url is null then return null; end if;
  select net.http_post(
    url := v_cfg.url,
    body := jsonb_build_object('perfil_id', v_n.perfil_id, 'titulo', v_n.titulo, 'cuerpo', v_n.cuerpo, 'url', v_n.url, 'tag', v_n.tipo),
    headers := jsonb_build_object('Content-Type', 'application/json', 'x-notif-token', v_cfg.token),
    timeout_milliseconds := 30000) into v_req;
  update chambea.notificaciones set push_req = v_req, push_intentos = push_intentos + 1 where id = p_id;
  return v_req;
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.revisar_salud()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_items jsonb := '[]'::jsonb; v_n integer; v_m integer; v_rep integer := 0; v_prob integer := 0;
  v_antes jsonb; v_res jsonb; v_nuevos text;
  v_a chambea.ajustes;
begin
  select * into v_a from chambea.ajustes where id = 1;
  v_antes := v_a.salud;

  update chambea.notificaciones set push_ok = false
   where push_req is not null and push_ok is null and creado < now() - interval '2 hours';
  get diagnostics v_n = row_count;
  v_rep := v_rep + v_n;

  select count(*) filter (where push_ok is false), count(*) filter (where push_req is not null)
    into v_n, v_m from chambea.notificaciones where creado > now() - interval '24 hours';
  v_items := v_items || jsonb_build_object('id', 'avisos', 'titulo', 'Entrega de avisos (24 h)',
    'estado', case when v_n >= 3 and v_n > v_m * 0.2 then 'aviso' else 'ok' end,
    'detalle', case when v_m = 0 then 'Sin envíos todavía' else (v_m - v_n) || ' de ' || v_m || ' entregados' end);

  delete from chambea.push_suscripciones s using chambea.perfiles p
   where p.id = s.perfil_id and (not p.activo or not p.aprobado);
  get diagnostics v_n = row_count;
  v_rep := v_rep + v_n;
  if v_n > 0 then
    v_items := v_items || jsonb_build_object('id', 'subs', 'titulo', 'Dispositivos de cuentas desactivadas',
      'estado', 'reparado', 'detalle', v_n || ' quitados');
  end if;

  select count(*) into v_n from cron.job_run_details where start_time > now() - interval '24 hours' and status = 'failed';
  v_items := v_items || jsonb_build_object('id', 'tareas', 'titulo', 'Tareas automáticas (24 h)',
    'estado', case when v_n > 0 then 'aviso' else 'ok' end,
    'detalle', case when v_n > 0 then v_n || ' con error. Último: ' || coalesce((
        select to_char(d.start_time at time zone 'America/El_Salvador', 'DD/MM HH12:MI AM') || ' · ' || left(d.return_message, 160)
          from cron.job_run_details d where d.status = 'failed' order by d.start_time desc limit 1), '')
      else 'Sin errores' end);

  v_items := v_items || jsonb_build_object('id', 'hoja', 'titulo', 'Hoja oficial',
    'estado', case when v_a.sync_ultima is null or v_a.sync_ultima < now() - interval '3 hours'
                       or (chambea_private.estado_hoja() ->> 'vencida')::boolean then 'aviso' else 'ok' end,
    'detalle', case when v_a.sync_ultima is null then 'Sin sincronizar'
                    when (chambea_private.estado_hoja() ->> 'vencida')::boolean
                      then 'La hoja solo llega al ' || to_char((chambea_private.estado_hoja() ->> 'hasta')::date, 'DD/MM') || ': cambia HOJA_ID del puente'
                    else 'Última: ' || to_char(v_a.sync_ultima at time zone 'America/El_Salvador', 'DD/MM HH12:MI AM') end);

  select count(*) into v_n from chambea.solicitudes s join chambea.turnos t on t.id = s.turno_id
   where s.estado in ('abierta', 'por_confirmar') and t.inicio <= now();
  if v_n > 0 then
    perform chambea_private.vencer();
    v_rep := v_rep + v_n;
    v_items := v_items || jsonb_build_object('id', 'vencidas', 'titulo', 'Solicitudes de turnos ya iniciados',
      'estado', 'reparado', 'detalle', v_n || ' cerradas');
  end if;

  with mal as (
    select t.id from chambea.turnos t join chambea.personas p on p.id = t.persona_id
     where t.seccion = 'planilla' and t.inicio > now()
       and t.funcion is distinct from case when p.es_supervisor then 'supervisor'
                                            when p.referencias_planilla then 'referencias' else 'triaje' end)
  update chambea.turnos t set funcion = t.funcion from mal where t.id = mal.id;
  get diagnostics v_n = row_count;
  v_rep := v_rep + v_n;
  if v_n > 0 then
    v_items := v_items || jsonb_build_object('id', 'funciones', 'titulo', 'Turnos con grupo equivocado',
      'estado', 'reparado', 'detalle', v_n || ' corregidos');
  end if;

  select count(*) into v_n from chambea.perfiles where activo and aprobado and persona_id is null;
  v_items := v_items || jsonb_build_object('id', 'sin_persona', 'titulo', 'Cuentas sin enlazar al horario',
    'estado', case when v_n > 0 then 'aviso' else 'ok' end,
    'detalle', case when v_n > 0 then v_n || ' por enlazar en Admin → Usuarios' else 'Todas enlazadas' end);

  select count(*) into v_n from chambea.turnos a join chambea.turnos b
    on a.persona_id = b.persona_id and a.id < b.id and a.inicio < b.fin and b.inicio < a.fin and not a.anulado and not b.anulado
   where a.inicio > now();
  v_items := v_items || jsonb_build_object('id', 'cruces', 'titulo', 'Turnos cruzados en el horario',
    'estado', case when v_n > 0 then 'aviso' else 'ok' end,
    'detalle', case when v_n > 0 then v_n || ' para revisar' else 'Ninguno' end);

  select count(*) into v_prob from jsonb_array_elements(v_items) x where x ->> 'estado' = 'aviso';
  v_res := jsonb_build_object('revisado', now(), 'problemas', v_prob, 'reparados', v_rep, 'items', v_items);
  update chambea.ajustes set salud = v_res where id = 1;

  select string_agg(x ->> 'titulo', ', ') into v_nuevos
    from jsonb_array_elements(v_items) x
   where x ->> 'estado' = 'aviso' and x ->> 'id' <> 'hoja'
     and not exists (select 1 from jsonb_array_elements(coalesce(v_antes -> 'items', '[]'::jsonb)) y
                      where y ->> 'id' = x ->> 'id' and y ->> 'estado' = 'aviso');
  if v_nuevos is not null then
    perform chambea_private.notificar_admins('salud', 'Chambea necesita revisión', v_nuevos || '. Detalle en Admin → Panel.', '/?vista=admin');
  end if;
  return v_res;
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.salud_admin(p_revisar boolean DEFAULT false)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not chambea_private.es_admin() then raise exception 'Solo la administración.'; end if;
  if p_revisar then return chambea_private.revisar_salud(); end if;
  return coalesce((select salud from chambea.ajustes where id = 1), chambea_private.revisar_salud());
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.quitar_turno(p_turno_id bigint)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_t chambea.turnos;
begin
  select * into v_t from chambea.turnos where id = p_turno_id for update;
  if not found then raise exception 'Ese turno no existe.'; end if;
  if not chambea_private.puede_editar_turno(v_t) then raise exception 'No puedes quitar este turno.'; end if;
  if not v_t.manual and not chambea_private.es_admin() then
    raise exception 'Este turno viene de la hoja oficial y volvería a aparecer. Si tiene un error, usa "Corregir" o avisa a la administración.';
  end if;
  if exists (select 1 from chambea.solicitudes where turno_id = p_turno_id and estado in ('abierta', 'por_confirmar'))
     or exists (select 1 from chambea.ofertas where turno_id = p_turno_id and estado in ('pendiente', 'elegida')) then
    raise exception 'Este turno está en una permuta abierta. Cancélala primero.';
  end if;
  if exists (select 1 from chambea.cambios where turno_id = p_turno_id and not revertido) then
    raise exception 'Este turno viene de un cambio. Deshaz el cambio en Permutas → Míos.';
  end if;
  delete from chambea.turnos where id = p_turno_id;
  if not chambea_private.es_admin() then
    perform chambea_private.notificar_admins('turno_corregido', 'Turno quitado',
      chambea_private.nombre_corto(v_t.persona_id) || ' quitó su turno del ' || to_char(v_t.fecha, 'DD/MM') || ' (' || v_t.etiqueta || ').', '/?vista=admin');
  end if;
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.sugerir_permutas(p_turno_id bigint, p_desde date DEFAULT NULL::date, p_hasta date DEFAULT NULL::date)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_p bigint := chambea_private.exigir_persona(); v_a chambea.turnos;
  v_hoy date := (now() at time zone 'America/El_Salvador')::date;
  v_res jsonb; v_desc integer;
begin
  select * into v_a from chambea.turnos where id = p_turno_id;
  if not found or v_a.persona_id <> v_p then raise exception 'Ese turno no es tuyo.'; end if;
  if v_a.inicio <= now() then raise exception 'Ese turno ya empezó o ya pasó.'; end if;
  if v_a.anulado then raise exception 'Ese turno ya no es tuyo (%).', v_a.observacion; end if;
  p_desde := greatest(coalesce(p_desde, date_trunc('month', v_a.fecha)::date), v_hoy);
  p_hasta := coalesce(p_hasta, (date_trunc('month', v_a.fecha) + interval '1 month - 1 day')::date);

  with cand as (
    select b.*, pe.nombre as persona_nombre,
           exists (select 1 from chambea.perfiles pf where pf.persona_id = b.persona_id and pf.activo and pf.aprobado) as tiene_cuenta,
           chambea_private.avisos(v_p, b.inicio, b.fin, b.seccion, array[v_a.id, b.id]) as mios,
           chambea_private.avisos(b.persona_id, v_a.inicio, v_a.fin, v_a.seccion, array[b.id, v_a.id]) as suyos
      from chambea.turnos b join chambea.personas pe on pe.id = b.persona_id
     where b.seccion = v_a.seccion and b.funcion = v_a.funcion and b.persona_id <> v_p
       and b.etiqueta = v_a.etiqueta and b.fecha <> v_a.fecha and not b.anulado
       and pe.activo and b.inicio > now() and b.fecha between p_desde and p_hasta
       and chambea_private.puede_tomar(v_p, b.seccion, b.funcion) and chambea_private.puede_tomar(b.persona_id, v_a.seccion, v_a.funcion)
  )
  select
    coalesce(jsonb_agg(jsonb_build_object(
      'turno_id', c.id, 'persona_id', c.persona_id, 'persona', c.persona_nombre,
      'fecha', c.fecha, 'inicio', c.inicio, 'fin', c.fin, 'etiqueta', c.etiqueta,
      'tiene_cuenta', c.tiene_cuenta, 'telefono', chambea_private.telefono_de(c.persona_id), 'avisos_mios', c.mios, 'avisos_suyos', c.suyos)
      order by c.tiene_cuenta desc, c.inicio) filter (where not chambea_private.avisos_graves(c.mios, c.seccion)
                                                       and not chambea_private.avisos_graves(c.suyos, c.seccion)), '[]'::jsonb),
    count(*) filter (where chambea_private.avisos_graves(c.mios, c.seccion) or chambea_private.avisos_graves(c.suyos, c.seccion))
    into v_res, v_desc
    from cand c;

  return jsonb_build_object('opciones', v_res, 'descartadas', v_desc, 'desde', p_desde, 'hasta', p_hasta);
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.actividad_admin()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_hoy date := (now() at time zone 'America/El_Salvador')::date;
begin
  if not chambea_private.es_admin() then raise exception 'Solo la administración.'; end if;
  return jsonb_build_object(
    'cuentas', (select count(*) from chambea.perfiles where activo and aprobado),
    'en_linea', (select count(*) from chambea.perfiles where activo and ultima_vez > now() - interval '2 minutes'),
    'hoy', (select count(*) from chambea.actividad_dias where fecha = v_hoy),
    'semana', (select count(distinct perfil_id) from chambea.actividad_dias where fecha > v_hoy - 7),
    'con_avisos', (select count(distinct s.perfil_id) from chambea.push_suscripciones s
                     join chambea.perfiles p on p.id = s.perfil_id where p.activo and p.aprobado),
    'instaladas', (select count(*) from chambea.perfiles where activo and aprobado and instalada),
    'por_dia', (select coalesce(jsonb_agg(jsonb_build_object('fecha', d::date, 'n',
                  (select count(*) from chambea.actividad_dias a where a.fecha = d::date)) order by d), '[]'::jsonb)
                  from generate_series(v_hoy - 13, v_hoy, interval '1 day') d),
    'usuarios', (select coalesce(jsonb_agg(jsonb_build_object(
        'id', p.id, 'usuario', p.usuario, 'nombre', coalesce(pe.nombre, p.nombre), 'telefono', p.telefono,
        'ultima_vez', p.ultima_vez, 'version', p.ultima_version, 'instalada', p.instalada, 'aperturas', p.aperturas,
        'en_linea', p.ultima_vez > now() - interval '2 minutes',
        'avisos', exists (select 1 from chambea.push_suscripciones s where s.perfil_id = p.id),
        'avisos_estado', p.avisos_estado, 'avisos_estado_fecha', p.avisos_estado_fecha,
        'dias_7', (select count(*) from chambea.actividad_dias a where a.perfil_id = p.id and a.fecha > v_hoy - 7))
        order by p.ultima_vez desc nulls last), '[]'::jsonb)
        from chambea.perfiles p left join chambea.personas pe on pe.id = p.persona_id
       where p.activo and p.aprobado));
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.ofertar(p_solicitud_id bigint, p_turno_id bigint DEFAULT NULL::bigint, p_nota text DEFAULT NULL::text, p_confirmo_choque boolean DEFAULT false)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_p bigint := chambea_private.exigir_persona();
  v_s chambea.solicitudes; v_a chambea.turnos; v_b chambea.turnos;
  v_ch jsonb := '[]'::jsonb; v_id bigint;
begin
  select * into v_s from chambea.solicitudes where id = p_solicitud_id for update;
  if not found or v_s.estado <> 'abierta' or v_s.destino_persona_id is not null then
    raise exception 'Esa solicitud ya no está disponible.';
  end if;
  if v_s.persona_id = v_p then raise exception 'No puedes responder tu propia solicitud.'; end if;
  perform chambea_private.exigir_en_permutas(v_p);

  if v_s.tipo in ('permuta', 'busco') then
    if p_turno_id is null then raise exception 'Elige el turno que ofreces.'; end if;
    select * into v_b from chambea.turnos where id = p_turno_id;
    if not found or v_b.persona_id <> v_p then raise exception 'Ese turno no es tuyo.'; end if;
    if v_b.inicio <= now() then raise exception 'Ese turno ya empezó o ya pasó.'; end if;
    if v_b.anulado then raise exception 'Ese turno ya no es tuyo (%).', v_b.observacion; end if;
    if v_b.seccion <> v_s.seccion or v_b.funcion <> v_s.funcion then
      raise exception 'Ese turno no es compatible (debe ser de la misma sección y función).';
    end if;
    if cardinality(v_s.fechas) > 0 and not (v_b.fecha = any(v_s.fechas)) then
      raise exception 'Esa fecha no está entre las que pidió.';
    end if;
  else
    p_turno_id := null;
    if not chambea_private.puede_tomar(v_p, v_s.seccion, v_s.funcion) then
      raise exception 'No puedes tomar turnos de ese tipo.';
    end if;
  end if;

  if v_s.tipo <> 'busco' then
    select * into v_a from chambea.turnos where id = v_s.turno_id;
    if not found or v_a.inicio <= now() then raise exception 'El turno de esa solicitud ya no está disponible.'; end if;
    if v_s.tipo = 'permuta' then
      if v_b.etiqueta <> v_a.etiqueta then
        raise exception 'Solo se permuta el mismo horario: necesitas un turno de %.', chambea_private.texto_horario(v_a.etiqueta);
      end if;
      perform chambea_private.exigir_otro_dia(v_a.id, v_b.id);
    end if;
    v_ch := chambea_private.avisos(v_p, v_a.inicio, v_a.fin, v_a.seccion, array_remove(array[p_turno_id, v_a.id], null));
    if v_s.tipo = 'permuta' then
      perform chambea_private.exigir_reglas(chambea_private.avisos(v_s.persona_id, v_b.inicio, v_b.fin, v_b.seccion, array[v_a.id, v_b.id]),
        chambea_private.nombre_corto(v_s.persona_id));
    end if;
  end if;

  perform chambea_private.exigir_reglas(v_ch, null);

  insert into chambea.ofertas (solicitud_id, persona_id, creado_por, turno_id, nota, choques)
  values (p_solicitud_id, v_p, (select auth.uid()), p_turno_id, nullif(trim(p_nota), ''), v_ch)
  returning id into v_id;

  perform chambea_private.notificar_persona(v_s.persona_id, 'nueva_oferta', 'Alguien respondió',
    chambea_private.nombre_corto(v_p) || coalesce(' ofrece ' || chambea_private.texto_turno(p_turno_id), ' puede tomar tu turno'),
    '/?solicitud=' || p_solicitud_id);
  return jsonb_build_object('ok', true, 'oferta_id', v_id, 'choques', v_ch);
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.puede_salario(p_persona bigint)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select p_persona is not null and (p_persona = chambea_private.mi_persona() or chambea_private.es_admin());
$function$
;

CREATE OR REPLACE FUNCTION chambea.guardar_pago(p_persona bigint, p_tipo text, p_clave date, p_fecha_pago date, p_datos jsonb, p_resumen jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not chambea_private.puede_salario(p_persona) then raise exception 'No puedes editar ese salario.'; end if;
  if p_tipo not in ('planilla', 'sp') then raise exception 'Tipo no válido.'; end if;
  insert into chambea.pagos (persona_id, tipo, clave, fecha_pago, datos, resumen, creado_por)
  values (p_persona, p_tipo, p_clave, coalesce(p_fecha_pago, p_clave), coalesce(p_datos, '{}'), coalesce(p_resumen, '{}'), (select auth.uid()))
  on conflict (persona_id, tipo, clave) do update
     set fecha_pago = excluded.fecha_pago, datos = excluded.datos, resumen = excluded.resumen, actualizado = now();
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.publicar_solicitud(p_tipo text, p_turno_id bigint DEFAULT NULL::bigint, p_seccion text DEFAULT NULL::text, p_funcion text DEFAULT NULL::text, p_fechas date[] DEFAULT '{}'::date[], p_nota text DEFAULT NULL::text)
 RETURNS bigint
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_p bigint := chambea_private.exigir_persona();
  v_t chambea.turnos; v_sec text; v_fun text; v_id bigint; v_malas text;
  v_hoy date := (now() at time zone 'America/El_Salvador')::date;
  v_destino record;
begin
  if p_tipo not in ('permuta', 'ceder') then
    raise exception 'Solo se pueden publicar permutas (y donaciones en Servicios Profesionales).';
  end if;
  if p_turno_id is null then raise exception 'Elige el turno.'; end if;
  if not chambea_private.permutas_activas() then raise exception 'Las permutas están desactivadas por ahora.'; end if;
  perform chambea_private.exigir_en_permutas(v_p);
  select * into v_t from chambea.turnos where id = p_turno_id for update;
  if not found or v_t.persona_id <> v_p then raise exception 'Ese turno no es tuyo.'; end if;
  if v_t.inicio <= now() then raise exception 'Ese turno ya empezó o ya pasó.'; end if;
  if v_t.anulado then raise exception 'Ese turno ya no es tuyo (%).', v_t.observacion; end if;
  if exists (select 1 from chambea.solicitudes
              where turno_id = p_turno_id and estado in ('abierta', 'por_confirmar')) then
    raise exception 'Ese turno ya está publicado.';
  end if;
  v_sec := v_t.seccion; v_fun := v_t.funcion;
  if p_tipo = 'ceder' and v_sec <> 'sp' then
    raise exception 'En planilla solo se hacen permutas.';
  end if;
  if p_tipo <> 'permuta' then p_fechas := '{}'; end if;

  if exists (select 1 from unnest(p_fechas) f where f < v_hoy) then
    raise exception 'Hay fechas que ya pasaron.';
  end if;
  v_malas := chambea_private.fechas_invalidas(v_p, p_turno_id, p_fechas);
  if v_malas is not null then
    raise exception 'No puedes recibir ese horario en: %. Quita esas fechas.', v_malas;
  end if;

  insert into chambea.solicitudes (seccion, tipo, persona_id, creado_por, turno_id, funcion, fechas, nota)
  values (v_sec, p_tipo, v_p, (select auth.uid()), p_turno_id, v_fun,
          coalesce(p_fechas, '{}'), nullif(trim(p_nota), ''))
  returning id into v_id;

  for v_destino in
    select pe.id as persona from chambea.personas pe
     where pe.id <> v_p and chambea_private.puede_tomar(pe.id, v_sec, v_fun)
       and coalesce((select (a.pestanas ->> 'permutas')::boolean from chambea.ajustes a where a.id = 1), true)
       and exists (select 1 from chambea.perfiles pf where pf.persona_id = pe.id and pf.avisar_bolsa)
  loop
    perform chambea_private.notificar_persona(v_destino.persona, 'nueva_solicitud',
      case p_tipo when 'permuta' then 'Permuta' else 'Donación de turno' end
        || case v_sec when 'sp' then ' · Servicios Profesionales' else ' · Planilla' end,
      chambea_private.nombre_corto(v_p) || coalesce(': ' || chambea_private.texto_turno(p_turno_id), ''),
      '/?solicitud=' || v_id);
  end loop;
  return v_id;
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.salario_datos(p_persona bigint DEFAULT NULL::bigint)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_p bigint := coalesce(p_persona, chambea_private.mi_persona());
begin
  if not chambea_private.puede_salario(v_p) then raise exception 'No puedes ver ese salario.'; end if;
  return jsonb_build_object(
    'general', (select salario_config from chambea.ajustes where id = 1),
    'personal', coalesce((select salario_config from chambea.perfiles where persona_id = v_p order by creado limit 1), '{}'::jsonb),
    'tiene_cuenta', exists (select 1 from chambea.perfiles where persona_id = v_p),
    'guardados', coalesce((select jsonb_agg(jsonb_build_object('id', id, 'tipo', tipo, 'clave', clave, 'fecha_pago', fecha_pago,
        'datos', datos, 'resumen', resumen, 'actualizado', actualizado) order by clave)
      from chambea.pagos where persona_id = v_p), '[]'::jsonb));
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.borrar_pago(p_persona bigint, p_tipo text, p_clave date)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not chambea_private.puede_salario(p_persona) then raise exception 'No puedes editar ese salario.'; end if;
  delete from chambea.pagos where persona_id = p_persona and tipo = p_tipo and clave = p_clave;
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.guardar_salario_personal(p_persona bigint, p_config jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not chambea_private.puede_salario(p_persona) then raise exception 'No puedes editar ese salario.'; end if;
  update chambea.perfiles set salario_config = coalesce(p_config, '{}') where persona_id = p_persona;
  if not found then raise exception 'Esa persona todavía no tiene cuenta.'; end if;
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.guardar_salario_general(p_config jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not chambea_private.es_admin() then raise exception 'Solo la administración.'; end if;
  update chambea.ajustes set salario_config = coalesce(p_config, '{}') where id = 1;
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.latido(p_version text DEFAULT NULL::text, p_instalada boolean DEFAULT NULL::boolean, p_abrir boolean DEFAULT false, p_avisos text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_yo uuid := (select auth.uid());
begin
  if v_yo is null then return; end if;
  update chambea.perfiles set ultima_vez = now(),
         ultima_version = coalesce(left(p_version, 20), ultima_version),
         instalada = coalesce(p_instalada, instalada),
         aperturas = aperturas + case when p_abrir then 1 else 0 end,
         avisos_estado = coalesce(left(p_avisos, 20), avisos_estado),
         avisos_estado_fecha = case when p_avisos is not null then now() else avisos_estado_fecha end
   where id = v_yo;
  insert into chambea.actividad_dias (perfil_id, fecha)
  values (v_yo, (now() at time zone 'America/El_Salvador')::date)
  on conflict do nothing;
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.reintentar_push()
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v record; v_n integer;
begin
  for v in
    select n.id, n.push_intentos, n.creado, r.status_code, r.content, (r.id is not null) as hay_respuesta,
           exists (select 1 from net.http_request_queue q where q.id = n.push_req) as en_cola
      from chambea.notificaciones n
      left join net._http_response r on r.id = n.push_req
     where n.push_req is not null and n.push_ok is null and n.creado > now() - interval '2 hours'
  loop
    if v.status_code between 200 and 299 then
      v_n := case when v.content ~ '"enviados"\s*:\s*\d+' then (substring(v.content from '"enviados"\s*:\s*(\d+)'))::int end;
      update chambea.notificaciones set push_ok = coalesce(v_n, 1) > 0, push_enviados = v_n where id = v.id;
    elsif v.en_cola then
      continue;
    elsif v.hay_respuesta or v.creado < now() - interval '3 minutes' then
      if v.push_intentos >= 3 then
        update chambea.notificaciones set push_ok = false where id = v.id;
      else
        perform chambea_private.mandar_push(v.id);
      end if;
    end if;
  end loop;
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.crear_token_widget(p_nuevo boolean DEFAULT false)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_yo uuid := (select auth.uid()); v_t text;
begin
  if v_yo is null then raise exception 'Inicia sesión.'; end if;
  select widget_token into v_t from chambea.perfiles where id = v_yo;
  if v_t is null or p_nuevo then
    v_t := replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', '');
    update chambea.perfiles set widget_token = v_t where id = v_yo;
  end if;
  return v_t;
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.estado_hoja()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_hoy date := (now() at time zone 'America/El_Salvador')::date;
  v_hasta date;
  v_meses text[] := array['enero','febrero','marzo','abril','mayo','junio','julio','agosto','septiembre','octubre','noviembre','diciembre'];
  v_fin boolean;
begin
  select min((s ->> 'hasta')::date) into v_hasta
    from chambea.ajustes a, jsonb_array_elements(coalesce(a.sync_resumen -> 'secciones', '[]'::jsonb)) s
   where a.id = 1 and s ? 'hasta';
  v_fin := v_hoy = (date_trunc('month', v_hoy) + interval '1 month - 1 day')::date;
  return jsonb_build_object(
    'hoy', v_hoy,
    'hasta', v_hasta,
    'vencida', v_hasta is not null and v_hasta < v_hoy,
    'fin_mes', v_fin,
    'mes_actual', v_meses[extract(month from v_hoy)::int],
    'mes_proximo', v_meses[(extract(month from v_hoy)::int % 12) + 1]);
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.aviso_hoja()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v jsonb;
begin
  if not chambea_private.es_admin() then return null; end if;
  v := chambea_private.estado_hoja();
  if (v ->> 'vencida')::boolean then return v || jsonb_build_object('tipo', 'vencida'); end if;
  if (v ->> 'fin_mes')::boolean then return v || jsonb_build_object('tipo', 'fin_mes'); end if;
  return null;
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.recordar_hoja()
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v jsonb := chambea_private.estado_hoja();
  v_hoy date := (v ->> 'hoy')::date;
begin
  if extract(hour from now() at time zone 'America/El_Salvador') < 7 then return; end if;
  if (select hoja_recordada from chambea.ajustes where id = 1) is not distinct from v_hoy then return; end if;

  if (v ->> 'vencida')::boolean then
    perform chambea_private.notificar_admins('hoja_mes', 'La hoja oficial sigue en el mes anterior',
      'El puente solo trae hasta el ' || to_char((v ->> 'hasta')::date, 'DD/MM') || '. Pon el ID de la hoja de '
      || (v ->> 'mes_actual') || ' en HOJA_ID (script.google.com) y ejecuta instalar.', '/?vista=admin');
  elsif (v ->> 'fin_mes')::boolean then
    perform chambea_private.notificar_admins('hoja_mes', 'Mañana empieza ' || (v ->> 'mes_proximo'),
      'Cuando salga la hoja de ' || (v ->> 'mes_proximo') || ', pon su ID en HOJA_ID del puente (script.google.com) y ejecuta instalar.',
      '/?vista=admin');
  else
    return;
  end if;
  update chambea.ajustes set hoja_recordada = v_hoy where id = 1;
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea.widget_dia(p_token text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_p chambea.perfiles; v_hoy date := (now() at time zone 'America/El_Salvador')::date; v_nombre text;
begin
  if p_token is null or length(p_token) < 40 then return jsonb_build_object('error', 'Enlace no válido'); end if;
  select * into v_p from chambea.perfiles where widget_token = p_token and activo and aprobado;
  if v_p.id is null or v_p.persona_id is null then return jsonb_build_object('error', 'Enlace no válido'); end if;
  select split_part(coalesce(v_p.nombre, pe.nombre), ' ', 1) into v_nombre from chambea.personas pe where pe.id = v_p.persona_id;
  return jsonb_build_object(
    'nombre', initcap(v_nombre),
    'hoy', v_hoy,
    'actualizado', now(),
    'termino_hoy', exists (select 1 from chambea.turnos t where t.persona_id = v_p.persona_id and not t.anulado
                            and t.fecha = v_hoy and t.fin <= now()),
    -- turnos que siguen vigentes hoy (en curso o por empezar), incluida la noche de ayer que termina hoy
    'turnos', coalesce((select jsonb_agg(chambea_private.turno_widget(t) order by t.inicio)
                          from chambea.turnos t
                         where t.persona_id = v_p.persona_id and not t.anulado and t.fin > now()
                           and t.inicio < ((v_hoy + 1)::timestamp at time zone 'America/El_Salvador')), '[]'::jsonb),
    'proximo', (select chambea_private.turno_widget(t) from chambea.turnos t
                 where t.persona_id = v_p.persona_id and not t.anulado
                   and t.inicio >= ((v_hoy + 1)::timestamp at time zone 'America/El_Salvador')
                 order by t.inicio limit 1));
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.turno_widget(t turnos)
 RETURNS jsonb
 LANGUAGE sql
 STABLE
 SET search_path TO ''
AS $function$
  select jsonb_build_object(
    'fecha', t.fecha,
    'seccion', case t.seccion when 'sp' then 'SP' else 'Planilla' end,
    'funcion', t.funcion,
    'horario', chambea_private.texto_horario(t.etiqueta),
    'inicio', t.inicio, 'fin', t.fin,
    'comida', case when t.comida is not null then chambea_private.texto_horario(t.comida) end,
    'comida_tipo', case when t.comida is null then null
                        when split_part(t.comida, ':', 1)::int >= 17 or split_part(t.comida, ':', 1)::int < 5 then 'Cena' else 'Almuerzo' end,
    'descanso', case when t.descanso is not null then chambea_private.texto_horario(t.descanso) end);
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.resumen_semanal()
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_ahora timestamp := now() at time zone 'America/El_Salvador';
  v_lunes date := (v_ahora::date + 1);
  v_x record;
  v_dias text[] := array['Dom','Lun','Mar','Mié','Jue','Vie','Sáb'];
begin
  if extract(dow from v_ahora) <> 0 or extract(hour from v_ahora) < 18 then return; end if;
  if (select resumen_semana from chambea.ajustes where id = 1) is not distinct from v_lunes then return; end if;
  update chambea.ajustes set resumen_semana = v_lunes where id = 1;

  for v_x in
    select t.persona_id, count(*) as n,
           round(sum(extract(epoch from t.fin - t.inicio)) / 3600) as horas,
           string_agg(v_dias[extract(dow from t.fecha)::int + 1] || ' ' || replace(replace(chambea_private.texto_horario(t.etiqueta), ' AM', 'A'), ' PM', 'P')
                      || case when t.seccion = 'sp' then ' SP' else '' end, ' · ' order by t.inicio) as lista
      from chambea.turnos t
     where t.fecha between v_lunes and v_lunes + 6 and not t.anulado
       and exists (select 1 from chambea.perfiles p where p.persona_id = t.persona_id and p.activo and p.aprobado and p.resumen_semanal)
     group by t.persona_id
  loop
    perform chambea_private.notificar_persona(v_x.persona_id, 'resumen_semanal',
      'Tu semana: ' || v_x.n || case when v_x.n = 1 then ' turno' else ' turnos' end || ' · ' || v_x.horas || ' h',
      v_x.lista, '/?vista=horario');
  end loop;
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.tareas_extra()
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  begin perform chambea_private.resumen_semanal(); exception when others then raise warning 'resumen_semanal: %', sqlerrm; end;
  begin perform chambea_private.aviso_pago(); exception when others then raise warning 'aviso_pago: %', sqlerrm; end;
end;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.dia_habil(d date)
 RETURNS date
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
  select case extract(dow from d) when 6 then d - 1 when 0 then d - 2 else d end;
$function$
;

CREATE OR REPLACE FUNCTION chambea_private.aviso_pago()
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_ahora timestamp := now() at time zone 'America/El_Salvador';
  v_hoy date := v_ahora::date;
  v_mes date := date_trunc('month', v_hoy)::date;
  v_fin date := (date_trunc('month', v_hoy) + interval '1 month - 1 day')::date;
  v_planilla boolean;
  v_sp boolean;
  v_todos boolean;
  v_x record;
begin
  if extract(hour from v_ahora) < 7 then return; end if;
  if (select pago_avisado from chambea.ajustes where id = 1) is not distinct from v_hoy then return; end if;
  v_planilla := v_hoy in (chambea_private.dia_habil(v_mes + 14), chambea_private.dia_habil(least(v_mes + 29, v_fin)));
  v_sp := v_hoy = chambea_private.dia_habil(v_mes + 14);
  if not v_planilla and not v_sp then return; end if;
  update chambea.ajustes set pago_avisado = v_hoy where id = 1;
  -- Mientras Salario esté oculto para el equipo, solo lo reciben los administradores
  v_todos := true; -- desde la 036: para todo el equipo

  for v_x in
    select p.persona_id,
           v_planilla and exists (select 1 from chambea.turnos t where t.persona_id = p.persona_id and t.seccion = 'planilla'
                                     and t.fecha between v_hoy - 45 and v_hoy) as pl,
           v_sp and exists (select 1 from chambea.turnos t where t.persona_id = p.persona_id and t.seccion = 'sp'
                               and t.fecha between (v_mes - interval '1 month')::date and v_mes - 1) as sp
      from chambea.perfiles p
     where p.activo and p.aprobado and p.persona_id is not null
       and (v_todos or p.rol in ('admin', 'superadmin'))
  loop
    if v_x.pl or v_x.sp then
      perform chambea_private.notificar_persona(v_x.persona_id, 'dia_pago', '¡Hoy es día de pago!',
        case when v_x.pl and v_x.sp then 'Planilla y Servicios Profesionales (fecha estimada). Mira el monto en Inicio.'
             when v_x.pl then 'Pago de planilla. Mira el monto en Inicio.'
             else 'Servicios Profesionales (fecha estimada, puede variar). Mira el monto en Inicio.' end,
        '/?vista=inicio');
    end if;
  end loop;
end;
$function$
;

alter table chambea.actividad_dias enable row level security;

alter table chambea.pagos enable row level security;

alter table chambea.personas enable row level security;

alter table chambea.solicitudes enable row level security;

alter table chambea.importaciones enable row level security;

alter table chambea.push_suscripciones enable row level security;

alter table chambea.alias_personas enable row level security;

alter table chambea.turnos enable row level security;

alter table chambea.ofertas enable row level security;

alter table chambea.cambios enable row level security;

alter table chambea.perfiles enable row level security;

alter table chambea.notificaciones enable row level security;

alter table chambea.ajustes enable row level security;

create policy pagos_leer on chambea.pagos as PERMISSIVE for SELECT to authenticated using (((persona_id = ( SELECT chambea_private.mi_persona() AS mi_persona)) OR ( SELECT chambea_private.es_admin() AS es_admin)));

create policy personas_leer on chambea.personas as PERMISSIVE for SELECT to authenticated using (( SELECT chambea_private.es_activo() AS es_activo));

create policy solicitudes_leer on chambea.solicitudes as PERMISSIVE for SELECT to authenticated using (( SELECT chambea_private.es_activo() AS es_activo));

create policy importaciones_leer on chambea.importaciones as PERMISSIVE for SELECT to authenticated using (( SELECT chambea_private.es_admin() AS es_admin));

create policy alias_leer on chambea.alias_personas as PERMISSIVE for SELECT to authenticated using (( SELECT chambea_private.es_admin() AS es_admin));

create policy turnos_leer on chambea.turnos as PERMISSIVE for SELECT to authenticated using (( SELECT chambea_private.es_activo() AS es_activo));

create policy ofertas_leer on chambea.ofertas as PERMISSIVE for SELECT to authenticated using (( SELECT chambea_private.es_activo() AS es_activo));

create policy cambios_leer on chambea.cambios as PERMISSIVE for SELECT to authenticated using (( SELECT chambea_private.es_activo() AS es_activo));

create policy perfiles_leer on chambea.perfiles as PERMISSIVE for SELECT to authenticated using (((id = ( SELECT auth.uid() AS uid)) OR ( SELECT chambea_private.es_admin() AS es_admin)));

create policy notificaciones_leer on chambea.notificaciones as PERMISSIVE for SELECT to authenticated using ((perfil_id = ( SELECT auth.uid() AS uid)));

create policy ajustes_leer on chambea.ajustes as PERMISSIVE for SELECT to authenticated using (true);

CREATE TRIGGER notificaciones_push AFTER INSERT ON chambea.notificaciones FOR EACH ROW EXECUTE FUNCTION chambea_private.enviar_push();

CREATE TRIGGER turnos_funcion_persona BEFORE INSERT OR UPDATE OF funcion, persona_id ON chambea.turnos FOR EACH ROW EXECUTE FUNCTION chambea_private.funcion_por_persona();

CREATE TRIGGER personas_funcion_turnos AFTER UPDATE OF referencias_planilla, es_supervisor ON chambea.personas FOR EACH ROW WHEN (((old.referencias_planilla IS DISTINCT FROM new.referencias_planilla) OR (old.es_supervisor IS DISTINCT FROM new.es_supervisor))) EXECUTE FUNCTION chambea_private.funcion_al_cambiar_persona();

CREATE TRIGGER turnos_banderas BEFORE INSERT OR UPDATE OF inicio, fin, observacion ON chambea.turnos FOR EACH ROW EXECUTE FUNCTION chambea_private.banderas_turno();

grant SELECT on chambea.ajustes to authenticated;

grant SELECT on chambea.alias_personas to authenticated;

grant SELECT on chambea.cambios to authenticated;

grant SELECT on chambea.importaciones to authenticated;

grant SELECT on chambea.notificaciones to authenticated;

grant SELECT on chambea.ofertas to authenticated;

grant TRIGGER, INSERT, SELECT, UPDATE, DELETE, TRUNCATE, REFERENCES on chambea.pagos to authenticated;

grant SELECT on chambea.perfiles to authenticated;

grant SELECT on chambea.personas to authenticated;

grant SELECT on chambea.solicitudes to authenticated;

grant SELECT on chambea.turnos to authenticated;

grant REFERENCES, TRIGGER, TRUNCATE, INSERT, SELECT, UPDATE, DELETE on chambea.actividad_dias to service_role;

grant TRIGGER, TRUNCATE, DELETE, UPDATE, SELECT, INSERT, REFERENCES on chambea.ajustes to service_role;

grant UPDATE, REFERENCES, TRUNCATE, DELETE, TRIGGER, SELECT, INSERT on chambea.alias_personas to service_role;

grant REFERENCES, INSERT, SELECT, UPDATE, DELETE, TRUNCATE, TRIGGER on chambea.cambios to service_role;

grant DELETE, REFERENCES, TRUNCATE, UPDATE, SELECT, INSERT, TRIGGER on chambea.importaciones to service_role;

grant TRIGGER, REFERENCES, TRUNCATE, DELETE, UPDATE, SELECT, INSERT on chambea.notificaciones to service_role;

grant SELECT, TRIGGER, REFERENCES, TRUNCATE, DELETE, UPDATE, INSERT on chambea.ofertas to service_role;

grant TRUNCATE, REFERENCES, SELECT, UPDATE, TRIGGER, DELETE, INSERT on chambea.pagos to service_role;

grant TRIGGER, INSERT, SELECT, UPDATE, DELETE, TRUNCATE, REFERENCES on chambea.perfiles to service_role;

grant TRIGGER, INSERT, REFERENCES, SELECT, UPDATE, DELETE, TRUNCATE on chambea.personas to service_role;

grant INSERT, REFERENCES, TRUNCATE, DELETE, UPDATE, SELECT, TRIGGER on chambea.push_suscripciones to service_role;

grant SELECT, TRIGGER, REFERENCES, TRUNCATE, DELETE, UPDATE, INSERT on chambea.solicitudes to service_role;

grant SELECT, TRIGGER, REFERENCES, TRUNCATE, DELETE, UPDATE, INSERT on chambea.turnos to service_role;

revoke all on function guardar_telefono(text) from public, anon, authenticated;

revoke all on function usuarios_admin() from public, anon, authenticated;

revoke all on function login_estado(text) from public, anon, authenticated;

revoke all on function chambea_private.persona_de_nombre(text) from public, anon, authenticated;

revoke all on function deshacer_cambio(bigint) from public, anon, authenticated;

revoke all on function guardar_suscripcion(text,text,text) from public, anon, authenticated;

revoke all on function quitar_suscripcion(text) from public, anon, authenticated;

revoke all on function revisar_nombres(text[]) from public, anon, authenticated;

revoke all on function guardar_alias(text,bigint) from public, anon, authenticated;

revoke all on function chambea_private.banderas_turno() from public, anon, authenticated;

revoke all on function chambea_private.permutas_activas() from public, anon, authenticated;

revoke all on function guardar_pestanas(jsonb) from public, anon, authenticated;

revoke all on function mi_widget() from public, anon, authenticated;

revoke all on function guardar_resumen_semanal(boolean) from public, anon, authenticated;

revoke all on function cancelar_solicitud(bigint) from public, anon, authenticated;

revoke all on function choques_si_recibo(bigint,bigint) from public, anon, authenticated;

revoke all on function chambea_private.norm(text) from public, anon, authenticated;

revoke all on function chambea_private.es_admin() from public, anon, authenticated;

revoke all on function chambea_private.mi_persona() from public, anon, authenticated;

revoke all on function chambea_private.es_activo() from public, anon, authenticated;

revoke all on function chambea_private.similar_a(text) from public, anon, authenticated;

revoke all on function chambea_private.fusionar(bigint,bigint) from public, anon, authenticated;

revoke all on function fusionar_personas(bigint,bigint) from public, anon, authenticated;

revoke all on function chambea_private.importar(text,date,date,text,jsonb,uuid,boolean) from public, anon, authenticated;

revoke all on function chambea_private.puede_tomar(bigint,text,text) from public, anon, authenticated;

revoke all on function chambea_private.notificar_persona(bigint,text,text,text,text) from public, anon, authenticated;

revoke all on function chambea_private.nombre_corto(bigint) from public, anon, authenticated;

revoke all on function chambea_private.texto_turno(bigint) from public, anon, authenticated;

revoke all on function chambea_private.exigir_persona() from public, anon, authenticated;

revoke all on function chambea_private.aplicar_acuerdo(bigint) from public, anon, authenticated;

revoke all on function chambea_private.choques(bigint,timestamp with time zone,timestamp with time zone,bigint[]) from public, anon, authenticated;

revoke all on function retirar_oferta(bigint) from public, anon, authenticated;

revoke all on function marcar_leidas(bigint[]) from public, anon, authenticated;

revoke all on function importar_turnos(text,date,date,text,jsonb,boolean) from public, anon, authenticated;

revoke all on function chambea_private.notificar_admins(text,text,text,text) from public, anon, authenticated;

revoke all on function login_ok() from public, anon, authenticated;

revoke all on function personas_sin_cuenta() from public, anon, authenticated;

revoke all on function login_fallo(text) from public, anon, authenticated;

revoke all on function aprobar_usuario(uuid,bigint) from public, anon, authenticated;

revoke all on function cambiar_estado_usuario(uuid,boolean) from public, anon, authenticated;

revoke all on function asignar_rol(uuid,text) from public, anon, authenticated;

revoke all on function reclamar_nombre(text) from public, anon, authenticated;

revoke all on function chambea_private.avisos_graves(jsonb,text) from public, anon, authenticated;

revoke all on function chambea_private.telefono_de(bigint) from public, anon, authenticated;

revoke all on function chambea_private.json_turno(bigint) from public, anon, authenticated;

revoke all on function chambea_private.avisos(bigint,timestamp with time zone,timestamp with time zone,text,bigint[]) from public, anon, authenticated;

revoke all on function guardar_ajustes(integer,integer) from public, anon, authenticated;

revoke all on function bolsa(text) from public, anon, authenticated;

revoke all on function detalle_solicitud(bigint) from public, anon, authenticated;

revoke all on function mis_movimientos() from public, anon, authenticated;

revoke all on function chambea_private.vencer() from public, anon, authenticated;

revoke all on function adjuntar_archivo(bigint[],text) from public, anon, authenticated;

revoke all on function notif_config() from public, anon, authenticated;

revoke all on function chambea_private.enviar_push() from public, anon, authenticated;

revoke all on function pendientes() from public, anon, authenticated;

revoke all on function corregir_turno(bigint,text,text,text,text) from public, anon, authenticated;

revoke all on function guardar_ajustes_generales(jsonb) from public, anon, authenticated;

revoke all on function guardar_preferencias(jsonb) from public, anon, authenticated;

revoke all on function panel_admin() from public, anon, authenticated;

revoke all on function chambea_private.nuevo_usuario() from public, anon, authenticated;

revoke all on function chambea_private.recordar_marcaje() from public, anon, authenticated;

revoke all on function chambea_private.puede_editar_turno(turnos) from public, anon, authenticated;

revoke all on function chambea_private.texto_horario(text) from public, anon, authenticated;

revoke all on function responder_eleccion(bigint,boolean,boolean) from public, anon, authenticated;

revoke all on function elegir_oferta(bigint,boolean) from public, anon, authenticated;

revoke all on function chambea_private.exigir_reglas(jsonb,text) from public, anon, authenticated;

revoke all on function chambea_private.avisar_inicio_turno() from public, anon, authenticated;

revoke all on function chambea_private.actualizar_hoja(text,date,date,jsonb,text,uuid,boolean) from public, anon, authenticated;

revoke all on function chambea_private.fechas_invalidas(bigint,bigint,date[]) from public, anon, authenticated;

revoke all on function chambea_private.viabilidad(bigint,bigint) from public, anon, authenticated;

revoke all on function sincronizar_hoja(text,jsonb) from public, anon, authenticated;

revoke all on function chambea_private.tareas_hora() from public, anon, authenticated;

revoke all on function chambea_private.recordar_salida() from public, anon, authenticated;

revoke all on function chambea_private.recordar_referencias() from public, anon, authenticated;

revoke all on function chambea_private.es_noche(timestamp with time zone) from public, anon, authenticated;

revoke all on function chambea_private.exigir_otro_dia(bigint,bigint) from public, anon, authenticated;

revoke all on function chambea_private.tareas_minuto() from public, anon, authenticated;

revoke all on function chambea_private.reglas_acuerdo(bigint) from public, anon, authenticated;

revoke all on function chambea_private.choque_par(timestamp with time zone,timestamp with time zone,text,timestamp with time zone,timestamp with time zone,text,interval,interval) from public, anon, authenticated;

revoke all on function chambea_private.texto_aviso(jsonb) from public, anon, authenticated;

revoke all on function chambea_private.funcion_por_persona() from public, anon, authenticated;

revoke all on function chambea_private.funcion_al_cambiar_persona() from public, anon, authenticated;

revoke all on function agregar_persona(text,boolean) from public, anon, authenticated;

revoke all on function chambea_private.en_permutas(bigint) from public, anon, authenticated;

revoke all on function chambea_private.exigir_en_permutas(bigint,text) from public, anon, authenticated;

revoke all on function proponer_permuta(bigint,bigint,text,boolean) from public, anon, authenticated;

revoke all on function agregar_turno(text,date,text,text,text,text,bigint) from public, anon, authenticated;

revoke all on function actualizar_persona(bigint,boolean,boolean,boolean,boolean,boolean) from public, anon, authenticated;

revoke all on function mi_cuenta() from public, anon, authenticated;

revoke all on function chambea_private.mandar_push(bigint) from public, anon, authenticated;

revoke all on function chambea_private.revisar_salud() from public, anon, authenticated;

revoke all on function salud_admin(boolean) from public, anon, authenticated;

revoke all on function quitar_turno(bigint) from public, anon, authenticated;

revoke all on function sugerir_permutas(bigint,date,date) from public, anon, authenticated;

revoke all on function actividad_admin() from public, anon, authenticated;

revoke all on function ofertar(bigint,bigint,text,boolean) from public, anon, authenticated;

revoke all on function chambea_private.puede_salario(bigint) from public, anon, authenticated;

revoke all on function guardar_pago(bigint,text,date,date,jsonb,jsonb) from public, anon, authenticated;

revoke all on function publicar_solicitud(text,bigint,text,text,date[],text) from public, anon, authenticated;

revoke all on function salario_datos(bigint) from public, anon, authenticated;

revoke all on function borrar_pago(bigint,text,date) from public, anon, authenticated;

revoke all on function guardar_salario_personal(bigint,jsonb) from public, anon, authenticated;

revoke all on function guardar_salario_general(jsonb) from public, anon, authenticated;

revoke all on function latido(text,boolean,boolean,text) from public, anon, authenticated;

revoke all on function chambea_private.reintentar_push() from public, anon, authenticated;

revoke all on function crear_token_widget(boolean) from public, anon, authenticated;

revoke all on function chambea_private.estado_hoja() from public, anon, authenticated;

revoke all on function aviso_hoja() from public, anon, authenticated;

revoke all on function chambea_private.recordar_hoja() from public, anon, authenticated;

revoke all on function widget_dia(text) from public, anon, authenticated;

revoke all on function chambea_private.turno_widget(turnos) from public, anon, authenticated;

revoke all on function chambea_private.resumen_semanal() from public, anon, authenticated;

revoke all on function chambea_private.tareas_extra() from public, anon, authenticated;

revoke all on function chambea_private.dia_habil(date) from public, anon, authenticated;

revoke all on function chambea_private.aviso_pago() from public, anon, authenticated;

grant execute on function guardar_telefono(text) to authenticated;

grant execute on function usuarios_admin() to authenticated;

grant execute on function login_estado(text) to anon;

grant execute on function login_estado(text) to authenticated;

grant execute on function deshacer_cambio(bigint) to authenticated;

grant execute on function guardar_suscripcion(text,text,text) to authenticated;

grant execute on function quitar_suscripcion(text) to authenticated;

grant execute on function revisar_nombres(text[]) to authenticated;

grant execute on function guardar_alias(text,bigint) to authenticated;

grant execute on function guardar_pestanas(jsonb) to authenticated;

grant execute on function mi_widget() to authenticated;

grant execute on function guardar_resumen_semanal(boolean) to authenticated;

grant execute on function cancelar_solicitud(bigint) to authenticated;

grant execute on function choques_si_recibo(bigint,bigint) to authenticated;

grant execute on function chambea_private.es_admin() to authenticated;

grant execute on function chambea_private.mi_persona() to authenticated;

grant execute on function chambea_private.es_activo() to authenticated;

grant execute on function fusionar_personas(bigint,bigint) to authenticated;

grant execute on function retirar_oferta(bigint) to authenticated;

grant execute on function marcar_leidas(bigint[]) to authenticated;

grant execute on function importar_turnos(text,date,date,text,jsonb,boolean) to authenticated;

grant execute on function login_ok() to authenticated;

grant execute on function personas_sin_cuenta() to authenticated;

grant execute on function login_fallo(text) to anon;

grant execute on function login_fallo(text) to authenticated;

grant execute on function aprobar_usuario(uuid,bigint) to authenticated;

grant execute on function cambiar_estado_usuario(uuid,boolean) to authenticated;

grant execute on function asignar_rol(uuid,text) to authenticated;

grant execute on function reclamar_nombre(text) to authenticated;

grant execute on function guardar_ajustes(integer,integer) to authenticated;

grant execute on function bolsa(text) to authenticated;

grant execute on function detalle_solicitud(bigint) to authenticated;

grant execute on function mis_movimientos() to authenticated;

grant execute on function adjuntar_archivo(bigint[],text) to authenticated;

grant execute on function pendientes() to authenticated;

grant execute on function corregir_turno(bigint,text,text,text,text) to authenticated;

grant execute on function guardar_ajustes_generales(jsonb) to authenticated;

grant execute on function guardar_preferencias(jsonb) to authenticated;

grant execute on function panel_admin() to authenticated;

grant execute on function responder_eleccion(bigint,boolean,boolean) to authenticated;

grant execute on function elegir_oferta(bigint,boolean) to authenticated;

grant execute on function agregar_persona(text,boolean) to anon;

grant execute on function agregar_persona(text,boolean) to authenticated;

grant execute on function proponer_permuta(bigint,bigint,text,boolean) to authenticated;

grant execute on function agregar_turno(text,date,text,text,text,text,bigint) to anon;

grant execute on function agregar_turno(text,date,text,text,text,text,bigint) to authenticated;

grant execute on function actualizar_persona(bigint,boolean,boolean,boolean,boolean,boolean) to anon;

grant execute on function actualizar_persona(bigint,boolean,boolean,boolean,boolean,boolean) to authenticated;

grant execute on function mi_cuenta() to authenticated;

grant execute on function salud_admin(boolean) to anon;

grant execute on function salud_admin(boolean) to authenticated;

grant execute on function quitar_turno(bigint) to authenticated;

grant execute on function sugerir_permutas(bigint,date,date) to authenticated;

grant execute on function actividad_admin() to anon;

grant execute on function actividad_admin() to authenticated;

grant execute on function ofertar(bigint,bigint,text,boolean) to authenticated;

grant execute on function guardar_pago(bigint,text,date,date,jsonb,jsonb) to authenticated;

grant execute on function publicar_solicitud(text,bigint,text,text,date[],text) to authenticated;

grant execute on function salario_datos(bigint) to authenticated;

grant execute on function borrar_pago(bigint,text,date) to authenticated;

grant execute on function guardar_salario_personal(bigint,jsonb) to authenticated;

grant execute on function guardar_salario_general(jsonb) to authenticated;

grant execute on function latido(text,boolean,boolean,text) to authenticated;

grant execute on function crear_token_widget(boolean) to authenticated;

grant execute on function chambea_private.estado_hoja() to anon;

grant execute on function chambea_private.estado_hoja() to authenticated;

grant execute on function aviso_hoja() to authenticated;

grant execute on function chambea_private.recordar_hoja() to anon;

grant execute on function chambea_private.recordar_hoja() to authenticated;

grant execute on function widget_dia(text) to anon;

grant execute on function widget_dia(text) to authenticated;

grant all on all tables in schema chambea, chambea_private to service_role;
grant all on all sequences in schema chambea, chambea_private to service_role;
grant execute on all functions in schema chambea, chambea_private to service_role;

-- Disparador en auth.users (nombre propio para no chocar con el de la tiendita)
create trigger al_crear_usuario_chambea after insert on auth.users
  for each row execute function chambea_private.nuevo_usuario();

-- Avisos en tiempo real
alter publication supabase_realtime add table chambea.notificaciones;
