package com.proyecto.servicios.service.impl;

import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.context.event.ApplicationReadyEvent;
import org.springframework.context.event.EventListener;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestClientException;

@Service
@Slf4j
public class DeployEmailTestService {

    private static final String DESTINATARIO = "4181180400d@gmail.com";
    private final ResendEmailService resendEmailService;
    private final boolean habilitado;
    private final String remitente;

    public DeployEmailTestService(ResendEmailService resendEmailService,
                                  @Value("${deploy.email-test.enabled:true}") boolean habilitado,
                                  @Value("${deploy.email-test.from:}") String remitente) {
        this.resendEmailService = resendEmailService;
        this.habilitado = habilitado;
        this.remitente = remitente;
    }

    @EventListener(ApplicationReadyEvent.class)
    public void enviarCorreoDePrueba() {
        if (!habilitado) {
            log.info("Correo de prueba del despliegue deshabilitado");
            return;
        }
        if (remitente.isBlank()) {
            log.error("No se envió el correo de prueba del despliegue: falta configurar DEPLOY_EMAIL_TEST_FROM o RESEND_FROM");
            return;
        }

        try {
            resendEmailService.enviarCorreo(remitente, DESTINATARIO,
                    "Prueba de envío de correo - GestoPago",
                    "El envío de correos funciona. La aplicación GestoPago inició correctamente.");
            log.info("Correo de prueba del despliegue enviado a {}", DESTINATARIO);
        } catch (RestClientException | IllegalStateException e) {
            log.error("No se pudo enviar el correo de prueba del despliegue: {}", e.getMessage());
        }
    }
}
