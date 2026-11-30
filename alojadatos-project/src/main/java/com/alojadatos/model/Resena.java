package com.alojadatos.model;

import java.time.LocalDate;

/**
 * Una fila de la tabla "resena" (PK compuesta: reserva_id + tipo_autor).
 *
 *   reserva_id  INT NOT NULL → reserva(id)
 *   tipo_autor  VARCHAR(50) NOT NULL, CHECK IN ('Huesped','Anfitrion')
 *   puntuacion  INT NOT NULL, CHECK BETWEEN 1 AND 5
 *   fecha       DATE
 *   comentario  TEXT
 *
 * El trigger BEFORE trg_resena_validar rechaza la inserción si la reserva
 * no existe o no está 'Finalizada'.
 */
public class Resena {

    private int       reservaId;    // columna reserva_id
    private String    tipoAutor;    // columna tipo_autor
    private int       puntuacion;
    private LocalDate fecha;
    private String    comentario;

    public Resena() { }

    public int getReservaId()                    { return reservaId; }
    public void setReservaId(int reservaId)      { this.reservaId = reservaId; }

    public String getTipoAutor()                 { return tipoAutor; }
    public void setTipoAutor(String tipoAutor)   { this.tipoAutor = tipoAutor; }

    public int getPuntuacion()                   { return puntuacion; }
    public void setPuntuacion(int puntuacion)    { this.puntuacion = puntuacion; }

    public LocalDate getFecha()                  { return fecha; }
    public void setFecha(LocalDate fecha)        { this.fecha = fecha; }

    public String getComentario()                { return comentario; }
    public void setComentario(String comentario) { this.comentario = comentario; }
}
