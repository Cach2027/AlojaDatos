package com.alojadatos.controller;

import com.alojadatos.model.Resena;
import com.alojadatos.repository.ResenaRepository;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * Endpoints de "resenas".
 *   GET  /resenas  → lista todas            200
 *   POST /resenas  → crea una reseña        201 · 400 (trigger) · 409 (DDL)
 *
 * El POST dispara el trigger BEFORE trg_resena_validar: si la reserva no
 * está 'Finalizada', el RAISE EXCEPTION sale como 400 vía ManejadorErrores.
 * Un tipo_autor o una puntuación inválidos violan un CHECK y salen como 409.
 */
@RestController
@RequestMapping("/resenas")
public class ResenaController {

    private final ResenaRepository repo;

    public ResenaController(ResenaRepository repo) {
        this.repo = repo;
    }

    @GetMapping
    public List<Resena> listar() {
        return repo.findAll();
    }

    @PostMapping
    public ResponseEntity<Resena> crear(@RequestBody Resena resena) {
        return ResponseEntity.status(HttpStatus.CREATED).body(repo.save(resena));
    }
}
