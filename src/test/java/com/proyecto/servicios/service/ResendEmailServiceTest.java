package com.proyecto.servicios.service;

import com.proyecto.servicios.service.impl.ResendEmailService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpMethod;
import org.springframework.http.MediaType;
import org.springframework.test.web.client.MockRestServiceServer;
import org.springframework.web.client.RestClient;

import static org.assertj.core.api.Assertions.assertThatIllegalStateException;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.content;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.header;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.method;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.requestTo;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withSuccess;

class ResendEmailServiceTest {

    private MockRestServiceServer server;
    private ResendEmailService servicio;

    @BeforeEach
    void preparar() {
        RestClient.Builder builder = RestClient.builder();
        server = MockRestServiceServer.bindTo(builder).build();
        servicio = new ResendEmailService(builder, "https://api.resend.test", "re_test_key");
    }

    @Test
    void enviaLaSolicitudJsonAutenticadaAlEndpointDeResend() {
        server.expect(requestTo("https://api.resend.test/emails"))
                .andExpect(method(HttpMethod.POST))
                .andExpect(header(HttpHeaders.AUTHORIZATION, "Bearer re_test_key"))
                .andExpect(content().contentType(MediaType.APPLICATION_JSON))
                .andExpect(content().json("""
                        {
                          "from": "GestoPago <correo@dominio-verificado.com>",
                          "to": ["cliente@correo.com"],
                          "subject": "Prueba",
                          "text": "El correo funciona"
                        }
                        """))
                .andRespond(withSuccess("{\"id\":\"email_test_id\"}", MediaType.APPLICATION_JSON));

        servicio.enviarCorreo(
                "GestoPago <correo@dominio-verificado.com>",
                "cliente@correo.com",
                "Prueba",
                "El correo funciona");

        server.verify();
    }

    @Test
    void fallaExplicitamenteCuandoNoHayApiKey() {
        ResendEmailService servicioSinClave = new ResendEmailService(
                RestClient.builder(), "https://api.resend.test", "");

        assertThatIllegalStateException()
                .isThrownBy(() -> servicioSinClave.enviarCorreo(
                        "GestoPago <correo@dominio-verificado.com>",
                        "cliente@correo.com",
                        "Prueba",
                        "El correo funciona"))
                .withMessage("Falta configurar RESEND_API_KEY");
    }
}
