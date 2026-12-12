-- Script 03: triángulo acumulado y factores de desarrollo
USE Actuarial_Reservas;

-- Triángulo acumulado C_{i,j}
CREATE OR REPLACE VIEW vista_acumulado AS
SELECT anio_origen, rezago, monto AS incremental,
       SUM(monto) OVER (PARTITION BY anio_origen ORDER BY rezago) AS acumulado
FROM triangulo_pagos;

-- Factores de desarrollo individuales f_{i,j} = C_{i,j+1} / C_{i,j}
CREATE OR REPLACE VIEW vista_factores_individuales AS
SELECT a.anio_origen, a.rezago, b.acumulado * 1e0 / a.acumulado AS factor
FROM vista_acumulado a
JOIN vista_acumulado b ON b.anio_origen = a.anio_origen AND b.rezago = a.rezago + 1;

-- Factores promedio por rezago: ponderado (chain ladder clásico) y simple.
-- Se multiplica por 1e0 para operar en DOUBLE: la división DECIMAL de MySQL trunca a 6 decimales.
CREATE OR REPLACE VIEW vista_factores AS
SELECT a.rezago,
       SUM(b.acumulado * 1e0) / SUM(a.acumulado) AS f_ponderado,
       AVG(b.acumulado * 1e0 / a.acumulado)  AS f_simple,
       COUNT(*)                             AS n_observaciones
FROM vista_acumulado a
JOIN vista_acumulado b ON b.anio_origen = a.anio_origen AND b.rezago = a.rezago + 1
GROUP BY a.rezago;

-- Vista del triángulo en forma matricial (años de origen en filas)
SELECT anio_origen,
       MAX(CASE WHEN rezago = 0 THEN acumulado END) AS r0,
       MAX(CASE WHEN rezago = 1 THEN acumulado END) AS r1,
       MAX(CASE WHEN rezago = 2 THEN acumulado END) AS r2,
       MAX(CASE WHEN rezago = 3 THEN acumulado END) AS r3,
       MAX(CASE WHEN rezago = 4 THEN acumulado END) AS r4,
       MAX(CASE WHEN rezago = 9 THEN acumulado END) AS r9
FROM vista_acumulado GROUP BY anio_origen ORDER BY anio_origen;

SELECT rezago, ROUND(f_ponderado, 4) AS f_ponderado, ROUND(f_simple, 4) AS f_simple, n_observaciones
FROM vista_factores ORDER BY rezago;
