-- =====================================================================
--  Prototipo: app de entrenamiento kinésico
--  Script 3: permite eliminar ejercicios del catálogo.
--
--  Solo para proyectos creados con la primera versión del script 1
--  (antes del 4 de diciembre de 2026, 16:30). Ejecútalo una sola vez.
--
--  Si el ejercicio no se usa en ninguna rutina ni en el historial, se
--  borra. Si se usa, la app lo archiva: desaparece del catálogo pero se
--  conserva en las rutinas y en el historial de sesiones.
-- =====================================================================

alter table public.ejercicios
  add column if not exists archivado boolean not null default false;

-- El nombre solo debe ser único entre los ejercicios no archivados.
drop index if exists public.ejercicios_nombre_unico;
create unique index ejercicios_nombre_unico
  on public.ejercicios (lower(btrim(nombre)))
  where not archivado;

grant delete on public.ejercicios to authenticated;

drop policy if exists "ejercicios: eliminar" on public.ejercicios;
create policy "ejercicios: eliminar"
  on public.ejercicios for delete to authenticated
  using ((select privado.es_kinesiologa()));
