# Descripción del proyecto — AlojaDatos

> Borrador para que **Nicolás** lo revise y lo reescriba con sus palabras
> (commit [HUMANO-Nicolás]). Máximo 1 página.

## Problema

Reservar una habitación de hotel por internet implica coordinar varias cosas a
la vez: que la habitación esté libre en esas fechas, que el pago se procese, y
que no se reserve dos veces la misma habitación cuando dos personas intentan al
mismo tiempo. AlojaDatos resuelve esto como un agregador: concentra varios
hoteles y sus habitaciones, y garantiza que una reserva y su pago se registren
de forma atómica (o los dos, o ninguno).

## Usuarios

- **Huésped:** busca habitaciones, reserva y paga, cancela y califica su estadía.
- **Anfitrión:** publica sus hoteles y habitaciones y bloquea fechas por
  mantenimiento.
- **Administrador:** gestiona los catálogos y supervisa el historial de cambios.
- **Soporte:** atiende tickets de los huéspedes.
- **Inspector:** certifica hoteles.

## Funcionalidades principales

- Reservar y pagar en una sola operación atómica (caso principal).
- Buscar habitaciones disponibles por fechas, capacidad y ciudad.
- Cancelar con penalidad y reembolso según la anticipación.
- Reseñas solo de reservas finalizadas y auditoría automática de estados.
- Administración de hoteles, tarifas, métodos de pago, comodidades y tickets.

El detalle técnico (modelo, transacción, casos de uso, endpoints) está en los
demás documentos de `docs/` y en el `README.md`.
