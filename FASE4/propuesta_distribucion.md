# Fase 4: Propuesta de Distribución de Base de Datos

## 1. Criterio de Fragmentación
* **Tabla fragmentada:** `pedidos` (tabla transaccional principal con 20,000 registros).
* **Tipo de fragmentación:** Horizontal.
* **Columna de reparto:** `fecha`.
* **Justificación:** En la operación diaria del restaurante, la mayoría de las consultas operativas, cortes de caja y reportes ocurren sobre los pedidos recientes, mientras que los registros anteriores a 2026 solo se consultan para auditorías o reportes históricos. Dividir horizontalmente por fecha evita escanear todo el histórico en consultas cotidianas y mantiene todas las columnas juntas sin requerir `JOIN` adicionales para reconstruir cada pedido.

## 2. Predicados y Validación de Huérfanas
* **Nodo Histórico (`nodo_historico`):** `fecha < '2026-01-01'` (4,945 filas).
* **Nodo Actual (`nodo_actual`):** `fecha >= '2026-01-01'` (15,055 filas).
* **Filas huérfanas:** 0 registros (no existen valores `NULL` en la columna `fecha` y la suma de ambos fragmentos cubre el 100 % de los 20,000 pedidos).

## 3. Estrategia de Replicación y Diseño Distribuido
* **`menu` (Replicar):** Catálogo pequeño de platillos con pocas modificaciones que todos los nodos consultan localmente.
* **`empleados` (Replicar):** Catálogo reducido del personal requerido en ambos nodos para asignar pedidos sin latencia de red.
* **`clientes` (Replicar):** Permite que un mismo cliente tenga historial antiguo y pedidos nuevos sin duplicar registros ni romper integridad referencial.
* **`detalle_pedidos` y `pagos` (Fragmentación derivada):** Tablas de alto volumen transaccional que deben residir en el mismo nodo que su pedido padre para resolver los `JOIN` de forma local.
* **Sincronización de réplicas:** Mediante transacciones distribuidas (`BEGIN ... COMMIT`) que actualicen todos los nodos simultáneamente o triggers de replicación.
* **Prevención de colisión de IDs:** Asignando rangos numéricos distintos por nodo, secuencias con saltos alternos (pares/impares) o identificadores `UUID`.
* **Llaves foráneas:** Apuntan a la copia local del catálogo replicado o a la tabla padre fragmentada dentro del mismo esquema (nunca a vistas globales).

## 4. Script SQL de Implementación (Parte 3)

```sql
create schema nodo_historico;
create schema nodo_actual;

create table nodo_historico.pedidos (like public.pedidos including defaults including constraints);
create table nodo_actual.pedidos (like public.pedidos including defaults including constraints);

alter table nodo_historico.pedidos
  add constraint pk_pedidos_historico primary key (id_pedido),
  add constraint frag_historico check (fecha < '2026-01-01');

alter table nodo_actual.pedidos
  add constraint pk_pedidos_actual primary key (id_pedido),
  add constraint frag_actual check (fecha >= '2026-01-01');

insert into nodo_historico.pedidos select * from public.pedidos where fecha < '2026-01-01';
insert into nodo_actual.pedidos select * from public.pedidos where fecha >= '2026-01-01';

create view nodo_historico.pedidos_global as
  select * from nodo_historico.pedidos
  union all
  select * from nodo_actual.pedidos;