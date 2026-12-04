-- =====================================================================
--  Prototipo: app de entrenamiento kinésico
--  Script 4: registro de la aceptación para participar en la prueba.
--
--  Ejecútalo en un proyecto que ya tiene el script 1. Los proyectos
--  nuevos no lo necesitan: el script 1 ya trae esta tabla.
--  Se puede ejecutar más de una vez sin problema.
--
--  Cada aceptación guarda quién, qué texto (tipo y versión) y cuándo.
--  No se edita ni se borra desde la app: es un registro.
-- =====================================================================

create table if not exists public.consentimientos (
  id           uuid primary key default gen_random_uuid(),
  usuario_id   uuid not null default auth.uid() references public.perfiles (id) on delete cascade,
  tipo         text not null check (tipo in ('prototipo')),
  version      text not null check (length(btrim(version)) > 0),
  aceptado_en  timestamptz not null default now(),
  unique (usuario_id, tipo, version)
);

create index if not exists consentimientos_usuario_idx
  on public.consentimientos (usuario_id, aceptado_en desc);

alter table public.consentimientos enable row level security;

-- Desde la app solo se puede leer y aceptar. Quién y cuándo los fija la
-- base de datos.
revoke all on public.consentimientos from anon, authenticated;
grant select on public.consentimientos to authenticated;
grant insert (tipo, version) on public.consentimientos to authenticated;

drop policy if exists "consentimientos: ver los propios y los de mis pacientes"
  on public.consentimientos;
create policy "consentimientos: ver los propios y los de mis pacientes"
  on public.consentimientos for select to authenticated
  using (
    usuario_id = (select auth.uid())
    or exists (
      select 1 from public.pacientes p
      where p.usuario_id = consentimientos.usuario_id
        and p.kinesiologa_id = (select auth.uid())
    )
  );

drop policy if exists "consentimientos: aceptar el propio" on public.consentimientos;
create policy "consentimientos: aceptar el propio"
  on public.consentimientos for insert to authenticated
  with check (usuario_id = (select auth.uid()));
