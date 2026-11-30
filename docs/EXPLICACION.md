# Guía de estudio para la sustentación — AlojaDatos

Material para explicar cada pieza del proyecto. Para cada una: qué hace, dónde
está, cómo explicarla en tres oraciones y dos preguntas probables del docente
con su respuesta. La sustentación es individual: los dos integrantes deben
poder explicar todo.

---

## 1. Caso principal: `sp_reservar_y_pagar` (R8)

**Dónde:** `sql/03_procedimientos_triggers.sql`; endpoint `POST
/reservas/reservar-y-pagar`.

**Explicación (3 oraciones):** Es el caso de uso principal: reserva una
habitación y la paga en una sola transacción. Llama a `sp_registrar_reserva` y
luego a `sp_registrar_pago`; si el pago falla, PostgreSQL deshace también la
reserva. Así nunca queda una reserva sin pago ni un pago sin reserva.

- **P: ¿Por qué un procedimiento y no `@Transactional` en Java?** Porque un
  `CALL` es una sola sentencia y PostgreSQL lo envuelve en una transacción: si
  lanza excepción, revierte todo sin que Java coordine commit/rollback. Además
  la lógica queda junto a los datos y no hay estados intermedios visibles.
- **P: ¿Cómo probaron que el rollback funciona?** Con un método de pago
  inactivo: el endpoint responde 400 y los conteos de reserva, incluye, pago e
  historial quedan idénticos a antes; con un método activo responde 201 y suben
  +1/+1/+1/+3. La evidencia está en `docs/evidencia/04_reservar_y_pagar_rollback.txt`.

## 2. `sp_registrar_reserva` (RF-01)

**Dónde:** `sql/03_procedimientos_triggers.sql`; `POST /reservas/registrar`.

**Explicación:** Crea una reserva solo si todo está bien: fechas coherentes y
futuras, huésped y hotel activos, habitación disponible con capacidad
suficiente, sin cruce con otras reservas ni con bloqueos. Bloquea la fila de la
habitación con `SELECT ... FOR UPDATE` para que dos reservas simultáneas de la
misma habitación no pasen a la vez. Calcula el subtotal sumando el precio de
cada noche (tarifa vigente o precio base) e inserta la reserva y su renglón en
`incluye`.

- **P: ¿Cómo evita la doble reserva por concurrencia?** El `FOR UPDATE` sobre
  la fila de `habitacion` hace que una segunda transacción espere; al
  despertar vuelve a verificar y rechaza el cruce si la primera confirmó.
- **P: ¿Qué pasa si no hay tarifa para esas fechas?** La función
  `fn_precio_noche` usa la tarifa vigente si existe y, si no, el `precio_base`
  de la habitación.

## 3. `sp_registrar_pago` (RF-02) y `sp_cancelar_reserva` (RF-03)

**Dónde:** `sql/03_procedimientos_triggers.sql`; `POST /reservas/{id}/pagar` y
`POST /reservas/{id}/cancelar`.

**Explicación:** `sp_registrar_pago` valida que la reserva esté *Pendiente*,
que el método esté activo y que el monto coincida con el total; registra el
pago y pasa la reserva a *Confirmada*. `sp_cancelar_reserva` calcula la
penalidad según la anticipación (≥7 días 0 %, 3–6 días 50 %, <3 días 100 %) y,
si había pago, genera el reembolso por la diferencia. Ambos bloquean la fila de
la reserva con `FOR UPDATE`.

- **P: ¿Por qué el monto debe coincidir exactamente con el total?** Para que la
  aplicación no pueda registrar un pago por un valor distinto al de la reserva;
  el total se recalcula en la base con `fn_total_reserva`.
- **P: ¿Dónde está la política de cancelación?** En `fn_porcentaje_penalidad`;
  no hay tabla de políticas, se decidió por simplicidad.

## 4. Trigger BEFORE de reseñas: `trg_resena_validar` (RF-05)

**Dónde:** `sql/03_procedimientos_triggers.sql`; `POST /resenas`.

**Explicación:** Antes de insertar una reseña, comprueba que la reserva exista y
esté *Finalizada*; si no, lanza una excepción. Es un trigger porque un CHECK no
puede consultar otra tabla (la reseña está en `resena`, el estado en
`reserva`). La puntuación 1–5 y el tipo de autor ya los garantiza un CHECK del
DDL.

- **P: ¿Por qué un trigger y no un CHECK?** Un CHECK solo ve columnas de su
  propia fila; aquí hay que mirar el estado de otra tabla (`reserva`).
- **P: ¿BEFORE o AFTER, y por qué?** BEFORE, porque se valida antes de escribir:
  si la regla no se cumple, la fila nunca llega a insertarse.

## 5. Trigger AFTER de auditoría: `trg_*_historial_*` (RF-11)

**Dónde:** `sql/03_procedimientos_triggers.sql`; efecto visible en
`GET /reservas/{id}/historial`.

**Explicación:** Después de insertar o cambiar el estado de una reserva o un
pago, escribe una fila en `historial_estado` con el estado anterior, el nuevo,
la fecha y el usuario responsable. El usuario se toma de la variable de sesión
`app.usuario_id`, que los procedimientos definen; como la columna es NOT NULL,
un cambio de estado sin responsable se rechaza. Por eso la API nunca hace un
UPDATE directo del estado: todo pasa por procedimientos.

- **P: ¿De dónde sale el usuario responsable?** De `app.usuario_id`, fijado con
  `set_config` dentro de la transacción; sin él, el trigger aborta el cambio.
- **P: ¿Por qué AFTER?** Porque la auditoría registra un hecho ya ocurrido; se
  escribe después de que el cambio de estado se aplicó.

## 6. Vista `v_reservas_detalle` (R6)

**Dónde:** `sql/03_procedimientos_triggers.sql`; `GET /reservas/detalle`.

**Explicación:** Junta reserva, huésped, hotel, habitación y el estado del
último pago en una sola fila por habitación reservada, para no repetir cinco
JOINs en la aplicación. El estado del pago es una subconsulta que toma el pago
más reciente (puede haber uno fallido y luego uno pagado). La API la expone con
filtro opcional por estado.

- **P: ¿Por qué una vista y no la consulta en Java?** Para centralizar el JOIN
  en la base y que la API y la interfaz lo reutilicen sin duplicar SQL.
- **P: ¿Qué pago muestra si hay varios?** El más reciente por id (`ORDER BY
  p.id DESC LIMIT 1`).

## 7. Búsqueda con `NOT EXISTS` (R5)

**Dónde:** `HabitacionRepository`; `GET /habitaciones/disponibles`.

**Explicación:** Devuelve las habitaciones activas con capacidad suficiente que
no tienen ninguna reserva activa que se cruce con el rango (primer `NOT
EXISTS`) ni ningún bloqueo de calendario que se cruce (segundo `NOT EXISTS`). El
filtro de ciudad es opcional con `CAST(:ciudad AS TEXT) IS NULL`. Es una
consulta de solo lectura, con dos subconsultas correlacionadas.

- **P: ¿Por qué `NOT EXISTS` y no `NOT IN` o un `LEFT JOIN`?** `NOT EXISTS` es
  claro con condiciones de cruce de fechas y no falla con NULLs como podría
  `NOT IN`.
- **P: ¿Cómo se define que dos rangos se cruzan?** `inicio_a < fin_b AND
  fin_a > inicio_b` (para reservas; el bloqueo usa `>=` porque sus fechas son
  inclusivas).

## 8. `ManejadorErrores` (R2, manejo de errores)

**Dónde:** `alojadatos-project/.../controller/ManejadorErrores.java`.

**Explicación:** Es un `@RestControllerAdvice` que traduce los errores de
PostgreSQL a HTTP: una violación de restricción (FK, CHECK, UNIQUE, NOT NULL)
da 409 y un `RAISE EXCEPTION` de un procedimiento o trigger (SQLSTATE P0001) da
400, siempre con `{"error": "<mensaje de PostgreSQL>"}`. Cualquier otro error de
base da 500 con el detalle en consola. Antes el archivo se llamaba `.Java` con J
mayúscula y no compilaba, por eso los 409 salían como 500.

- **P: ¿Cómo distingue un 409 de un 400?** Por el tipo de excepción:
  `DataIntegrityViolationException` → 409; `DataAccessException` con SQLSTATE
  P0001 → 400.
- **P: ¿Por qué no exponen PUT para cambiar el estado de una reserva?** Porque
  el cambio de estado dispara el trigger de auditoría que exige
  `app.usuario_id`; todo cambio de estado se hace por procedimiento.

## 9. Interfaz web (R9)

**Dónde:** `alojadatos-project/src/main/resources/static/` (`index.html`,
`app.js`, `estilos.css`).

**Explicación:** Una sola página servida por el mismo Spring (mismo origen, sin
CORS) con `fetch`. Tiene la tabla de reservas desde la vista, el formulario del
caso principal, el buscador de disponibles y la cancelación. Cuando el API
devuelve un error, muestra el campo `error` tal cual, sin reemplazarlo por un
mensaje genérico.

- **P: ¿Por qué no usaron un framework de frontend?** Para que sea simple y
  explicable, sin build ni dependencias; el requisito pedía HTML + JS.
- **P: ¿Cómo evitan problemas de CORS?** La interfaz la sirve el mismo Spring en
  el puerto 8080, así que es el mismo origen que el API.
