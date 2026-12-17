INSERT INTO clientes (nombre, ciudad)
SELECT 'Cliente ' || g,
       (ARRAY['Santo Domingo','Santiago','La Vega','San Cristobal','Puerto Plata'])[1 + (g % 5)]
FROM generate_series(1, 20000) g;

INSERT INTO cuentas (cliente_id, tipo, saldo)
SELECT 1 + (g % 20000),
       (ARRAY['ahorro','corriente'])[1 + (g % 2)],
       round((random() * 100000)::numeric, 2)
FROM generate_series(1, 40000) g;

INSERT INTO transacciones (cuenta_id, fecha, monto, tipo)
SELECT 1 + floor(random() * 40000)::int,
       timestamptz '2026-01-01' + random() * interval '350 days',
       round((1 + random() * 5000)::numeric, 2),
       (ARRAY['deposito','retiro','transferencia'])[1 + floor(random() * 3)::int]
FROM generate_series(1, 1000000);
ANALYZE;
