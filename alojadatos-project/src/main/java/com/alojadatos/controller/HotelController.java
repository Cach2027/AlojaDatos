package com.alojadatos.controller;

import com.alojadatos.model.Hotel;
import com.alojadatos.repository.HotelRepository;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * CRUD de "hoteles".
 *   GET    /hoteles        → lista            200
 *   GET    /hoteles/{id}   → uno por id       200 · 404
 *   POST   /hoteles        → crea             201 · 409
 *   PUT    /hoteles/{id}   → actualiza        200 · 404 · 409
 *   DELETE /hoteles/{id}   → elimina          204 · 404
 */
@RestController
@RequestMapping("/hoteles")
public class HotelController {

    private final HotelRepository repo;

    public HotelController(HotelRepository repo) {
        this.repo = repo;
    }

    @GetMapping
    public List<Hotel> listar() {
        return repo.findAll();
    }

    @GetMapping("/{id}")
    public ResponseEntity<Hotel> buscar(@PathVariable("id") int id) {
        return repo.findById(id).map(ResponseEntity::ok)
                   .orElse(ResponseEntity.notFound().build());
    }

    @PostMapping
    public ResponseEntity<Hotel> crear(@RequestBody Hotel hotel) {
        return ResponseEntity.status(HttpStatus.CREATED).body(repo.save(hotel));
    }

    @PutMapping("/{id}")
    public ResponseEntity<Void> actualizar(@PathVariable("id") int id, @RequestBody Hotel hotel) {
        return repo.update(id, hotel)
                ? ResponseEntity.ok().build()
                : ResponseEntity.notFound().build();
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> eliminar(@PathVariable("id") int id) {
        return repo.delete(id)
                ? ResponseEntity.noContent().build()
                : ResponseEntity.notFound().build();
    }
}
