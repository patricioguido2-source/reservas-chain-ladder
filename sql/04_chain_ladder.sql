-- Script 04: reserva Chain Ladder
--   CDF_j = prod_{k>=j} f_k       (factor a último; sin cola: CDF del último rezago = 1)
--   Último_i = C_{i,diagonal} * CDF_diagonal       Reserva_i = Último_i - C_{i,diagonal}
USE Actuarial_Reservas;

CREATE OR REPLACE VIEW vista_cdf AS
SELECT rezago, EXP(SUM(LN(f_ponderado)) OVER (ORDER BY rezago DESC)) AS cdf
FROM vista_factores
UNION ALL
SELECT MAX(rezago) + 1, 1 FROM vista_factores;

CREATE OR REPLACE VIEW vista_reserva AS
SELECT a.anio_origen,
       a.rezago                         AS rezago_actual,
       a.acumulado                      AS pagado_a_la_fecha,
       c.cdf,
       a.acumulado * c.cdf              AS costo_ultimo,
       a.acumulado * c.cdf - a.acumulado AS reserva_ibnr_ocurridos
FROM vista_acumulado a
JOIN parametros_valuacion p
JOIN vista_cdf c ON c.rezago = a.rezago
WHERE a.rezago = p.anio_valuacion - a.anio_origen;

SELECT anio_origen, rezago_actual, ROUND(pagado_a_la_fecha) AS pagado,
       ROUND(cdf, 4) AS cdf, ROUND(costo_ultimo) AS costo_ultimo, ROUND(reserva_ibnr_ocurridos) AS reserva
FROM vista_reserva ORDER BY anio_origen;

-- Total de la reserva
SELECT ROUND(SUM(reserva_ibnr_ocurridos)) AS reserva_total,
       ROUND(SUM(costo_ultimo)) AS costo_ultimo_total,
       ROUND(SUM(pagado_a_la_fecha)) AS pagado_total
FROM vista_reserva;

-- Razón de siniestralidad última por año de origen = costo último / prima ganada
SELECT r.anio_origen, ROUND(r.costo_ultimo) AS costo_ultimo, pg.prima_ganada,
       ROUND(r.costo_ultimo / pg.prima_ganada * 100, 2) AS razon_siniestralidad_ultima_pct
FROM vista_reserva r JOIN primas_ganadas pg ON pg.anio_origen = r.anio_origen
ORDER BY r.anio_origen;

-- Sensibilidad: reserva total usando factores simples en lugar de ponderados
WITH cdf_simple AS (
    SELECT rezago, EXP(SUM(LN(f_simple)) OVER (ORDER BY rezago DESC)) AS cdf
    FROM vista_factores
    UNION ALL SELECT MAX(rezago) + 1, 1 FROM vista_factores
)
SELECT ROUND(SUM(a.acumulado * c.cdf - a.acumulado)) AS reserva_total_factores_simples
FROM vista_acumulado a
JOIN parametros_valuacion p
JOIN cdf_simple c ON c.rezago = a.rezago
WHERE a.rezago = p.anio_valuacion - a.anio_origen;
