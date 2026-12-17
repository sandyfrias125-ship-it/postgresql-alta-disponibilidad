"""Genera un CSV con filas buenas y filas con errores de calidad (para el ETL)."""
import csv, random
random.seed(7)
filas = []
for _ in range(1000):
    filas.append([random.randint(1, 40000), "2026-12-%02d" % random.randint(1, 15),
                  round(random.uniform(1, 5000), 2),
                  random.choice(["deposito", "retiro", "transferencia"])])
errores = [
    ["", "2026-12-01", 100, "deposito"],            # cuenta vacia
    ["abc", "2026-12-01", 100, "retiro"],           # cuenta no numerica
    [99999999, "2026-12-01", 100, "deposito"],      # cuenta inexistente
    [10, "2026-12-01", -50, "retiro"],              # monto negativo
    [10, "2026-12-01", "", "retiro"],               # monto vacio
    [10, "2026-12-01", 25, "pago"],                 # tipo invalido
    [10, "", 25, "deposito"],                       # fecha vacia
]
filas += errores * 3
random.shuffle(filas)
with open("datos/transacciones_nuevas.csv", "w", newline="") as f:
    w = csv.writer(f); w.writerow(["cuenta_id", "fecha", "monto", "tipo"]); w.writerows(filas)
print(len(filas), "filas generadas,", len(errores) * 3, "con errores intencionales")
