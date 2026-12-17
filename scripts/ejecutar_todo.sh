#!/usr/bin/env bash
# Ejecuta el laboratorio completo de punta a punta en un PostgreSQL local:
# esquema -> datos -> ETL -> optimizacion -> respaldo/restauracion -> replicacion -> failover.
# Uso (como root o con el usuario del servidor): ./scripts/ejecutar_todo.sh
set -euo pipefail
cd "$(dirname "$0")/.."
BIN=${PGBIN:-/usr/lib/postgresql/16/bin}
BASE=${BASE:-/var/tmp/pgdemo}
PRIM=5433; REPL=5434; DB=banco
if [ "$(id -u)" = 0 ]; then PG() { runuser -u postgres -- "$@"; }; else PG() { "$@"; }; fi
Q() { local port=$1; shift; PG "$BIN/psql" -h 127.0.0.1 -p "$port" -d "$DB" -v ON_ERROR_STOP=1 "$@"; }
t() { echo; echo "##### $* #####"; }

rm -rf "$BASE"; mkdir -p "$BASE"; chown postgres "$BASE" 2>/dev/null || true
chmod -R a+rwX . 2>/dev/null || true

t "1. Crear instancia primaria (puerto $PRIM) con WAL para replicacion"
PG "$BIN/initdb" -D "$BASE/primario" -A trust >/dev/null
cat >> "$BASE/primario/postgresql.conf" <<CONF
port = $PRIM
listen_addresses = '127.0.0.1'
unix_socket_directories = '$BASE'
wal_level = replica
max_wal_senders = 5
hot_standby = on
CONF
PG "$BIN/pg_ctl" -D "$BASE/primario" -l "$BASE/primario.log" -w start >/dev/null
PG "$BIN/createdb" -h 127.0.0.1 -p $PRIM $DB
Q $PRIM -f sql/01_esquema.sql && echo "Esquema creado"

t "2. Cargar datos sinteticos (1.000.000 de transacciones)"
Q $PRIM -f sql/02_datos_sinteticos.sql >/dev/null
Q $PRIM -Atc "select 'clientes='||(select count(*) from clientes)||' cuentas='||(select count(*) from cuentas)||' transacciones='||(select count(*) from transacciones)"

t "3. ETL con validacion de calidad"
python3 scripts/generar_csv.py
Q $PRIM -f sql/03_etl_validacion.sql

t "4. Optimizacion de consultas (EXPLAIN ANALYZE antes y despues del indice)"
Q $PRIM -f sql/04_optimizacion.sql | grep -E "===|Scan|Execution Time|Planning Time|Buffers"

t "5. Respaldo logico y restauracion verificada"
PG "$BIN/pg_dump" -h 127.0.0.1 -p $PRIM -Fc -f "$BASE/banco.dump" $DB
ls -lh "$BASE/banco.dump" | awk '{print "Tamano del respaldo:", $5}'
PG "$BIN/createdb" -h 127.0.0.1 -p $PRIM banco_restaurada
PG "$BIN/pg_restore" -h 127.0.0.1 -p $PRIM -d banco_restaurada "$BASE/banco.dump"
for d in banco banco_restaurada; do
  PG "$BIN/psql" -h 127.0.0.1 -p $PRIM -d $d -Atc "select '$d: filas='||count(*)||' suma_montos='||sum(monto) from transacciones"
done

t "6. Replicacion en streaming (replica en puerto $REPL)"
PG "$BIN/pg_basebackup" -h 127.0.0.1 -p $PRIM -D "$BASE/replica" -R -X stream
echo "port = $REPL" >> "$BASE/replica/postgresql.conf"
PG "$BIN/pg_ctl" -D "$BASE/replica" -l "$BASE/replica.log" -w start >/dev/null
sleep 2
Q $PRIM -Atc "select 'primaria en recuperacion? '||pg_is_in_recovery()"
Q $REPL -Atc "select 'replica en recuperacion? '||pg_is_in_recovery()"
Q $PRIM -Atc "select 'estado de replicacion: '||state||' / '||sync_state from pg_stat_replication"
Q $PRIM -c "insert into clientes (nombre, ciudad) values ('Cliente prueba replicacion','Santo Domingo')" >/dev/null
sleep 1
Q $REPL -Atc "select 'en la replica se ve el dato nuevo: '||count(*) from clientes where nombre='Cliente prueba replicacion'"
echo "Intento de escritura en la replica (debe fallar):"
Q $REPL -c "insert into clientes (nombre, ciudad) values ('x','y')" 2>&1 | head -1 || true

t "7. Failover: caida del primario y promocion de la replica"
Q $PRIM -Atc "select 'transacciones en el primario antes de la caida: '||count(*) from transacciones"
PG "$BIN/pg_ctl" -D "$BASE/primario" -m immediate stop >/dev/null
echo "Primario detenido de forma abrupta."
PG "$BIN/pg_ctl" -D "$BASE/replica" -w promote >/dev/null
sleep 1
Q $REPL -Atc "select 'ex-replica en recuperacion? '||pg_is_in_recovery()"
Q $REPL -Atc "select 'transacciones en la ex-replica: '||count(*) from transacciones"
Q $REPL -c "insert into clientes (nombre, ciudad) values ('Cliente post-failover','Santiago')" >/dev/null && echo "La ex-replica ya acepta escrituras."
PG "$BIN/pg_ctl" -D "$BASE/replica" -m fast stop >/dev/null
echo; echo "Laboratorio terminado correctamente."
