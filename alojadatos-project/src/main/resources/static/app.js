// AlojaDatos — interfaz web. JavaScript simple con fetch, mismo origen.

// Formatea un número como pesos colombianos.
function pesos(n) {
    if (n === null || n === undefined) return "";
    return Number(n).toLocaleString("es-CO", { style: "currency", currency: "COP", maximumFractionDigits: 0 });
}

// Toma solo la parte de fecha (la vista devuelve timestamp ISO).
function soloFecha(iso) {
    return iso ? String(iso).substring(0, 10) : "";
}

// ── Tabla de reservas (vista v_reservas_detalle) ──────────────────────
async function cargarReservas() {
    const mensaje = document.getElementById("reservas-mensaje");
    const cuerpo = document.querySelector("#tabla-reservas tbody");
    mensaje.textContent = "Cargando...";
    mensaje.className = "mensaje";
    try {
        const resp = await fetch("/reservas/detalle");
        if (!resp.ok) throw new Error("HTTP " + resp.status);
        const filas = await resp.json();
        cuerpo.innerHTML = "";
        for (const f of filas) {
            const tr = document.createElement("tr");
            tr.innerHTML = `
                <td>${f.reserva_id}</td>
                <td>${f.huesped ?? ""}</td>
                <td>${f.hotel ?? ""}</td>
                <td>${f.ciudad ?? ""}</td>
                <td>${f.numero_habitacion ?? ""}</td>
                <td>${soloFecha(f.fecha_inicio)}</td>
                <td>${soloFecha(f.fecha_fin)}</td>
                <td>${f.noches ?? ""}</td>
                <td>${pesos(f.subtotal)}</td>
                <td>${f.estado_reserva ?? ""}</td>
                <td>${f.estado_pago ?? ""}</td>`;
            cuerpo.appendChild(tr);
        }
        mensaje.textContent = filas.length + " reserva(s).";
        mensaje.className = "mensaje ok";
    } catch (e) {
        mensaje.textContent = "No se pudieron cargar las reservas: " + e.message;
        mensaje.className = "mensaje error";
    }
}

// ── Caso principal: reservar y pagar ──────────────────────────────────
async function reservarYPagar(evento) {
    evento.preventDefault();
    const mensaje = document.getElementById("reservar-mensaje");
    mensaje.textContent = "Enviando...";
    mensaje.className = "mensaje";

    // Arma el cuerpo JSON a partir del formulario.
    const datos = new FormData(evento.target);
    const cuerpo = {
        huespedId:        Number(datos.get("huespedId")),
        hotelId:          Number(datos.get("hotelId")),
        numeroHabitacion: Number(datos.get("numeroHabitacion")),
        fechaInicio:      datos.get("fechaInicio"),
        fechaFin:         datos.get("fechaFin"),
        numeroHuespedes:  Number(datos.get("numeroHuespedes")),
        metodoPagoId:     Number(datos.get("metodoPagoId"))
    };

    try {
        const resp = await fetch("/reservas/reservar-y-pagar", {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify(cuerpo)
        });
        const json = await resp.json();
        if (resp.ok) {
            mensaje.textContent = `Reserva ${json.reservaId} creada y pagada (pago ${json.pagoId}).`;
            mensaje.className = "mensaje ok";
            cargarReservas();   // refresca la tabla
        } else {
            // Muestra el campo "error" que devuelve la API, tal cual.
            mensaje.textContent = json.error ?? ("Error HTTP " + resp.status);
            mensaje.className = "mensaje error";
        }
    } catch (e) {
        mensaje.textContent = "No se pudo conectar con la API: " + e.message;
        mensaje.className = "mensaje error";
    }
}

// ── Buscador de habitaciones disponibles ──────────────────────────────
async function buscarDisponibles(evento) {
    evento.preventDefault();
    const mensaje = document.getElementById("buscar-mensaje");
    const cuerpo = document.querySelector("#tabla-disponibles tbody");
    mensaje.textContent = "Buscando...";
    mensaje.className = "mensaje";

    const datos = new FormData(evento.target);
    const params = new URLSearchParams({
        inicio:    datos.get("inicio"),
        fin:       datos.get("fin"),
        huespedes: datos.get("huespedes")
    });
    const ciudad = (datos.get("ciudad") || "").trim();
    if (ciudad) params.set("ciudad", ciudad);

    try {
        const resp = await fetch("/habitaciones/disponibles?" + params.toString());
        if (!resp.ok) {
            const json = await resp.json().catch(() => ({}));
            throw new Error(json.error ?? ("HTTP " + resp.status));
        }
        const filas = await resp.json();
        cuerpo.innerHTML = "";
        for (const f of filas) {
            const tr = document.createElement("tr");
            tr.innerHTML = `
                <td>${f.hotel ?? ""}</td>
                <td>${f.ciudad ?? ""}</td>
                <td>${f.numero_habitacion ?? ""}</td>
                <td>${f.tipo ?? ""}</td>
                <td>${f.capacidad ?? ""}</td>
                <td>${pesos(f.precio_base)}</td>`;
            cuerpo.appendChild(tr);
        }
        mensaje.textContent = filas.length + " habitación(es) disponible(s).";
        mensaje.className = "mensaje ok";
    } catch (e) {
        cuerpo.innerHTML = "";
        mensaje.textContent = "No se pudo buscar: " + e.message;
        mensaje.className = "mensaje error";
    }
}

// ── Cancelar una reserva ──────────────────────────────────────────────
async function cancelarReserva(evento) {
    evento.preventDefault();
    const mensaje = document.getElementById("cancelar-mensaje");
    mensaje.textContent = "Cancelando...";
    mensaje.className = "mensaje";

    const datos = new FormData(evento.target);
    const reservaId = Number(datos.get("reservaId"));
    const huespedId = Number(datos.get("huespedId"));

    try {
        const resp = await fetch(`/reservas/${reservaId}/cancelar`, {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({ huespedId })
        });
        const json = await resp.json();
        if (resp.ok) {
            mensaje.textContent =
                `Reserva ${reservaId} cancelada. Penalidad: ${pesos(json.penalidad)}, ` +
                `reembolso: ${pesos(json.montoReembolso)}.`;
            mensaje.className = "mensaje ok";
            cargarReservas();
        } else {
            mensaje.textContent = json.error ?? ("Error HTTP " + resp.status);
            mensaje.className = "mensaje error";
        }
    } catch (e) {
        mensaje.textContent = "No se pudo conectar con la API: " + e.message;
        mensaje.className = "mensaje error";
    }
}

// ── Arranque ──────────────────────────────────────────────────────────
document.addEventListener("DOMContentLoaded", () => {
    document.getElementById("btn-refrescar").addEventListener("click", cargarReservas);
    document.getElementById("form-reservar").addEventListener("submit", reservarYPagar);
    document.getElementById("form-buscar").addEventListener("submit", buscarDisponibles);
    document.getElementById("form-cancelar").addEventListener("submit", cancelarReserva);
    cargarReservas();
});
