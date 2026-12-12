"""Genera un triángulo de pagos incrementales SINTÉTICO (autos, MXN) y primas ganadas.

Años de origen 2017-2026, rezagos de desarrollo 0-9, valuación al cierre de 2026.
Semilla fija => resultados reproducibles.

Uso (desde la raíz del proyecto):  python scripts/generar_triangulo.py
Salida: data/triangulo_pagos.csv, data/primas_ganadas.csv y sql/_insert_datos.sql
Solo usa la biblioteca estándar de Python 3.8+.
"""
import random
from pathlib import Path

random.seed(2026)
raiz = Path(__file__).resolve().parent.parent
ANIO_VAL, PRIMER_ANIO, N = 2026, 2017, 10
# Patrón de pago acumulado (% del costo último pagado en cada rezago)
patron = [0.38, 0.62, 0.77, 0.87, 0.93, 0.96, 0.98, 0.99, 0.995, 1.0]

primas, pagos = [], []
for i in range(N):
    anio = PRIMER_ANIO + i
    prima = round(12_000_000 * 1.07**i)
    ultimo = prima * random.uniform(0.62, 0.72)           # razón de siniestralidad real ~ 62-72 %
    primas.append((anio, prima))
    prev = 0.0
    for j in range(N):
        if anio + j > ANIO_VAL:                            # parte futura del triángulo
            break
        inc = ultimo * (patron[j] - prev) * random.uniform(0.94, 1.06)
        prev = patron[j]
        pagos.append((anio, j, round(inc)))

(raiz / "data").mkdir(exist_ok=True)
with open(raiz / "data" / "triangulo_pagos.csv", "w", encoding="utf-8") as f:
    f.write("anio_origen,rezago,monto\n")
    f.writelines(f"{a},{r},{m}\n" for a, r, m in pagos)
with open(raiz / "data" / "primas_ganadas.csv", "w", encoding="utf-8") as f:
    f.write("anio_origen,prima_ganada\n")
    f.writelines(f"{a},{p}\n" for a, p in primas)

sql = "INSERT INTO primas_ganadas (anio_origen, prima_ganada) VALUES\n"
sql += ",\n".join(f"({a},{p})" for a, p in primas) + ";\n\n"
sql += "INSERT INTO triangulo_pagos (anio_origen, rezago, monto) VALUES\n"
sql += ",\n".join(f"({a},{r},{m})" for a, r, m in pagos) + ";\n"
(raiz / "sql" / "_insert_datos.sql").write_text(sql, encoding="utf-8")
print(len(pagos), "celdas de pago generadas")
