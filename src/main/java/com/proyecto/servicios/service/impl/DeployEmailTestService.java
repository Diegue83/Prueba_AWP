package com.proyecto.servicios.service.impl;

import jakarta.mail.MessagingException;
import jakarta.mail.internet.MimeMessage;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.context.event.ApplicationReadyEvent;
import org.springframework.context.event.EventListener;
import org.springframework.mail.MailException;
import org.springframework.mail.javamail.JavaMailSender;
import org.springframework.mail.javamail.MimeMessageHelper;
import org.springframework.stereotype.Service;

@Service
@Slf4j
public class DeployEmailTestService {

    private static final String DESTINATARIO = "4181180400d@gmail.com";
    private final JavaMailSender mailSender;
    private final boolean habilitado;
    private final String remitente;

    public DeployEmailTestService(JavaMailSender mailSender,
                                  @Value("${deploy.email-test.enabled:true}") boolean habilitado,
                                  @Value("${deploy.email-test.from:}") String remitente) {
        this.mailSender = mailSender;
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
            log.error("No se envió el correo de prueba del despliegue: falta configurar DEPLOY_EMAIL_TEST_FROM o MAIL_USERNAME");
            return;
        }

        try {
            MimeMessage mensaje = mailSender.createMimeMessage();
            MimeMessageHelper helper = new MimeMessageHelper(mensaje, false, "UTF-8");
            helper.setFrom(remitente);
            helper.setTo(DESTINATARIO);
            helper.setSubject("Prueba de envío de correo - GestoPago");
            helper.setText("El envío de correos funciona. La aplicación GestoPago inició correctamente.", false);
            mailSender.send(mensaje);
            log.info("Correo de prueba del despliegue enviado a {}", DESTINATARIO);
        } catch (MailException | MessagingException e) {
            log.error("No se pudo enviar el correo de prueba del despliegue ({})",
                    e.getClass().getSimpleName());
        }
    }
}
