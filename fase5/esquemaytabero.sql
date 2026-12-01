-- ============================================================
-- PROYECTO INTEGRADOR AECBD · FASE 5
-- Esquema estrella, ETL, cubo OLAP y consultas analíticas
-- Equipo 05 · Restaurante «Los Hambriados»
-- ============================================================

-- ------------------------------------------------------------
-- 1. ESQUEMA ESTRELLA (01_esquema_estrella.sql)
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS dim_tiempo (
  id_tiempo integer PRIMARY KEY,  -- yyyymmdd
  fecha date NOT NULL UNIQUE,
  dia smallint NOT NULL, mes smallint NOT NULL, nombre_mes varchar(15) NOT NULL,
  trimestre smallint NOT NULL, anio smallint NOT NULL,
  dia_semana smallint NOT NULL,  -- 1 = lunes ... 7 = domingo
  nombre_dia varchar(12) NOT NULL, es_fin_de_semana boolean NOT NULL
);

CREATE TABLE IF NOT EXISTS dim_platillo (
  id_platillo integer PRIMARY KEY, nom_plato varchar NOT NULL,
  categoria varchar, precio_actual numeric NOT NULL
);

CREATE TABLE IF NOT EXISTS dim_cliente (
  id_cliente integer PRIMARY KEY, nombre varchar NOT NULL, email varchar
);

CREATE TABLE IF NOT EXISTS dim_empleado (
  id_empleado integer PRIMARY KEY, nombre varchar NOT NULL, puesto varchar NOT NULL
);

CREATE TABLE IF NOT EXISTS dim_mesa (
  nmesa integer PRIMARY KEY, lugares integer NOT NULL
);

CREATE TABLE IF NOT EXISTS dim_forma_pago (
  id_forma_pago serial PRIMARY KEY, fpago varchar NOT NULL UNIQUE
);

CREATE TABLE IF NOT EXISTS fact_ventas (
  id_pedido integer NOT NULL,
  id_platillo integer NOT NULL REFERENCES dim_platillo(id_platillo),
  id_tiempo integer NOT NULL REFERENCES dim_tiempo(id_tiempo),
  id_cliente integer NOT NULL REFERENCES dim_cliente(id_cliente),
  id_empleado integer NOT NULL REFERENCES dim_empleado(id_empleado),
  nmesa integer NOT NULL REFERENCES dim_mesa(nmesa),
  id_forma_pago integer REFERENCES dim_forma_pago(id_forma_pago),
  hora smallint NOT NULL, cantidad integer NOT NULL, subtotal numeric NOT NULL,
  PRIMARY KEY (id_pedido, id_platillo)
);

CREATE INDEX IF NOT EXISTS idx_fact_ventas_tiempo ON fact_ventas(id_tiempo);
CREATE INDEX IF NOT EXISTS idx_fact_ventas_platillo ON fact_ventas(id_platillo);

-- ------------------------------------------------------------
-- 2. ETL (03_etl.sql)
-- ------------------------------------------------------------
BEGIN;

TRUNCATE fact_ventas, dim_tiempo, dim_platillo, dim_cliente,
         dim_empleado, dim_mesa, dim_forma_pago RESTART IDENTITY CASCADE;

INSERT INTO dim_tiempo
SELECT to_char(d, 'YYYYMMDD')::int, d::date,
       extract(day FROM d)::smallint, extract(month FROM d)::smallint,
       (ARRAY['enero','febrero','marzo','abril','mayo','junio','julio',
              'agosto','septiembre','octubre','noviembre','diciembre'])[extract(month FROM d)::int],
       extract(quarter FROM d)::smallint, extract(year FROM d)::smallint,
       extract(isodow FROM d)::smallint,
       (ARRAY['lunes','martes','miércoles','jueves','viernes','sábado','domingo'])[extract(isodow FROM d)::int],
       extract(isodow FROM d) IN (6, 7)
FROM generate_series((SELECT min(fecha)::date FROM pedidos)::timestamp,
                     (SELECT max(fecha)::date FROM pedidos)::timestamp,
                     interval '1 day') AS d;

INSERT INTO dim_platillo
SELECT id_platillo, nom_plato,
       CASE WHEN precio < 120 THEN 'Económico' WHEN precio < 250 THEN 'Medio' ELSE 'Premium' END,
       precio FROM menu;

INSERT INTO dim_cliente  SELECT id_cliente, nombre, email FROM clientes;
INSERT INTO dim_empleado SELECT id_empleado, nombre, puesto FROM empleados;
INSERT INTO dim_mesa     SELECT nmesa, lugares FROM mesa;
INSERT INTO dim_forma_pago (fpago) SELECT DISTINCT fpago FROM pagos;
INSERT INTO dim_forma_pago (fpago) VALUES ('Sin pago') ON CONFLICT (fpago) DO NOTHING;

INSERT INTO fact_ventas
SELECT d.id_pedido, d.id_platillo, to_char(p.fecha, 'YYYYMMDD')::int,
       p.id_cliente, p.id_empleado, p.nmesa,
       COALESCE(fp.id_forma_pago, (SELECT id_forma_pago FROM dim_forma_pago WHERE fpago = 'Sin pago')),
       extract(hour FROM p.fecha)::smallint, d.cantidad, d.subtotal
FROM detalle_pedidos d
JOIN pedidos p              ON p.id_pedido = d.id_pedido
LEFT JOIN pagos pg          ON pg.id_pedido = p.id_pedido
LEFT JOIN dim_forma_pago fp ON fp.fpago = pg.fpago
WHERE p.estado = 'Completado';

COMMIT;

-- ------------------------------------------------------------
-- 3. VERIFICACIÓN ETL (04_verificacion_etl.sql)
-- ------------------------------------------------------------
SELECT 'dim_tiempo' AS tabla, count(*) AS filas FROM dim_tiempo
UNION ALL SELECT 'dim_platillo', count(*) FROM dim_platillo
UNION ALL SELECT 'dim_cliente', count(*) FROM dim_cliente
UNION ALL SELECT 'dim_empleado', count(*) FROM dim_empleado
UNION ALL SELECT 'dim_mesa', count(*) FROM dim_mesa
UNION ALL SELECT 'dim_forma_pago', count(*) FROM dim_forma_pago
UNION ALL SELECT 'fact_ventas', count(*) FROM fact_ventas;

SELECT (SELECT count(*) FROM detalle_pedidos d JOIN pedidos p USING (id_pedido) WHERE p.estado = 'Completado') AS filas_origen,
       (SELECT count(*) FROM fact_ventas) AS filas_hechos,
       (SELECT sum(subtotal) FROM detalle_pedidos d JOIN pedidos p USING (id_pedido) WHERE p.estado = 'Completado') AS suma_origen,
       (SELECT sum(subtotal) FROM fact_ventas) AS suma_hechos;

-- ------------------------------------------------------------
-- 4. CUBO OLAP (05_cubo_olap.sql)
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW v_cubo_ventas AS
SELECT CASE WHEN GROUPING(t.anio) = 1 THEN 'TODOS' ELSE t.anio::text END AS anio,
       CASE WHEN GROUPING(p.nom_plato) = 1 THEN 'TODOS' ELSE p.nom_plato END AS platillo,
       CASE WHEN GROUPING(fp.fpago) = 1 THEN 'TODOS' ELSE fp.fpago END AS forma_pago,
       sum(f.subtotal) AS ingreso, sum(f.cantidad) AS unidades,
       count(DISTINCT f.id_pedido) AS pedidos
FROM fact_ventas f
JOIN dim_tiempo t ON t.id_tiempo = f.id_tiempo
JOIN dim_platillo p ON p.id_platillo = f.id_platillo
JOIN dim_forma_pago fp ON fp.id_forma_pago = f.id_forma_pago
GROUP BY CUBE (t.anio, p.nom_plato, fp.fpago);

SELECT * FROM v_cubo_ventas ORDER BY anio, platillo, forma_pago;

-- Roll-up: de mes a trimestre, año y total
SELECT COALESCE(t.anio::text,'TOTAL') AS anio, COALESCE(t.trimestre::text,'Subtotal') AS trimestre,
       COALESCE(t.mes::text,'Subtotal') AS mes, sum(f.subtotal) AS ingreso
FROM fact_ventas f JOIN dim_tiempo t ON t.id_tiempo = f.id_tiempo
GROUP BY ROLLUP (t.anio, t.trimestre, t.mes) ORDER BY t.anio, t.trimestre, t.mes;

-- Drill-down: año → trimestre → mes
SELECT t.anio, sum(f.subtotal) AS ingreso
FROM fact_ventas f JOIN dim_tiempo t ON t.id_tiempo = f.id_tiempo
GROUP BY 1 ORDER BY 1;

SELECT t.trimestre, sum(f.subtotal) AS ingreso
FROM fact_ventas f JOIN dim_tiempo t ON t.id_tiempo = f.id_tiempo
WHERE t.anio = (SELECT max(anio) FROM dim_tiempo)
GROUP BY 1 ORDER BY 1;

SELECT t.mes, t.nombre_mes, sum(f.subtotal) AS ingreso
FROM fact_ventas f JOIN dim_tiempo t ON t.id_tiempo = f.id_tiempo
WHERE t.anio = (SELECT max(anio) FROM dim_tiempo) AND t.trimestre = 3
GROUP BY 1, 2 ORDER BY 1;

-- Slice: un solo año
SELECT p.nom_plato, sum(f.cantidad) AS unidades, sum(f.subtotal) AS ingreso
FROM fact_ventas f JOIN dim_tiempo t ON t.id_tiempo = f.id_tiempo
JOIN dim_platillo p ON p.id_platillo = f.id_platillo
WHERE t.anio = (SELECT max(anio) FROM dim_tiempo)
GROUP BY p.nom_plato ORDER BY ingreso DESC;

-- Dice: varias dimensiones restringidas a la vez
SELECT p.nom_plato, fp.fpago, sum(f.subtotal) AS ingreso
FROM fact_ventas f JOIN dim_tiempo t ON t.id_tiempo = f.id_tiempo
JOIN dim_platillo p ON p.id_platillo = f.id_platillo
JOIN dim_forma_pago fp ON fp.id_forma_pago = f.id_forma_pago
WHERE t.anio = (SELECT max(anio) FROM dim_tiempo)
  AND t.trimestre IN (3, 4) AND fp.fpago <> 'Sin pago'
GROUP BY p.nom_plato, fp.fpago ORDER BY p.nom_plato, ingreso DESC;

-- ------------------------------------------------------------
-- 5. VISTAS BASE PARA VENTANAS (06_ventanas.sql, parte de vistas)
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW v_ingreso_mensual AS
SELECT t.anio, t.mes, t.nombre_mes, sum(f.subtotal) AS ingreso
FROM fact_ventas f JOIN dim_tiempo t ON t.id_tiempo = f.id_tiempo
WHERE t.fecha < date_trunc('month', (SELECT max(t2.fecha) FROM fact_ventas f2 JOIN dim_tiempo t2 ON t2.id_tiempo = f2.id_tiempo))
GROUP BY t.anio, t.mes, t.nombre_mes;

CREATE OR REPLACE VIEW v_ingreso_diario AS
SELECT t.fecha, t.dia_semana, t.nombre_dia, sum(f.subtotal) AS ingreso
FROM fact_ventas f JOIN dim_tiempo t ON t.id_tiempo = f.id_tiempo
WHERE t.fecha < date_trunc('month', (SELECT max(t2.fecha) FROM fact_ventas f2 JOIN dim_tiempo t2 ON t2.id_tiempo = f2.id_tiempo))
GROUP BY t.fecha, t.dia_semana, t.nombre_dia;

-- ------------------------------------------------------------
-- 6. CONSULTAS CON FUNCIONES DE VENTANA (06_ventanas.sql)
-- ------------------------------------------------------------
-- Consulta 1 (pregunta 1): ranking, porcentaje y acumulado
SELECT p.nom_plato, p.categoria, sum(f.subtotal) AS ingreso, sum(f.cantidad) AS unidades,
       RANK() OVER (ORDER BY sum(f.subtotal) DESC) AS lugar,
       RANK() OVER (ORDER BY sum(f.cantidad) DESC) AS lugar_unidades,
       round(100 * sum(f.subtotal) / sum(sum(f.subtotal)) OVER (), 2) AS pct_total,
       round(100 * sum(sum(f.subtotal)) OVER (ORDER BY sum(f.subtotal) DESC, p.nom_plato
             ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) / sum(sum(f.subtotal)) OVER (), 2) AS pct_acumulado
FROM fact_ventas f JOIN dim_platillo p ON p.id_platillo = f.id_platillo
GROUP BY p.id_platillo, p.nom_plato, p.categoria ORDER BY lugar;

-- Consulta 2 (pregunta 2): LAG y acumulado anual
SELECT anio, mes, nombre_mes, ingreso, LAG(ingreso) OVER w AS ingreso_mes_anterior,
       round(100 * (ingreso - LAG(ingreso) OVER w) / NULLIF(LAG(ingreso) OVER w, 0), 1) AS variacion_pct,
       SUM(ingreso) OVER (PARTITION BY anio ORDER BY mes) AS acumulado_anio
FROM v_ingreso_mensual
WINDOW w AS (ORDER BY anio, mes)
ORDER BY anio, mes;

-- Consulta 3a (pregunta 3): ranking por día de la semana
SELECT nombre_dia, count(*) AS dias_con_venta, round(avg(ingreso), 2) AS ingreso_promedio_diario,
       RANK() OVER (ORDER BY avg(ingreso) DESC) AS lugar
FROM v_ingreso_diario GROUP BY dia_semana, nombre_dia ORDER BY lugar;

-- Consulta 3b (pregunta 3): promedio móvil de 7 días
SELECT fecha, ingreso,
       round(avg(ingreso) OVER (ORDER BY fecha ROWS BETWEEN 6 PRECEDING AND CURRENT ROW), 2) AS promedio_movil_7d
FROM v_ingreso_diario ORDER BY fecha;

-- Pico y valle del promedio móvil
WITH m AS (
  SELECT fecha,
         round(avg(ingreso) OVER (ORDER BY fecha ROWS BETWEEN 6 PRECEDING AND CURRENT ROW), 2) AS promedio_movil_7d,
         row_number() OVER (ORDER BY fecha) AS n
  FROM v_ingreso_diario
)
(SELECT 'pico' AS tipo, fecha, promedio_movil_7d FROM m WHERE n >= 7 ORDER BY promedio_movil_7d DESC LIMIT 1)
UNION ALL
(SELECT 'valle', fecha, promedio_movil_7d FROM m WHERE n >= 7 ORDER BY promedio_movil_7d ASC LIMIT 1);

-- ------------------------------------------------------------
-- 7. USUARIO DE SOLO LECTURA PARA EL TABLERO (5.6)
-- 1) Usuario de solo lectura (contraseña sin acentos ni ñ)
CREATE ROLE superset_ro LOGIN PASSWORD 'qwerty098123';
GRANT USAGE ON SCHEMA public TO superset_ro;