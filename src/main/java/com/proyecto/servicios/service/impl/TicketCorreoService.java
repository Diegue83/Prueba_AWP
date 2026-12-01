package com.proyecto.servicios.service.impl;

import com.proyecto.servicios.entity.gestopago.GestoPagoProduct;
import com.proyecto.servicios.entity.onboarding.Cuenta;
import com.proyecto.servicios.entity.pagos.Pago;
import com.proyecto.servicios.enums.EstatusPago;
import com.proyecto.servicios.repositorys.gestopago.GestoPagoProductRepository;
import com.proyecto.servicios.repositorys.onboarding.CuentaRepository;
import jakarta.mail.MessagingException;
import jakarta.mail.internet.MimeMessage;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.dao.DataAccessException;
import org.springframework.mail.MailException;
import org.springframework.mail.javamail.JavaMailSender;
import org.springframework.mail.javamail.MimeMessageHelper;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.List;
import java.util.Optional;

@Service
@Slf4j
public class TicketCorreoService {

    private static final DateTimeFormatter FECHA = DateTimeFormatter.ofPattern("dd/MM/yyyy HH:mm:ss");

    private final JavaMailSender mailSender;
    private final CuentaRepository cuentaRepository;
    private final GestoPagoProductRepository productRepository;
    private final boolean habilitado;
    private final String remitente;

    public TicketCorreoService(JavaMailSender mailSender,
                               CuentaRepository cuentaRepository,
                               GestoPagoProductRepository productRepository,
                               @Value("${tickets.correo.habilitado:false}") boolean habilitado,
                               @Value("${tickets.correo.remitente:}") String remitente) {
        this.mailSender = mailSender;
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
            MimeMessage mensaje = mailSender.createMimeMessage();
            MimeMessageHelper helper = new MimeMessageHelper(mensaje, false, "UTF-8");
            helper.setFrom(remitente);
            helper.setTo(correo);
            helper.setSubject("Ticket GestoPago #" + pago.getId());
            helper.setText(textoTicket(pago, producto), false);
            mailSender.send(mensaje);
            log.info("Ticket enviado por correo idPago={} clienteId={} estatus={}",
                    pago.getId(), pago.getClienteId(), pago.getEstatus());
        } catch (DataAccessException | MailException | MessagingException e) {
            log.error("No se pudo enviar el ticket por correo idPago={} ({})",
                    pago.getId(), e.getClass().getSimpleName());
        }
    }

    private String textoTicket(Pago pago, GestoPagoProduct producto) {
        String servicio = producto == null ? "Servicio " + pago.getIdServicio() : producto.getServicio();
        String nombreProducto = producto == null ? "Producto " + pago.getIdProducto() : producto.getProducto();
        String referencia = pago.getReferencia() != null ? pago.getReferencia() : pago.getTelefono();
        List<String> lineas = new ArrayList<>(List.of(
                "GestoPago - Ticket de pago",
                "Estado: " + etiqueta(pago),
                "Servicio: " + servicio,
                "Producto: " + nombreProducto
        ));
        if (referencia != null) {
            lineas.add("Referencia: " + referencia);
        }
        lineas.add("Importe: " + moneda(pago.getMonto()));
        lineas.add("Comisión: " + moneda(pago.getComision()));
        lineas.add("Total: " + moneda(pago.total()));
        lineas.add("Folio: " + (pago.getNumAutorizacion() == null
                ? "sin folio del proveedor" : pago.getNumAutorizacion()));
        lineas.add("Número de pago: " + pago.getId());
        lineas.add("Fecha: " + pago.getFechaCreacion().format(FECHA));
        if (pago.getEstatus() == EstatusPago.RECHAZADO && pago.getCodigoRespuesta() != null) {
            lineas.add("Motivo: El proveedor rechazó el pago; el monto se devolvió a tu cuenta"
                    + " (código del proveedor: " + pago.getCodigoRespuesta() + ")");
        }
        if (producto != null && producto.getLeyenda() != null && !producto.getLeyenda().isBlank()) {
            lineas.add("Aclaraciones: " + producto.getLeyenda());
        }
        return String.join("\n", lineas);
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
}
