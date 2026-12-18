-- ============================================================
-- Libro de Cuotas — Historial de cuotas + alza de seguridad
-- Ejecutar UNA vez en: Supabase Dashboard > SQL Editor > New query
--
-- Qué hace:
--   1. Crea la tabla tarifas_vecino: las cuotas de cada vecino con
--      el mes contable desde el que rigen.
--   2. Guarda las cuotas actuales de todos los vecinos como vigentes
--      "desde siempre", para que los meses anteriores no cambien.
--   3. Sube la seguridad de 25.000 a 27.000 desde el mes contable de
--      enero 2027 (pagos del 21 dic 2026 en adelante), solo para los
--      vecinos que hoy pagan 25.000.
--   4. Deja 27.000 como valor actual de esos vecinos.
-- No modifica ni borra pagos. Si algo falla, no cambia nada.
--
-- Ejecuta este script ANTES de publicar el nuevo index.html.
-- ============================================================

begin;

-- 1. Tabla de historial ---------------------------------------
create table if not exists tarifas_vecino (
  id uuid primary key default gen_random_uuid(),
  vecino_id uuid not null references vecinos(id) on delete cascade,
  desde date not null,             -- primer día del mes contable desde el que rige (YYYY-MM-01)
  cuota_social numeric not null,
  seguridad numeric not null,
  created_at timestamptz not null default now(),
  constraint tarifas_vecino_unica unique (vecino_id, desde)
);
alter table tarifas_vecino enable row level security;

-- Usa la misma regla de acceso que el resto de las tablas
do $$
begin
  drop policy if exists "acceso - tarifas_vecino" on tarifas_vecino;
  if to_regprocedure('public.es_autorizado()') is not null then
    execute 'create policy "acceso - tarifas_vecino" on tarifas_vecino
      for all to authenticated using (es_autorizado()) with check (es_autorizado())';
  else
    execute 'create policy "acceso - tarifas_vecino" on tarifas_vecino
      for all using (auth.role() = ''authenticated'') with check (auth.role() = ''authenticated'')';
  end if;
end $$;

-- 2. Cuotas actuales como historial "desde siempre" -----------
insert into tarifas_vecino (vecino_id, desde, cuota_social, seguridad)
select id, date '2000-01-01', cuota_social, seguridad from vecinos
on conflict (vecino_id, desde) do nothing;

-- 3. Alza de seguridad desde enero 2027 -----------------------
insert into tarifas_vecino (vecino_id, desde, cuota_social, seguridad)
select id, date '2027-01-01', cuota_social, 27000 from vecinos
where seguridad = 25000
on conflict (vecino_id, desde) do update set seguridad = excluded.seguridad;

-- 4. Valor actual ----------------------------------------------
update vecinos set seguridad = 27000 where seguridad = 25000;

commit;

-- Para revisar el resultado:
--   select v.nombre, t.desde, t.cuota_social, t.seguridad
--   from tarifas_vecino t join vecinos v on v.id = t.vecino_id
--   order by v.nombre, t.desde;
