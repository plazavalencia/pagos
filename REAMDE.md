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

## Cambios de cuota

Las cuotas de cada vecino se guardan con historial en la tabla `tarifas_vecino` (columna `desde` = primer día del mes contable desde el que rigen). Así, un alza solo afecta a los meses siguientes y los meses anteriores se siguen evaluando con el valor antiguo. `migracion_tarifas.sql` sirve de ejemplo: sube la seguridad de $25.000 a $27.000 desde enero 2027.
