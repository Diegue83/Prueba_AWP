package com.proyecto.servicios.service.impl;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestClient;

import java.util.List;

@Service
public class ResendEmailService {

    private final RestClient restClient;
    private final String apiKey;

    public ResendEmailService(RestClient.Builder builder,
                              @Value("${resend.api-url:https://api.resend.com}") String apiUrl,
                              @Value("${resend.api-key:}") String apiKey) {
        this.restClient = builder.clone().baseUrl(apiUrl).build();
        this.apiKey = apiKey;
    }

    public void enviarCorreo(String remitente, String destinatario, String asunto, String texto) {
        if (apiKey.isBlank()) {
            throw new IllegalStateException("Falta configurar RESEND_API_KEY");
        }
        if (remitente == null || remitente.isBlank()) {
            throw new IllegalStateException("Falta configurar RESEND_FROM o el remitente del correo");
        }

        restClient.post()
                .uri("/emails")
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + apiKey)
                .contentType(MediaType.APPLICATION_JSON)
                .body(new EmailRequest(remitente, List.of(destinatario), asunto, texto))
                .retrieve()
                .toBodilessEntity();
    }

    private record EmailRequest(String from, List<String> to, String subject, String text) {
    }
}
