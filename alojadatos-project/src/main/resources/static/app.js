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

// ── Arranque ──────────────────────────────────────────────────────────
document.addEventListener("DOMContentLoaded", () => {
    document.getElementById("btn-refrescar").addEventListener("click", cargarReservas);
    cargarReservas();
});
