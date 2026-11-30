package com.alojadatos.repository;

import com.alojadatos.model.MetodoPago;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.jdbc.support.GeneratedKeyHolder;
import org.springframework.jdbc.support.KeyHolder;
import org.springframework.stereotype.Repository;

import java.sql.PreparedStatement;
import java.util.List;
import java.util.Optional;

/** CRUD de la tabla "metodo_pago" con JdbcTemplate. */
@Repository
public class MetodoPagoRepository {

    private final JdbcTemplate jdbc;

    public MetodoPagoRepository(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    private static final String COLUMNAS = "id, nombre, activo, descripcion";

    private static final RowMapper<MetodoPago> MAPPER = (rs, rowNum) -> {
        MetodoPago m = new MetodoPago();
        m.setId(rs.getInt("id"));
        m.setNombre(rs.getString("nombre"));
        m.setActivo(rs.getBoolean("activo"));
        m.setDescripcion(rs.getString("descripcion"));
        return m;
    };

    public List<MetodoPago> findAll() {
        return jdbc.query("SELECT " + COLUMNAS + " FROM metodo_pago ORDER BY id", MAPPER);
    }

    public Optional<MetodoPago> findById(int id) {
        return jdbc.query("SELECT " + COLUMNAS + " FROM metodo_pago WHERE id = ?", MAPPER, id)
                   .stream().findFirst();
    }

    public MetodoPago save(MetodoPago m) {
        boolean activo = m.getActivo() == null ? true : m.getActivo();  // default TRUE de la tabla
        m.setActivo(activo);
        String sql = "INSERT INTO metodo_pago (nombre, activo, descripcion) VALUES (?, ?, ?)";
        KeyHolder keyHolder = new GeneratedKeyHolder();
        jdbc.update(con -> {
            PreparedStatement ps = con.prepareStatement(sql, new String[]{"id"});
            ps.setString(1, m.getNombre());
            ps.setBoolean(2, activo);
            ps.setString(3, m.getDescripcion());
            return ps;
        }, keyHolder);
        m.setId(keyHolder.getKey().intValue());
        return m;
    }

    public boolean update(int id, MetodoPago m) {
        boolean activo = m.getActivo() == null ? true : m.getActivo();
        return jdbc.update(
                "UPDATE metodo_pago SET nombre = ?, activo = ?, descripcion = ? WHERE id = ?",
                m.getNombre(), activo, m.getDescripcion(), id) > 0;
    }

    public boolean delete(int id) {
        return jdbc.update("DELETE FROM metodo_pago WHERE id = ?", id) > 0;
    }
}
