package com.alojadatos.repository;

import com.alojadatos.model.Tarifa;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.jdbc.support.GeneratedKeyHolder;
import org.springframework.jdbc.support.KeyHolder;
import org.springframework.stereotype.Repository;

import java.sql.PreparedStatement;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;

/** CRUD de la tabla "tarifa" con JdbcTemplate. */
@Repository
public class TarifaRepository {

    private final JdbcTemplate jdbc;

    public TarifaRepository(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    private static final String COLUMNAS =
            "id, hotel_id, numero_habitacion, precio_noche, fecha_inicio, fecha_fin";

    private static final RowMapper<Tarifa> MAPPER = (rs, rowNum) -> {
        Tarifa t = new Tarifa();
        t.setId(rs.getInt("id"));
        t.setHotelId(rs.getInt("hotel_id"));
        t.setNumeroHabitacion(rs.getInt("numero_habitacion"));
        t.setPrecioNoche(rs.getBigDecimal("precio_noche"));
        t.setFechaInicio(rs.getObject("fecha_inicio", LocalDate.class));
        t.setFechaFin(rs.getObject("fecha_fin", LocalDate.class));
        return t;
    };

    public List<Tarifa> findAll() {
        return jdbc.query("SELECT " + COLUMNAS + " FROM tarifa ORDER BY id", MAPPER);
    }

    public Optional<Tarifa> findById(int id) {
        return jdbc.query("SELECT " + COLUMNAS + " FROM tarifa WHERE id = ?", MAPPER, id)
                   .stream().findFirst();
    }

    public Tarifa save(Tarifa t) {
        String sql = """
                INSERT INTO tarifa (hotel_id, numero_habitacion, precio_noche, fecha_inicio, fecha_fin)
                VALUES (?, ?, ?, ?, ?)
                """;
        KeyHolder keyHolder = new GeneratedKeyHolder();
        jdbc.update(con -> {
            PreparedStatement ps = con.prepareStatement(sql, new String[]{"id"});
            ps.setInt(1, t.getHotelId());
            ps.setInt(2, t.getNumeroHabitacion());
            ps.setBigDecimal(3, t.getPrecioNoche());
            ps.setObject(4, t.getFechaInicio());
            ps.setObject(5, t.getFechaFin());
            return ps;
        }, keyHolder);
        t.setId(keyHolder.getKey().intValue());
        return t;
    }

    public boolean update(int id, Tarifa t) {
        String sql = """
                UPDATE tarifa
                   SET hotel_id = ?, numero_habitacion = ?, precio_noche = ?,
                       fecha_inicio = ?, fecha_fin = ?
                 WHERE id = ?
                """;
        return jdbc.update(sql, t.getHotelId(), t.getNumeroHabitacion(), t.getPrecioNoche(),
                t.getFechaInicio(), t.getFechaFin(), id) > 0;
    }

    public boolean delete(int id) {
        return jdbc.update("DELETE FROM tarifa WHERE id = ?", id) > 0;
    }
}
