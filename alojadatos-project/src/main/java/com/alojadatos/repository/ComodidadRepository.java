package com.alojadatos.repository;

import com.alojadatos.model.Comodidad;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.jdbc.support.GeneratedKeyHolder;
import org.springframework.jdbc.support.KeyHolder;
import org.springframework.stereotype.Repository;

import java.sql.PreparedStatement;
import java.util.List;
import java.util.Optional;

/** CRUD de la tabla "comodidades" con JdbcTemplate. */
@Repository
public class ComodidadRepository {

    private final JdbcTemplate jdbc;

    public ComodidadRepository(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    private static final String COLUMNAS = "id, descripcion";

    private static final RowMapper<Comodidad> MAPPER = (rs, rowNum) -> {
        Comodidad c = new Comodidad();
        c.setId(rs.getInt("id"));
        c.setDescripcion(rs.getString("descripcion"));
        return c;
    };

    public List<Comodidad> findAll() {
        return jdbc.query("SELECT " + COLUMNAS + " FROM comodidades ORDER BY id", MAPPER);
    }

    public Optional<Comodidad> findById(int id) {
        return jdbc.query("SELECT " + COLUMNAS + " FROM comodidades WHERE id = ?", MAPPER, id)
                   .stream().findFirst();
    }

    public Comodidad save(Comodidad c) {
        String sql = "INSERT INTO comodidades (descripcion) VALUES (?)";
        KeyHolder keyHolder = new GeneratedKeyHolder();
        jdbc.update(con -> {
            PreparedStatement ps = con.prepareStatement(sql, new String[]{"id"});
            ps.setString(1, c.getDescripcion());
            return ps;
        }, keyHolder);
        c.setId(keyHolder.getKey().intValue());
        return c;
    }

    public boolean update(int id, Comodidad c) {
        return jdbc.update("UPDATE comodidades SET descripcion = ? WHERE id = ?",
                c.getDescripcion(), id) > 0;
    }

    public boolean delete(int id) {
        return jdbc.update("DELETE FROM comodidades WHERE id = ?", id) > 0;
    }
}
