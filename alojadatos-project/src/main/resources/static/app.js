// AlojaDatos — interfaz web. JavaScript simple con fetch, mismo origen.

let ultimasDisponibles = [];

// Formatea un número como pesos colombianos.
function pesos(n) {
    if (n === null || n === undefined) return "";
    return Number(n).toLocaleString("es-CO", {
        style: "currency",
        currency: "COP",
        maximumFractionDigits: 0
    });
}

// Toma solo la parte de fecha (la vista devuelve timestamp ISO).
function soloFecha(iso) {
    return iso ? String(iso).substring(0, 10) : "";
}

// Escapa caracteres especiales para evitar inyección HTML.
function escapeHtml(valor) {
    return String(valor ?? "")
        .replace(/&/g, "&amp;")
        .replace(/</g, "&lt;")
        .replace(/>/g, "&gt;")
        .replace(/"/g, "&quot;")
        .replace(/'/g, "&#39;");
}

function pintarMensaje(el, texto, tipo = "") {
    if (!el) return;
    el.textContent = texto;
    el.className = tipo ? `mensaje ${tipo}` : "mensaje";
}

async function peticionJson(url, opciones = {}) {
    const resp = await fetch(url, {
        headers: { "Content-Type": "application/json", ...(opciones.headers || {}) },
        ...opciones
    });
    const data = await resp.json().catch(() => ({}));
    if (!resp.ok) {
        throw new Error(data.error ?? ("Error HTTP " + resp.status));
    }
    return data;
}

// ── Tabla de reservas (vista v_reservas_detalle + ?estado=) ──────────
async function cargarReservas() {
    const mensaje = document.getElementById("reservas-mensaje");
    const cuerpo = document.querySelector("#tabla-reservas tbody");
    const filtroEstado = document.getElementById("filtro-estado")?.value || "";

    pintarMensaje(mensaje, "Cargando...");

    const url = filtroEstado
        ? "/reservas/detalle?estado=" + encodeURIComponent(filtroEstado)
        : "/reservas/detalle";

    try {
        const filas = await peticionJson(url);
        cuerpo.innerHTML = "";
        for (const f of filas) {
            const tr = document.createElement("tr");
            tr.innerHTML = `
                <td>${escapeHtml(f.reserva_id)}</td>
                <td>${escapeHtml(f.huesped)}</td>
                <td>${escapeHtml(f.hotel)}</td>
                <td>${escapeHtml(f.ciudad)}</td>
                <td>${escapeHtml(f.numero_habitacion)}</td>
                <td>${escapeHtml(soloFecha(f.fecha_inicio))}</td>
                <td>${escapeHtml(soloFecha(f.fecha_fin))}</td>
                <td>${escapeHtml(f.noches)}</td>
                <td>${pesos(f.subtotal)}</td>
                <td>${escapeHtml(f.estado_reserva)}</td>
                <td>${escapeHtml(f.estado_pago)}</td>`;
            cuerpo.appendChild(tr);
        }
        pintarMensaje(mensaje, filas.length + " reserva(s).", "ok");
    } catch (e) {
        cuerpo.innerHTML = "";
        pintarMensaje(mensaje, "No se pudieron cargar las reservas: " + e.message, "error");
    }
}

// ── Caso principal: reservar y pagar ──────────────────────────────────
async function reservarYPagar(evento) {
    evento.preventDefault();
    const mensaje = document.getElementById("reservar-mensaje");
    const btn = evento.submitter;
    if (btn) btn.disabled = true;
    pintarMensaje(mensaje, "Enviando...");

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
        const json = await peticionJson("/reservas/reservar-y-pagar", {
            method: "POST",
            body: JSON.stringify(cuerpo)
        });
        pintarMensaje(
            mensaje,
            `Reserva ${json.reservaId} creada y pagada (pago ${json.pagoId}).`,
            "ok"
        );
        evento.target.reset();
        cargarReservas();
    } catch (e) {
        pintarMensaje(mensaje, e.message, "error");
    } finally {
        if (btn) btn.disabled = false;
    }
}

// ── Pagar una reserva existente (POST /reservas/{id}/pagar) ──────────
async function pagarReservaExistente(evento) {
    evento.preventDefault();
    const mensaje = document.getElementById("pagar-mensaje");
    const btn = evento.submitter;
    if (btn) btn.disabled = true;
    pintarMensaje(mensaje, "Procesando pago...");

    const datos = new FormData(evento.target);
    const reservaId = Number(datos.get("reservaId"));
    const payload = {
        metodoPagoId: Number(datos.get("metodoPagoId")),
        monto:        Number(datos.get("monto"))
    };

    try {
        const json = await peticionJson(`/reservas/${reservaId}/pagar`, {
            method: "POST",
            body: JSON.stringify(payload)
        });
        pintarMensaje(
            mensaje,
            `Pago ${json.pagoId} registrado para la reserva ${reservaId}.`,
            "ok"
        );
        evento.target.reset();
        cargarReservas();
    } catch (e) {
        pintarMensaje(mensaje, e.message, "error");
    } finally {
        if (btn) btn.disabled = false;
    }
}

// ── Autocompletar reserva desde habitación disponible ─────────────────
function seleccionarHabitacion(fila) {
    const form = document.getElementById("form-reservar");
    if (!form || !fila) return;

    const hotelId = fila.hotel_id ?? fila.hotelId ?? "";
    const numHab = fila.numero_habitacion ?? fila.numeroHabitacion ?? "";

    if (form.elements["hotelId"]) form.elements["hotelId"].value = hotelId;
    if (form.elements["numeroHabitacion"]) form.elements["numeroHabitacion"].value = numHab;

    const formBuscar = document.getElementById("form-buscar");
    if (formBuscar) {
        if (form.elements["fechaInicio"] && formBuscar.elements["inicio"]?.value) {
            form.elements["fechaInicio"].value = formBuscar.elements["inicio"].value;
        }
        if (form.elements["fechaFin"] && formBuscar.elements["fin"]?.value) {
            form.elements["fechaFin"].value = formBuscar.elements["fin"].value;
        }
        if (form.elements["numeroHuespedes"] && formBuscar.elements["huespedes"]?.value) {
            form.elements["numeroHuespedes"].value = formBuscar.elements["huespedes"].value;
        }
    }

    form.scrollIntoView({ behavior: "smooth", block: "nearest" });
}

// ── Buscador de habitaciones disponibles ──────────────────────────────
async function buscarDisponibles(evento) {
    evento.preventDefault();
    const mensaje = document.getElementById("buscar-mensaje");
    const cuerpo = document.querySelector("#tabla-disponibles tbody");
    pintarMensaje(mensaje, "Buscando...");

    const datos = new FormData(evento.target);
    const params = new URLSearchParams({
        inicio:    datos.get("inicio"),
        fin:       datos.get("fin"),
        huespedes: datos.get("huespedes")
    });
    const ciudad = (datos.get("ciudad") || "").trim();
    if (ciudad) params.set("ciudad", ciudad);

    try {
        const filas = await peticionJson("/habitaciones/disponibles?" + params.toString());
        ultimasDisponibles = filas;
        cuerpo.innerHTML = "";

        filas.forEach((f, idx) => {
            const hotelId = f.hotel_id ?? f.hotelId ?? "";
            const nombreHotel = f.hotel ?? f.nombre_hotel ?? "";
            const etiquetaHotel = hotelId !== "" ? `${hotelId} — ${nombreHotel}` : nombreHotel;

            const tr = document.createElement("tr");
            tr.innerHTML = `
                <td>${escapeHtml(etiquetaHotel)}</td>
                <td>${escapeHtml(f.ciudad)}</td>
                <td>${escapeHtml(f.numero_habitacion ?? f.numeroHabitacion)}</td>
                <td>${escapeHtml(f.tipo)}</td>
                <td>${escapeHtml(f.capacidad)}</td>
                <td>${pesos(f.precio_base ?? f.precioBase)}</td>
                <td><button type="button" class="btn-seleccionar" data-idx="${idx}">Elegir</button></td>`;
            cuerpo.appendChild(tr);
        });

        pintarMensaje(mensaje, filas.length + " habitación(es) disponible(s).", "ok");
    } catch (e) {
        ultimasDisponibles = [];
        cuerpo.innerHTML = "";
        pintarMensaje(mensaje, "No se pudo buscar: " + e.message, "error");
    }
}

// ── Cancelar una reserva ──────────────────────────────────────────────
async function cancelarReserva(evento) {
    evento.preventDefault();
    const mensaje = document.getElementById("cancelar-mensaje");
    const btn = evento.submitter;
    if (btn) btn.disabled = true;
    pintarMensaje(mensaje, "Cancelando...");

    const datos = new FormData(evento.target);
    const reservaId = Number(datos.get("reservaId"));
    const huespedId = Number(datos.get("huespedId"));

    try {
        const json = await peticionJson(`/reservas/${reservaId}/cancelar`, {
            method: "POST",
            body: JSON.stringify({ huespedId })
        });
        pintarMensaje(
            mensaje,
            `Reserva ${reservaId} cancelada. Penalidad: ${pesos(json.penalidad)}, ` +
            `reembolso: ${pesos(json.montoReembolso)}.`,
            "ok"
        );
        evento.target.reset();
        cargarReservas();
    } catch (e) {
        pintarMensaje(mensaje, e.message, "error");
    } finally {
        if (btn) btn.disabled = false;
    }
}

// ── Historial de cambios de estado (GET /reservas/{id}/historial) ───
async function verHistorialReserva(evento) {
    evento.preventDefault();
    const mensaje = document.getElementById("historial-mensaje");
    const cuerpo = document.querySelector("#tabla-historial tbody");
    pintarMensaje(mensaje, "Cargando historial...");

    const reservaId = Number(new FormData(evento.target).get("reservaId"));

    try {
        const filas = await peticionJson(`/reservas/${reservaId}/historial`);
        cuerpo.innerHTML = "";
        for (const h of filas) {
            const tr = document.createElement("tr");
            tr.innerHTML = `
                <td>${escapeHtml(h.estado_anterior ?? "—")}</td>
                <td>${escapeHtml(h.estado_nuevo)}</td>
                <td>${escapeHtml(h.usuario_id)}</td>
                <td>${escapeHtml(h.fecha_hora)}</td>`;
            cuerpo.appendChild(tr);
        }
        pintarMensaje(
            mensaje,
            `${filas.length} registro(s) en historial para reserva ${reservaId}.`,
            "ok"
        );
    } catch (e) {
        cuerpo.innerHTML = "";
        pintarMensaje(mensaje, "No se pudo cargar el historial: " + e.message, "error");
    }
}

// ── Bloquear fechas de una habitación (sp_bloquear_fechas / RF-08) ──
async function bloquearFechas(evento) {
    evento.preventDefault();
    const mensaje = document.getElementById("bloquear-mensaje");
    const btn = evento.submitter;
    if (btn) btn.disabled = true;
    pintarMensaje(mensaje, "Bloqueando fechas...");

    const datos = new FormData(evento.target);
    const payload = {
        anfitrionId:      Number(datos.get("anfitrionId")),
        hotelId:          Number(datos.get("hotelId")),
        numeroHabitacion: Number(datos.get("numeroHabitacion")),
        fechaInicio:      datos.get("fechaInicio"),
        fechaFin:         datos.get("fechaFin"),
        motivo:           datos.get("motivo")
    };

    try {
        const res = await peticionJson("/habitaciones/bloquear", {
            method: "POST",
            body: JSON.stringify(payload)
        });
        pintarMensaje(mensaje, `Bloqueo ${res.bloqueoId} registrado.`, "ok");
        evento.target.reset();
    } catch (e) {
        pintarMensaje(mensaje, "No se pudo bloquear: " + e.message, "error");
    } finally {
        if (btn) btn.disabled = false;
    }
}

// ── Liquidar comisión de reserva finalizada (sp_liquidar_comision) ───
async function liquidarComision(evento) {
    evento.preventDefault();
    const mensaje = document.getElementById("comision-mensaje");
    const btn = evento.submitter;
    if (btn) btn.disabled = true;
    pintarMensaje(mensaje, "Liquidando comisión...");

    const datos = new FormData(evento.target);
    const reservaId = Number(datos.get("reservaId"));
    const porcentaje = datos.get("porcentaje") ? Number(datos.get("porcentaje")) : 10;

    try {
        const res = await peticionJson(`/reservas/${reservaId}/liquidar-comision`, {
            method: "POST",
            body: JSON.stringify({ porcentaje })
        });
        pintarMensaje(
            mensaje,
            `Comisión ${res.comisionId} liquidada: ${pesos(res.monto)} (${res.porcentaje ?? porcentaje}%).`,
            "ok"
        );
        evento.target.reset();
        cargarReservas();
    } catch (e) {
        pintarMensaje(mensaje, "No se pudo liquidar: " + e.message, "error");
    } finally {
        if (btn) btn.disabled = false;
    }
}

// ── Arranque ──────────────────────────────────────────────────────────
document.addEventListener("DOMContentLoaded", () => {
    document.getElementById("btn-refrescar")?.addEventListener("click", cargarReservas);
    document.getElementById("filtro-estado")?.addEventListener("change", cargarReservas);

    document.getElementById("form-reservar")?.addEventListener("submit", reservarYPagar);
    document.getElementById("form-pagar")?.addEventListener("submit", pagarReservaExistente);
    document.getElementById("form-buscar")?.addEventListener("submit", buscarDisponibles);
    document.getElementById("form-cancelar")?.addEventListener("submit", cancelarReserva);
    document.getElementById("form-historial")?.addEventListener("submit", verHistorialReserva);
    document.getElementById("form-bloquear")?.addEventListener("submit", bloquearFechas);
    document.getElementById("form-comision")?.addEventListener("submit", liquidarComision);

    const cuerpoDisponibles = document.querySelector("#tabla-disponibles tbody");
    cuerpoDisponibles?.addEventListener("click", (ev) => {
        const btn = ev.target.closest(".btn-seleccionar");
        if (!btn) return;
        const fila = ultimasDisponibles[Number(btn.dataset.idx)];
        seleccionarHabitacion(fila);
    });

    cargarReservas();
});