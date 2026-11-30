package com.alojadatos.controller;

import com.alojadatos.model.Tarifa;
import com.alojadatos.repository.TarifaRepository;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * CRUD de "tarifas".
 *   GET/POST /tarifas, GET/PUT/DELETE /tarifas/{id}
 */
@RestController
@RequestMapping("/tarifas")
public class TarifaController {

    private final TarifaRepository repo;

    public TarifaController(TarifaRepository repo) {
        this.repo = repo;
    }

    @GetMapping
    public List<Tarifa> listar() {
        return repo.findAll();
    }

    @GetMapping("/{id}")
    public ResponseEntity<Tarifa> buscar(@PathVariable("id") int id) {
        return repo.findById(id).map(ResponseEntity::ok)
                   .orElse(ResponseEntity.notFound().build());
    }

    @PostMapping
    public ResponseEntity<Tarifa> crear(@RequestBody Tarifa tarifa) {
        return ResponseEntity.status(HttpStatus.CREATED).body(repo.save(tarifa));
    }

    @PutMapping("/{id}")
    public ResponseEntity<Void> actualizar(@PathVariable("id") int id, @RequestBody Tarifa tarifa) {
        return repo.update(id, tarifa)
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
