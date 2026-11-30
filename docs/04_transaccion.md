# Diseño transaccional del caso principal: Reservar y pagar (R8)

El caso de uso principal de AlojaDatos es **reservar una habitación y pagarla
en una sola operación**. Debe ser atómico: o quedan registrados la reserva y
el pago, o no queda nada. Se implementó con el procedimiento almacenado
`sp_reservar_y_pagar` (archivo `sql/03_procedimientos_triggers.sql`), que la
API expone en `POST /reservas/reservar-y-pagar`.

## Por qué un procedimiento (`CALL`) y no `@Transactional`

- **Una sentencia = una transacción.** Un `CALL` a un procedimiento PL/pgSQL
  se ejecuta como una sola sentencia. PostgreSQL la envuelve en su propia
  transacción: si el procedimiento lanza una excepción, revierte todo lo que
  hizo. No hace falta que Java coordine `BEGIN`/`COMMIT`/`ROLLBACK`.
- **La lógica vive junto a los datos.** Las validaciones (disponibilidad,
  capacidad, método de pago activo, monto correcto) y los dos pasos (crear la
  reserva, crear el pago y confirmarla) están en la base, cerca de las tablas.
  No viajan filas de ida y vuelta a la aplicación entre paso y paso.
- **No hay estados intermedios visibles.** Con `@Transactional` en Java, entre
  el INSERT de la reserva y el del pago hay un instante en que la reserva
  existe sin pago; si el proceso Java se cae ahí, puede quedar a medias según
  la configuración. Dentro del procedimiento, hasta que el `CALL` no termina
  bien, ninguna otra transacción ve la reserva a medias.

`sp_reservar_y_pagar` encadena dos procedimientos reutilizables:
`sp_registrar_reserva` (paso 1) y `sp_registrar_pago` (paso 2). Si el paso 2
falla (por ejemplo, método de pago inactivo), la excepción se propaga y
PostgreSQL deshace también el INSERT del paso 1.

## Qué filas se bloquean y en qué nivel

El nivel de aislamiento es **READ COMMITTED** (el de PostgreSQL por defecto).

- En `sp_registrar_reserva` se hace `SELECT ... FOR UPDATE` sobre la **fila de
  `habitacion`** que se quiere reservar. Ese candado se mantiene hasta el final
  de la transacción. Una segunda transacción que intente reservar la **misma**
  habitación espera en ese candado; habitaciones distintas no se bloquean entre
  sí (el candado es por fila, no por tabla).
- En `sp_registrar_pago` se hace `SELECT ... FOR UPDATE` sobre la **fila de
  `reserva`** antes de registrar el pago, para evitar un doble pago de la misma
  reserva.

## Qué problema evita

Evita la **doble reserva de la misma habitación por concurrencia**. Sin el
candado, dos solicitudes simultáneas para la misma habitación y fechas que se
cruzan podrían pasar ambas la verificación de disponibilidad (cada una sin ver
la reserva de la otra, aún no confirmada) y crear dos reservas en conflicto.
Con el `FOR UPDATE`, la segunda espera a que la primera termine; al despertar,
vuelve a verificar y, si la primera confirmó, rechaza el cruce con un mensaje
claro. Si la primera hizo rollback, la habitación sigue libre y la segunda sí
reserva. La prueba de concurrencia (tres sesiones) está en
`sql/04_pruebas.sql`, sección 5.

## Evidencia real del rollback

Prueba ejecutada contra la base `alojadatos_dev` recién recreada (archivo
completo: `docs/evidencia/04_reservar_y_pagar_rollback.txt`). Se compara por
**conteo de filas**, no por ids: PostgreSQL consume ids de identidad aunque la
transacción haga rollback, así que los ids saltan números; eso es normal.

**Paso 1 — conteo inicial:**

```
 r  | i  | p  | h
----+----+----+----
 20 | 20 | 20 | 12
```

**Paso 2 — `reservar-y-pagar` con método de pago INACTIVO (id 6):**

```
HTTP/1.1 400
{"error":"El método de pago 6 está inactivo"}
```

**Paso 3 — conteo tras el fallo: idéntico al inicial.** La reserva que el
procedimiento había creado en el paso 1 se deshizo junto con el pago fallido:

```
 r  | i  | p  | h
----+----+----+----
 20 | 20 | 20 | 12
```

**Paso 4 — `reservar-y-pagar` con método ACTIVO (id 1):**

```
HTTP/1.1 201
{"reservaId":22,"pagoId":21}
 r  | i  | p  | h
----+----+----+----
 21 | 21 | 21 | 15
```

Las cuatro cifras suben de forma coherente: **+1 reserva, +1 incluye, +1 pago y
+3 historial_estado** (el trigger de auditoría registra tres cambios de estado:
el INSERT de la reserva, el INSERT del pago y el UPDATE de la reserva a
`Confirmada`).
