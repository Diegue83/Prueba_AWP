package com.proyecto.servicios.service;

import com.proyecto.servicios.service.impl.DeployEmailTestService;
import jakarta.mail.Session;
import jakarta.mail.internet.MimeMessage;
import org.junit.jupiter.api.Test;
import org.springframework.mail.javamail.JavaMailSender;

import java.util.Properties;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

class DeployEmailTestServiceTest {

    @Test
    void enviaCorreoDePruebaAlIniciarLaAplicacion() throws Exception {
        JavaMailSender mailSender = mock(JavaMailSender.class);
        MimeMessage mensaje = new MimeMessage(Session.getInstance(new Properties()));
        when(mailSender.createMimeMessage()).thenReturn(mensaje);
        DeployEmailTestService servicio = new DeployEmailTestService(mailSender, true, "deploy@gestopago.example");

        servicio.enviarCorreoDePrueba();

        verify(mailSender).send(mensaje);
        assertThat(mensaje.getSubject()).isEqualTo("Prueba de envío de correo - GestoPago");
        assertThat(mensaje.getRecipients(MimeMessage.RecipientType.TO)[0].toString())
                .isEqualTo("4181180400d@gmail.com");
        assertThat(mensaje.getContent().toString()).contains("El envío de correos funciona");
    }

    @Test
    void noEnviaCorreoCuandoLaFuncionEstaDeshabilitada() {
        JavaMailSender mailSender = mock(JavaMailSender.class);
        DeployEmailTestService servicio = new DeployEmailTestService(mailSender, false, "deploy@gestopago.example");

        servicio.enviarCorreoDePrueba();

        verify(mailSender, never()).send(org.mockito.ArgumentMatchers.any(MimeMessage.class));
    }
}
