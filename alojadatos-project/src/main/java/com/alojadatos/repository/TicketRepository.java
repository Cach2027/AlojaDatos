package com.alojadatos.repository;

import com.alojadatos.model.Ticket;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.jdbc.support.GeneratedKeyHolder;
import org.springframework.jdbc.support.KeyHolder;
import org.springframework.stereotype.Repository;

import java.sql.PreparedStatement;
import java.sql.Types;
import java.util.List;
import java.util.Optional;

/** CRUD de la tabla "ticket" con JdbcTemplate. */
@Repository
public class TicketRepository {

    private final JdbcTemplate jdbc;

    public TicketRepository(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    private static final String COLUMNAS =
            "id, reserva_id, soporte_id, descripcion, estado, solucion";

    private static final RowMapper<Ticket> MAPPER = (rs, rowNum) -> {
        Ticket t = new Ticket();
        t.setId(rs.getInt("id"));
        t.setReservaId(rs.getInt("reserva_id"));
        t.setSoporteId((Integer) rs.getObject("soporte_id"));  // puede ser NULL
        t.setDescripcion(rs.getString("descripcion"));
        t.setEstado(rs.getString("estado"));
        t.setSolucion(rs.getString("solucion"));
        return t;
    };

    public List<Ticket> findAll() {
        return jdbc.query("SELECT " + COLUMNAS + " FROM ticket ORDER BY id", MAPPER);
    }

    public Optional<Ticket> findById(int id) {
        return jdbc.query("SELECT " + COLUMNAS + " FROM ticket WHERE id = ?", MAPPER, id)
                   .stream().findFirst();
    }

    public Ticket save(Ticket t) {
        if (t.getEstado() == null) t.setEstado("Abierto");
        String sql = """
                INSERT INTO ticket (reserva_id, soporte_id, descripcion, estado, solucion)
                VALUES (?, ?, ?, ?, ?)
                """;
        KeyHolder keyHolder = new GeneratedKeyHolder();
        jdbc.update(con -> {
            PreparedStatement ps = con.prepareStatement(sql, new String[]{"id"});
            ps.setInt(1, t.getReservaId());
            if (t.getSoporteId() != null) ps.setInt(2, t.getSoporteId());
            else ps.setNull(2, Types.INTEGER);
            ps.setString(3, t.getDescripcion());
            ps.setString(4, t.getEstado());
            ps.setString(5, t.getSolucion());
            return ps;
        }, keyHolder);
        t.setId(keyHolder.getKey().intValue());
        return t;
    }

    public boolean update(int id, Ticket t) {
        if (t.getEstado() == null) t.setEstado("Abierto");
        String sql = """
                UPDATE ticket
                   SET reserva_id = ?, soporte_id = ?, descripcion = ?, estado = ?, solucion = ?
                 WHERE id = ?
                """;
        return jdbc.update(sql, t.getReservaId(), t.getSoporteId(), t.getDescripcion(),
                t.getEstado(), t.getSolucion(), id) > 0;
    }

    public boolean delete(int id) {
        return jdbc.update("DELETE FROM ticket WHERE id = ?", id) > 0;
    }
}
