package com.proyecto.servicios.service.impl;

import com.proyecto.servicios.entity.gestopago.GestoPagoProduct;
import com.proyecto.servicios.entity.onboarding.Cuenta;
import com.proyecto.servicios.entity.pagos.Pago;
import com.proyecto.servicios.enums.EstatusPago;
import com.proyecto.servicios.repositorys.gestopago.GestoPagoProductRepository;
import com.proyecto.servicios.repositorys.onboarding.CuentaRepository;
import org.springframework.web.util.HtmlUtils;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.dao.DataAccessException;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestClientException;

import java.math.BigDecimal;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.List;
import java.util.Optional;

@Service
@Slf4j
public class TicketCorreoService {

    private static final DateTimeFormatter FECHA = DateTimeFormatter.ofPattern("dd/MM/yyyy HH:mm:ss");

    private final BrevoEmailService brevoEmailService;
    private final CuentaRepository cuentaRepository;
    private final GestoPagoProductRepository productRepository;
    private final boolean habilitado;
    private final String remitente;

    public TicketCorreoService(BrevoEmailService brevoEmailService,
                               CuentaRepository cuentaRepository,
                               GestoPagoProductRepository productRepository,
                               @Value("${tickets.correo.habilitado:false}") boolean habilitado,
                               @Value("${tickets.correo.remitente:}") String remitente) {
        this.brevoEmailService = brevoEmailService;
        this.cuentaRepository = cuentaRepository;
        this.productRepository = productRepository;
        this.habilitado = habilitado;
        this.remitente = remitente;
    }

    public void enviarTicket(Pago pago, String numeroCuenta) {
        if (!habilitado) {
            log.debug("Envío de tickets por correo deshabilitado; idPago={}", pago.getId());
            return;
        }
        if (remitente.isBlank()) {
            log.error("No se envió el ticket idPago={}: falta configurar TICKETS_EMAIL_FROM", pago.getId());
            return;
        }

        try {
            Optional<Cuenta> cuenta = cuentaRepository.buscarPorNumero(numeroCuenta);
            if (cuenta.isEmpty()) {
                log.error("No se envió el ticket idPago={}: no se encontró la cuenta de correo", pago.getId());
                return;
            }
            String correo = cuenta.get().getCliente().getCorreo();
            if (correo == null || correo.isBlank()) {
                log.error("No se envió el ticket idPago={}: el cliente no tiene correo registrado", pago.getId());
                return;
            }
            GestoPagoProduct producto = productRepository.findById(pago.getIdProducto()).orElse(null);
            String messageId = brevoEmailService.enviarCorreo(remitente, correo,
                    "Ticket GestoPago #" + pago.getId(),
                    textoTicket(pago, producto),
                    htmlTicket(pago, producto));
            log.info("Brevo aceptó la solicitud del ticket idPago={} clienteId={} estatus={} messageId={}",
                    pago.getId(), pago.getClienteId(), pago.getEstatus(), messageId);
        } catch (DataAccessException | RestClientException | IllegalStateException e) {
            log.error("No se pudo enviar el ticket por correo idPago={}: {}",
                    pago.getId(), e.getMessage());
        }
    }

    private String textoTicket(Pago pago, GestoPagoProduct producto) {
        List<String> lineas = new ArrayList<>(List.of(
                "GestoPago - Ticket de pago",
                "Estado: " + etiqueta(pago)
        ));
        for (CampoTicket campo : camposTicket(pago, producto)) {
            lineas.add(campo.etiqueta() + ": " + campo.valor());
        }
        return String.join("\n", lineas);
    }

    private String htmlTicket(Pago pago, GestoPagoProduct producto) {
        String estado = etiqueta(pago);
        String colorEstado = pago.getEstatus() == EstatusPago.RECHAZADO ? "#b42318" : "#067647";
        String titulo = pago.getEstatus() == EstatusPago.RECHAZADO
                ? "No se pudo completar el pago" : "Comprobante de pago";
        StringBuilder html = new StringBuilder(2400);
        html.append("<!doctype html><html lang=\"es\"><head><meta charset=\"UTF-8\">")
                .append("<meta name=\"viewport\" content=\"width=device-width, initial-scale=1.0\">")
                .append("</head><body style=\"margin:0;padding:24px 12px;background:#f2f4f7;")
                .append("font-family:Arial,Helvetica,sans-serif;color:#344054;\">")
                .append("<table role=\"presentation\" width=\"100%\" cellspacing=\"0\" cellpadding=\"0\" ")
                .append("style=\"max-width:620px;margin:0 auto;background:#ffffff;border:1px solid #eaecf0;")
                .append("border-radius:12px;overflow:hidden;\"><tr><td style=\"padding:28px 32px;")
                .append("background:#123b5d;color:#ffffff;\"><div style=\"font-size:13px;letter-spacing:1px;")
                .append("text-transform:uppercase;opacity:.85;\">GestoPago</div>")
                .append("<h1 style=\"margin:8px 0 0;font-size:24px;line-height:1.3;color:#ffffff;\">")
                .append("Ticket de pago</h1></td></tr><tr><td style=\"padding:28px 32px;\">")
                .append("<h2 style=\"margin:0 0 14px;font-size:20px;color:#101828;\">")
                .append(HtmlUtils.htmlEscape(titulo)).append("</h2>")
                .append("<p style=\"margin:0 0 22px;\"><span style=\"display:inline-block;padding:6px 12px;")
                .append("border-radius:999px;background:#f2f4f7;color:")
                .append(colorEstado).append(";font-size:13px;font-weight:700;\">Estado: ")
                .append(HtmlUtils.htmlEscape(estado)).append("</span></p>")
                .append("<table role=\"presentation\" width=\"100%\" cellspacing=\"0\" cellpadding=\"0\" ")
                .append("style=\"border-collapse:collapse;\">");

        for (CampoTicket campo : camposTicket(pago, producto)) {
            boolean total = campo.etiqueta().equals("Total");
            html.append("<tr><td style=\"padding:12px 8px;border-bottom:1px solid #eaecf0;")
                    .append("font-size:14px;color:#667085;")
                    .append(total ? "font-weight:700;" : "")
                    .append("\">").append(HtmlUtils.htmlEscape(campo.etiqueta()))
                    .append("</td><td style=\"padding:12px 8px;border-bottom:1px solid #eaecf0;")
                    .append("text-align:right;font-size:14px;color:#101828;word-break:break-word;")
                    .append(total ? "font-weight:700;" : "")
                    .append("\">").append(HtmlUtils.htmlEscape(campo.valor()))
                    .append("</td></tr>");
        }

        html.append("</table><p style=\"margin:24px 0 0;font-size:13px;line-height:1.6;color:#667085;\">")
                .append("Conserva este correo como comprobante de tu operación.")
                .append("</p></td></tr><tr><td style=\"padding:16px 32px;background:#f9fafb;")
                .append("font-size:12px;color:#98a2b3;\">Este mensaje fue generado automáticamente por GestoPago.")
                .append("</td></tr></table></body></html>");
        return html.toString();
    }

    private List<CampoTicket> camposTicket(Pago pago, GestoPagoProduct producto) {
        String servicio = producto == null ? "Servicio " + pago.getIdServicio() : producto.getServicio();
        String nombreProducto = producto == null ? "Producto " + pago.getIdProducto() : producto.getProducto();
        String referencia = pago.getReferencia() != null ? pago.getReferencia() : pago.getTelefono();
        List<CampoTicket> campos = new ArrayList<>(List.of(
                new CampoTicket("Servicio", servicio),
                new CampoTicket("Producto", nombreProducto)
        ));
        if (referencia != null) {
            campos.add(new CampoTicket("Referencia", referencia));
        }
        campos.add(new CampoTicket("Importe", moneda(pago.getMonto())));
        campos.add(new CampoTicket("Comisión", moneda(pago.getComision())));
        campos.add(new CampoTicket("Total", moneda(pago.total())));
        campos.add(new CampoTicket("Folio", pago.getNumAutorizacion() == null
                ? "sin folio del proveedor" : pago.getNumAutorizacion()));
        campos.add(new CampoTicket("Número de pago", pago.getId().toString()));
        campos.add(new CampoTicket("Fecha", pago.getFechaCreacion().format(FECHA)));
        if (pago.getEstatus() == EstatusPago.RECHAZADO && pago.getCodigoRespuesta() != null) {
            campos.add(new CampoTicket("Motivo", "El proveedor rechazó el pago; el monto se devolvió a tu cuenta"
                    + " (código del proveedor: " + pago.getCodigoRespuesta() + ")"));
        }
        if (producto != null && producto.getLeyenda() != null && !producto.getLeyenda().isBlank()) {
            campos.add(new CampoTicket("Aclaraciones", producto.getLeyenda()));
        }
        return campos;
    }

    private String etiqueta(Pago pago) {
        return switch (pago.getEstatus()) {
            case APLICADO -> "Exitoso";
            case RECHAZADO -> "Rechazado";
            case PENDIENTE -> "Pendiente";
            case EN_CONCILIACION -> "En verificación";
            case REVISION_MANUAL -> "En revisión";
        };
    }

    private String moneda(BigDecimal valor) {
        return "$" + valor.setScale(2).toPlainString() + " MXN";
    }

    private record CampoTicket(String etiqueta, String valor) {
    }
}
