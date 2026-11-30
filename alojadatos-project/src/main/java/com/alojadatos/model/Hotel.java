package com.alojadatos.model;

/**
 * Una fila de la tabla "hotel".
 *
 *   id            INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY
 *   anfitrion_id  INT NOT NULL → anfitrion(usuario_id)
 *   inspector_id  INT (nullable) → inspector(usuario_id)
 *   nombre        VARCHAR(150) NOT NULL
 *   descripcion   TEXT
 *   direccion     VARCHAR(255)
 *   ciudad        VARCHAR(100)
 *   estado        VARCHAR(30) NOT NULL DEFAULT 'Activo'
 *                 CHECK IN ('Activo','Inactivo','Suspendido')
 *   certificado   VARCHAR(150)
 *
 * inspector_id admite NULL, por eso es Integer (no int).
 */
public class Hotel {

    private int     id;
    private int     anfitrionId;   // columna anfitrion_id
    private Integer inspectorId;   // columna inspector_id (puede ser NULL)
    private String  nombre;
    private String  descripcion;
    private String  direccion;
    private String  ciudad;
    private String  estado;
    private String  certificado;

    public Hotel() { }

    public int getId()                              { return id; }
    public void setId(int id)                       { this.id = id; }

    public int getAnfitrionId()                     { return anfitrionId; }
    public void setAnfitrionId(int anfitrionId)     { this.anfitrionId = anfitrionId; }

    public Integer getInspectorId()                 { return inspectorId; }
    public void setInspectorId(Integer inspectorId) { this.inspectorId = inspectorId; }

    public String getNombre()                       { return nombre; }
    public void setNombre(String nombre)            { this.nombre = nombre; }

    public String getDescripcion()                  { return descripcion; }
    public void setDescripcion(String descripcion)  { this.descripcion = descripcion; }

    public String getDireccion()                    { return direccion; }
    public void setDireccion(String direccion)      { this.direccion = direccion; }

    public String getCiudad()                       { return ciudad; }
    public void setCiudad(String ciudad)            { this.ciudad = ciudad; }

    public String getEstado()                       { return estado; }
    public void setEstado(String estado)            { this.estado = estado; }

    public String getCertificado()                  { return certificado; }
    public void setCertificado(String certificado)  { this.certificado = certificado; }
}
