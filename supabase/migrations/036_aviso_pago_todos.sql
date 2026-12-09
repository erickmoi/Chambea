-- 036 · El aviso "¡Hoy es día de pago!" llega a todo el equipo (aunque la pestaña Salario siga oculta).
--  Solo a quien tuvo turnos de ese tipo (planilla en los últimos 45 días, SP el mes anterior).
do $$
declare d text; n text;
begin
  d := pg_get_functiondef('private.aviso_pago'::regproc);
  n := regexp_replace(d, 'v_todos\s*:=\s*coalesce\(\(select \(pestanas ->> ''salario''\)::boolean from public\.ajustes where id = 1\), false\);',
                         'v_todos := true; -- desde la 036: para todo el equipo');
  if n = d and position('v_todos := true' in d) = 0 then raise exception 'No se encontró la regla de quién recibe el aviso de pago.'; end if;
  -- El texto ya no manda a Salario (sigue oculta para el equipo): el detalle está en el contador de Inicio
  n := replace(n, ' Mira el detalle en Salario.', ' Mira el monto en Inicio.');
  n := replace(n, '''/?vista=salario''', '''/?vista=inicio''');
  if n <> d then execute n; end if;
end $$;

-- Comprobación: debe salir true
select position('v_todos := true' in pg_get_functiondef('private.aviso_pago'::regproc)) > 0 as aviso_para_todos;
