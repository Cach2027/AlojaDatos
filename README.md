# AlojaDatos

AlojaDatos es una plataforma de reservas de habitaciones de hotel estilo
agregador: huéspedes buscan y reservan habitaciones, pagan en una sola
transacción, cancelan con reembolso según la política, y anfitriones gestionan
sus hoteles. El proyecto implementa la base de datos en PostgreSQL (21 tablas,
procedimientos almacenados, triggers, una vista e índices) y una API REST con
Spring Boot + JdbcTemplate, más una interfaz web estática.

## Funcionalidades

1. **Reservar y pagar** en una sola transacción atómica (caso principal, R8).
2. Registrar una reserva verificando disponibilidad, capacidad, cruces de
   fechas y bloqueos.
3. Registrar el pago de una reserva y confirmarla.
4. Cancelar una reserva con cálculo de penalidad y reembolso automático.
5. Buscar habitaciones disponibles en un rango, con ciudad opcional.
6. Consultar el detalle de reservas desde una vista (con filtro por estado).
7. Dejar reseñas, permitidas solo si la reserva está *Finalizada* (trigger).
8. Consultar el historial de cambios de estado, generado por auditoría
   automática (trigger).
9. CRUD de hoteles, métodos de pago, comodidades, tarifas y tickets de soporte.
10. Liquidación de comisiones y bloqueo de fechas (procedimientos).

## Arquitectura

- **Base de datos:** PostgreSQL. Scripts en `sql/` (`01_create.sql`,
  `02_datos.sql`, `03_procedimientos_triggers.sql`, `04_pruebas.sql`).
- **API:** Spring Boot con `JdbcTemplate`/`NamedParameterJdbcTemplate` (sin
  JPA). Código en `alojadatos-project/`. Los cambios de estado de reservas y
  pagos pasan siempre por procedimientos; los errores de PostgreSQL se traducen
  a HTTP en `ManejadorErrores` (409 por restricciones, 400 por `RAISE
  EXCEPTION`).
- **Interfaz:** una página estática (`src/main/resources/static/`) servida por
  el mismo Spring, con `fetch` al API (mismo origen, sin CORS).

## Instalación y configuración

### Requisitos

- PostgreSQL 16 o superior (probado en 17).
- Java 24 (el proyecto usa el Maven wrapper `./mvnw`, no hace falta instalar
  Maven).

### 1. Crear la base y cargar los scripts

Primero crea el `.env` (ver paso 2); `reset_db.sh` lee de ahí la contraseña.
Los scripts deben ejecutarse **en orden** `01 → 02 → 03`. El script
`sql/reset_db.sh` recrea la base y los carga en orden:

```bash
./sql/reset_db.sh
```

Toma `DB_NAME` (por defecto `alojadatos_dev`), `DB_USER` (`postgres`),
`DB_HOST` (`localhost`), `DB_PORT` (`5432`) y `PGPASSWORD` del `.env`. También
puedes pasarlas a mano: `PGPASSWORD=tu_clave ./sql/reset_db.sh`.

A mano, el orden es:

```bash
createdb alojadatos_dev
psql -d alojadatos_dev -f sql/01_create.sql
psql -d alojadatos_dev -f sql/02_datos.sql
psql -d alojadatos_dev -f sql/03_procedimientos_triggers.sql
```

> **Importante:** el `02` va antes que el `03`. Si se carga el `03` primero,
> los triggers de auditoría rechazan los INSERT de datos (exigen un usuario
> responsable).

Pruebas de la capa SQL (opcional):

```bash
psql -d alojadatos_dev -f sql/04_pruebas.sql
```

### 2. Variables de entorno (archivo `.env`)

La contraseña nunca va en el repositorio. Las variables viven en un archivo
`.env` en la raíz, que **no se sube** (está en `.gitignore`). Créalo copiando
la plantilla y pon tu contraseña real:

```bash
cp .env.example .env
# edita .env y cambia DB_PASSWORD (y PGPASSWORD) por tu contraseña
```

El `.env` define `DB_URL`, `DB_USER`, `DB_PASSWORD` (que lee la API) y
`DB_NAME`, `DB_HOST`, `DB_PORT`, `PGPASSWORD` (que lee `sql/reset_db.sh`).
Tanto `reset_db.sh` como `run.sh` cargan el `.env` automáticamente, así que no
hay que exportar nada a mano. Lo que ya esté exportado en la terminal tiene
prioridad sobre el `.env`.

### 3. Arrancar la API y la interfaz

Con el `.env` creado, desde la raíz:

```bash
./run.sh
```

`run.sh` carga el `.env` y arranca Spring Boot. (Equivale a exportar las
variables y ejecutar `cd alojadatos-project && ./mvnw spring-boot:run`.)

La API queda en `http://localhost:8080`. La interfaz se abre en la misma URL
(`http://localhost:8080/`), servida por el mismo Spring.

## Diagrama entidad-relación

El modelo (21 tablas, PK/FK y cardinalidades) está en
[`docs/03_modelo_er.md`](docs/03_modelo_er.md) como diagrama Mermaid. El
diagrama Chen del grupo está en `docs/img/er.png`.

## Endpoints

| Método y ruta | Descripción |
|---|---|
| `GET/POST /hoteles`, `GET/PUT/DELETE /hoteles/{id}` | CRUD de hoteles |
| `GET/POST /metodos-pago`, `GET/PUT/DELETE /metodos-pago/{id}` | CRUD de métodos de pago |
| `GET/POST /comodidades`, `GET/PUT/DELETE /comodidades/{id}` | CRUD de comodidades |
| `GET/POST /tarifas`, `GET/PUT/DELETE /tarifas/{id}` | CRUD de tarifas |
| `GET/POST /tickets`, `GET/PUT/DELETE /tickets/{id}` | CRUD de tickets (cerrar exige solución → 409) |
| `GET /reservas`, `GET /reservas/{id}` | Lectura de reservas |
| `GET /reservas/detalle` | Vista `v_reservas_detalle` (admite `?estado=`) |
| `GET /reservas/{id}/historial` | Historial de estados de la reserva (trigger AFTER) |
| `POST /reservas/registrar` | `sp_registrar_reserva` → 201 / 400 |
| `POST /reservas/{id}/pagar` | `sp_registrar_pago` → 201 / 400 |
| `POST /reservas/{id}/cancelar` | `sp_cancelar_reserva` → 200 con penalidad y reembolso / 400 |
| `POST /reservas/reservar-y-pagar` | `sp_reservar_y_pagar` (caso principal) → 201 / 400 |
| `POST /resenas` | Inserta reseña; el trigger BEFORE exige reserva *Finalizada* → 400 |
| `GET /habitaciones/disponibles?inicio=&fin=&huespedes=&ciudad=` | Habitaciones libres (subconsulta `NOT EXISTS`) |

Códigos de error: **409** por violación de restricción (FK, CHECK, UNIQUE,
NOT NULL), **400** por `RAISE EXCEPTION` de un procedimiento o trigger, **404**
si un id no existe. El cuerpo de error es `{"error": "<mensaje>"}`.

## Limitaciones conocidas

- La regla **RN-05** (un hotel activo debe tener certificado e inspector) **no**
  está implementada como CHECK: los hoteles 4 y 5 de `02_datos.sql` están
  activos sin certificado. Se documenta como limitación consciente; un CHECK
  los rechazaría y rompería los datos de ejemplo.

## Integrantes y roles

> Pendiente de completar por el equipo con nombres completos y roles.

- Carlos Andrés Celis Herrera — <rol>
- Nicolás Romero Rodríguez — <rol>

Universidad Distrital Francisco José de Caldas · Ingeniería de Sistemas ·
Bases de Datos Avanzadas.
