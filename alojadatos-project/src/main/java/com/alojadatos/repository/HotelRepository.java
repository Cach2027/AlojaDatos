package com.alojadatos.repository;

import com.alojadatos.model.Hotel;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.jdbc.support.GeneratedKeyHolder;
import org.springframework.jdbc.support.KeyHolder;
import org.springframework.stereotype.Repository;

import java.sql.PreparedStatement;
import java.util.List;
import java.util.Optional;

/** CRUD de la tabla "hotel" con JdbcTemplate. */
@Repository
public class HotelRepository {

    private final JdbcTemplate jdbc;

    public HotelRepository(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    private static final String COLUMNAS =
            "id, anfitrion_id, inspector_id, nombre, descripcion, direccion, ciudad, estado, certificado";

    private static final RowMapper<Hotel> MAPPER = (rs, rowNum) -> {
        Hotel h = new Hotel();
        h.setId(rs.getInt("id"));
        h.setAnfitrionId(rs.getInt("anfitrion_id"));
        h.setInspectorId((Integer) rs.getObject("inspector_id"));  // puede ser NULL
        h.setNombre(rs.getString("nombre"));
        h.setDescripcion(rs.getString("descripcion"));
        h.setDireccion(rs.getString("direccion"));
        h.setCiudad(rs.getString("ciudad"));
        h.setEstado(rs.getString("estado"));
        h.setCertificado(rs.getString("certificado"));
        return h;
    };

    public List<Hotel> findAll() {
        return jdbc.query("SELECT " + COLUMNAS + " FROM hotel ORDER BY id", MAPPER);
    }

    public Optional<Hotel> findById(int id) {
        return jdbc.query("SELECT " + COLUMNAS + " FROM hotel WHERE id = ?", MAPPER, id)
                   .stream().findFirst();
    }

    /** INSERT y devuelve el hotel con el id que generó PostgreSQL. */
    public Hotel save(Hotel h) {
        if (h.getEstado() == null) h.setEstado("Activo");
        String sql = """
                INSERT INTO hotel (anfitrion_id, inspector_id, nombre, descripcion,
                                   direccion, ciudad, estado, certificado)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                """;
        KeyHolder keyHolder = new GeneratedKeyHolder();
        jdbc.update(con -> {
            PreparedStatement ps = con.prepareStatement(sql, new String[]{"id"});
            ps.setInt(1, h.getAnfitrionId());
            if (h.getInspectorId() != null) ps.setInt(2, h.getInspectorId());
            else ps.setNull(2, java.sql.Types.INTEGER);
            ps.setString(3, h.getNombre());
            ps.setString(4, h.getDescripcion());
            ps.setString(5, h.getDireccion());
            ps.setString(6, h.getCiudad());
            ps.setString(7, h.getEstado());
            ps.setString(8, h.getCertificado());
            return ps;
        }, keyHolder);
        h.setId(keyHolder.getKey().intValue());
        return h;
    }

    /** true si actualizó una fila; false si el id no existe. */
    public boolean update(int id, Hotel h) {
        if (h.getEstado() == null) h.setEstado("Activo");
        String sql = """
                UPDATE hotel
                   SET anfitrion_id = ?, inspector_id = ?, nombre = ?, descripcion = ?,
                       direccion = ?, ciudad = ?, estado = ?, certificado = ?
                 WHERE id = ?
                """;
        return jdbc.update(sql, h.getAnfitrionId(), h.getInspectorId(), h.getNombre(),
                h.getDescripcion(), h.getDireccion(), h.getCiudad(), h.getEstado(),
                h.getCertificado(), id) > 0;
    }

    /** true si borró una fila; false si el id no existe. */
    public boolean delete(int id) {
        return jdbc.update("DELETE FROM hotel WHERE id = ?", id) > 0;
    }
}
