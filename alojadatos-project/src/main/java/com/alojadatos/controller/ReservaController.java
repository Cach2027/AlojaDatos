package com.alojadatos.controller;

import com.alojadatos.model.Reserva;
import com.alojadatos.repository.ReservaRepository;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;

/**
 * Endpoints REST de "reservas".
 *
 * La reserva es la entidad principal y su estado solo cambia a través de
 * procedimientos (regla de los triggers de auditoría, sección 5.3 del
 * contrato): por eso NO hay POST/PUT/DELETE directos sobre reserva. La
 * creación y los cambios de estado pasan por sp_registrar_reserva,
 * sp_registrar_pago y sp_cancelar_reserva.
 *
 *   GET  /reservas               → lista todas             200
 *   GET  /reservas/{id}          → una por id              200 · 404
 *   POST /reservas/registrar     → CALL sp_registrar_reserva   201 · 400
 *   POST /reservas/{id}/pagar    → CALL sp_registrar_pago      201 · 400
 *   POST /reservas/{id}/cancelar → CALL sp_cancelar_reserva    200 · 400
 */
@RestController
@RequestMapping("/reservas")
public class ReservaController {

    private final ReservaRepository repo;

    public ReservaController(ReservaRepository repo) {
        this.repo = repo;
    }

    // ── LECTURA ────────────────────────────────────────────────────────

    @GetMapping
    public List<Reserva> listar() {
        return repo.findAll();
    }

    /**
     * Vista v_reservas_detalle (R6). Admite ?estado= para filtrar por estado
     * de la reserva (Pendiente, Confirmada, Cancelada, Finalizada).
     */
    @GetMapping("/detalle")
    public List<Map<String, Object>> detalle(
            @RequestParam(value = "estado", required = false) String estado) {
        return repo.detalle(estado);
    }

    @GetMapping("/{id}")
    public ResponseEntity<Reserva> buscar(@PathVariable("id") int id) {
        return repo.findById(id)
                   .map(ResponseEntity::ok)
                   .orElse(ResponseEntity.notFound().build());
    }

    /** Historial de cambios de estado de una reserva (efecto del trigger AFTER). */
    @GetMapping("/{id}/historial")
    public ResponseEntity<List<Map<String, Object>>> historial(@PathVariable("id") int id) {
        if (repo.findById(id).isEmpty()) {
            return ResponseEntity.notFound().build();
        }
        return ResponseEntity.ok(repo.historial(id));
    }

    // ── PROCEDIMIENTOS (único camino para crear/cambiar estado) ─────────

    /** Cuerpo del POST /reservas/registrar (record: no es una tabla). */
    public record SolicitudReserva(int huespedId, int hotelId, int numeroHabitacion,
                                   LocalDate fechaInicio, LocalDate fechaFin,
                                   int numeroHuespedes) { }

    /** Registra una reserva con sp_registrar_reserva → 201 / 400. */
    @PostMapping("/registrar")
    public ResponseEntity<Map<String, Integer>> registrar(@RequestBody SolicitudReserva s) {
        Integer id = repo.registrarConProcedimiento(s.huespedId(), s.hotelId(),
                s.numeroHabitacion(), s.fechaInicio(), s.fechaFin(), s.numeroHuespedes());
        return ResponseEntity.status(HttpStatus.CREATED).body(Map.of("reservaId", id));
    }

    /** Cuerpo del POST /reservas/{id}/pagar. */
    public record SolicitudPago(int metodoPagoId, BigDecimal monto) { }

    /** Registra el pago con sp_registrar_pago (reserva pasa a Confirmada) → 201 / 400. */
    @PostMapping("/{id}/pagar")
    public ResponseEntity<Map<String, Integer>> pagar(@PathVariable("id") int id,
                                                      @RequestBody SolicitudPago s) {
        Integer pagoId = repo.registrarPago(id, s.metodoPagoId(), s.monto());
        return ResponseEntity.status(HttpStatus.CREATED).body(Map.of("pagoId", pagoId));
    }

    /** Cuerpo del POST /reservas/{id}/cancelar. */
    public record SolicitudCancelacion(int huespedId) { }

    /** Cancela con sp_cancelar_reserva; devuelve penalidad y reembolso → 200 / 400. */
    @PostMapping("/{id}/cancelar")
    public ResponseEntity<Map<String, Object>> cancelar(@PathVariable("id") int id,
                                                        @RequestBody SolicitudCancelacion s) {
        Map<String, Object> salida = repo.cancelarReserva(id, s.huespedId());
        return ResponseEntity.ok(Map.of(
                "penalidad",      salida.get("p_penalidad"),
                "montoReembolso", salida.get("p_monto_reembolso")));
    }

    // ── CASO PRINCIPAL (R8) ─────────────────────────────────────────────

    /** Cuerpo del POST /reservas/reservar-y-pagar. */
    public record SolicitudReservarYPagar(int huespedId, int hotelId, int numeroHabitacion,
                                          LocalDate fechaInicio, LocalDate fechaFin,
                                          int numeroHuespedes, int metodoPagoId) { }

    /**
     * Reservar y pagar en una sola transacción con sp_reservar_y_pagar → 201 / 400.
     * Si el pago falla, la reserva no queda registrada (rollback dentro del
     * procedimiento). Devuelve el id de la reserva y el del pago creados.
     */
    @PostMapping("/reservar-y-pagar")
    public ResponseEntity<Map<String, Object>> reservarYPagar(@RequestBody SolicitudReservarYPagar s) {
        Map<String, Object> salida = repo.reservarYPagar(s.huespedId(), s.hotelId(),
                s.numeroHabitacion(), s.fechaInicio(), s.fechaFin(),
                s.numeroHuespedes(), s.metodoPagoId());
        return ResponseEntity.status(HttpStatus.CREATED).body(Map.of(
                "reservaId", salida.get("p_reserva_id"),
                "pagoId",    salida.get("p_pago_id")));
    }
}
