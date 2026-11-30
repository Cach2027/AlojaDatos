package com.alojadatos.repository;

import org.springframework.jdbc.core.namedparam.MapSqlParameterSource;
import org.springframework.jdbc.core.namedparam.NamedParameterJdbcTemplate;
import org.springframework.stereotype.Repository;

import java.time.LocalDate;
import java.util.List;
import java.util.Map;

/**
 * Consultas sobre "habitacion". La de disponibilidad usa dos subconsultas
 * NOT EXISTS (reservas activas que se cruzan y bloqueos del calendario) para
 * devolver solo las habitaciones libres en un rango.
 */
@Repository
public class HabitacionRepository {

    private final NamedParameterJdbcTemplate namedJdbc;

    public HabitacionRepository(NamedParameterJdbcTemplate namedJdbc) {
        this.namedJdbc = namedJdbc;
    }

    /**
     * Habitaciones disponibles para un rango [inicio, fin) y un número de
     * huéspedes, con ciudad opcional. Se excluyen las que ya tienen una
     * reserva activa que se cruza (primer NOT EXISTS) o un bloqueo de
     * calendario que se cruza (segundo NOT EXISTS). El filtro de ciudad es
     * opcional: CAST(:ciudad AS TEXT) IS NULL deja pasar todo cuando no se
     * envía ciudad.
     */
    public List<Map<String, Object>> disponibles(LocalDate inicio, LocalDate fin,
                                                 int huespedes, String ciudad) {
        String sql = """
                SELECT hab.hotel_id, h.nombre AS hotel, h.ciudad,
                       hab.numero_habitacion, hab.tipo, hab.capacidad, hab.precio_base
                FROM habitacion hab
                JOIN hotel h ON h.id = hab.hotel_id
                WHERE h.estado = 'Activo'
                  AND hab.estado = 'Disponible'
                  AND hab.capacidad >= :huespedes
                  AND (CAST(:ciudad AS TEXT) IS NULL OR h.ciudad = :ciudad)
                  AND NOT EXISTS (
                        SELECT 1 FROM incluye i
                        JOIN reserva r ON r.id = i.reserva_id
                        WHERE i.hotel_id = hab.hotel_id
                          AND i.numero_habitacion = hab.numero_habitacion
                          AND r.estado IN ('Pendiente', 'Confirmada')
                          AND r.fecha_inicio < :fin
                          AND r.fecha_fin   > :inicio)
                  AND NOT EXISTS (
                        SELECT 1 FROM bloqueo_calendario b
                        WHERE b.hotel_id = hab.hotel_id
                          AND b.numero_habitacion = hab.numero_habitacion
                          AND b.fecha_inicio < :fin
                          AND b.fecha_fin   >= :inicio)
                ORDER BY hab.hotel_id, hab.numero_habitacion
                """;
        MapSqlParameterSource params = new MapSqlParameterSource()
                .addValue("inicio", inicio)
                .addValue("fin", fin)
                .addValue("huespedes", huespedes)
                .addValue("ciudad", ciudad);
        return namedJdbc.queryForList(sql, params);
    }
}
