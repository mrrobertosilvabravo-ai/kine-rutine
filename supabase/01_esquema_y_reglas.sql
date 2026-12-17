-- =====================================================================
--  Prototipo: app de entrenamiento kinésico
--  Script 1 de 2: tablas, reglas de acceso por fila (RLS) y vínculo
--  paciente-correo.
--
--  Cómo usarlo: en Supabase, abre "SQL Editor", pega todo este archivo
--  y presiona "Run". Se ejecuta una sola vez en un proyecto nuevo.
--
--  Reglas que aplica la base de datos (no la app):
--    * Nadie se registra sin invitación. La kinesióloga se autoriza con
--      la tabla kinesiologas_autorizadas; el paciente queda invitado
--      cuando la kinesióloga lo crea con su correo.
--    * Cada paciente ve solo lo suyo.
--    * Cada kinesióloga ve solo a sus pacientes.
--    * El paciente registra sus sesiones; la kinesióloga solo las lee.
--    * La kinesióloga escribe evaluaciones y rutinas; el paciente solo
--      las lee.
--  Solo datos ficticios en el prototipo.
-- =====================================================================

-- Las funciones auxiliares van en un esquema que la API no publica.
create schema if not exists privado;
revoke all on schema privado from public;
grant usage on schema privado to authenticated;


-- ---------------------------------------------------------------------
-- 1. Tablas
-- ---------------------------------------------------------------------

-- Correos que pueden crear una cuenta de kinesióloga.
create table public.kinesiologas_autorizadas (
  correo     text primary key check (correo = lower(btrim(correo))),
  creado_en  timestamptz not null default now()
);

-- Un perfil por cuenta de Supabase Auth, con su rol.
create table public.perfiles (
  id         uuid primary key references auth.users (id) on delete cascade,
  correo     text not null unique,
  rol        text not null check (rol in ('kinesiologa', 'paciente')),
  nombre     text,
  creado_en  timestamptz not null default now()
);

-- La kinesióloga crea al paciente con su correo. usuario_id queda vacío
-- hasta que el paciente crea su contraseña con ese mismo correo.
create table public.pacientes (
  id                uuid primary key default gen_random_uuid(),
  kinesiologa_id    uuid not null default auth.uid() references public.perfiles (id),
  usuario_id        uuid unique references public.perfiles (id) on delete set null,
  correo            text not null unique,
  nombre            text not null check (length(btrim(nombre)) > 0),
  fecha_nacimiento  date check (fecha_nacimiento > date '1900-01-01'),
  sexo              text check (sexo in ('femenino', 'masculino', 'otro')),
  estatura_cm       numeric(5,1) check (estatura_cm between 50 and 250),
  peso_kg           numeric(5,1) check (peso_kg between 20 and 400),
  telefono          text,
  creado_en         timestamptz not null default now(),
  actualizado_en    timestamptz not null default now()
);

-- Evaluación resumida (no es la ficha clínica oficial).
create table public.evaluaciones (
  id                 uuid primary key default gen_random_uuid(),
  paciente_id        uuid not null references public.pacientes (id) on delete cascade,
  kinesiologa_id     uuid not null default auth.uid() references public.perfiles (id),
  fecha              date not null default current_date,
  tipo               text not null default 'inicial' check (tipo in ('inicial', 'reevaluacion')),
  motivo             text,
  antecedentes       text,
  objetivos          text,
  contraindicaciones text,
  creado_en          timestamptz not null default now(),
  actualizado_en     timestamptz not null default now(),
  unique (id, paciente_id)  -- permite exigir que la rutina use una evaluación del mismo paciente
);

-- Diagnósticos y lesiones de cada evaluación.
create table public.condiciones_salud (
  id             uuid primary key default gen_random_uuid(),
  evaluacion_id  uuid not null references public.evaluaciones (id) on delete cascade,
  tipo           text not null check (tipo in ('diagnostico', 'lesion')),
  descripcion    text not null check (length(btrim(descripcion)) > 0),
  zona           text,
  fecha_inicio   date,
  estado         text check (estado in ('activa', 'en_recuperacion', 'resuelta')),
  creado_en      timestamptz not null default now()
);

-- Catálogo de ejercicios (compartido; no contiene datos de pacientes).
create table public.ejercicios (
  id              uuid primary key default gen_random_uuid(),
  nombre          text not null check (length(btrim(nombre)) > 0),
  grupo_muscular  text not null,
  descripcion     text,
  video_url       text,
  -- Archivado: no aparece en el catálogo, pero se conserva en las rutinas y
  -- el historial que ya lo usan.
  archivado       boolean not null default false,
  creado_por      uuid default auth.uid() references public.perfiles (id) on delete set null,
  creado_en       timestamptz not null default now()
);
create unique index ejercicios_nombre_unico
  on public.ejercicios (lower(btrim(nombre)))
  where not archivado;

create table public.rutinas (
  id              uuid primary key default gen_random_uuid(),
  paciente_id     uuid not null references public.pacientes (id) on delete cascade,
  kinesiologa_id  uuid not null default auth.uid() references public.perfiles (id),
  evaluacion_id   uuid,
  nombre          text not null default 'Rutina',
  fecha_inicio    date not null default current_date,
  fecha_termino   date,
  activa          boolean not null default true,
  creado_en       timestamptz not null default now(),
  actualizado_en  timestamptz not null default now(),
  check (fecha_termino is null or fecha_termino >= fecha_inicio),
  foreign key (evaluacion_id, paciente_id) references public.evaluaciones (id, paciente_id)
);
-- Solo una rutina activa por paciente.
create unique index una_rutina_activa_por_paciente on public.rutinas (paciente_id) where activa;

create table public.dias_rutina (
  id         uuid primary key default gen_random_uuid(),
  rutina_id  uuid not null references public.rutinas (id) on delete cascade,
  nombre     text not null check (length(btrim(nombre)) > 0),
  orden      int not null default 0,
  creado_en  timestamptz not null default now()
);

create table public.ejercicios_planificados (
  id            uuid primary key default gen_random_uuid(),
  dia_id        uuid not null references public.dias_rutina (id) on delete cascade,
  ejercicio_id  uuid not null references public.ejercicios (id),
  series        int not null check (series between 1 and 20),
  repeticiones  text not null check (length(btrim(repeticiones)) > 0), -- "12", "8-10", "30 s"
  peso_kg       numeric(6,2) check (peso_kg >= 0),
  descanso_seg  int check (descanso_seg between 0 and 900),
  indicaciones  text,
  orden         int not null default 0,
  creado_en     timestamptz not null default now()
);

-- Si la kinesióloga borra un día o un ejercicio de la rutina, el
-- historial del paciente se conserva (las referencias quedan vacías).
create table public.sesiones (
  id           uuid primary key default gen_random_uuid(),
  paciente_id  uuid not null references public.pacientes (id) on delete cascade,
  dia_id       uuid references public.dias_rutina (id) on delete set null,
  fecha        timestamptz not null default now(),
  comentario   text,
  creado_en    timestamptz not null default now()
);

create table public.series_realizadas (
  id                        uuid primary key default gen_random_uuid(),
  sesion_id                 uuid not null references public.sesiones (id) on delete cascade,
  ejercicio_planificado_id  uuid references public.ejercicios_planificados (id) on delete set null,
  ejercicio_id              uuid not null references public.ejercicios (id), -- se completa solo
  numero_serie              int not null check (numero_serie between 1 and 50),
  repeticiones              int check (repeticiones between 0 and 1000),
  peso_kg                   numeric(6,2) check (peso_kg >= 0),
  dolor                     int check (dolor between 0 and 10),
  comentario                text,
  creado_en                 timestamptz not null default now(),
  unique (sesion_id, ejercicio_planificado_id, numero_serie)
);

-- Índices para las consultas habituales.
create index on public.pacientes (kinesiologa_id);
create index on public.evaluaciones (paciente_id, fecha desc);
create index on public.condiciones_salud (evaluacion_id);
create index on public.rutinas (paciente_id);
create index on public.dias_rutina (rutina_id, orden);
create index on public.ejercicios_planificados (dia_id, orden);
create index on public.ejercicios_planificados (ejercicio_id);
create index on public.sesiones (paciente_id, fecha desc);
create index on public.sesiones (dia_id);
create index on public.series_realizadas (sesion_id);
create index on public.series_realizadas (ejercicio_id);
create index on public.series_realizadas (ejercicio_planificado_id);


-- ---------------------------------------------------------------------
-- 2. Funciones auxiliares para las reglas de acceso
--    (security definer: leen las tablas sin pasar por RLS y así evitan
--    reglas que se llaman a sí mismas)
-- ---------------------------------------------------------------------

create function privado.es_kinesiologa() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.perfiles
    where id = auth.uid() and rol = 'kinesiologa'
  );
$$;

-- Id de paciente de quien está conectado (null si no es paciente).
create function privado.mi_paciente_id() returns uuid
language sql stable security definer set search_path = '' as $$
  select id from public.pacientes where usuario_id = auth.uid();
$$;

create function privado.es_mi_paciente(p_paciente uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.pacientes
    where id = p_paciente and kinesiologa_id = auth.uid()
  );
$$;

-- Verdadero si quien está conectado es ese paciente o su kinesióloga.
create function privado.puede_ver_paciente(p_paciente uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.pacientes
    where id = p_paciente
      and (kinesiologa_id = auth.uid() or usuario_id = auth.uid())
  );
$$;

create function privado.paciente_de_evaluacion(p_id uuid) returns uuid
language sql stable security definer set search_path = '' as $$
  select paciente_id from public.evaluaciones where id = p_id;
$$;

create function privado.paciente_de_rutina(p_id uuid) returns uuid
language sql stable security definer set search_path = '' as $$
  select paciente_id from public.rutinas where id = p_id;
$$;

create function privado.paciente_de_dia(p_id uuid) returns uuid
language sql stable security definer set search_path = '' as $$
  select r.paciente_id
  from public.dias_rutina d
  join public.rutinas r on r.id = d.rutina_id
  where d.id = p_id;
$$;

create function privado.paciente_de_planificado(p_id uuid) returns uuid
language sql stable security definer set search_path = '' as $$
  select r.paciente_id
  from public.ejercicios_planificados ep
  join public.dias_rutina d on d.id = ep.dia_id
  join public.rutinas r on r.id = d.rutina_id
  where ep.id = p_id;
$$;

create function privado.paciente_de_sesion(p_id uuid) returns uuid
language sql stable security definer set search_path = '' as $$
  select paciente_id from public.sesiones where id = p_id;
$$;

-- Kinesióloga del paciente conectado (para mostrar su nombre).
create function privado.mi_kinesiologa_id() returns uuid
language sql stable security definer set search_path = '' as $$
  select kinesiologa_id from public.pacientes where usuario_id = auth.uid();
$$;


-- ---------------------------------------------------------------------
-- 3. Disparadores (triggers)
-- ---------------------------------------------------------------------

-- 3.1 Al crear una cuenta en Supabase Auth: asigna el rol y vincula al
--     paciente. Si el correo no está invitado, rechaza el registro.
create function privado.al_crear_usuario() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  v_correo    text := lower(btrim(new.email));
  v_paciente  uuid;
  v_nombre    text;
begin
  if exists (select 1 from public.kinesiologas_autorizadas where correo = v_correo) then
    insert into public.perfiles (id, correo, rol, nombre)
    values (new.id, v_correo, 'kinesiologa', new.raw_user_meta_data ->> 'nombre');
    return new;
  end if;

  select id, nombre into v_paciente, v_nombre
  from public.pacientes
  where correo = v_correo and usuario_id is null
  for update;

  if v_paciente is not null then
    insert into public.perfiles (id, correo, rol, nombre)
    values (new.id, v_correo, 'paciente', v_nombre);
    update public.pacientes set usuario_id = new.id where id = v_paciente;
    return new;
  end if;

  raise exception 'SIN_INVITACION: el correo % no está invitado', v_correo
    using hint = 'Pide a tu kinesióloga que te registre con este correo.';
end;
$$;

create trigger al_crear_usuario
  after insert on auth.users
  for each row execute function privado.al_crear_usuario();

-- 3.2 Pacientes: normaliza el correo, vincula si la cuenta ya existía y
--     no deja cambiar el correo cuando el paciente ya creó su cuenta.
create function privado.antes_de_guardar_paciente() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  new.correo := lower(btrim(new.correo));

  if tg_op = 'INSERT' then
    new.usuario_id := null;
    select p.id into new.usuario_id
    from public.perfiles p
    where p.correo = new.correo
      and p.rol = 'paciente'
      and not exists (select 1 from public.pacientes x where x.usuario_id = p.id);
  else
    if new.correo is distinct from old.correo and old.usuario_id is not null then
      raise exception 'No se puede cambiar el correo de un paciente que ya creó su cuenta';
    end if;
    new.actualizado_en := now();
  end if;

  return new;
end;
$$;

create trigger antes_de_guardar_paciente
  before insert or update on public.pacientes
  for each row execute function privado.antes_de_guardar_paciente();

-- 3.3 Fecha de última modificación.
create function privado.tocar_actualizado_en() returns trigger
language plpgsql set search_path = '' as $$
begin
  new.actualizado_en := now();
  return new;
end;
$$;

create trigger tocar_actualizado_en before update on public.evaluaciones
  for each row execute function privado.tocar_actualizado_en();
create trigger tocar_actualizado_en before update on public.rutinas
  for each row execute function privado.tocar_actualizado_en();

-- 3.4 Al activar una rutina, desactiva las demás del mismo paciente.
create function privado.una_sola_rutina_activa() returns trigger
language plpgsql set search_path = '' as $$
begin
  if new.activa then
    update public.rutinas
    set activa = false
    where paciente_id = new.paciente_id
      and id <> new.id
      and activa;
  end if;
  return new;
end;
$$;

create trigger una_sola_rutina_activa
  before insert or update of activa, paciente_id on public.rutinas
  for each row execute function privado.una_sola_rutina_activa();

-- 3.5 Serie realizada: copia el ejercicio desde la rutina, para que el
--     historial no se pierda si después se edita la rutina.
create function privado.completar_serie() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.ejercicio_planificado_id is not null then
    select ejercicio_id into new.ejercicio_id
    from public.ejercicios_planificados
    where id = new.ejercicio_planificado_id;
  end if;
  return new;
end;
$$;

create trigger completar_serie
  before insert or update of ejercicio_planificado_id on public.series_realizadas
  for each row execute function privado.completar_serie();


-- ---------------------------------------------------------------------
-- 4. Permisos de la API
--    anon (sin sesión) no ve nada. authenticated pasa por las reglas RLS.
-- ---------------------------------------------------------------------

revoke all on all tables in schema public from anon, authenticated;

grant select, insert, update, delete on
  public.evaluaciones,
  public.condiciones_salud,
  public.rutinas,
  public.dias_rutina,
  public.ejercicios_planificados,
  public.sesiones,
  public.series_realizadas
to authenticated;

grant select, insert, update, delete on public.ejercicios to authenticated;

-- Perfiles: se crean solo con el disparador; cada uno puede cambiar su nombre.
grant select on public.perfiles to authenticated;
grant update (nombre) on public.perfiles to authenticated;

-- Pacientes: solo estas columnas se pueden escribir desde la app.
-- usuario_id y kinesiologa_id los fija la base de datos.
grant select, delete on public.pacientes to authenticated;
grant insert (correo, nombre, fecha_nacimiento, sexo, estatura_cm, peso_kg, telefono)
  on public.pacientes to authenticated;
grant update (correo, nombre, fecha_nacimiento, sexo, estatura_cm, peso_kg, telefono)
  on public.pacientes to authenticated;

-- kinesiologas_autorizadas: sin permisos; se administra desde el SQL Editor.

revoke all on all functions in schema privado from public, anon;
grant execute on all functions in schema privado to authenticated;

-- El servicio de inicio de sesión de Supabase ejecuta el disparador 3.1.
do $$
begin
  if exists (select 1 from pg_roles where rolname = 'supabase_auth_admin') then
    grant usage on schema privado to supabase_auth_admin;
    grant execute on function privado.al_crear_usuario() to supabase_auth_admin;
  end if;
end;
$$;


-- ---------------------------------------------------------------------
-- 5. Reglas de acceso por fila (RLS)
-- ---------------------------------------------------------------------

alter table public.kinesiologas_autorizadas enable row level security;
alter table public.perfiles                 enable row level security;
alter table public.pacientes                enable row level security;
alter table public.evaluaciones             enable row level security;
alter table public.condiciones_salud        enable row level security;
alter table public.ejercicios               enable row level security;
alter table public.rutinas                  enable row level security;
alter table public.dias_rutina              enable row level security;
alter table public.ejercicios_planificados  enable row level security;
alter table public.sesiones                 enable row level security;
alter table public.series_realizadas        enable row level security;

-- Perfiles: el propio; el paciente también ve el de su kinesióloga.
create policy "perfiles: ver el propio y el de mi kinesióloga"
  on public.perfiles for select to authenticated
  using (id = (select auth.uid()) or id = (select privado.mi_kinesiologa_id()));

create policy "perfiles: editar el propio"
  on public.perfiles for update to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

-- Pacientes
create policy "pacientes: ver los míos o a mí mismo"
  on public.pacientes for select to authenticated
  using (kinesiologa_id = (select auth.uid()) or usuario_id = (select auth.uid()));

create policy "pacientes: la kinesióloga crea"
  on public.pacientes for insert to authenticated
  with check ((select privado.es_kinesiologa()) and kinesiologa_id = (select auth.uid()));

create policy "pacientes: editan la kinesióloga o el propio paciente"
  on public.pacientes for update to authenticated
  using (kinesiologa_id = (select auth.uid()) or usuario_id = (select auth.uid()))
  with check (kinesiologa_id = (select auth.uid()) or usuario_id = (select auth.uid()));

create policy "pacientes: la kinesióloga elimina"
  on public.pacientes for delete to authenticated
  using (kinesiologa_id = (select auth.uid()));

-- Evaluaciones: las lee el paciente y su kinesióloga; solo ella escribe.
-- No se borran.
create policy "evaluaciones: ver"
  on public.evaluaciones for select to authenticated
  using (privado.puede_ver_paciente(paciente_id));

create policy "evaluaciones: crear"
  on public.evaluaciones for insert to authenticated
  with check (privado.es_mi_paciente(paciente_id) and kinesiologa_id = (select auth.uid()));

create policy "evaluaciones: editar"
  on public.evaluaciones for update to authenticated
  using (privado.es_mi_paciente(paciente_id))
  with check (privado.es_mi_paciente(paciente_id));

-- Diagnósticos y lesiones
create policy "condiciones: ver"
  on public.condiciones_salud for select to authenticated
  using (privado.puede_ver_paciente(privado.paciente_de_evaluacion(evaluacion_id)));

create policy "condiciones: crear"
  on public.condiciones_salud for insert to authenticated
  with check (privado.es_mi_paciente(privado.paciente_de_evaluacion(evaluacion_id)));

create policy "condiciones: editar"
  on public.condiciones_salud for update to authenticated
  using (privado.es_mi_paciente(privado.paciente_de_evaluacion(evaluacion_id)))
  with check (privado.es_mi_paciente(privado.paciente_de_evaluacion(evaluacion_id)));

create policy "condiciones: eliminar"
  on public.condiciones_salud for delete to authenticated
  using (privado.es_mi_paciente(privado.paciente_de_evaluacion(evaluacion_id)));

-- Catálogo de ejercicios: todos lo leen; la kinesióloga agrega, edita y
-- elimina. Un ejercicio en uso no se puede borrar (lo impide la clave
-- foránea): la app lo archiva.
create policy "ejercicios: ver"
  on public.ejercicios for select to authenticated
  using (true);

create policy "ejercicios: crear"
  on public.ejercicios for insert to authenticated
  with check ((select privado.es_kinesiologa()));

create policy "ejercicios: editar"
  on public.ejercicios for update to authenticated
  using ((select privado.es_kinesiologa()))
  with check ((select privado.es_kinesiologa()));

create policy "ejercicios: eliminar"
  on public.ejercicios for delete to authenticated
  using ((select privado.es_kinesiologa()));

-- Rutinas
create policy "rutinas: ver"
  on public.rutinas for select to authenticated
  using (privado.puede_ver_paciente(paciente_id));

create policy "rutinas: crear"
  on public.rutinas for insert to authenticated
  with check (privado.es_mi_paciente(paciente_id) and kinesiologa_id = (select auth.uid()));

create policy "rutinas: editar"
  on public.rutinas for update to authenticated
  using (privado.es_mi_paciente(paciente_id))
  with check (privado.es_mi_paciente(paciente_id));

create policy "rutinas: eliminar"
  on public.rutinas for delete to authenticated
  using (privado.es_mi_paciente(paciente_id));

-- Días de la rutina
create policy "dias: ver"
  on public.dias_rutina for select to authenticated
  using (privado.puede_ver_paciente(privado.paciente_de_rutina(rutina_id)));

create policy "dias: crear"
  on public.dias_rutina for insert to authenticated
  with check (privado.es_mi_paciente(privado.paciente_de_rutina(rutina_id)));

create policy "dias: editar"
  on public.dias_rutina for update to authenticated
  using (privado.es_mi_paciente(privado.paciente_de_rutina(rutina_id)))
  with check (privado.es_mi_paciente(privado.paciente_de_rutina(rutina_id)));

create policy "dias: eliminar"
  on public.dias_rutina for delete to authenticated
  using (privado.es_mi_paciente(privado.paciente_de_rutina(rutina_id)));

-- Ejercicios de cada día
create policy "planificados: ver"
  on public.ejercicios_planificados for select to authenticated
  using (privado.puede_ver_paciente(privado.paciente_de_dia(dia_id)));

create policy "planificados: crear"
  on public.ejercicios_planificados for insert to authenticated
  with check (privado.es_mi_paciente(privado.paciente_de_dia(dia_id)));

create policy "planificados: editar"
  on public.ejercicios_planificados for update to authenticated
  using (privado.es_mi_paciente(privado.paciente_de_dia(dia_id)))
  with check (privado.es_mi_paciente(privado.paciente_de_dia(dia_id)));

create policy "planificados: eliminar"
  on public.ejercicios_planificados for delete to authenticated
  using (privado.es_mi_paciente(privado.paciente_de_dia(dia_id)));

-- Sesiones: las registra el paciente; la kinesióloga solo las lee.
create policy "sesiones: ver"
  on public.sesiones for select to authenticated
  using (privado.puede_ver_paciente(paciente_id));

create policy "sesiones: el paciente crea"
  on public.sesiones for insert to authenticated
  with check (
    paciente_id = (select privado.mi_paciente_id())
    and (dia_id is null or privado.paciente_de_dia(dia_id) = paciente_id)
  );

create policy "sesiones: el paciente edita"
  on public.sesiones for update to authenticated
  using (paciente_id = (select privado.mi_paciente_id()))
  with check (
    paciente_id = (select privado.mi_paciente_id())
    and (dia_id is null or privado.paciente_de_dia(dia_id) = paciente_id)
  );

create policy "sesiones: el paciente elimina"
  on public.sesiones for delete to authenticated
  using (paciente_id = (select privado.mi_paciente_id()));

-- Series realizadas
create policy "series: ver"
  on public.series_realizadas for select to authenticated
  using (privado.puede_ver_paciente(privado.paciente_de_sesion(sesion_id)));

create policy "series: el paciente crea"
  on public.series_realizadas for insert to authenticated
  with check (
    privado.paciente_de_sesion(sesion_id) = (select privado.mi_paciente_id())
    and (ejercicio_planificado_id is null
         or privado.paciente_de_planificado(ejercicio_planificado_id) = (select privado.mi_paciente_id()))
  );

create policy "series: el paciente edita"
  on public.series_realizadas for update to authenticated
  using (privado.paciente_de_sesion(sesion_id) = (select privado.mi_paciente_id()))
  with check (
    privado.paciente_de_sesion(sesion_id) = (select privado.mi_paciente_id())
    and (ejercicio_planificado_id is null
         or privado.paciente_de_planificado(ejercicio_planificado_id) = (select privado.mi_paciente_id()))
  );

create policy "series: el paciente elimina"
  on public.series_realizadas for delete to authenticated
  using (privado.paciente_de_sesion(sesion_id) = (select privado.mi_paciente_id()));

-- kinesiologas_autorizadas: RLS activo y sin reglas = nadie accede por la API.

-- ---------------------------------------------------------------------
-- 6. Aceptación para participar en la prueba (consentimiento)
--    Cada aceptación guarda quién, qué texto (tipo y versión) y cuándo.
--    No se edita ni se borra desde la app: es un registro.
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- 7. Pruebas específicas de la evaluación (equilibrio, velocidad, etc.)
--    La kinesióloga las escribe y el paciente solo las lee.
-- ---------------------------------------------------------------------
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
