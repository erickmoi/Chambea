-- 034 · Recordatorio para cambiar la hoja oficial del puente cada mes
--  · El último día de cada mes: notificación a los administradores para cambiar HOJA_ID en Apps Script.
--  · Cualquier día (incluido el 1.º) en que la hoja que manda el puente ya no traiga los días de hoy:
--    notificación de que la hoja sigue en el mes anterior (como pasó con diciembre).
--  · Un solo aviso por día, desde las 7:00 a. m.; también se muestra dentro de la app (public.aviso_hoja).

alter table public.ajustes add column if not exists hoja_recordada date;

-- Hasta qué día llega la hoja que mandó el puente la última vez (la sección que menos llega)
create or replace function private.estado_hoja()
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare
  v_hoy date := (now() at time zone 'America/El_Salvador')::date;
  v_hasta date;
  v_meses text[] := array['enero','febrero','marzo','abril','mayo','junio','julio','agosto','septiembre','octubre','noviembre','diciembre'];
  v_fin boolean;
begin
  select min((s ->> 'hasta')::date) into v_hasta
    from public.ajustes a, jsonb_array_elements(coalesce(a.sync_resumen -> 'secciones', '[]'::jsonb)) s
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
$$;

-- Para la app: qué aviso mostrar a un administrador (null para los demás o si no hay nada)
create or replace function public.aviso_hoja()
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare v jsonb;
begin
  if not private.es_admin() then return null; end if;
  v := private.estado_hoja();
  if (v ->> 'vencida')::boolean then return v || jsonb_build_object('tipo', 'vencida'); end if;
  if (v ->> 'fin_mes')::boolean then return v || jsonb_build_object('tipo', 'fin_mes'); end if;
  return null;
end;
$$;
revoke execute on function public.aviso_hoja() from public, anon;
grant execute on function public.aviso_hoja() to authenticated;

-- Cada hora (desde tareas_hora): una notificación por día como máximo
create or replace function private.recordar_hoja()
returns void language plpgsql security definer set search_path = '' as $$
declare
  v jsonb := private.estado_hoja();
  v_hoy date := (v ->> 'hoy')::date;
begin
  if extract(hour from now() at time zone 'America/El_Salvador') < 7 then return; end if;
  if (select hoja_recordada from public.ajustes where id = 1) is not distinct from v_hoy then return; end if;

  if (v ->> 'vencida')::boolean then
    perform private.notificar_admins('hoja_mes', 'La hoja oficial sigue en el mes anterior',
      'El puente solo trae hasta el ' || to_char((v ->> 'hasta')::date, 'DD/MM') || '. Pon el ID de la hoja de '
      || (v ->> 'mes_actual') || ' en HOJA_ID (script.google.com) y ejecuta instalar.', '/?vista=admin');
  elsif (v ->> 'fin_mes')::boolean then
    perform private.notificar_admins('hoja_mes', 'Mañana empieza ' || (v ->> 'mes_proximo'),
      'Cuando salga la hoja de ' || (v ->> 'mes_proximo') || ', pon su ID en HOJA_ID del puente (script.google.com) y ejecuta instalar.',
      '/?vista=admin');
  else
    return;
  end if;
  update public.ajustes set hoja_recordada = v_hoy where id = 1;
end;
$$;

-- Engancharlo a la tarea de cada hora
do $$
declare d text; n text;
begin
  d := pg_get_functiondef('private.tareas_hora'::regproc);
  if position('recordar_hoja' in d) > 0 then return; end if;
  n := replace(d, '  perform private.revisar_salud();', '  perform private.recordar_hoja();
  perform private.revisar_salud();');
  if n = d then raise exception 'no se pudo ajustar tareas_hora'; end if;
  execute n;
end $$;

-- Revisión de salud: la hoja también está mal si ya no trae los días de hoy
-- (búsqueda flexible: no depende de espacios ni saltos de línea; si no la encuentra, sigue sin detener nada)
do $$
declare d text; n text;
begin
  d := pg_get_functiondef('private.revisar_salud'::regproc);
  if position('estado_hoja' in d) > 0 then return; end if;
  n := regexp_replace(d,
    $re$'estado',\s*case\s+when\s+v_a\.sync_ultima\s+is\s+null\s+or\s+v_a\.sync_ultima\s*<\s*now\(\)\s*-\s*interval\s+'3 hours'\s+then\s+'aviso'\s+else\s+'ok'\s+end,\s*'detalle',\s*case\s+when\s+v_a\.sync_ultima\s+is\s+null\s+then\s+'Sin sincronizar'$re$,
    $b$'estado', case when v_a.sync_ultima is null or v_a.sync_ultima < now() - interval '3 hours'
                       or (private.estado_hoja() ->> 'vencida')::boolean then 'aviso' else 'ok' end,
    'detalle', case when v_a.sync_ultima is null then 'Sin sincronizar'
                    when (private.estado_hoja() ->> 'vencida')::boolean
                      then 'La hoja solo llega al ' || to_char((private.estado_hoja() ->> 'hasta')::date, 'DD/MM') || ': cambia HOJA_ID del puente'$b$);
  if n = d then
    raise notice 'Revisión de salud sin cambios (no se encontró el bloque de la hoja); el recordatorio funciona igual.';
    return;
  end if;
  execute n;
end $$;

-- Comprobación: debe salir una fila con todo en true
select position('recordar_hoja' in pg_get_functiondef('private.tareas_hora'::regproc)) > 0 as recordatorio_enganchado,
       to_regprocedure('public.aviso_hoja()') is not null as aviso_en_app,
       position('estado_hoja' in pg_get_functiondef('private.revisar_salud'::regproc)) > 0 as salud_revisa_hoja;
