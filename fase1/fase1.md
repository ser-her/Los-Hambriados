# Fase 1 del Proyecto Integrador — Sistema de Gestión para Restaurante
**Análisis de requerimientos, diccionario de datos y justificación del SGBD elegido**

* **Asignatura / Clave:** Seminario AECBD · Clave 10645
* **Grupo:** 1002 / 1002A · Ciclo 2027-1
* **Equipo:** 5
* **Dominio de negocio:** Restaurante
* **Integrantes:**
  * Irene Karina Martinez Solis
  * Luis Fernando Zaldivar Plata
  * Hernández Escalona Sergio Ituriel
* **Repositorio GitHub:** [Los-Hambriados](https://github.com/ser-her/Los-Hambriados)

---

## 1. Resumen del dominio

El sistema está diseñado para la gestión y administración de un restaurante de comida mexicana, optimizando el registro de sus operaciones diarias. Permite administrar todo el flujo operativo, desde la reservación de mesas por parte de los clientes y la toma de órdenes, hasta el control del personal y la gestión final de los pagos de cada pedido.

Este sistema está dirigido tanto al personal operativo y administrativo del restaurante, para optimizar su flujo de trabajo diario, como a los clientes, mejorando su experiencia de servicio.

---

## 2. Análisis de requerimientos

### 2.1 Objetivo del sistema
Desarrollar un sistema funcional en el que se almacenen y muestren datos prioritarios de acuerdo al giro del negocio, centrado en la gestión de productos y sus precios, el funcionamiento del establecimiento junto a sus empleados ligado a las actividades de cada uno de ellos, la entrada y salida de pedidos, la administración de mesas enfocada a reservaciones y el registro de ventas por día.

### 2.2 Alcance

| ✅ Sí incluye | ❌ No incluye |
| :--- | :--- |
| **Gestión de Menú:** Registro, actualización y consulta de platillos con sus precios y descripciones. | **Control de Inventarios e Insumos:** El sistema no descuenta ingredientes de almacén ni gestiona la compra a proveedores. |
| **Procesamiento de Pagos:** Registro de la transacción final de cobro vinculada al pedido, incluyendo monto, método de pago y generación de folio. | **Integración con Terminales Bancarias en Vivo:** No procesa cobros con tarjetas de crédito/débito en tiempo real (solo registra el método de pago seleccionado). |
| **Gestión de Personal:** Registro y administración de empleados y sus roles en el restaurante (meseros, cajeros, administradores). | **Nómina:** No gestiona el cálculo ni dispersión de nómina de los empleados. |
| **Control de Pedidos (Maestro-Detalle):** Registro de comandas asociadas a una mesa y mesero, permitiendo incluir múltiples platillos y cantidades por orden, así como el seguimiento de su estado (`hecho` / `no hecho`). | — |

### 2.3 Actores / Usuarios del sistema

```mermaid
flowchart LR
    Admin[Administrador] -->|Gestiona menú, empleados y reportes| Sistema((Sistema Restaurante))
    Cliente[Cliente] -->|Consulta menú y solicita reservaciones| Sistema
    Mesero[Mesero] -->|Registra pedidos y actualiza entregas| Sistema
    Cocina[Personal de Cocina] -->|Consulta comandas y actualiza estado| Sistema
    Cajero[Cajero] -->|Registra pagos y genera folios| Sistema
```

| Actor | Qué hace en el sistema |
| :--- | :--- |
| **Administrador** | Gestiona el menú (da de alta/baja platillos y precios), administra los datos de los empleados, asigna roles y visualiza reportes de ventas. |
| **Mesero** | Registra los pedidos asignados a una mesa, consulta el menú disponible y actualiza el estado de los platillos servidos. |
| **Cajero** | Registra el cobro de los pedidos, selecciona el método de pago (efectivo, tarjeta) y genera los folios de pagos. |
| **Cliente** | Solicita y consulta reservaciones de mesas (proporcionando sus datos de contacto) y consulta el menú disponible. |
| **Personal de Cocina** | Consulta la lista de platillos pendientes por preparar de los pedidos activos y actualiza el estado de la orden (`hecho` / `no hecho`). |

### 2.4 Requerimientos funcionales

| ID | Descripción | Prioridad |
| :--- | :--- | :--- |
| **RF-01** | El sistema deberá permitir registrar y consultar el menú, que incluirá platillos, bebidas, precios y disponibilidad. | Alta |
| **RF-02** | El sistema deberá permitir registrar las órdenes o pedidos de los clientes. | Alta |
| **RF-03** | El sistema deberá permitir registrar y administrar la información del personal del restaurante. | Media |
| **RF-04** | El sistema deberá permitir buscar y consultar información de clientes, mesas, órdenes, empleados y productos. | Media |
| **RF-05** | El sistema deberá permitir registrar los pagos de los pedidos, incluyendo el método de pago utilizado. | Alta |
| **RF-06** | El sistema deberá permitir agregar productos a una orden y modificar las cantidades solicitadas. | Alta |

### 2.5 Requerimientos no funcionales

| ID | Atributo | Descripción |
| :--- | :--- | :--- |
| **RNF-01** | **Seguridad** | El sistema deberá proteger la información de clientes, empleados, reservaciones, órdenes y pagos mediante usuarios y contraseñas, además de controlar el acceso según el tipo de usuario. |
| **RNF-02** | **Rendimiento** | El sistema deberá responder a las consultas, registros y actualizaciones de información del restaurante en un tiempo máximo de 5 segundos. |
| **RNF-03** | **Disponibilidad** | El sistema deberá estar disponible durante el horario de operación del restaurante, permitiendo al personal consultar y registrar reservaciones, órdenes, información del personal y pagos sin interrupciones. |
| **RNF-04** | **Usabilidad** | La interfaz debe ser clara y responsiva para permitir el registro rápido de comandas. |
| **RNF-05** | **Confiabilidad** | El sistema debe mantener la integridad referencial de los datos impidiendo el borrado de clientes con pedidos activos, así como la información de pago de los mismos. |

---

## 3. Modelo Entidad-Relación y Diccionario de Datos

### Diagrama Entidad-Relación (Mermaid)

```mermaid
erDiagram
    CLIENTES ||--o{ RESERVACION : realiza
    CLIENTES ||--o{ PEDIDOS : genera
    MESA ||--o{ RESERVACION : asigna
    MESA ||--o{ PEDIDOS : ocupa
    EMPLEADOS ||--o{ PEDIDOS : atiende
    PEDIDOS ||--|{ DETALLE_PEDIDOS : contiene
    MENU ||--o{ DETALLE_PEDIDOS : incluye
    PEDIDOS ||--|| PAGOS : liquida

    CLIENTES {
        int id_cliente PK
        varchar nombre
        varchar telefono
        varchar email UK
    }

    MENU {
        int id_platillo PK
        varchar nom_plato
        decimal precio
        text descripcion
        varchar imgplatillo
    }

    MESA {
        int nmesa PK
        varchar disponibilidad
        int lugares
    }

    EMPLEADOS {
        int id_empleado PK
        varchar nombre
        varchar correo UK
        varchar puesto
    }

    RESERVACION {
        int id_reservacion PK
        int nmesa FK
        int id_cliente FK
        timestamp fecha
    }

    PEDIDOS {
        int id_pedido PK
        int id_cliente FK
        int id_empleado FK
        int nmesa FK
        timestamp fecha
        varchar estado
    }

    DETALLE_PEDIDOS {
        int id_pedido PK, FK
        int id_platillo PK, FK
        int cantidad
        decimal subtotal
    }

    PAGOS {
        int folio PK
        int id_pedido FK, UK
        decimal monto
        timestamp fecha
        varchar fpago
        varchar factura
    }
```

### Diccionario de datos

| Entidad | Atributo | Tipo de dato / restricciones | Descripción de negocio |
| :--- | :--- | :--- | :--- |
| **Clientes** | `ID_Cliente` | `INT` / `PRIMARY KEY`, `AUTO_INCREMENT` | Identificador único del cliente en el sistema. |
| **Clientes** | `Nombre` | `VARCHAR(100)` / `NOT NULL` | Nombre completo del cliente. |
| **Clientes** | `Telefono` | `VARCHAR(15)` / `NOT NULL` | Número telefónico de contacto del cliente. |
| **Clientes** | `Email` | `VARCHAR(100)` / `UNIQUE` | Correo electrónico del cliente. |
| **Menu** | `ID_Platillo` | `INT` / `PRIMARY KEY`, `AUTO_INCREMENT` | Identificador único de cada platillo o bebida. |
| **Menu** | `NomPlato` | `VARCHAR(100)` / `NOT NULL` | Nombre comercial del platillo o bebida. |
| **Menu** | `Precio` | `DECIMAL(10,2)` / `NOT NULL`, `CHECK(Precio > 0)` | Precio de venta del platillo. |
| **Menu** | `Descripcion` | `TEXT` / `NULL` | Breve descripción de los ingredientes o preparación. |
| **Menu** | `imgplatillo` | `VARCHAR(255)` / `NULL` | Ruta relativa o URL donde se almacena la imagen promocional del platillo (ej. `/static/img/tacos.jpg`). |
| **Mesa** | `NMesa` | `INT` / `PRIMARY KEY` | Número físico identificador de la mesa. |
| **Mesa** | `Disponibilidad` | `VARCHAR(20)` / `NOT NULL`, `DEFAULT 'Disponible'` | Estado actual de la mesa (`Disponible`, `Ocupada`, `Reservada`). |
| **Mesa** | `Lugares` | `INT` / `NOT NULL`, `CHECK(Lugares > 0)` | Capacidad máxima de comensales para la mesa. |
| **Empleados** | `ID_Empleado` | `INT` / `PRIMARY KEY`, `AUTO_INCREMENT` | Identificador único del empleado. |
| **Empleados** | `Nombre` | `VARCHAR(100)` / `NOT NULL` | Nombre completo del colaborador. |
| **Empleados** | `Correo` | `VARCHAR(100)` / `UNIQUE`, `NOT NULL` | Correo electrónico de contacto o acceso del empleado. |
| **Empleados** | `Puesto` | `VARCHAR(50)` / `NOT NULL` | Rol laboral (ej. `Mesero`, `Cajero`, `Administrador`). |
| **Reservacion** | `ID_Reservacion` | `INT` / `PRIMARY KEY`, `AUTO_INCREMENT` | Clave única de la solicitud de reserva. |
| **Reservacion** | `NMesa` | `INT` / `FOREIGN KEY (Mesa)`, `NOT NULL` | Número de mesa asignada para la reservación. |
| **Reservacion** | `ID_Cliente` | `INT` / `FOREIGN KEY (Clientes)`, `NOT NULL` | Cliente que solicita y registra la reserva. |
| **Reservacion** | `Fecha` | `DATETIME` / `NOT NULL` | Fecha y hora programadas para la reservación. |
| **Pedidos** | `ID_pedido` | `INT` / `PRIMARY KEY`, `AUTO_INCREMENT` | Folio único de la comanda o pedido. |
| **Pedidos** | `ID_Cliente` | `INT` / `FOREIGN KEY (Clientes)`, `NOT NULL` | Cliente asociado al pedido. |
| **Pedidos** | `ID_Empleado` | `INT` / `FOREIGN KEY (Empleados)`, `NOT NULL` | Mesero que atiende y toma la orden. |
| **Pedidos** | `NMesa` | `INT` / `FOREIGN KEY (Mesa)`, `NOT NULL` | Mesa donde se consume el pedido. |
| **Pedidos** | `Fecha` | `DATETIME` / `NOT NULL`, `DEFAULT CURRENT_TIMESTAMP` | Fecha y hora de apertura del pedido. |
| **Pedidos** | `Estado` | `VARCHAR(20)` / `NOT NULL`, `DEFAULT 'En proceso'` | Estado de la orden (ej. `En proceso`, `Servido`, `Finalizado`). |
| **Detalle_Pedidos** | `ID_pedido` | `INT` / `PRIMARY KEY (Compuesta)`, `FOREIGN KEY` | Folio del pedido al que pertenecen las líneas. |
| **Detalle_Pedidos** | `ID_Platillo` | `INT` / `PRIMARY KEY (Compuesta)`, `FOREIGN KEY` | Platillo ordenado en la comanda. |
| **Detalle_Pedidos** | `Cantidad` | `INT` / `NOT NULL`, `CHECK(Cantidad > 0)` | Número de porciones solicitadas de dicho platillo. |
| **Detalle_Pedidos** | `Subtotal` | `DECIMAL(10,2)` / `NOT NULL` | Importe resultante de multiplicar la cantidad por el precio. |
| **Pagos** | `Folio` | `INT` / `PRIMARY KEY`, `AUTO_INCREMENT` | Identificador del recibo o transacción de pago. |
| **Pagos** | `ID_pedido` | `INT` / `FOREIGN KEY (Pedidos)`, `UNIQUE`, `NOT NULL` | Pedido que se está saldando con el pago. |
| **Pagos** | `Monto` | `DECIMAL(10,2)` / `NOT NULL`, `CHECK(Monto > 0)` | Cantidad total liquidada en la transacción. |
| **Pagos** | `Fecha` | `DATETIME` / `NOT NULL`, `DEFAULT CURRENT_TIMESTAMP` | Fecha y hora en la que se cobró la cuenta. |
| **Pagos** | `FPago` | `VARCHAR(30)` / `NOT NULL` | Forma de pago utilizada (`Efectivo`, `Tarjeta`, `Transferencia`). |
| **Pagos** | `Factura` | `VARCHAR(50)` / `NULL` | Folio o datos fiscales en caso de requerir comprobante. |

---

## 4. Justificación del SGBD elegido

**SGBD elegido:** **PostgreSQL**

1. **Volumen de datos esperado:** Aunque la operación diaria de un restaurante genera un volumen moderado de registros, tablas como `Pedidos`, `Detalle_Pedidos` y `Pagos` crecen exponencialmente con el tiempo al registrar cada transacción consumida. PostgreSQL está diseñado para gestionar tablas con millones de filas mediante mecanismos de indexación avanzada (como árboles B-Tree para llaves primarias y foráneas), lo que garantiza que las consultas de reportes históricos de ventas o estadísticas no degraden el rendimiento transaccional del servicio en tiempo real.
2. **Tipo de transacciones (lecturas vs. escrituras):** El sistema funciona bajo una arquitectura OLTP (*Online Transaction Processing*) caracterizada por una alta concurrencia de escrituras y lecturas simultáneas. Gracias al mecanismo de control de concurrencia multiversión (MVCC) de PostgreSQL, las operaciones de lectura (como un cajero consultando el total de una mesa) no bloquean las operaciones de escritura (como los meseros agregando comandas simultáneamente), optimizando los tiempos de respuesta del servidor sin incurrir en bloqueos de tablas completas.
3. **Necesidad de integridad referencial:** Las transacciones operativas del restaurante exigen el cumplimiento estricto de las propiedades ACID para garantizar consistencia financiera y operativa. Al cerrar un pedido, la inserción en la tabla `Pagos` y la actualización del estado en `Pedidos` deben ejecutarse como un bloque indivisible mediante transacciones atómicas que aplican `ROLLBACK` en caso de falla.
4. **Soporte del ecosistema:** PostgreSQL cuenta con una integración nativa sobresaliente dentro del ecosistema de Python y FastAPI a través de controladores asíncronos de alto rendimiento como `asyncpg` o `psycopg`, así como herramientas de mapeo objeto-relacional como SQLAlchemy o SQLModel. Adicionalmente, ofrece soporte nativo para tipos de datos de alta precisión como `DECIMAL` para cálculos monetarios exactos sin errores de redondeo, campos `TIMESTAMP` con gestión de zona horaria para el control preciso de `Reservacion`, y tipos `JSONB` que permiten escalabilidad futura en la estructura de datos.

---

## 5. Justificación del stack tecnológico (Unidad 3)

* **Stack elegido:** `N/A — se usa el stack por defecto del curso (Python + FastAPI + PostgreSQL).`[cite: 12]