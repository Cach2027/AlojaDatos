# Descripción del proyecto — AlojaDatos


## Problema

El sector de hospedaje enfrenta grandes desafíos en campos como la gestión eficiente de inventarios de propiedades, disponibilidad en tiempo real, manejo de reservas además de facturación y evaluación de servicios, pues resulta primordial fundamental que se tenga integridad y concurrencia en los datos. La falta de sistemas centralizados con lógica transaccional rigurosa causa problemas recurrentes como sobre-reservas, inconsistencias en tarifas aplicadas, liquidaciones erróneas de comisiones para anfitriones y pérdidas de trazabilidad en la atención de peticiones, quejas reclamos, sugerencias, denuncias y cancelaciones. Especialmente en esta industria que aún en la actualidad depende mucho del manejo de datos a través de registros físicos.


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
