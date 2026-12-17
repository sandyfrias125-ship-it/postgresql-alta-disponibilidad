# Laboratorio de administración de PostgreSQL: ETL, optimización, respaldo y alta disponibilidad

Proyecto práctico de administración de bases de datos con **PostgreSQL 16** sobre Linux.
Cubre el ciclo que hace un DBA en una base transaccional: diseño del esquema, carga y validación
de datos (ETL), optimización de consultas, respaldo con restauración verificada, replicación en
streaming y **failover** (caída del servidor principal y promoción de la réplica).

**Autor:** Sandy Antonio Ferreras Frías · Santo Domingo, RD

> Todos los datos son **sintéticos** (generados con `generate_series`). No representan personas reales.
> Es un laboratorio de aprendizaje en una sola máquina, no un entorno de producción.

## Qué demuestra
| Área | Qué se hizo | Resultado real (ver `resultados/ejecucion.log`) |
|---|---|---|
| Modelado | 3 tablas relacionadas (clientes, cuentas, transacciones) con claves foráneas y restricciones `CHECK` | 20.000 clientes, 40.000 cuentas, 1.000.000 de transacciones |
| ETL y calidad de datos | Carga a tabla de preparación (*staging*), validación y rechazo con motivo | De 1.021 filas, **21 rechazadas** por 5 motivos (cuenta vacía, cuenta inexistente, monto inválido, tipo inválido, fecha inválida) y 1.000 cargadas |
| Optimización | `EXPLAIN (ANALYZE, BUFFERS)` antes y después de un índice compuesto `(cuenta_id, fecha)` | De un recorrido secuencial de **35,1 ms** a un acceso por índice de **0,076 ms** (~460 veces más rápido) |
| Respaldo y restauración | `pg_dump -Fc` y `pg_restore` en otra base, con verificación | Mismo número de filas y misma suma de montos en la base original y la restaurada |
| Replicación | `pg_basebackup` + replicación en streaming (asíncrona) | La réplica ve los datos nuevos y rechaza escrituras (solo lectura) |
| Failover | Se detiene el primario de forma abrupta y se promueve la réplica con `pg_ctl promote` | La ex-réplica conserva las 1.001.000 transacciones y acepta escrituras |

## Cómo ejecutarlo
Requiere PostgreSQL 16 (binarios) y Python 3.
```bash
./scripts/ejecutar_todo.sh
```
Crea dos instancias locales (puertos 5433 y 5434), ejecuta todos los pasos y deja la salida en pantalla.
Se puede cambiar la ruta de los binarios con `PGBIN=/ruta/bin` y el directorio de trabajo con `BASE=/ruta`.

## Estructura
- `sql/01_esquema.sql`, `02_datos_sinteticos.sql`: tablas y datos.
- `sql/03_etl_validacion.sql` y `scripts/generar_csv.py`: ETL con reglas de calidad.
- `sql/04_optimizacion.sql`: análisis del plan de ejecución y creación del índice.
- `scripts/ejecutar_todo.sh`: orquestación de respaldo, replicación y failover.
- `resultados/ejecucion.log`: salida real de la última ejecución.

## Limitaciones (a propósito)
- La replicación es **asíncrona**: ante una caída podría perderse la última transacción no replicada. Para cero pérdida haría falta replicación síncrona.
- No hay failover automático ni balanceo: la promoción se hizo a mano. En producción se usaría una herramienta como Patroni.
- El acceso está en modo `trust` solo porque es un laboratorio local; en producción se usarían autenticación y TLS.
- Un `pg_dump` lógico sirve para este tamaño. Para recuperación a un punto en el tiempo (PITR) habría que archivar WAL.
- El tiempo de las consultas depende de la máquina; lo importante es la diferencia relativa.

## Próximos pasos
Probar MySQL, replicación síncrona, PITR con archivado de WAL, monitoreo (`pg_stat_statements`) y automatizar la promoción.

**Herramientas:** PostgreSQL 16, SQL, Bash, Python, Linux.
