package com.proyecto.servicios.service;

import com.proyecto.servicios.service.impl.BrevoEmailService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpMethod;
import org.springframework.http.MediaType;
import org.springframework.test.web.client.MockRestServiceServer;
import org.springframework.web.client.RestClient;

import static org.assertj.core.api.Assertions.assertThatIllegalStateException;
import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.content;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.header;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.method;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.requestTo;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withSuccess;

class BrevoEmailServiceTest {

    private MockRestServiceServer server;
    private BrevoEmailService servicio;

    @BeforeEach
    void preparar() {
        RestClient.Builder builder = RestClient.builder();
        server = MockRestServiceServer.bindTo(builder).build();
        servicio = new BrevoEmailService(builder, "https://api.brevo.test/v3", "test_api_key", "GestoPago");
    }

    @Test
    void enviaLaSolicitudJsonAutenticadaAlEndpointDeBrevo() {
        server.expect(requestTo("https://api.brevo.test/v3/smtp/email"))
                .andExpect(method(HttpMethod.POST))
                .andExpect(header("api-key", "test_api_key"))
                .andExpect(content().contentType(MediaType.APPLICATION_JSON))
                .andExpect(content().json("""
                        {
                          "sender": {
                            "name": "GestoPago",
                            "email": "correo@dominio-verificado.com"
                          },
                          "to": [{"email": "cliente@correo.com"}],
                          "subject": "Prueba",
                          "textContent": "El correo funciona",
                          "htmlContent": "<p>El correo funciona</p>"
                        }
                        """))
                .andRespond(withSuccess("{\"messageId\":\"email_test_id\"}", MediaType.APPLICATION_JSON));

        String messageId = servicio.enviarCorreo(
                "GestoPago <correo@dominio-verificado.com>",
                "cliente@correo.com",
                "Prueba",
                "El correo funciona",
                "<p>El correo funciona</p>");

        assertThat(messageId).isEqualTo("email_test_id");
        server.verify();
    }

    @Test
    void fallaExplicitamenteCuandoNoHayApiKey() {
        BrevoEmailService servicioSinClave = new BrevoEmailService(
                RestClient.builder(), "https://api.brevo.test/v3", "", "GestoPago");

        assertThatIllegalStateException()
                .isThrownBy(() -> servicioSinClave.enviarCorreo(
                        "correo@dominio-verificado.com",
                        "cliente@correo.com",
                        "Prueba",
                        "El correo funciona"))
                .withMessage("Falta configurar BREVO_API_KEY");
    }
}
