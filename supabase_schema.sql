-- =====================================================================
-- Sirinaphat — Calendario de Ejercicio PWA
-- Esquema de Base de Datos para Supabase (PostgreSQL + RLS)
-- Ejecuta este script completo en: Supabase Dashboard > SQL Editor > New query
-- =====================================================================

-- 1. Tabla de perfiles y preferencias de tema del usuario
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text default '',
  bio text default '',
  avatar_url text default '',
  language text not null default 'es',
  theme_mode text not null default 'light',
  theme_accent text not null default 'indigo',
  custom_hex text not null default '#4f46e5',
  sidebar_style text not null default 'dark',
  updated_at timestamptz not null default now()
);

-- Migración segura si la tabla profiles ya existía previamente:
alter table public.profiles add column if not exists bio text default '';
alter table public.profiles add column if not exists avatar_url text default '';
alter table public.profiles add column if not exists language text not null default 'es';

-- 2. Tabla de días / actividades del calendario
create table if not exists public.exercise_days (
  user_id uuid not null references auth.users(id) on delete cascade,
  date_key text not null,
  activity_text text not null default '',
  color_id text not null default '',
  updated_at timestamptz not null default now(),
  primary key (user_id, date_key)
);

-- 3. Tabla de notas semanales
create table if not exists public.week_notes (
  user_id uuid not null references auth.users(id) on delete cascade,
  week_key text not null,
  note_text text not null default '',
  updated_at timestamptz not null default now(),
  primary key (user_id, week_key)
);

-- 4. Tabla de bitácora de notas y observaciones
create table if not exists public.notes (
  user_id uuid not null references auth.users(id) on delete cascade,
  id text not null,
  note_date text not null,
  category text not null default 'General',
  status text not null default 'Registrado',
  note_text text not null default '',
  updated_at timestamptz not null default now(),
  primary key (user_id, id)
);

-- 5. Tabla de plantillas de rutinas
create table if not exists public.routines (
  user_id uuid not null references auth.users(id) on delete cascade,
  id text not null,
  name text not null,
  details text not null default '',
  notes text not null default '',
  updated_at timestamptz not null default now(),
  primary key (user_id, id)
);

-- 6. Tabla de códigos de color personalizados
create table if not exists public.color_codes (
  user_id uuid not null references auth.users(id) on delete cascade,
  id text not null,
  label text not null,
  bg text not null,
  text_color text not null default '#171717',
  sort_order integer not null default 0,
  updated_at timestamptz not null default now(),
  primary key (user_id, id)
);

-- =====================================================================
-- ROW LEVEL SECURITY (RLS): cada usuario solo accede a sus propios datos
-- =====================================================================
alter table public.profiles enable row level security;
alter table public.exercise_days enable row level security;
alter table public.week_notes enable row level security;
alter table public.notes enable row level security;
alter table public.routines enable row level security;
alter table public.color_codes enable row level security;

-- Políticas para profiles
drop policy if exists "profiles_own_all" on public.profiles;
create policy "profiles_own_all" on public.profiles
  for all
  using (auth.uid() = id)
  with check (auth.uid() = id);

-- Políticas para exercise_days
drop policy if exists "exercise_days_own_all" on public.exercise_days;
create policy "exercise_days_own_all" on public.exercise_days
  for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- Políticas para week_notes
drop policy if exists "week_notes_own_all" on public.week_notes;
create policy "week_notes_own_all" on public.week_notes
  for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- Políticas para notes
drop policy if exists "notes_own_all" on public.notes;
create policy "notes_own_all" on public.notes
  for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- Políticas para routines
drop policy if exists "routines_own_all" on public.routines;
create policy "routines_own_all" on public.routines
  for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- Políticas para color_codes
drop policy if exists "color_codes_own_all" on public.color_codes;
create policy "color_codes_own_all" on public.color_codes
  for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- =====================================================================
-- TRIGGER AUTOMÁTICO: crea el perfil al registrarse un usuario nuevo
-- =====================================================================
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, full_name)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'full_name', '')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();
