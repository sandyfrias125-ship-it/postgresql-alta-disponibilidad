-- Esquema de una base de datos transaccional simplificada (estilo banca).
-- TODOS los datos son sinteticos; no representan personas reales.
CREATE TABLE clientes (
    cliente_id   serial PRIMARY KEY,
    nombre       text        NOT NULL,
    ciudad       text        NOT NULL,
    creado_en    timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE cuentas (
    cuenta_id    serial PRIMARY KEY,
    cliente_id   int  NOT NULL REFERENCES clientes(cliente_id),
    tipo         text NOT NULL CHECK (tipo IN ('ahorro','corriente')),
    saldo        numeric(14,2) NOT NULL DEFAULT 0
);
CREATE TABLE transacciones (
    transaccion_id bigserial PRIMARY KEY,
    cuenta_id      int          NOT NULL REFERENCES cuentas(cuenta_id),
    fecha          timestamptz  NOT NULL,
    monto          numeric(14,2) NOT NULL CHECK (monto > 0),
    tipo           text         NOT NULL CHECK (tipo IN ('deposito','retiro','transferencia'))
);
