# Libro de Cuotas

App web de una sola página para llevar los pagos mensuales de **cuota social** (JJVV) y **seguridad** (Comité de Seguridad) de los vecinos.

- Registra vecinos, sus cuotas mensuales y sus patentes.
- Registra pagos (cuota social, seguridad, ambos u otro) y cómo llegaron.
- Agrupa los pagos por mes contable y por días de corte configurables (por defecto 5, 10 y 20). El mes contable termina el último día de corte.
- Lleva las transferencias a la JJVV y al Comité, con el balance de lo recaudado contra lo transferido.
- Genera el Excel mensual con el formato que se envía a la JJVV.

Funciona con HTML/JS puro, sin compilación, y usa [Supabase](https://supabase.com) como base de datos y autenticación. Está pensada para publicarse en GitHub Pages.

## Puesta en marcha

1. Crea un proyecto en Supabase y ejecuta `esquema_supabase.sql` en el SQL Editor.
2. Ejecuta `migracion_cortes.sql`, `migracion_transferencias.sql` y `migracion_tarifas.sql`.
3. En **Authentication > Users**, crea tu usuario (correo + contraseña, con *Auto Confirm User*).
4. En **Authentication > Sign In / Providers**, desactiva *Allow new users to sign up*.
5. Edita `migracion_seguridad.sql` con tu correo y ejecútalo: deja los datos visibles solo para tu usuario.
6. En `index.html`, pon la URL y la *publishable key* de tu proyecto (`SUPABASE_URL`, `SUPABASE_KEY`).
7. Publica el repositorio con GitHub Pages.

La *publishable key* es pública por diseño; la protección de los datos depende de las políticas RLS del paso 5.

## Reglas de cálculo

- **Mes contable:** va desde el día siguiente al último corte del mes anterior hasta el último corte del mes. Con los cortes 5, 10 y 20, enero va del 21 de diciembre al 20 de enero. Los días de corte se configuran en la pestaña *Recordatorio* (entre 1 y 28).
- **Pagos "ambos":** se reparten entre cuota social y seguridad en proporción a las cuotas vigentes del vecino en el mes del pago.
- **Estado en el Excel:** el vecino queda como *Pagado* si tiene pagada la seguridad del mes, aunque no haya pagado la cuota social. Si no tiene seguridad asignada, se evalúa con la cuota social. En *Detalle* y en *Vecinos al día* se exigen ambas cuotas.

## Cambios de cuota

Las cuotas de cada vecino se guardan con historial en la tabla `tarifas_vecino`. Cada fila indica el valor y el mes contable desde el que rige (columna `desde`, siempre el día `01`). La app usa, para cada mes, la cuota vigente en ese mes: un alza solo afecta a los meses siguientes y los anteriores se siguen evaluando con el valor antiguo.

Historial aplicado:

| Concepto  | Valor   | Desde (mes contable) |
|-----------|---------|----------------------|
| Seguridad | $25.000 | —                    |
| Seguridad | $27.000 | Enero 2027 (pagos desde el 21-12-2026) |

### Cómo aplicar un alza

**1. En Supabase:** ejecuta en el SQL Editor (ejemplo: seguridad de $27.000 a $30.000 desde julio 2027):

```sql
begin;

-- Nueva cuota desde el mes contable indicado (siempre el día 01)
insert into tarifas_vecino (vecino_id, desde, cuota_social, seguridad)
select id, date '2027-07-01', cuota_social, 30000   -- ← mes y nuevo valor
from vecinos
where seguridad = 27000                              -- ← valor actual
on conflict (vecino_id, desde) do update set seguridad = excluded.seguridad;

-- Valor actual de esos vecinos
update vecinos set seguridad = 30000                 -- ← nuevo valor
where seguridad = 27000;                             -- ← valor actual

commit;
```

- Solo se actualizan los vecinos que pagan exactamente el valor actual; los que tienen un monto distinto (por ejemplo, un descuento) quedan igual.
- Para un alza de la cuota social, cambia `seguridad` por `cuota_social` en ambas instrucciones.
- El mes contable de julio parte con los pagos del 21 de junio (si el último corte es el 20).

**2. En `index.html`:** actualiza los valores por defecto para vecinos nuevos:

```js
const DEFAULT_CUOTA_SOCIAL = 1000;
const DEFAULT_SEGURIDAD = 27000;
```

Estos valores no afectan a los vecinos ya registrados.

**3.** Agrega la nueva fila a la tabla *Historial aplicado* de este README.
