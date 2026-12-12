-- Proyecto 3: Reservas de siniestros con el método Chain Ladder (MySQL 8.0)
-- Script 01: esquema
DROP DATABASE IF EXISTS Actuarial_Reservas;
CREATE DATABASE Actuarial_Reservas CHARACTER SET utf8mb4;
USE Actuarial_Reservas;

CREATE TABLE parametros_valuacion (
    id             TINYINT PRIMARY KEY,
    anio_valuacion SMALLINT NOT NULL,
    CHECK (id = 1)
);

CREATE TABLE primas_ganadas (
    anio_origen  SMALLINT PRIMARY KEY,
    prima_ganada DECIMAL(16,2) NOT NULL,
    CHECK (prima_ganada > 0)
);

-- Pagos INCREMENTALES por año de origen (año de ocurrencia) y rezago de desarrollo
CREATE TABLE triangulo_pagos (
    anio_origen SMALLINT NOT NULL,
    rezago      TINYINT UNSIGNED NOT NULL,
    monto       DECIMAL(16,2) NOT NULL,
    PRIMARY KEY (anio_origen, rezago),
    FOREIGN KEY (anio_origen) REFERENCES primas_ganadas(anio_origen),
    CHECK (monto >= 0)
);
