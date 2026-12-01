<div align="center">

# 🏨 AlojaDatos

### Reserva, paga y gestiona hoteles desde un solo lugar

*Agregador de habitaciones de hotel con reservas y pagos dentro de la app,<br>
comisión para el anfitrión y la lógica de negocio dentro de PostgreSQL.*

![PostgreSQL](https://img.shields.io/badge/PostgreSQL-16+-336791?logo=postgresql&logoColor=white)
![Java](https://img.shields.io/badge/Java-24-ED8B00?logo=openjdk&logoColor=white)
![Spring Boot](https://img.shields.io/badge/Spring_Boot-API_REST-6DB33F?logo=springboot&logoColor=white)
![Tablas](https://img.shields.io/badge/tablas-21-0ea5e9)
![Procedimientos](https://img.shields.io/badge/procedimientos-8-8b5cf6)
![Triggers](https://img.shields.io/badge/triggers-BEFORE_%2B_AFTER-f59e0b)

**Bases de Datos Avanzadas · Universidad Distrital Francisco José de Caldas**

[Descripción](#-qué-es-alojadatos) ·
[El hotel](#-el-hotel-corazón-del-sistema) ·
[Arquitectura](#-arquitectura) ·
[Diagramas](#-diagramas) ·
[Instalación](#-instalación-y-configuración) ·
[Endpoints](#-endpoints) ·
[Pruebas](#-cómo-probar)

</div>

---

## 📖 ¿Qué es AlojaDatos?

AlojaDatos es una plataforma de reservas de habitaciones de hotel estilo
agregador: los **huéspedes** buscan y reservan habitaciones, pagan en una sola
transacción y cancelan con reembolso según la política, mientras los
**anfitriones** gestionan sus hoteles. La plataforma cobra una **comisión al
anfitrión** por cada reserva.

El proyecto implementa:

- 🗄️ **Base de datos PostgreSQL**: 21 tablas, procedimientos almacenados, triggers, una vista e índices.
- ⚙️ **API REST** con Spring Boot + `JdbcTemplate` (sin JPA).
- 🖥️ **Interfaz web** estática servida por el mismo Spring.

### Actores

| Actor | Qué hace en la plataforma |
|---|---|
| 🧳 **Huésped** | Busca habitaciones, reserva y paga, cancela, deja reseñas |
| 🏨 **Anfitrión** | Administra sus hoteles y habitaciones, tarifas y bloqueos de calendario |
| 💳 **Sistema de cobros** | Liquida comisiones y genera reembolsos |
| 🎧 **Soporte** | Atiende tickets asociados a reservas |
| 🛡️ **Administrador** / 🔍 **Inspector** | Supervisan y certifican hoteles |

---

## ✨ Funcionalidades

| # | Funcionalidad | Dónde vive |
|---|---|---|
| 1 | ⭐ **Reservar y pagar** en una sola transacción atómica (**caso principal**) | `sp_reservar_y_pagar` |
| 2 | Registrar una reserva verificando disponibilidad, capacidad, cruces de fechas y bloqueos | `sp_registrar_reserva` |
| 3 | Registrar el pago de una reserva y confirmarla | `sp_registrar_pago` |
| 4 | Cancelar con cálculo de penalidad y reembolso automático | `sp_cancelar_reserva` |
| 5 | Buscar habitaciones disponibles en un rango, con ciudad opcional | consulta con subconsulta `NOT EXISTS` |
| 6 | Consultar el detalle de reservas (filtro por estado) | vista `v_reservas_detalle` |
| 7 | Dejar reseñas, solo si la reserva está *Finalizada* | trigger `BEFORE` |
| 8 | Historial de cambios de estado, automático | trigger `AFTER` |
| 9 | CRUD de hoteles, métodos de pago, comodidades, tarifas y tickets | API REST |
| 10 | Liquidar comisiones y bloquear fechas | `sp_liquidar_comision`, `sp_bloquear_fechas` |

---

## 🏨 El hotel, corazón del sistema

Todo gira alrededor del **hotel**: sin hotel no hay habitaciones, sin
habitaciones no hay reservas y sin reservas no hay pagos ni comisiones.

```mermaid
flowchart TD
    A["🏨 HOTEL<br/>nombre · ciudad · estado · certificado"]:::hotel
    H["🛏️ HABITACIÓN<br/>tipo · capacidad · precio base"]:::hab
    T["💲 TARIFA<br/>precio por noche en un rango"]:::hab
    B["🔒 BLOQUEO DE CALENDARIO<br/>mantenimiento · uso del anfitrión"]:::hab
    C["🛁 COMODIDADES<br/>wifi · desayuno · piscina ..."]:::hab
    R["📅 RESERVA<br/>fechas · estado"]:::reserva
    P["💳 PAGO"]:::pago
    CO["💰 COMISIÓN al anfitrión"]:::pago
    RE["⭐ RESEÑA"]:::reserva
    AN["👤 ANFITRIÓN<br/>dueño del hotel"]:::usr
    IN["🔍 INSPECTOR<br/>certifica el hotel"]:::usr

    AN -->|administra| A
    IN -.->|certifica| A
    A -->|tiene| H
    H --> T
    H --> B
    H --> C
    H -->|se incluye en| R
    R --> P
    R --> CO
    R --> RE

    classDef hotel fill:#0ea5e9,stroke:#075985,color:#fff,stroke-width:3px
    classDef hab fill:#e0f2fe,stroke:#0284c7,color:#0c4a6e
    classDef reserva fill:#ede9fe,stroke:#7c3aed,color:#4c1d95
    classDef pago fill:#dcfce7,stroke:#16a34a,color:#14532d
    classDef usr fill:#fef3c7,stroke:#d97706,color:#78350f
```

### Qué sabe el sistema de un hotel

| Aspecto | Detalle |
|---|---|
| **Identidad** | nombre, descripción, dirección y ciudad |
| **Estado** | `Activo`, `Inactivo` o `Suspendido` |
| **Responsables** | un anfitrión dueño (obligatorio) y un inspector que lo certifica (opcional) |
| **Habitaciones** | clave compuesta `(hotel_id, numero_habitacion)`; tienen tipo, capacidad y precio base |
| **Estado de habitación** | `Disponible`, `Ocupada` o `Mantenimiento` |
| **Precio** | precio base más **tarifas por rango de fechas** (temporada alta, fines de semana, etc.) |
| **Calendario** | el anfitrión puede **bloquear fechas** de una habitación con un motivo |
| **Comodidades** | catálogo reutilizable asignado a cada habitación |
| **Reseñas** | las escriben huésped y anfitrión sobre una reserva finalizada |

### Reglas que protegen al hotel

- 🚫 **No hay doble reserva.** `sp_registrar_reserva` bloquea la fila de la habitación con `SELECT … FOR UPDATE`, así dos huéspedes no pueden reservar la misma habitación para fechas que se cruzan.
- 🔒 **Fechas bloqueadas no se reservan.** El procedimiento rechaza cualquier reserva que choque con un bloqueo del anfitrión.
- 👥 **Capacidad respetada.** No se acepta un número de huéspedes superior a la capacidad de la habitación.
- 🏷️ **Hotel inactivo no recibe reservas.**
- 🗑️ **Un hotel con reservas no se borra por accidente** (llaves foráneas con `ON DELETE RESTRICT`).
- 💰 **Comisión por reserva** que se liquida al anfitrión con `sp_liquidar_comision`.

### API del hotel

```http
GET    /hoteles                 # listar
GET    /hoteles/{id}            # consultar (404 si no existe)
POST   /hoteles                 # crear (201)
PUT    /hoteles/{id}            # actualizar
DELETE /hoteles/{id}            # eliminar (204, 409 si tiene reservas)
GET    /habitaciones/disponibles?inicio=2027-03-10&fin=2027-03-13&huespedes=2&ciudad=Bogotá
```

---

## 🧱 Arquitectura

Tres capas, cada una con un solo trabajo:

![Arquitectura del sistema](docs/img/arquitectura.png)

```mermaid
flowchart LR
    U["🖥️ Interfaz web<br/>HTML + fetch"]:::ui
    C["🎛️ controller/<br/>códigos HTTP"]:::api
    R["📚 repository/<br/>JdbcTemplate"]:::api
    DB[("🐘 PostgreSQL<br/>tablas · procedimientos<br/>triggers · vista")]:::db

    U -- "JSON" --> C --> R -- "SQL / CALL" --> DB

    classDef ui fill:#fce7f3,stroke:#db2777,color:#831843
    classDef api fill:#dbeafe,stroke:#2563eb,color:#1e3a8a
    classDef db fill:#dcfce7,stroke:#16a34a,color:#14532d
```

- **Base de datos:** PostgreSQL. Scripts en `sql/` (`01_create.sql`,
  `02_datos.sql`, `03_procedimientos_triggers.sql`, `04_pruebas.sql`).
- **API:** Spring Boot con `JdbcTemplate`/`NamedParameterJdbcTemplate` (sin
  JPA). Código en `alojadatos-project/`. Los cambios de estado de reservas y
  pagos pasan siempre por procedimientos; los errores de PostgreSQL se traducen
  a HTTP en `ManejadorErrores`.
- **Interfaz:** una página estática (`src/main/resources/static/`) servida por
  el mismo Spring, con `fetch` al API (mismo origen, sin CORS).

### Cómo se traducen los errores

| Origen en PostgreSQL | Código HTTP | Ejemplo |
|---|---|---|
| `RAISE EXCEPTION` de un procedimiento o trigger | **400** | `El método de pago 6 está inactivo` |
| Violación de FK, CHECK, UNIQUE o NOT NULL (`23xxx`) | **409** | huésped inexistente |
| Id que no existe | **404** | `GET /hoteles/9999` |

El cuerpo de error siempre es `{"error": "<mensaje>"}`.

---

## 📐 Diagramas

### Casos de uso principales

![Casos de uso](docs/img/casos_de_uso.png)

### Modelo entidad-relación (núcleo)

El modelo completo (las 21 tablas) está en
[`docs/03_modelo_er.md`](docs/03_modelo_er.md) y el diagrama Chen del grupo en
`docs/img/E_R.png`. Este es el núcleo alrededor del hotel:

```mermaid
erDiagram
    USUARIO ||--o| ANFITRION : "es"
    USUARIO ||--o| HUESPED : "es"
    USUARIO ||--o| INSPECTOR : "es"
    ANFITRION ||--o{ HOTEL : "administra"
    INSPECTOR |o--o{ HOTEL : "certifica"
    HOTEL ||--o{ HABITACION : "tiene"
    HABITACION ||--o{ TARIFA : "cobra"
    HABITACION ||--o{ BLOQUEO_CALENDARIO : "se bloquea"
    HABITACION }o--o{ COMODIDADES : "ofrece"
    HUESPED ||--o{ RESERVA : "realiza"
    RESERVA ||--|{ INCLUYE : "contiene"
    HABITACION ||--o{ INCLUYE : "se reserva en"
    RESERVA ||--o{ PAGO : "se paga con"
    METODO_PAGO ||--o{ PAGO : "usa"
    PAGO ||--o| REEMBOLSO : "puede generar"
    RESERVA ||--o| COMISION : "genera"
    RESERVA ||--o{ RESENA : "recibe"
    RESERVA ||--o{ TICKET : "puede tener"
    SOPORTE |o--o{ TICKET : "atiende"
    RESERVA ||--o{ HISTORIAL_ESTADO : "audita"
    PAGO ||--o{ HISTORIAL_ESTADO : "audita"

    HOTEL {
        int id PK
        int anfitrion_id FK
        int inspector_id FK
        string nombre
        string ciudad
        string estado
        string certificado
    }
    HABITACION {
        int hotel_id PK
        int numero_habitacion PK
        string tipo
        int capacidad
        decimal precio_base
        string estado
    }
    RESERVA {
        int id PK
        int huesped_id FK
        date fecha_inicio
        date fecha_fin
        string estado
    }
    PAGO {
        int id PK
        int reserva_id FK
        int metodo_pago_id FK
        decimal monto
        string estado
    }
```

### Ciclo de vida de una reserva

```mermaid
flowchart LR
    P["🕓 Pendiente"]:::pend --> |"sp_registrar_pago"| C["✅ Confirmada"]:::ok
    P --> |"sp_cancelar_reserva"| X["❌ Cancelada"]:::bad
    C --> |"sp_cancelar_reserva<br/>penalidad + reembolso"| X
    C --> |"termina la estadía"| F["🏁 Finalizada"]:::fin
    F --> |"trigger BEFORE"| RS["⭐ Reseña permitida"]:::fin

    classDef pend fill:#fef3c7,stroke:#d97706,color:#78350f
    classDef ok fill:#dcfce7,stroke:#16a34a,color:#14532d
    classDef bad fill:#fee2e2,stroke:#dc2626,color:#7f1d1d
    classDef fin fill:#ede9fe,stroke:#7c3aed,color:#4c1d95
```

Cada flecha de cambio de estado escribe una fila en `historial_estado`
mediante el trigger `AFTER` (RN-16).

### Caso principal: reservar y pagar en una transacción

```mermaid
sequenceDiagram
    autonumber
    actor H as 🧳 Huésped
    participant UI as 🖥️ Interfaz
    participant API as ⚙️ API Spring
    participant DB as 🐘 PostgreSQL

    H->>UI: elige hotel, habitación y fechas
    UI->>API: POST /reservas/reservar-y-pagar
    API->>DB: CALL sp_reservar_y_pagar(...)
    rect rgb(224, 242, 254)
        Note over DB: Una sola transacción
        DB->>DB: FOR UPDATE sobre la habitación
        DB->>DB: valida hotel, capacidad, cruces y bloqueos
        DB->>DB: INSERT reserva + incluye
        DB->>DB: valida método de pago y monto
        DB->>DB: INSERT pago, reserva pasa a Confirmada
        DB->>DB: trigger AFTER escribe el historial
    end
    alt todo correcto
        DB-->>API: reserva_id y pago_id
        API-->>UI: 201 Created
    else falla cualquier paso
        rect rgb(254, 226, 226)
            DB-->>API: RAISE EXCEPTION, ROLLBACK total
        end
        API-->>UI: 400 {"error": "..."}
    end
```

---

## 🚀 Instalación y configuración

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

> [!IMPORTANT]
> El `02` va antes que el `03`. Si se carga el `03` primero, los triggers de
> auditoría rechazan los INSERT de datos (exigen un usuario responsable).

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

---

## 🔌 Endpoints

| Método y ruta | Descripción |
|---|---|
| `GET/POST /hoteles`, `GET/PUT/DELETE /hoteles/{id}` | 🏨 CRUD de hoteles |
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
| `POST /reservas/reservar-y-pagar` | ⭐ `sp_reservar_y_pagar` (caso principal) → 201 / 400 |
| `POST /resenas` | Inserta reseña; el trigger BEFORE exige reserva *Finalizada* → 400 |
| `GET /habitaciones/disponibles?inicio=&fin=&huespedes=&ciudad=` | Habitaciones libres (subconsulta `NOT EXISTS`) |

Ejemplo del caso principal:

```http
POST /reservas/reservar-y-pagar
Content-Type: application/json

{
  "huespedId": 4,
  "hotelId": 1,
  "numeroHabitacion": 102,
  "fechaInicio": "2027-03-10",
  "fechaFin": "2027-03-13",
  "numeroHuespedes": 2,
  "metodoPagoId": 1
}
```

```json
{ "reservaId": 22, "pagoId": 21 }
```

---

## 🧪 Cómo probar

| Qué | Cómo |
|---|---|
| Procedimientos y triggers | `psql -d alojadatos_dev -f sql/04_pruebas.sql`, sentencia por sentencia en pgAdmin |
| Rollback del caso principal | contar filas de `reserva`, `incluye`, `pago` e `historial_estado` antes y después de una petición que falla (ver [`docs/04_transaccion.md`](docs/04_transaccion.md)) |
| Concurrencia | dos ventanas de pgAdmin reservando la misma habitación; la segunda espera al `COMMIT` de la primera |
| API | colección de Postman con los códigos 200, 201, 204, 400, 404 y 409 |

---

## 🗂️ Estructura del repositorio

```
ALOJADATOS/
├── sql/
│   ├── 01_create.sql                    # 21 tablas con restricciones
│   ├── 02_datos.sql                     # datos de ejemplo
│   ├── 03_procedimientos_triggers.sql   # vista, índices, procedimientos y triggers
│   ├── 04_pruebas.sql                   # pruebas, incluidas las que fallan a propósito
│   └── reset_db.sh                      # recrea la base y carga 01 → 02 → 03
├── docs/                                # descripción, casos de uso, ER, transacción
│   └── img/                             # diagramas
├── alojadatos-project/                  # API Spring Boot
│   └── src/main/
│       ├── java/.../controller|model|repository
│       └── resources/static/            # interfaz web
├── run.sh
└── README.md
```

---

## ⚠️ Limitaciones conocidas

- La regla **RN-05** (un hotel activo debe tener certificado e inspector) **no**
  está implementada como CHECK: los hoteles 4 y 5 de `02_datos.sql` están
  activos sin certificado. Se documenta como limitación consciente; un CHECK
  los rechazaría y rompería los datos de ejemplo.

---

## 👥 Integrantes

| | Nombre | Código | Rol |
|---|---|---|---|
| 👨‍💻 | **Carlos Andrés Celis Herrera** | 20222020051 | Desarrollo y documentación |
| 👨‍💻 | **Nicolás Romero Rodríguez** | 20222020023 | Desarrollo y documentación |

<div align="center">

Universidad Distrital Francisco José de Caldas · Ingeniería de Sistemas ·
Bases de Datos Avanzadas

</div>