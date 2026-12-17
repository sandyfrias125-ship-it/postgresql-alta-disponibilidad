-- Consulta tipica: movimientos de una cuenta en un rango de fechas.
\echo '=== ANTES del indice ==='
EXPLAIN (ANALYZE, BUFFERS, COSTS OFF)
SELECT * FROM transacciones
WHERE cuenta_id = 777 AND fecha >= '2026-03-01' AND fecha < '2026-09-01';

CREATE INDEX idx_transacciones_cuenta_fecha ON transacciones (cuenta_id, fecha);
ANALYZE transacciones;

\echo '=== DESPUES del indice ==='
EXPLAIN (ANALYZE, BUFFERS, COSTS OFF)
SELECT * FROM transacciones
WHERE cuenta_id = 777 AND fecha >= '2026-03-01' AND fecha < '2026-09-01';
