-- 035 · Widget del día, resumen pre-semanal y aviso de día de pago
--  · perfiles.widget_token: enlace personal (sin iniciar sesión) para el widget del iPhone.
--    public.widget_dia(p_token) devuelve solo el turno de hoy/próximo con sus pausas.
--  · Resumen pre-semanal: el domingo a las 6 p. m. cada quien recibe sus turnos de la semana que viene
--    (se puede apagar en Cuenta: perfiles.resumen_semanal).
--  · "Hoy es día de pago": 7 a. m. del día de pago de planilla (exacto) o SP (fecha estimada),
--    solo a quien puede ver la pestaña Salario y tiene turnos de ese tipo.

alter table public.perfiles
  add column if not exists widget_token text unique,
  add column if not exists resumen_semanal boolean not null default true;
alter table public.ajustes
  add column if not exists resumen_semana date,
  add column if not exists pago_avisado date;

-- ---------------------------------------------------------------- widget
create or replace function public.crear_token_widget(p_nuevo boolean default false)
returns text language plpgsql security definer set search_path = '' as $$
declare v_yo uuid := (select auth.uid()); v_t text;
begin
  if v_yo is null then raise exception 'Inicia sesión.'; end if;
  select widget_token into v_t from public.perfiles where id = v_yo;
  if v_t is null or p_nuevo then
    v_t := replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', '');
    update public.perfiles set widget_token = v_t where id = v_yo;
  end if;
  return v_t;
end;
$$;
revoke execute on function public.crear_token_widget(boolean) from public, anon;
grant execute on function public.crear_token_widget(boolean) to authenticated;

create or replace function private.turno_widget(t public.turnos)
returns jsonb language sql stable set search_path = '' as $$
  select jsonb_build_object(
    'fecha', t.fecha,
    'seccion', case t.seccion when 'sp' then 'SP' else 'Planilla' end,
    'funcion', t.funcion,
    'horario', private.texto_horario(t.etiqueta),
    'inicio', t.inicio, 'fin', t.fin,
    'comida', case when t.comida is not null then private.texto_horario(t.comida) end,
    'comida_tipo', case when t.comida is null then null
                        when split_part(t.comida, ':', 1)::int >= 17 or split_part(t.comida, ':', 1)::int < 5 then 'Cena' else 'Almuerzo' end,
    'descanso', case when t.descanso is not null then private.texto_horario(t.descanso) end);
$$;

-- Sin sesión: el token es la llave. Devuelve solo lo del día (nada de otras personas).
create or replace function public.widget_dia(p_token text)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare v_p public.perfiles; v_hoy date := (now() at time zone 'America/El_Salvador')::date; v_nombre text;
begin
  if p_token is null or length(p_token) < 40 then return jsonb_build_object('error', 'Enlace no válido'); end if;
  select * into v_p from public.perfiles where widget_token = p_token and activo and aprobado;
  if v_p.id is null or v_p.persona_id is null then return jsonb_build_object('error', 'Enlace no válido'); end if;
  select split_part(coalesce(v_p.nombre, pe.nombre), ' ', 1) into v_nombre from public.personas pe where pe.id = v_p.persona_id;
  return jsonb_build_object(
    'nombre', initcap(v_nombre),
    'hoy', v_hoy,
    'actualizado', now(),
    'termino_hoy', exists (select 1 from public.turnos t where t.persona_id = v_p.persona_id and not t.anulado
                            and t.fecha = v_hoy and t.fin <= now()),
    -- turnos que siguen vigentes hoy (en curso o por empezar), incluida la noche de ayer que termina hoy
    'turnos', coalesce((select jsonb_agg(private.turno_widget(t) order by t.inicio)
                          from public.turnos t
                         where t.persona_id = v_p.persona_id and not t.anulado and t.fin > now()
                           and t.inicio < ((v_hoy + 1)::timestamp at time zone 'America/El_Salvador')), '[]'::jsonb),
    'proximo', (select private.turno_widget(t) from public.turnos t
                 where t.persona_id = v_p.persona_id and not t.anulado
                   and t.inicio >= ((v_hoy + 1)::timestamp at time zone 'America/El_Salvador')
                 order by t.inicio limit 1));
end;
$$;
revoke execute on function public.widget_dia(text) from public;
grant execute on function public.widget_dia(text) to anon, authenticated;

-- ---------------------------------------------------------------- resumen pre-semanal (domingo 6 p. m.)
create or replace function private.resumen_semanal()
returns void language plpgsql security definer set search_path = '' as $$
declare
  v_ahora timestamp := now() at time zone 'America/El_Salvador';
  v_lunes date := (v_ahora::date + 1);
  v_x record;
  v_dias text[] := array['Dom','Lun','Mar','Mié','Jue','Vie','Sáb'];
begin
  if extract(dow from v_ahora) <> 0 or extract(hour from v_ahora) < 18 then return; end if;
  if (select resumen_semana from public.ajustes where id = 1) is not distinct from v_lunes then return; end if;
  update public.ajustes set resumen_semana = v_lunes where id = 1;

  for v_x in
    select t.persona_id, count(*) as n,
           round(sum(extract(epoch from t.fin - t.inicio)) / 3600) as horas,
           string_agg(v_dias[extract(dow from t.fecha)::int + 1] || ' ' || replace(replace(private.texto_horario(t.etiqueta), ' AM', 'A'), ' PM', 'P')
                      || case when t.seccion = 'sp' then ' SP' else '' end, ' · ' order by t.inicio) as lista
      from public.turnos t
     where t.fecha between v_lunes and v_lunes + 6 and not t.anulado
       and exists (select 1 from public.perfiles p where p.persona_id = t.persona_id and p.activo and p.aprobado and p.resumen_semanal)
     group by t.persona_id
  loop
    perform private.notificar_persona(v_x.persona_id, 'resumen_semanal',
      'Tu semana: ' || v_x.n || case when v_x.n = 1 then ' turno' else ' turnos' end || ' · ' || v_x.horas || ' h',
      v_x.lista, '/?vista=horario');
  end loop;
end;
$$;

-- ---------------------------------------------------------------- hoy es día de pago (7 a. m.)
-- Mismas reglas que la pestaña Salario: planilla el 15 y el 30 (o último día), SP el 15; sábado o domingo pasa al viernes.
create or replace function private.dia_habil(d date)
returns date language sql immutable set search_path = '' as $$
  select case extract(dow from d) when 6 then d - 1 when 0 then d - 2 else d end;
$$;

create or replace function private.aviso_pago()
returns void language plpgsql security definer set search_path = '' as $$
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
  if (select pago_avisado from public.ajustes where id = 1) is not distinct from v_hoy then return; end if;
  v_planilla := v_hoy in (private.dia_habil(v_mes + 14), private.dia_habil(least(v_mes + 29, v_fin)));
  v_sp := v_hoy = private.dia_habil(v_mes + 14);
  if not v_planilla and not v_sp then return; end if;
  update public.ajustes set pago_avisado = v_hoy where id = 1;
  -- Mientras Salario esté oculto para el equipo, solo lo reciben los administradores
  v_todos := coalesce((select (pestanas ->> 'salario')::boolean from public.ajustes where id = 1), false);

  for v_x in
    select p.persona_id,
           v_planilla and exists (select 1 from public.turnos t where t.persona_id = p.persona_id and t.seccion = 'planilla'
                                     and t.fecha between v_hoy - 45 and v_hoy) as pl,
           v_sp and exists (select 1 from public.turnos t where t.persona_id = p.persona_id and t.seccion = 'sp'
                               and t.fecha between (v_mes - interval '1 month')::date and v_mes - 1) as sp
      from public.perfiles p
     where p.activo and p.aprobado and p.persona_id is not null
       and (v_todos or p.rol in ('admin', 'superadmin'))
  loop
    if v_x.pl or v_x.sp then
      perform private.notificar_persona(v_x.persona_id, 'dia_pago', '¡Hoy es día de pago!',
        case when v_x.pl and v_x.sp then 'Planilla y Servicios Profesionales (fecha estimada). Mira el detalle en Salario.'
             when v_x.pl then 'Pago de planilla. Mira el detalle en Salario.'
             else 'Servicios Profesionales (fecha estimada, puede variar). Mira el detalle en Salario.' end,
        '/?vista=salario');
    end if;
  end loop;
end;
$$;

-- ---------------------------------------------------------------- enganchar a la tarea de cada hora
create or replace function private.tareas_extra()
returns void language plpgsql security definer set search_path = '' as $$
begin
  begin perform private.resumen_semanal(); exception when others then raise warning 'resumen_semanal: %', sqlerrm; end;
  begin perform private.aviso_pago(); exception when others then raise warning 'aviso_pago: %', sqlerrm; end;
end;
$$;

do $$
declare d text; n text;
begin
  d := pg_get_functiondef('private.tareas_hora'::regproc);
  if position('tareas_extra' in d) > 0 then return; end if;
  n := regexp_replace(d, 'perform\s+private\.revisar_salud\(\);', 'perform private.tareas_extra();
  perform private.revisar_salud();');
  if n = d then raise exception 'No se encontró dónde enganchar las tareas nuevas en tareas_hora.'; end if;
  execute n;
end $$;

revoke all on function private.turno_widget(public.turnos), private.resumen_semanal(), private.aviso_pago(),
  private.tareas_extra(), private.dia_habil(date) from public, anon, authenticated;

-- ---------------------------------------------------------------- para la pantalla Cuenta
create or replace function public.mi_widget()
returns jsonb language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('token', widget_token, 'resumen_semanal', resumen_semanal)
    from public.perfiles where id = (select auth.uid());
$$;
create or replace function public.guardar_resumen_semanal(p_activo boolean)
returns void language sql security definer set search_path = '' as $$
  update public.perfiles set resumen_semanal = coalesce(p_activo, true) where id = (select auth.uid());
$$;
revoke execute on function public.mi_widget(), public.guardar_resumen_semanal(boolean) from public, anon;
grant execute on function public.mi_widget(), public.guardar_resumen_semanal(boolean) to authenticated;

-- Comprobación: debe salir una fila con todo en true
select position('tareas_extra' in pg_get_functiondef('private.tareas_hora'::regproc)) > 0 as tareas_enganchadas,
       to_regprocedure('public.widget_dia(text)') is not null as widget_listo,
       exists (select 1 from information_schema.columns where table_schema = 'public' and table_name = 'perfiles' and column_name = 'resumen_semanal') as resumen_listo;
