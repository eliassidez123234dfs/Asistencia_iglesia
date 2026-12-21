-- Esquema inicial de sincronización (Supabase / PostgreSQL)
-- IMPORTANTE: RLS queda activado y SIN políticas permisivas.
-- No publicar a producción hasta decidir y probar la autorización remota
-- (plan.md RF-10, RI-08). Sin políticas, solo la service_role puede leer/escribir.

create extension if not exists pgcrypto;

-- Catálogo de hermanos de recepción
create table if not exists public.operators (
  id uuid primary key,
  name text not null check (length(trim(name)) > 0),
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Cultos configurados (recurrentes semanales o de una sola vez)
create table if not exists public.services (
  id uuid primary key,
  name text not null check (length(trim(name)) > 0),
  recurrence text not null check (recurrence in ('none', 'weekly')),
  weekdays integer not null default 0 check (weekdays >= 0 and weekdays < 128),
  start_date date not null,
  end_date date,
  service_time text not null,
  leader text,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  revision integer not null default 1
);

-- Ocurrencia concreta (culto + fecha + hora). Clave natural para idempotencia.
create table if not exists public.occurrences (
  id uuid primary key,
  service_id uuid not null references public.services(id),
  scheduled_date date not null,
  scheduled_time text not null,
  created_at timestamptz not null default now(),
  unique (service_id, scheduled_date, scheduled_time)
);

-- Conteo de asistencia (un registro por ocurrencia)
create table if not exists public.attendance_records (
  id uuid primary key,
  occurrence_id uuid not null unique references public.occurrences(id),
  total integer not null check (total >= 0),
  recorded_by uuid references public.operators(id),
  recorded_at timestamptz not null,
  client_updated_at timestamptz not null,
  server_updated_at timestamptz not null default now(),
  revision integer not null default 1
);

-- Historial de correcciones de un conteo
create table if not exists public.attendance_revisions (
  id uuid primary key,
  record_id uuid not null references public.attendance_records(id),
  previous_total integer not null,
  new_total integer not null,
  changed_by uuid references public.operators(id),
  changed_at timestamptz not null
);

-- Auditoría administrativa
create table if not exists public.audit_events (
  id uuid primary key,
  actor text not null,
  entity text not null,
  entity_id uuid,
  action text not null,
  before_data jsonb,
  after_data jsonb,
  created_at timestamptz not null
);

-- Registro de operaciones aplicadas (idempotencia del servidor)
create table if not exists public.sync_operations (
  id uuid primary key,
  device_id uuid not null,
  entity text not null,
  entity_id uuid not null,
  applied_at timestamptz not null default now()
);

alter table public.operators enable row level security;
alter table public.services enable row level security;
alter table public.occurrences enable row level security;
alter table public.attendance_records enable row level security;
alter table public.attendance_revisions enable row level security;
alter table public.audit_events enable row level security;
alter table public.sync_operations enable row level security;

-- Políticas pendientes de decisión del dueño (ver docs/supabase.md).
-- No agregar políticas abiertas (using (true)) en ningún caso.
