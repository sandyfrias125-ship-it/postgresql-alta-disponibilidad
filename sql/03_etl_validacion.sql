-- ETL: carga de un archivo con errores a una tabla de preparacion (staging),
-- validacion de reglas de calidad y carga solo de las filas validas.
CREATE TABLE IF NOT EXISTS stg_transacciones (cuenta_id text, fecha text, monto text, tipo text);
CREATE TABLE IF NOT EXISTS transacciones_rechazadas (
    cuenta_id text, fecha text, monto text, tipo text, motivo text);
TRUNCATE stg_transacciones;
\copy stg_transacciones FROM 'datos/transacciones_nuevas.csv' CSV HEADER

-- Filas rechazadas, con el motivo
INSERT INTO transacciones_rechazadas
SELECT s.*, CASE
    WHEN s.cuenta_id IS NULL OR s.cuenta_id !~ '^[0-9]+$' THEN 'cuenta_id vacio o no numerico'
    WHEN NOT EXISTS (SELECT 1 FROM cuentas c WHERE c.cuenta_id::text = s.cuenta_id) THEN 'cuenta inexistente'
    WHEN s.monto IS NULL OR s.monto !~ '^[0-9]+(\.[0-9]+)?$' OR s.monto::numeric <= 0 THEN 'monto invalido'
    WHEN s.tipo NOT IN ('deposito','retiro','transferencia') THEN 'tipo invalido'
    WHEN s.fecha IS NULL OR s.fecha !~ '^\d{4}-\d{2}-\d{2}' THEN 'fecha invalida'
  END
FROM stg_transacciones s
WHERE s.cuenta_id IS NULL OR s.cuenta_id !~ '^[0-9]+$'
   OR NOT EXISTS (SELECT 1 FROM cuentas c WHERE c.cuenta_id::text = s.cuenta_id)
   OR s.monto IS NULL OR s.monto !~ '^[0-9]+(\.[0-9]+)?$' OR s.monto::numeric <= 0
   OR s.tipo NOT IN ('deposito','retiro','transferencia')
   OR s.fecha IS NULL OR s.fecha !~ '^\d{4}-\d{2}-\d{2}';

-- Filas validas -> tabla final
INSERT INTO transacciones (cuenta_id, fecha, monto, tipo)
SELECT s.cuenta_id::int, s.fecha::timestamptz, s.monto::numeric, s.tipo
FROM stg_transacciones s
WHERE s.cuenta_id ~ '^[0-9]+$'
  AND EXISTS (SELECT 1 FROM cuentas c WHERE c.cuenta_id::text = s.cuenta_id)
  AND s.monto ~ '^[0-9]+(\.[0-9]+)?$' AND s.monto::numeric > 0
  AND s.tipo IN ('deposito','retiro','transferencia')
  AND s.fecha ~ '^\d{4}-\d{2}-\d{2}';

SELECT (SELECT count(*) FROM stg_transacciones)        AS filas_leidas,
       (SELECT count(*) FROM transacciones_rechazadas) AS filas_rechazadas;
SELECT motivo, count(*) FROM transacciones_rechazadas GROUP BY motivo ORDER BY 2 DESC;
