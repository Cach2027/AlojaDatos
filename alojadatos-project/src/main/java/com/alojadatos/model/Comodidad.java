package com.alojadatos.model;

/**
 * Una fila de la tabla "comodidades".
 *
 *   id           INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY
 *   descripcion  TEXT NOT NULL
 */
public class Comodidad {

    private int    id;
    private String descripcion;

    public Comodidad() { }

    public int getId()                             { return id; }
    public void setId(int id)                      { this.id = id; }

    public String getDescripcion()                 { return descripcion; }
    public void setDescripcion(String descripcion) { this.descripcion = descripcion; }
}
