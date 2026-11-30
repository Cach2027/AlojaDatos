package com.alojadatos.controller;

import com.alojadatos.model.Ticket;
import com.alojadatos.repository.TicketRepository;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * CRUD de "tickets".
 *   GET/POST /tickets, GET/PUT/DELETE /tickets/{id}
 *
 * El CHECK "cerrar exige solución" rechaza un ticket 'Cerrado' sin solución:
 * sale como 409 vía ManejadorErrores.
 */
@RestController
@RequestMapping("/tickets")
public class TicketController {

    private final TicketRepository repo;

    public TicketController(TicketRepository repo) {
        this.repo = repo;
    }

    @GetMapping
    public List<Ticket> listar() {
        return repo.findAll();
    }

    @GetMapping("/{id}")
    public ResponseEntity<Ticket> buscar(@PathVariable("id") int id) {
        return repo.findById(id).map(ResponseEntity::ok)
                   .orElse(ResponseEntity.notFound().build());
    }

    @PostMapping
    public ResponseEntity<Ticket> crear(@RequestBody Ticket ticket) {
        return ResponseEntity.status(HttpStatus.CREATED).body(repo.save(ticket));
    }

    @PutMapping("/{id}")
    public ResponseEntity<Void> actualizar(@PathVariable("id") int id, @RequestBody Ticket ticket) {
        return repo.update(id, ticket)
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
