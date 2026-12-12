[README.md](https://github.com/user-attachments/files/36254047/README.md)
# reservas-chain-ladder# Proyecto 3 · Reservas de siniestros con el método Chain Ladder en SQL

Calcula en **MySQL 8.0** la reserva de siniestros ocurridos (método *Chain Ladder*) a partir de un
**triángulo de pagos** de un ramo de autos: triángulo acumulado, factores de desarrollo, factores a
último (CDF), costo último, reserva por año de origen y razón de siniestralidad última.

> Enfoque profesional: **cálculo actuarial (daños y reservas)**.

## Contenido

| Carpeta / archivo | Descripción |
|---|---|
| `docs/documento_teorico.md` | Porqué, para qué y cómo: reservas, triángulos, supuestos de Chain Ladder |
| `scripts/generar_triangulo.py` | Genera el triángulo sintético (Python 3.8+, sin librerías externas, semilla fija) |
| `data/triangulo_pagos.csv` | Insumo: pagos incrementales por año de origen y rezago (55 celdas) |
| `data/primas_ganadas.csv` | Insumo: prima ganada por año de origen (10 filas) |
| `sql/01_esquema.sql` | Base `Actuarial_Reservas` con llaves y `CHECK` |
| `sql/02_datos.sql` | Carga de parámetros, primas y triángulo |
| `sql/03_triangulos.sql` | Acumulado, factores individuales y promedios (ponderado y simple) |
| `sql/04_chain_ladder.sql` | CDF, reserva por año, total, siniestralidad última y sensibilidad |
| `sql/05_control_y_optimizacion.sql` | Procedimiento transaccional `registrar_pago` con validaciones e índice |
| `sql/00_ejecutar_todo.sql` | Ejecuta todo en orden |

## Requisitos

- MySQL Server **8.0+** (funciones de ventana, CTE y `CHECK`).
- Cliente `mysql`, MySQL Workbench o DBeaver.
- *(Opcional)* Python 3.8+ para regenerar los datos.

## Cómo ejecutarlo (paso a paso)

1. Clona el repositorio y entra a `sql/`:
   ```bash
   git clone https://github.com/<tu-usuario>/<nombre-del-repo>.git
   cd <nombre-del-repo>/sql
   ```
2. Ejecuta todos los scripts (pide contraseña):
   ```bash
   mysql -u root -p < 00_ejecutar_todo.sql
   ```
   Debe ejecutarse desde `sql/` (usa rutas relativas). El script `01` recrea la base `Actuarial_Reservas`.
3. *(Opcional)* Regenerar datos desde la raíz del proyecto: `python scripts/generar_triangulo.py`
   (actualiza `data/*.csv` y deja un `sql/_insert_datos.sql` para sustituir el bloque de inserts de `02_datos.sql`).
4. Prueba las validaciones del procedimiento:
   ```sql
   USE Actuarial_Reservas;
   CALL registrar_pago(2026, 1, 1000);  -- error: celda en el futuro
   CALL registrar_pago(2017, 0, 1000);  -- error: llave duplicada
   ```

## Resultados de referencia (valuación al cierre de 2026)

| Concepto | Valor (MXN) |
|---|---|
| Pagado a la fecha | 90,516,879 |
| Costo último estimado | 110,987,064 |
| **Reserva Chain Ladder (total)** | **20,470,185** |
| Reserva con factores simples (sensibilidad) | 20,480,461 |

La reserva se verificó de forma independiente con un cálculo en Python (coincide al peso).

## Aviso sobre los datos

El triángulo es **sintético**: se generó con un patrón de pago acumulado fijo y ruido aleatorio
(semilla 2026). Sirve para demostrar la metodología; no representa a ninguna aseguradora real.

## Autor

Jaime Patricio Guido Rivera
