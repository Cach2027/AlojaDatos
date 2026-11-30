package com.alojadatos.controller;

import com.alojadatos.model.Comodidad;
import com.alojadatos.repository.ComodidadRepository;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * CRUD de "comodidades".
 *   GET/POST /comodidades, GET/PUT/DELETE /comodidades/{id}
 */
@RestController
@RequestMapping("/comodidades")
public class ComodidadController {

    private final ComodidadRepository repo;

    public ComodidadController(ComodidadRepository repo) {
        this.repo = repo;
    }

    @GetMapping
    public List<Comodidad> listar() {
        return repo.findAll();
    }

    @GetMapping("/{id}")
    public ResponseEntity<Comodidad> buscar(@PathVariable("id") int id) {
        return repo.findById(id).map(ResponseEntity::ok)
                   .orElse(ResponseEntity.notFound().build());
    }

    @PostMapping
    public ResponseEntity<Comodidad> crear(@RequestBody Comodidad comodidad) {
        return ResponseEntity.status(HttpStatus.CREATED).body(repo.save(comodidad));
    }

    @PutMapping("/{id}")
    public ResponseEntity<Void> actualizar(@PathVariable("id") int id, @RequestBody Comodidad comodidad) {
        return repo.update(id, comodidad)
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
