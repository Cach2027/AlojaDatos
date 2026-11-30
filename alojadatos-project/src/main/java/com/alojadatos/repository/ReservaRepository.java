package com.alojadatos.repository;

import com.alojadatos.model.Reserva;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.stereotype.Repository;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;
import java.util.Optional;

/** Acceso a la tabla "reserva" con JdbcTemplate: aquí vive TODO el SQL. */
@Repository
public class ReservaRepository {

    private final JdbcTemplate jdbc;

    public ReservaRepository(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }
    private static final String COLUMNAS =
            "id, huesped_id, fecha_inicio, fecha_fin, estado";

    // El RowMapper usa los nombres de las COLUMNAS (snake_case)
    private static final RowMapper<Reserva> MAPPER = (rs, rowNum) -> {
        Reserva r = new Reserva();
        r.setId(rs.getInt("id"));
        r.setHuespedId(rs.getInt("huesped_id"));
        r.setFechaInicio(rs.getObject("fecha_inicio", LocalDate.class));
        r.setFechaFin(rs.getObject("fecha_fin", LocalDate.class));
        r.setEstado(rs.getString("estado"));
        return r;
    };

    // ── READ ───────────────────────────────────────────────────────────

    public List<Reserva> findAll() {
        return jdbc.query("SELECT " + COLUMNAS + " FROM reserva ORDER BY id", MAPPER);
    }

    public Optional<Reserva> findById(int id) {
        return jdbc.query("SELECT " + COLUMNAS + " FROM reserva WHERE id = ?", MAPPER, id)
                   .stream()
                   .findFirst();
    }

    /**
     * Filas de historial_estado de una reserva, de la más antigua a la más
     * reciente. Son el efecto del trigger AFTER de auditoría. Se devuelven
     * como mapas (columnas tal cual) porque es una consulta de solo lectura.
     */
    public List<Map<String, Object>> historial(int reservaId) {
        return jdbc.queryForList(
                """
                SELECT id, usuario_id, reserva_id, pago_id,
                       estado_anterior, estado_nuevo, fecha_hora
                  FROM historial_estado
                 WHERE reserva_id = ?
                 ORDER BY fecha_hora, id
                """, reservaId);
    }

    /**
     * Lee la vista v_reservas_detalle (una fila por habitación reservada, con
     * huésped, hotel, noches, subtotal y estado del último pago). Si se pasa
     * un estado, filtra por estado_reserva; si es null, devuelve todas.
     */
    public List<Map<String, Object>> detalle(String estado) {
        if (estado == null || estado.isBlank()) {
            return jdbc.queryForList("SELECT * FROM v_reservas_detalle ORDER BY reserva_id");
        }
        return jdbc.queryForList(
                "SELECT * FROM v_reservas_detalle WHERE estado_reserva = ? ORDER BY reserva_id",
                estado);
    }

    // ── CREATE / UPDATE / DELETE directos: NO se exponen ──────────────
    // La reserva solo se crea y cambia de estado por procedimientos
    // (sp_registrar_reserva, sp_registrar_pago, sp_cancelar_reserva). Un
    // INSERT/UPDATE directo sobre reserva dispararía el trigger de auditoría,
    // que exige app.usuario_id, así que no tiene sentido ofrecerlos aquí.

    // ── RETO: procedimiento almacenado (solo si cargaron el 03) ───────

    /**
     * CALL sp_registrar_reserva: valida disponibilidad, capacidad, bloqueos, etc.
     * Si algo falla, el RAISE EXCEPTION (P0001) sale como 400 por ManejadorErrores.
     * El INOUT p_reserva_id vuelve como una fila con el id creado.
     */
    public Integer registrarConProcedimiento(int huespedId, int hotelId, int numeroHabitacion,
                                             LocalDate inicio, LocalDate fin, int numeroHuespedes) {
        return jdbc.queryForObject(
                "CALL sp_registrar_reserva(?, ?, ?, ?, ?, ?, NULL::int)",
                Integer.class,
                huespedId, hotelId, numeroHabitacion, inicio, fin, numeroHuespedes);
    }

    // ── PROCEDIMIENTOS DE PAGO Y CANCELACIÓN ───────────────────────────

    /**
     * CALL sp_registrar_pago: registra el pago y pasa la reserva a 'Confirmada'.
     * El INOUT p_pago_id vuelve como una fila; se devuelve ese id.
     */
    public Integer registrarPago(int reservaId, int metodoPagoId, BigDecimal monto) {
        Map<String, Object> fila = jdbc.queryForMap(
                "CALL sp_registrar_pago(?, ?, ?, NULL::int)",
                reservaId, metodoPagoId, monto);
        return (Integer) fila.get("p_pago_id");
    }

    /**
     * CALL sp_cancelar_reserva: cancela y, si estaba pagada, genera el reembolso.
     * Devuelve los dos INOUT (penalidad y monto del reembolso) en un mapa.
     */
    public Map<String, Object> cancelarReserva(int reservaId, int huespedId) {
        return jdbc.queryForMap(
                "CALL sp_cancelar_reserva(?, ?, NULL::numeric, NULL::numeric)",
                reservaId, huespedId);
    }

    // ── CASO PRINCIPAL (R8): reservar y pagar en una sola transacción ──

    /**
     * CALL sp_reservar_y_pagar: registra la reserva y el pago como una única
     * transacción (todo o nada). Si el pago falla, la reserva del paso 1 se
     * deshace. Tiene dos INOUT (p_reserva_id, p_pago_id) que vuelven como una
     * fila; se devuelve ese mapa.
     */
    public Map<String, Object> reservarYPagar(int huespedId, int hotelId, int numeroHabitacion,
                                              LocalDate inicio, LocalDate fin,
                                              int numeroHuespedes, int metodoPagoId) {
        return jdbc.queryForMap(
                "CALL sp_reservar_y_pagar(?, ?, ?, ?, ?, ?, ?, NULL::int, NULL::int)",
                huespedId, hotelId, numeroHabitacion, inicio, fin, numeroHuespedes, metodoPagoId);
    }
}