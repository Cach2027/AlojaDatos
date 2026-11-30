package com.alojadatos.model;

import java.math.BigDecimal;
import java.time.LocalDate;

/**
 * Una fila de la tabla "tarifa".
 *
 *   id                 INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY
 *   hotel_id           INT NOT NULL
 *   numero_habitacion  INT NOT NULL  (FK compuesta a habitacion)
 *   precio_noche       DECIMAL(12,2) NOT NULL, CHECK >= 0
 *   fecha_inicio       DATE NOT NULL
 *   fecha_fin          DATE NOT NULL, CHECK (fecha_fin >= fecha_inicio)
 */
public class Tarifa {

    private int        id;
    private int        hotelId;            // columna hotel_id
    private int        numeroHabitacion;   // columna numero_habitacion
    private BigDecimal precioNoche;        // columna precio_noche
    private LocalDate  fechaInicio;        // columna fecha_inicio
    private LocalDate  fechaFin;           // columna fecha_fin

    public Tarifa() { }

    public int getId()                              { return id; }
    public void setId(int id)                       { this.id = id; }

    public int getHotelId()                         { return hotelId; }
    public void setHotelId(int hotelId)             { this.hotelId = hotelId; }

    public int getNumeroHabitacion()                { return numeroHabitacion; }
    public void setNumeroHabitacion(int n)          { this.numeroHabitacion = n; }

    public BigDecimal getPrecioNoche()              { return precioNoche; }
    public void setPrecioNoche(BigDecimal p)        { this.precioNoche = p; }

    public LocalDate getFechaInicio()               { return fechaInicio; }
    public void setFechaInicio(LocalDate f)         { this.fechaInicio = f; }

    public LocalDate getFechaFin()                  { return fechaFin; }
    public void setFechaFin(LocalDate f)            { this.fechaFin = f; }
}
