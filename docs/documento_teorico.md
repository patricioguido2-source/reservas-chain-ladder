# Documento teórico y metodológico
## Reservas de siniestros con el método Chain Ladder en SQL

**Autor:** Jaime Patricio Guido Rivera · **Gestor:** MySQL 8.0 · **Enfoque:** cálculo actuarial (daños)

---

## 1. ¿Por qué? (problemática y contexto)

Un siniestro ocurre en una fecha, pero se reporta y se paga a lo largo de los meses o años
siguientes. Al cerrar un ejercicio, la aseguradora tiene obligaciones por siniestros **ya ocurridos
que aún no se terminan de pagar** (o ni siquiera se han reportado). Si estima mal esa obligación,
subestima sus pasivos y puede comprometer su solvencia, o la sobreestima y inmoviliza capital.

La **reserva de siniestros** se estima con métodos actuariales sobre **triángulos de desarrollo**.
Estos triángulos provienen de bases de datos transaccionales; construirlos y calcular las reservas
directamente en SQL hace el proceso reproducible, auditable y fácil de actualizar cada cierre.

## 2. ¿Para qué? (objetivo e impacto)

**Objetivo general.** Estimar la reserva de siniestros ocurridos de un ramo con el método
*Chain Ladder* usando únicamente consultas SQL sobre un triángulo de pagos.

**Objetivos específicos.**
1. Modelar el triángulo de pagos incrementales y las primas ganadas con integridad referencial.
2. Construir el triángulo acumulado y los factores de desarrollo.
3. Calcular factores a último, costo último y reserva por año de origen.
4. Obtener la razón de siniestralidad última y una sensibilidad a la elección de factores.
5. Proteger la captura de nuevos pagos con validaciones y transacciones.

**Impacto.** Un cálculo trazable de la reserva y de la siniestralidad real por año de origen,
insumo de la tarificación y de la información financiera de la aseguradora.

## 3. ¿Cómo? (fundamento teórico y metodología)

### 3.1 Triángulo de desarrollo

Sea $X_{i,j}$ el pago incremental del año de origen $i$ en el rezago $j$ (años transcurridos desde
el origen), y el acumulado $C_{i,j}=\sum_{k\le j}X_{i,k}$. Con valuación en el año $T$ solo se
observan las celdas con $i+j\le T$; el resto (triángulo inferior) es lo que se quiere estimar.

### 3.2 Método Chain Ladder

Supuesto: el desarrollo proporcional de un año de origen al siguiente rezago es estable entre años
de origen y proporcional al acumulado. Los **factores de desarrollo** se estiman como

$$\hat f_j=\frac{\sum_{i} C_{i,j+1}}{\sum_{i} C_{i,j}}\qquad(\text{promedio ponderado por volumen}),$$

tomando solo los años de origen con ambas celdas observadas. El **factor a último** es

$$\widehat{\mathrm{CDF}}_j=\prod_{k=j}^{J-1}\hat f_k,\qquad \widehat{\mathrm{CDF}}_J=1\ (\text{sin factor de cola}).$$

Para el año de origen $i$, cuyo último acumulado observado está en $j_i=T-i$:

$$\widehat{U}_i=C_{i,j_i}\cdot\widehat{\mathrm{CDF}}_{j_i},\qquad \widehat R_i=\widehat U_i-C_{i,j_i},\qquad \widehat R=\sum_i\widehat R_i.$$

La **razón de siniestralidad última** es $\widehat U_i/\text{prima ganada}_i$.

### 3.3 Implementación en SQL

- Acumulado: `SUM(monto) OVER (PARTITION BY anio_origen ORDER BY rezago)`.
- Factores: autounión de la vista acumulada con $j$ y $j+1$.
- CDF: producto acumulado en orden inverso, como $\exp\!\big(\sum \ln \hat f_k\big)$ con `SUM(LN(f)) OVER (ORDER BY rezago DESC)`.
- Los cocientes se calculan en `DOUBLE` (`* 1e0`), porque la división `DECIMAL` de MySQL trunca a 6 decimales y sesgaba la reserva.
- Sensibilidad: la misma reserva con factores promedio simples, mediante una CTE.

### 3.4 Datos

Triángulo sintético de 10 años de origen (2017–2026) y 10 rezagos, generado con un patrón de pago
acumulado (38 %, 62 %, 77 %, … 100 %), un costo último de 62–72 % de la prima y ruido de ±6 %
(`scripts/generar_triangulo.py`, semilla fija).

### 3.5 Metodología paso a paso

1. Esquema con restricciones (`sql/01_esquema.sql`) y carga (`sql/02_datos.sql`).
2. Triángulo acumulado y factores (`sql/03_triangulos.sql`).
3. CDF, reservas y siniestralidad (`sql/04_chain_ladder.sql`).
4. Captura controlada y transacciones (`sql/05_control_y_optimizacion.sql`).
5. **Validación:** reserva total recalculada de forma independiente en Python (20,470,185; coincide).

## 4. Resultados

Pagado a la fecha \$90,516,879; costo último estimado \$110,987,064; **reserva \$20,470,185**.
Los años recientes concentran la reserva (2026 y 2025 suman cerca del 71 %), como es esperable
porque tienen menos desarrollo observado. Con factores simples la reserva cambia en menos de 0.1 %
(\$20,480,461), lo que indica poca sensibilidad en estos datos. Las razones de siniestralidad
últimas quedan entre 62 % y 70 %, consistentes con el nivel usado para generar los datos.

## 5. Limitaciones

- Datos sintéticos y un solo ramo; sin inflación, cambios de mezcla ni siniestros extremos.
- Sin factor de cola: se supone que el rezago 9 es el último.
- Solo pagos; no se usan incurridos (pagos + reservas de caso) ni métodos alternos
  (Bornhuetter-Ferguson, frecuencia-severidad).
- No se estima la **variabilidad** de la reserva (modelo de Mack, bootstrap). Es la extensión natural.
- Reserva sin descuento financiero y sin margen de riesgo.

## 6. Referencias

- Mack, T. (1993). Distribution-free calculation of the standard error of chain ladder reserve estimates. *ASTIN Bulletin, 23*(2), 213–225.
- England, P. D., & Verrall, R. J. (2002). Stochastic claims reserving in general insurance. *British Actuarial Journal, 8*(3), 443–518.
- Friedland, J. (2010). *Estimating Unpaid Claims Using Basic Techniques*. Casualty Actuarial Society.
- Oracle. (s. f.). *MySQL 8.0 Reference Manual*. https://dev.mysql.com/doc/refman/8.0/en/
