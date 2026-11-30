package com.alojadatos.controller;

import com.alojadatos.model.MetodoPago;
import com.alojadatos.repository.MetodoPagoRepository;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * CRUD de "metodos-pago".
 *   GET/POST /metodos-pago, GET/PUT/DELETE /metodos-pago/{id}
 */
@RestController
@RequestMapping("/metodos-pago")
public class MetodoPagoController {

    private final MetodoPagoRepository repo;

    public MetodoPagoController(MetodoPagoRepository repo) {
        this.repo = repo;
    }

    @GetMapping
    public List<MetodoPago> listar() {
        return repo.findAll();
    }

    @GetMapping("/{id}")
    public ResponseEntity<MetodoPago> buscar(@PathVariable("id") int id) {
        return repo.findById(id).map(ResponseEntity::ok)
                   .orElse(ResponseEntity.notFound().build());
    }

    @PostMapping
    public ResponseEntity<MetodoPago> crear(@RequestBody MetodoPago metodo) {
        return ResponseEntity.status(HttpStatus.CREATED).body(repo.save(metodo));
    }

    @PutMapping("/{id}")
    public ResponseEntity<Void> actualizar(@PathVariable("id") int id, @RequestBody MetodoPago metodo) {
        return repo.update(id, metodo)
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
