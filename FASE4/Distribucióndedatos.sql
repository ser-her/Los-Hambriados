-- Fase 4: Distribución, transacciones y concurrencia (Restaurante)

-- 4.1 Particionamiento declarativo
CREATE TABLE pedidos_particionada (
    id_pedido INT,
    id_cliente INT,
    id_empleado INT,
    nmesa INT,
    fecha TIMESTAMP,
    estado VARCHAR(50),
    PRIMARY KEY (id_pedido, estado)
) PARTITION BY LIST (estado);

CREATE TABLE pedidos_activos PARTITION OF pedidos_particionada
    FOR VALUES IN ('Pendiente', 'En preparación', 'Servido');

CREATE TABLE pedidos_cerrados PARTITION OF pedidos_particionada
    FOR VALUES IN ('Pagado', 'Cancelado');

INSERT INTO pedidos_particionada (id_pedido, id_cliente, id_empleado, nmesa, fecha, estado)
VALUES 
    (1, 10, 2, 5, NOW(), 'Pendiente'),
    (2, 11, 2, 3, NOW(), 'En preparación'),
    (3, 12, 1, 8, NOW(), 'Pagado'),
    (4, 13, 3, 2, NOW(), 'Cancelado');

-- Ver en qué partición quedó cada fila
SELECT 
    tableoid::regclass AS particion_asignada,
    id_pedido,
    nmesa,
    estado
FROM pedidos_particionada;

-- Reconstruir tabla completa
SELECT * FROM pedidos_activos
UNION ALL
SELECT * FROM pedidos_cerrados;


-- 4.2 Transacciones del dominio

-- Transacción 1 con COMMIT (Pedido y detalle)
BEGIN;

INSERT INTO pedidos (id_pedido, id_cliente, id_empleado, nmesa, fecha, estado)
VALUES (100, 1, 1, 4, NOW(), 'Pendiente');

INSERT INTO detalle_pedidos (id_pedido, id_platillo, cantidad, subtotal)
VALUES (100, 1, 2, 300.00);

COMMIT;

-- Transacción 1 con ROLLBACK (Error por platillo inexistente)
BEGIN;

INSERT INTO pedidos (id_pedido, id_cliente, id_empleado, nmesa, fecha, estado)
VALUES (101, 1, 1, 4, NOW(), 'Pendiente');

INSERT INTO detalle_pedidos (id_pedido, id_platillo, cantidad, subtotal)
VALUES (101, 999, 1, 150.00);

ROLLBACK;

-- Transacción 2 con SAVEPOINT (Pago y liberación de mesa)
BEGIN;

INSERT INTO pagos (folio, id_pedido, monto, fecha, fpago, factura)
VALUES (500, 100, 300.00, NOW(), 'Tarjeta', 'FAC-500');

UPDATE pedidos SET estado = 'Pagado' WHERE id_pedido = 100;

SAVEPOINT pago_registrado;

-- Error simulado en mesa equivocada
UPDATE mesa SET disponibilidad = 'Disponible' WHERE nmesa = 99;

ROLLBACK TO SAVEPOINT pago_registrado;

-- Liberar mesa correcta
UPDATE mesa SET disponibilidad = 'Disponible' WHERE nmesa = 4;

COMMIT;


-- 4.3 Experimentos de concurrencia

-- READ COMMITTED (Lectura no repetible)
-- Sesión A:
BEGIN TRANSACTION ISOLATION LEVEL READ COMMITTED;
SELECT precio FROM menu WHERE id_platillo = 1;

-- Sesión B:
BEGIN;
UPDATE menu SET precio = 180.00 WHERE id_platillo = 1;
COMMIT;

-- Sesión A:
SELECT precio FROM menu WHERE id_platillo = 1;
COMMIT;

-- REPEATABLE READ (Actualización perdida)
-- Sesión B (ejecutar primero):
BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ;
SELECT precio FROM menu WHERE id_platillo = 1;
SELECT pg_sleep(5);
UPDATE menu SET precio = precio + 50 WHERE id_platillo = 1;
ROLLBACK;

-- Sesión A (ejecutar antes de 5 segundos):
BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ;
UPDATE menu SET precio = precio + 20 WHERE id_platillo = 1;
COMMIT;

-- SERIALIZABLE (Write skew en mesas)
UPDATE mesa SET disponibilidad = 'Disponible' WHERE nmesa IN (1, 2);

-- Sesión A:
BEGIN TRANSACTION ISOLATION LEVEL SERIALIZABLE;
SELECT COUNT(*) FROM mesa WHERE disponibilidad = 'Disponible';

-- Sesión B:
BEGIN TRANSACTION ISOLATION LEVEL SERIALIZABLE;
SELECT COUNT(*) FROM mesa WHERE disponibilidad = 'Disponible';

-- Sesión A:
UPDATE mesa SET disponibilidad = 'Ocupada' WHERE nmesa = 1;

-- Sesión B:
UPDATE mesa SET disponibilidad = 'Ocupada' WHERE nmesa = 2;

-- Sesión A:
COMMIT;

-- Sesión B (da error 40001):
COMMIT;


-- 4.4 Decisión de aislamiento
-- Creación de pedido y detalle -> READ COMMITTED (mejor rendimiento en hora pico)
-- Cobro de pedido y liberación de mesa -> REPEATABLE READ (evita cobros duplicados o pérdida de datos)