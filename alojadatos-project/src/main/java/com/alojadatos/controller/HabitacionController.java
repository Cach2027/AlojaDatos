package com.alojadatos.controller;

import com.alojadatos.repository.HabitacionRepository;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.time.LocalDate;
import java.util.List;
import java.util.Map;

/**
 * Consulta de habitaciones.
 *   GET /habitaciones/disponibles?inicio=&fin=&huespedes=&ciudad=
 *   Devuelve las habitaciones libres en el rango (subconsulta NOT EXISTS).
 *   El parámetro ciudad es opcional.
 */
@RestController
@RequestMapping("/habitaciones")
public class HabitacionController {

    private final HabitacionRepository repo;

    public HabitacionController(HabitacionRepository repo) {
        this.repo = repo;
    }

    @GetMapping("/disponibles")
    public List<Map<String, Object>> disponibles(
            @RequestParam("inicio") @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate inicio,
            @RequestParam("fin")    @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate fin,
            @RequestParam(value = "huespedes", defaultValue = "1") int huespedes,
            @RequestParam(value = "ciudad", required = false) String ciudad) {
        return repo.disponibles(inicio, fin, huespedes, ciudad);
    }
}
