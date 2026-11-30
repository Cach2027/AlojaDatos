# Casos de uso — AlojaDatos

Los casos salen de las fichas de los procedimientos y triggers
(`sql/03_procedimientos_triggers.sql`) y de los endpoints de la API. El caso
**principal** es *Reservar y pagar*, el del diseño transaccional (ver
`docs/04_transaccion.md`).

| # | Caso de uso | Actor | Descripción | Implementación |
|---|---|---|---|---|
| CU-0 | **Reservar y pagar (PRINCIPAL)** | Huésped | Reserva una habitación y la paga en una sola transacción atómica: si el pago falla, la reserva no queda registrada. | `sp_reservar_y_pagar` · `POST /reservas/reservar-y-pagar` |
| CU-1 | Registrar reserva | Huésped | Registra una reserva verificando disponibilidad, capacidad, cruces de fechas y bloqueos del calendario. | `sp_registrar_reserva` · `POST /reservas/registrar` |
| CU-2 | Registrar pago | Sistema de Cobros | Registra el pago de una reserva pendiente y la pasa a *Confirmada* en la misma transacción. | `sp_registrar_pago` · `POST /reservas/{id}/pagar` |
| CU-3 | Cancelar reserva | Huésped | Cancela una reserva, calcula la penalidad según la anticipación y, si estaba pagada, genera el reembolso. | `sp_cancelar_reserva` (+ `sp_generar_reembolso`) · `POST /reservas/{id}/cancelar` |
| CU-4 | Liquidar comisión | Sistema de Cobros | Liquida la comisión al anfitrión por cada reserva finalizada (10 % del total por defecto). | `sp_liquidar_comision` |
| CU-5 | Bloquear fechas | Anfitrión | Bloquea fechas de una habitación por mantenimiento o uso personal, sin chocar con reservas activas. | `sp_bloquear_fechas` |
| CU-6 | Calificar estadía | Huésped / Anfitrión | Deja una reseña con puntuación 1–5, permitida solo si la reserva está *Finalizada*. | Trigger BEFORE `trg_resena_validar` · `POST /resenas` |
| CU-7 | Auditar cambios de estado | Administrador | Registra automáticamente cada cambio de estado de una reserva o un pago, con el usuario responsable, la fecha y los estados anterior y nuevo. | Trigger AFTER `trg_*_historial_*` · `GET /reservas/{id}/historial` |
| CU-8 | Buscar habitaciones disponibles | Huésped | Busca habitaciones libres en un rango de fechas, con capacidad suficiente y ciudad opcional, excluyendo reservas activas y bloqueos. | Subconsulta `NOT EXISTS` · `GET /habitaciones/disponibles` |
| CU-9 | Consultar detalle de reservas | Huésped / Administrador | Consulta las reservas con huésped, hotel, habitación, noches, subtotal y estado del último pago, con filtro opcional por estado. | Vista `v_reservas_detalle` · `GET /reservas/detalle` |
| CU-10 | Gestionar catálogos | Administrador / Anfitrión | Alta, consulta, edición y baja de hoteles, métodos de pago, comodidades, tarifas y tickets de soporte. | CRUD REST (`/hoteles`, `/metodos-pago`, `/comodidades`, `/tarifas`, `/tickets`) |
| CU-11 | Gestionar tickets de soporte | Soporte | Abre y resuelve tickets asociados a una reserva; un ticket no puede cerrarse sin una solución registrada. | CRUD `/tickets` + CHECK RN-15 |

## Actores

- **Huésped:** reserva, paga, cancela, califica y busca habitaciones.
- **Anfitrión:** administra sus hoteles y habitaciones y bloquea fechas.
- **Administrador:** gestiona catálogos y supervisa el historial de estados.
- **Sistema de Cobros:** registra pagos, reembolsos y comisiones.
- **Soporte:** atiende los tickets.
- **Inspector:** certifica hoteles (modelado en el esquema; sin flujo propio en la API).
