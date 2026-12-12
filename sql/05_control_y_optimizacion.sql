-- Script 05: captura controlada de pagos (transacción + validaciones) e índices
USE Actuarial_Reservas;

DROP PROCEDURE IF EXISTS registrar_pago;
DELIMITER //
CREATE PROCEDURE registrar_pago(IN p_origen SMALLINT, IN p_rezago TINYINT, IN p_monto DECIMAL(16,2))
BEGIN
    DECLARE v_val SMALLINT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    SELECT anio_valuacion INTO v_val FROM parametros_valuacion WHERE id = 1;
    IF p_origen + p_rezago > v_val THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La celda queda fuera del triángulo (futuro respecto a la valuación)';
    END IF;

    START TRANSACTION;
    INSERT INTO triangulo_pagos (anio_origen, rezago, monto) VALUES (p_origen, p_rezago, p_monto);
    COMMIT;
END //
DELIMITER ;

-- Pruebas (las dos primeras fallan a propósito y no modifican nada):
-- CALL registrar_pago(2026, 1, 1000);   -- error: celda en el futuro
-- CALL registrar_pago(2017, 0, 1000);   -- error: llave duplicada, ROLLBACK

CREATE INDEX idx_pagos_rezago ON triangulo_pagos(rezago);

-- El índice por rezago acelera los cruces rezago -> rezago+1 al crecer el triángulo
SHOW INDEX FROM triangulo_pagos;
