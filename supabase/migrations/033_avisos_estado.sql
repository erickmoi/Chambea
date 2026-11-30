-- 033 · Avisos: saber por qué a alguien no le llegan
--  · perfiles.avisos_estado: lo que reporta el teléfono al abrir la app
--    (activo · inactivo = nunca los activó · bloqueado = los negó en el teléfono · no-soportado · instalar = iPhone sin instalar)
--  · notificaciones.push_enviados: a cuántos teléfonos llegó; si fueron 0, el aviso cuenta como fallido

alter table public.perfiles
  add column if not exists avisos_estado text,
  add column if not exists avisos_estado_fecha timestamptz;
alter table public.notificaciones add column if not exists push_enviados integer;

drop function if exists public.latido(text, boolean, boolean);
create or replace function public.latido(p_version text default null, p_instalada boolean default null,
  p_abrir boolean default false, p_avisos text default null)
returns void language plpgsql security definer set search_path = '' as $$
declare v_yo uuid := (select auth.uid());
begin
  if v_yo is null then return; end if;
  update public.perfiles set ultima_vez = now(),
         ultima_version = coalesce(left(p_version, 20), ultima_version),
         instalada = coalesce(p_instalada, instalada),
         aperturas = aperturas + case when p_abrir then 1 else 0 end,
         avisos_estado = coalesce(left(p_avisos, 20), avisos_estado),
         avisos_estado_fecha = case when p_avisos is not null then now() else avisos_estado_fecha end
   where id = v_yo;
  insert into public.actividad_dias (perfil_id, fecha)
  values (v_yo, (now() at time zone 'America/El_Salvador')::date)
  on conflict do nothing;
end;
$$;
revoke execute on function public.latido(text, boolean, boolean, text) from public, anon;
grant execute on function public.latido(text, boolean, boolean, text) to authenticated;

-- Reintentos: además del código 200, se mira cuántos teléfonos recibieron el aviso
create or replace function private.reintentar_push()
returns void language plpgsql security definer set search_path = '' as $$
declare v record; v_n integer;
begin
  for v in
    select n.id, n.push_intentos, n.creado, r.status_code, r.content, (r.id is not null) as hay_respuesta,
           exists (select 1 from net.http_request_queue q where q.id = n.push_req) as en_cola
      from public.notificaciones n
      left join net._http_response r on r.id = n.push_req
     where n.push_req is not null and n.push_ok is null and n.creado > now() - interval '2 hours'
  loop
    if v.status_code between 200 and 299 then
      v_n := case when v.content ~ '"enviados"\s*:\s*\d+' then (substring(v.content from '"enviados"\s*:\s*(\d+)'))::int end;
      update public.notificaciones set push_ok = coalesce(v_n, 1) > 0, push_enviados = v_n where id = v.id;
    elsif v.en_cola then
      continue;
    elsif v.hay_respuesta or v.creado < now() - interval '3 minutes' then
      if v.push_intentos >= 3 then
        update public.notificaciones set push_ok = false where id = v.id;
      else
        perform private.mandar_push(v.id);
      end if;
    end if;
  end loop;
end;
$$;

-- Panel de administración: el estado de avisos de cada persona
do $$
declare d text; n text;
begin
  d := pg_get_functiondef('public.actividad_admin'::regproc);
  n := replace(d, '''avisos'', exists (select 1 from public.push_suscripciones s where s.perfil_id = p.id),',
                  '''avisos'', exists (select 1 from public.push_suscripciones s where s.perfil_id = p.id),
        ''avisos_estado'', p.avisos_estado, ''avisos_estado_fecha'', p.avisos_estado_fecha,');
  if n = d then raise exception 'no se pudo ajustar actividad_admin'; end if;
  execute n;
end $$;
