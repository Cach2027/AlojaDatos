package com.alojadatos.model;

/**
 * Una fila de la tabla "ticket".
 *
 *   id           INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY
 *   reserva_id   INT NOT NULL → reserva(id)
 *   soporte_id   INT (nullable) → soporte(usuario_id)
 *   descripcion  TEXT NOT NULL
 *   estado       VARCHAR(30) NOT NULL DEFAULT 'Abierto'
 *                CHECK IN ('Abierto','En proceso','Cerrado')
 *   solucion     TEXT
 *   CHECK (estado <> 'Cerrado' OR solucion IS NOT NULL)  -- cerrar exige solución
 *
 * soporte_id admite NULL, por eso es Integer.
 */
public class Ticket {

    private int     id;
    private int     reservaId;    // columna reserva_id
    private Integer soporteId;    // columna soporte_id (puede ser NULL)
    private String  descripcion;
    private String  estado;
    private String  solucion;

    public Ticket() { }

    public int getId()                             { return id; }
    public void setId(int id)                      { this.id = id; }

    public int getReservaId()                      { return reservaId; }
    public void setReservaId(int reservaId)        { this.reservaId = reservaId; }

    public Integer getSoporteId()                  { return soporteId; }
    public void setSoporteId(Integer soporteId)    { this.soporteId = soporteId; }

    public String getDescripcion()                 { return descripcion; }
    public void setDescripcion(String descripcion) { this.descripcion = descripcion; }

    public String getEstado()                      { return estado; }
    public void setEstado(String estado)           { this.estado = estado; }

    public String getSolucion()                    { return solucion; }
    public void setSolucion(String solucion)       { this.solucion = solucion; }
}
