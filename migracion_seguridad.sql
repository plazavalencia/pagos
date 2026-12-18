-- ============================================================
-- Libro de Cuotas — Migración de seguridad
-- Ejecutar UNA vez en: Supabase Dashboard > SQL Editor > New query
--
-- Qué hace:
--   1. Crea una lista de usuarios autorizados y te agrega a ti.
--   2. Reemplaza las políticas RLS para que solo esos usuarios
--      puedan leer/escribir (antes: cualquier usuario autenticado).
-- No modifica ni borra datos. Si algo falla, no cambia nada.
--
-- ANTES DE EJECUTAR: reemplaza TU_CORREO@ejemplo.com por el correo
-- con el que inicias sesión en esta app (debe aparecer en
-- Authentication > Users de ESTE proyecto de Supabase).
-- ============================================================

begin;

-- 1. Usuarios autorizados -------------------------------------
create table if not exists usuarios_autorizados (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);
alter table usuarios_autorizados enable row level security;
-- Sin políticas: nadie la lee ni escribe desde la app; se administra desde el SQL Editor.

insert into usuarios_autorizados (user_id)
select id from auth.users where email = 'TU_CORREO@ejemplo.com'
on conflict do nothing;

-- Si el correo no coincide, se cancela todo para que no quedes sin acceso.
do $$
begin
  if not exists (select 1 from usuarios_autorizados) then
    raise exception 'No se encontró el usuario: revisa el correo en la línea del insert.';
  end if;
end $$;

create or replace function es_autorizado()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (select 1 from usuarios_autorizados where user_id = auth.uid());
$$;

-- 2. Políticas nuevas -----------------------------------------
drop policy if exists "solo autenticados - vecinos" on vecinos;
drop policy if exists "solo autenticados - vehiculos" on vehiculos;
drop policy if exists "solo autenticados - pagos" on pagos;
drop policy if exists "solo autenticados - config" on config;
drop policy if exists "solo autenticados - envios" on envios;
drop policy if exists "solo autenticados - transferencias" on transferencias;

create policy "solo autorizados - vecinos" on vecinos
  for all to authenticated using (es_autorizado()) with check (es_autorizado());
create policy "solo autorizados - vehiculos" on vehiculos
  for all to authenticated using (es_autorizado()) with check (es_autorizado());
create policy "solo autorizados - pagos" on pagos
  for all to authenticated using (es_autorizado()) with check (es_autorizado());
create policy "solo autorizados - config" on config
  for all to authenticated using (es_autorizado()) with check (es_autorizado());
create policy "solo autorizados - envios" on envios
  for all to authenticated using (es_autorizado()) with check (es_autorizado());
create policy "solo autorizados - transferencias" on transferencias
  for all to authenticated using (es_autorizado()) with check (es_autorizado());

-- Si ya ejecutaste migracion_tarifas.sql, también protege esa tabla
do $$
begin
  if to_regclass('public.tarifas_vecino') is not null then
    execute 'drop policy if exists "acceso - tarifas_vecino" on tarifas_vecino';
    execute 'create policy "acceso - tarifas_vecino" on tarifas_vecino
      for all to authenticated using (es_autorizado()) with check (es_autorizado())';
  end if;
end $$;

commit;

-- Para autorizar a otra persona más adelante:
--   insert into usuarios_autorizados (user_id)
--   select id from auth.users where email = 'otro@correo.com';
