-- 037 · Los avisos de horario llegan solo a quien tuvo cambios
--  Antes, cada sincronización con cambios mandaba "Horario sincronizado" a todos los administradores,
--  aunque su horario no hubiera cambiado. Ahora solo quedan los avisos personales de actualizar_hoja
--  ("Tu horario cambió", "Cambió tu almuerzo/cena o descanso"). El resumen sigue en Admin → Panel.
do $$
declare d text; n text;
begin
  d := pg_get_functiondef('public.sincronizar_hoja'::regproc);
  if position('if false then' in d) > 0 then return; end if; -- ya aplicada
  n := regexp_replace(d, 'if\s+v_cambios\s*>\s*0\s+then(\s+perform\s+private\.notificar_admins\(''sincronizacion'')',
                         'if false then -- 037: sin aviso general; cada persona recibe solo el suyo\1');
  if n = d then raise exception 'No se encontró el aviso general de sincronización.'; end if;
  execute n;
end $$;

-- Comprobación: debe salir true
select position('if false then' in pg_get_functiondef('public.sincronizar_hoja'::regproc)) > 0 as solo_avisos_personales;
