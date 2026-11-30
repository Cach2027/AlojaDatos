# Modelo entidad-relación — AlojaDatos

Diagrama de las 21 tablas de `sql/01_create.sql` con sus llaves primarias
(PK), foráneas (FK) y cardinalidades. El diagrama Chen del grupo va en
`docs/img/er.png`.

## Notación de cardinalidades (Mermaid)

- `||--o{` : uno a muchos (el lado `o{` es "cero o muchos").
- `||--|{` : uno a muchos (el lado `|{` es "uno o muchos").
- `||--o|` : uno a cero-o-uno (relación 1:1 opcional).
- Las relaciones N:M se resuelven con tablas intermedias (`incluye`,
  `comodidades_habitacion`).

```mermaid
erDiagram
    usuario ||--o| huesped       : "es"
    usuario ||--o| anfitrion     : "es"
    usuario ||--o| administrador : "es"
    usuario ||--o| inspector     : "es"
    usuario ||--o| soporte       : "es"

    anfitrion ||--o{ hotel       : "gestiona"
    inspector ||--o{ hotel       : "certifica"

    hotel ||--|{ habitacion      : "tiene"

    habitacion ||--o{ tarifa              : "tiene"
    habitacion ||--o{ bloqueo_calendario  : "se bloquea en"
    habitacion ||--o{ incluye             : "aparece en"
    habitacion ||--o{ comodidades_habitacion : "ofrece"
    comodidades ||--o{ comodidades_habitacion : "se asigna en"

    huesped ||--o{ reserva       : "hace"
    reserva ||--|{ incluye       : "agrupa"
    reserva ||--o{ pago          : "recibe"
    reserva ||--o{ resena        : "recibe"
    reserva ||--o| comision      : "genera"
    reserva ||--o{ ticket        : "origina"
    reserva ||--o{ historial_estado : "audita"

    metodo_pago ||--o{ pago      : "usa"
    pago ||--o| reembolso        : "puede tener"
    pago ||--o{ historial_estado : "audita"

    soporte ||--o{ ticket        : "atiende"
    usuario ||--o{ historial_estado : "registra"

    usuario {
        int id PK
        varchar nombre
        varchar email UK
        varchar contrasena
        varchar estado
    }
    huesped {
        int usuario_id PK,FK
    }
    anfitrion {
        int usuario_id PK,FK
    }
    administrador {
        int usuario_id PK,FK
    }
    inspector {
        int usuario_id PK,FK
    }
    soporte {
        int usuario_id PK,FK
    }
    metodo_pago {
        int id PK
        varchar nombre
        boolean activo
        text descripcion
    }
    hotel {
        int id PK
        int anfitrion_id FK
        int inspector_id FK "nullable"
        varchar nombre
        varchar ciudad
        varchar estado
        varchar certificado
    }
    habitacion {
        int hotel_id PK,FK
        int numero_habitacion PK
        varchar estado
        varchar tipo
        int capacidad
        decimal precio_base
    }
    tarifa {
        int id PK
        int hotel_id FK
        int numero_habitacion FK
        decimal precio_noche
        date fecha_inicio
        date fecha_fin
    }
    bloqueo_calendario {
        int id PK
        int hotel_id FK
        int numero_habitacion FK
        text motivo
        date fecha_inicio
        date fecha_fin
    }
    reserva {
        int id PK
        int huesped_id FK
        date fecha_inicio
        date fecha_fin
        varchar estado
    }
    incluye {
        int reserva_id PK,FK
        int hotel_id PK,FK
        int numero_habitacion PK,FK
        decimal subtotal
        int numero_huespedes
    }
    comodidades {
        int id PK
        text descripcion
    }
    comodidades_habitacion {
        int hotel_id PK,FK
        int numero_habitacion PK,FK
        int comodidad_id PK,FK
    }
    resena {
        int reserva_id PK,FK
        varchar tipo_autor PK
        int puntuacion
        date fecha
        text comentario
    }
    pago {
        int id PK
        int metodo_pago_id FK
        int reserva_id FK
        decimal monto
        date fecha_pago
        varchar estado
    }
    reembolso {
        int id PK
        int pago_id FK,UK
        decimal monto
        date fecha_reembolso
    }
    ticket {
        int id PK
        int reserva_id FK
        int soporte_id FK "nullable"
        text descripcion
        varchar estado
        text solucion
    }
    comision {
        int id PK
        int reserva_id FK,UK
        decimal monto
        decimal porcentaje
        date fecha_liquidacion
    }
    historial_estado {
        int id PK
        int usuario_id FK
        int reserva_id FK "nullable"
        int pago_id FK "nullable"
        varchar estado_anterior
        varchar estado_nuevo
        timestamp fecha_hora
    }
```

## Notas del modelo

- **Especialización de `usuario`** (exclusiva y parcial): un usuario puede ser
  huésped, anfitrión, administrador, inspector o soporte. Cada subtipo es una
  tabla con PK = FK a `usuario(id)` (relación 1:1 opcional, `||--o|`).
- **`habitacion` es entidad débil** de `hotel`: PK compuesta
  `(hotel_id, numero_habitacion)`.
- **`incluye`** resuelve el N:M entre `reserva` y `habitacion`; es el renglón
  de la reserva con su subtotal.
- **`comodidades_habitacion`** resuelve el N:M entre `habitacion` y
  `comodidades`.
- **`resena`** es entidad débil de `reserva`: PK `(reserva_id, tipo_autor)`.
- **`comision`** y **`reembolso`** son 1:1 (UNIQUE sobre la FK): una comisión
  por reserva finalizada, un reembolso por pago.
- **`historial_estado`** referencia a `reserva` **o** a `pago` (CHECK
  `num_nonnulls(reserva_id, pago_id) = 1`), nunca a ambos a la vez, y siempre
  guarda el `usuario_id` responsable.
