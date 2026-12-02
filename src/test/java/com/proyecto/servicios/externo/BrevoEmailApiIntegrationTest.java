package com.proyecto.servicios.externo;

import com.proyecto.servicios.service.impl.BrevoEmailService;
import org.junit.jupiter.api.Tag;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.test.context.junit.jupiter.SpringJUnitConfig;
import org.springframework.test.context.TestPropertySource;
import org.springframework.web.client.RestClient;

import static org.assertj.core.api.Assertions.assertThat;

@Tag("externo")
@SpringJUnitConfig(BrevoEmailApiIntegrationTest.BrevoTestConfiguration.class)
@TestPropertySource(locations = "file:.env")
class BrevoEmailApiIntegrationTest {

    private static final String DESTINATARIO = "4181180400d@gmail.com";

    @Autowired
    private BrevoEmailService brevoEmailService;

    @Value("${BREVO_SENDER_EMAIL:${TICKETS_EMAIL_FROM:}}")
    private String remitente;

    @Test
    void enviaCorreoRealUsandoBrevoApi() {
        assertThat(remitente).isNotBlank();

        brevoEmailService.enviarCorreo(
                remitente,
                DESTINATARIO,
                "Prueba de envío de correo - GestoPago",
                "Prueba de envío usando la API de Brevo.");
    }

    @Configuration(proxyBeanMethods = false)
    static class BrevoTestConfiguration {

        @Bean
        RestClient.Builder restClientBuilder() {
            return RestClient.builder();
        }

        @Bean
        BrevoEmailService brevoEmailService(
                RestClient.Builder builder,
                @Value("${BREVO_API_URL:https://api.brevo.com/v3}") String apiUrl,
                @Value("${BREVO_API_KEY:}") String apiKey,
                @Value("${BREVO_SENDER_NAME:GestoPago}") String senderName) {
            return new BrevoEmailService(builder, apiUrl, apiKey, senderName);
        }
    }
}
