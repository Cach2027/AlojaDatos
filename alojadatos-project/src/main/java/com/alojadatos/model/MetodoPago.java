package com.alojadatos.model;

/**
 * Una fila de la tabla "metodo_pago".
 *
 *   id           INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY
 *   nombre       VARCHAR(100) NOT NULL
 *   activo       BOOLEAN NOT NULL DEFAULT TRUE
 *   descripcion  TEXT
 *
 * "activo" es Boolean (no boolean) para distinguir "no lo enviaron" (null →
 * se usa el valor por defecto TRUE de la tabla) de "lo enviaron en false".
 */
public class MetodoPago {

    private int     id;
    private String  nombre;
    private Boolean activo;
    private String  descripcion;

    public MetodoPago() { }

    public int getId()                             { return id; }
    public void setId(int id)                      { this.id = id; }

    public String getNombre()                      { return nombre; }
    public void setNombre(String nombre)           { this.nombre = nombre; }

    public Boolean getActivo()                     { return activo; }
    public void setActivo(Boolean activo)          { this.activo = activo; }

    public String getDescripcion()                 { return descripcion; }
    public void setDescripcion(String descripcion) { this.descripcion = descripcion; }
}
