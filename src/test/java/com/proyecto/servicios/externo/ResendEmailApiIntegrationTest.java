package com.proyecto.servicios.externo;

import com.proyecto.servicios.service.impl.ResendEmailService;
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
@SpringJUnitConfig(ResendEmailApiIntegrationTest.ResendTestConfiguration.class)
@TestPropertySource(locations = "file:.env")
class ResendEmailApiIntegrationTest {

    private static final String DESTINATARIO = "4181180400d@gmail.com";

    @Autowired
    private ResendEmailService resendEmailService;

    @Value("${RESEND_FROM:${TICKETS_EMAIL_FROM:}}")
    private String remitente;

    @Test
    void enviaCorreoRealUsandoResendApi() {
        assertThat(remitente).isNotBlank();

        resendEmailService.enviarCorreo(
                remitente,
                DESTINATARIO,
                "Prueba de envío de correo - GestoPago",
                "Prueba de envío usando la API de Resend.");
    }

    @Configuration(proxyBeanMethods = false)
    static class ResendTestConfiguration {

        @Bean
        RestClient.Builder restClientBuilder() {
            return RestClient.builder();
        }

        @Bean
        ResendEmailService resendEmailService(
                RestClient.Builder builder,
                @Value("${RESEND_API_URL:https://api.resend.com}") String apiUrl,
                @Value("${RESEND_API_KEY:}") String apiKey) {
            return new ResendEmailService(builder, apiUrl, apiKey);
        }
    }
}
