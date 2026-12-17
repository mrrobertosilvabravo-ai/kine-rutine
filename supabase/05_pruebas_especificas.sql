-- =====================================================================
--  Prototipo: app de entrenamiento kinésico
--  Script 5: pruebas específicas de la evaluación (equilibrio, velocidad,
--  estabilidad, etc.).
--
--  Ejecútalo en un proyecto que ya tiene el script 1. Los proyectos
--  nuevos no lo necesitan: el script 1 ya trae esta tabla.
--  Se puede ejecutar más de una vez sin problema.
--
--  Igual que los diagnósticos y lesiones: la kinesióloga las escribe y el
--  paciente solo las lee.
-- =====================================================================

create table if not exists public.pruebas_especificas (
  id             uuid primary key default gen_random_uuid(),
  evaluacion_id  uuid not null references public.evaluaciones (id) on delete cascade,
  capacidad      text not null check (capacidad in (
                   'equilibrio', 'estabilidad', 'velocidad', 'fuerza',
                   'movilidad', 'resistencia', 'coordinacion', 'otra')),
  nombre         text not null check (length(btrim(nombre)) > 0), -- nombre de la prueba
  resultado      text,                                             -- «12 s», «45 cm», «4/5»
  observaciones  text,
  orden          int not null default 0,
  creado_en      timestamptz not null default now()
);

create index if not exists pruebas_especificas_evaluacion_idx
  on public.pruebas_especificas (evaluacion_id, orden);

alter table public.pruebas_especificas enable row level security;

revoke all on public.pruebas_especificas from anon, authenticated;
grant select, insert, update, delete on public.pruebas_especificas to authenticated;

drop policy if exists "pruebas: ver" on public.pruebas_especificas;
create policy "pruebas: ver"
  on public.pruebas_especificas for select to authenticated
  using (privado.puede_ver_paciente(privado.paciente_de_evaluacion(evaluacion_id)));

drop policy if exists "pruebas: crear" on public.pruebas_especificas;
create policy "pruebas: crear"
  on public.pruebas_especificas for insert to authenticated
  with check (privado.es_mi_paciente(privado.paciente_de_evaluacion(evaluacion_id)));

drop policy if exists "pruebas: editar" on public.pruebas_especificas;
create policy "pruebas: editar"
  on public.pruebas_especificas for update to authenticated
  using (privado.es_mi_paciente(privado.paciente_de_evaluacion(evaluacion_id)))
  with check (privado.es_mi_paciente(privado.paciente_de_evaluacion(evaluacion_id)));

drop policy if exists "pruebas: eliminar" on public.pruebas_especificas;
create policy "pruebas: eliminar"
  on public.pruebas_especificas for delete to authenticated
  using (privado.es_mi_paciente(privado.paciente_de_evaluacion(evaluacion_id)));
