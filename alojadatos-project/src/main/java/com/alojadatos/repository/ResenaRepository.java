package com.alojadatos.repository;

import com.alojadatos.model.Resena;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.stereotype.Repository;

import java.time.LocalDate;
import java.util.List;

/** Acceso a la tabla "resena" con JdbcTemplate. */
@Repository
public class ResenaRepository {

    private final JdbcTemplate jdbc;

    public ResenaRepository(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    private static final String COLUMNAS =
            "reserva_id, tipo_autor, puntuacion, fecha, comentario";

    private static final RowMapper<Resena> MAPPER = (rs, rowNum) -> {
        Resena r = new Resena();
        r.setReservaId(rs.getInt("reserva_id"));
        r.setTipoAutor(rs.getString("tipo_autor"));
        r.setPuntuacion(rs.getInt("puntuacion"));
        r.setFecha(rs.getObject("fecha", LocalDate.class));
        r.setComentario(rs.getString("comentario"));
        return r;
    };

    public List<Resena> findAll() {
        return jdbc.query("SELECT " + COLUMNAS + " FROM resena ORDER BY reserva_id, tipo_autor", MAPPER);
    }

    /**
     * INSERT en resena. El trigger BEFORE trg_resena_validar valida que la
     * reserva esté 'Finalizada'; si no, lanza RAISE EXCEPTION (400). Si la
     * fecha llega nula se usa la fecha actual. Devuelve la reseña insertada.
     */
    public Resena save(Resena resena) {
        LocalDate fecha = resena.getFecha() != null ? resena.getFecha() : LocalDate.now();
        jdbc.update(
                """
                INSERT INTO resena (reserva_id, tipo_autor, puntuacion, fecha, comentario)
                VALUES (?, ?, ?, ?, ?)
                """,
                resena.getReservaId(), resena.getTipoAutor(), resena.getPuntuacion(),
                fecha, resena.getComentario());
        resena.setFecha(fecha);
        return resena;
    }
}
