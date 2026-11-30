-- 032 · Cálculo de salario y pestañas visibles
--  · ajustes.pestanas: qué pestañas ve el equipo ({"permutas": false, "salario": false} = solo admins)
--  · ajustes.salario_config: tarifas, porcentajes, tope ISSS, tabla de renta y festivos extra por defecto (admin)
--  · perfiles.salario_config: ajustes personales de cada quien (sueldo base, tarifas)
--  · pagos: cálculos guardados/editados por persona (cada quien los suyos; la administración ve todos)

alter table public.ajustes
  add column if not exists pestanas jsonb not null default '{"permutas": false, "salario": false}'::jsonb,
  add column if not exists salario_config jsonb not null default '{}'::jsonb;
update public.ajustes set pestanas = '{"permutas": false, "salario": false}'::jsonb where id = 1;

alter table public.perfiles add column if not exists salario_config jsonb not null default '{}'::jsonb;

create table if not exists public.pagos (
  id bigint generated always as identity primary key,
  persona_id bigint not null references public.personas(id) on delete cascade,
  tipo text not null check (tipo in ('planilla', 'sp')),
  clave date not null,                -- fecha de pago calculada (identifica el pago)
  fecha_pago date not null,           -- la que el usuario deja (puede cambiarla)
  datos jsonb not null default '{}'::jsonb,    -- ajustes: festivos, permisos, horas manuales, base, ISSS previo, extras SP…
  resumen jsonb not null default '{}'::jsonb,  -- total, ISSS, AFP, ISR, descuentos, neto (para historial y gráfica)
  creado_por uuid references public.perfiles(id) on delete set null,
  creado timestamptz not null default now(),
  actualizado timestamptz not null default now(),
  unique (persona_id, tipo, clave)
);
alter table public.pagos enable row level security;
revoke all on public.pagos from anon;
grant select on public.pagos to authenticated;
drop policy if exists pagos_leer on public.pagos;
create policy pagos_leer on public.pagos for select to authenticated
  using (persona_id = (select private.mi_persona()) or (select private.es_admin()));

-- ¿Puede ver/editar el salario de esa persona?
create or replace function private.puede_salario(p_persona bigint)
returns boolean language sql stable security definer set search_path = '' as $$
  select p_persona is not null and (p_persona = private.mi_persona() or private.es_admin());
$$;

-- Todo lo necesario para calcular: configuración general + personal + pagos guardados
create or replace function public.salario_datos(p_persona bigint default null)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare v_p bigint := coalesce(p_persona, private.mi_persona());
begin
  if not private.puede_salario(v_p) then raise exception 'No puedes ver ese salario.'; end if;
  return jsonb_build_object(
    'general', (select salario_config from public.ajustes where id = 1),
    'personal', coalesce((select salario_config from public.perfiles where persona_id = v_p order by creado limit 1), '{}'::jsonb),
    'tiene_cuenta', exists (select 1 from public.perfiles where persona_id = v_p),
    'guardados', coalesce((select jsonb_agg(jsonb_build_object('id', id, 'tipo', tipo, 'clave', clave, 'fecha_pago', fecha_pago,
        'datos', datos, 'resumen', resumen, 'actualizado', actualizado) order by clave)
      from public.pagos where persona_id = v_p), '[]'::jsonb));
end;
$$;
grant execute on function public.salario_datos(bigint) to authenticated;

create or replace function public.guardar_pago(p_persona bigint, p_tipo text, p_clave date, p_fecha_pago date,
  p_datos jsonb, p_resumen jsonb)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if not private.puede_salario(p_persona) then raise exception 'No puedes editar ese salario.'; end if;
  if p_tipo not in ('planilla', 'sp') then raise exception 'Tipo no válido.'; end if;
  insert into public.pagos (persona_id, tipo, clave, fecha_pago, datos, resumen, creado_por)
  values (p_persona, p_tipo, p_clave, coalesce(p_fecha_pago, p_clave), coalesce(p_datos, '{}'), coalesce(p_resumen, '{}'), (select auth.uid()))
  on conflict (persona_id, tipo, clave) do update
     set fecha_pago = excluded.fecha_pago, datos = excluded.datos, resumen = excluded.resumen, actualizado = now();
end;
$$;
grant execute on function public.guardar_pago(bigint, text, date, date, jsonb, jsonb) to authenticated;

create or replace function public.borrar_pago(p_persona bigint, p_tipo text, p_clave date)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if not private.puede_salario(p_persona) then raise exception 'No puedes editar ese salario.'; end if;
  delete from public.pagos where persona_id = p_persona and tipo = p_tipo and clave = p_clave;
end;
$$;
grant execute on function public.borrar_pago(bigint, text, date) to authenticated;

-- Ajustes personales (sueldo base / tarifas propias)
create or replace function public.guardar_salario_personal(p_persona bigint, p_config jsonb)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if not private.puede_salario(p_persona) then raise exception 'No puedes editar ese salario.'; end if;
  update public.perfiles set salario_config = coalesce(p_config, '{}') where persona_id = p_persona;
  if not found then raise exception 'Esa persona todavía no tiene cuenta.'; end if;
end;
$$;
grant execute on function public.guardar_salario_personal(bigint, jsonb) to authenticated;

-- Administración: tarifas por defecto y pestañas visibles
create or replace function public.guardar_salario_general(p_config jsonb)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if not private.es_admin() then raise exception 'Solo la administración.'; end if;
  update public.ajustes set salario_config = coalesce(p_config, '{}') where id = 1;
end;
$$;
grant execute on function public.guardar_salario_general(jsonb) to authenticated;

create or replace function public.guardar_pestanas(p_pestanas jsonb)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if not private.es_admin() then raise exception 'Solo la administración.'; end if;
  update public.ajustes set pestanas = jsonb_build_object(
    'permutas', coalesce((p_pestanas ->> 'permutas')::boolean, true),
    'salario', coalesce((p_pestanas ->> 'salario')::boolean, false)) where id = 1;
end;
$$;
grant execute on function public.guardar_pestanas(jsonb) to authenticated;

-- Con Permutas oculta, el equipo no publica ni recibe avisos de solicitudes (la administración sí puede probar)
create or replace function private.permutas_activas()
returns boolean language sql stable security definer set search_path = '' as $$
  select coalesce((select (pestanas ->> 'permutas')::boolean from public.ajustes where id = 1), true) or private.es_admin();
$$;
do $$
declare d text; n text;
begin
  d := pg_get_functiondef('public.publicar_solicitud'::regproc);
  n := replace(d, 'if p_turno_id is null then raise exception ''Elige el turno.''; end if;',
                  'if p_turno_id is null then raise exception ''Elige el turno.''; end if;
  if not private.permutas_activas() then raise exception ''Las permutas están desactivadas por ahora.''; end if;');
  -- aunque un admin publique para probar, el equipo no recibe el aviso mientras esté oculta
  n := replace(n, 'where pe.id <> v_p and private.puede_tomar(pe.id, v_sec, v_fun)',
                  'where pe.id <> v_p and private.puede_tomar(pe.id, v_sec, v_fun)
       and coalesce((select (a.pestanas ->> ''permutas'')::boolean from public.ajustes a where a.id = 1), true)');
  if n = d or position('pestanas' in n) = 0 then raise exception 'no se pudo ajustar publicar_solicitud'; end if;
  execute n;
end $$;

revoke all on function private.puede_salario(bigint), private.permutas_activas() from public, anon, authenticated;
revoke execute on function public.salario_datos(bigint), public.guardar_pago(bigint,text,date,date,jsonb,jsonb), public.borrar_pago(bigint,text,date),
  public.guardar_salario_personal(bigint,jsonb), public.guardar_salario_general(jsonb), public.guardar_pestanas(jsonb) from public, anon;
