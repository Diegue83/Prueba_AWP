package com.proyecto.servicios.service.impl;

import com.fasterxml.jackson.annotation.JsonInclude;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestClient;

import java.util.List;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

@Service
public class BrevoEmailService {

    private static final Pattern ADDRESS_WITH_NAME = Pattern.compile("^\\s*(.*?)\\s*<([^<>]+)>\\s*$");
    private final RestClient restClient;
    private final String apiKey;
    private final String senderName;

    public BrevoEmailService(RestClient.Builder builder,
                             @Value("${brevo.api-url:https://api.brevo.com/v3}") String apiUrl,
                             @Value("${brevo.api-key:}") String apiKey,
                             @Value("${brevo.sender-name:GestoPago}") String senderName) {
        this.restClient = builder.clone().baseUrl(apiUrl).build();
        this.apiKey = apiKey;
        this.senderName = senderName;
    }

    public String enviarCorreo(String remitente, String destinatario, String asunto, String texto) {
        return enviarCorreo(remitente, destinatario, asunto, texto, null);
    }

    public String enviarCorreo(String remitente, String destinatario, String asunto,
                               String texto, String html) {
        if (apiKey.isBlank()) {
            throw new IllegalStateException("Falta configurar BREVO_API_KEY");
        }
        if (remitente == null || remitente.isBlank()) {
            throw new IllegalStateException("Falta configurar BREVO_SENDER_EMAIL o el remitente del correo");
        }

        Sender sender = crearRemitente(remitente);
        BrevoResponse response = restClient.post()
                .uri("/smtp/email")
                .header("api-key", apiKey)
                .contentType(MediaType.APPLICATION_JSON)
                .body(new EmailRequest(
                        sender,
                        List.of(new Recipient(destinatario)),
                        asunto,
                        texto,
                        html))
                .retrieve()
                .body(BrevoResponse.class);
        if (response == null || response.messageId() == null || response.messageId().isBlank()) {
            throw new IllegalStateException("Brevo aceptó la solicitud sin devolver messageId");
        }
        return response.messageId();
    }

    private Sender crearRemitente(String remitente) {
        Matcher matcher = ADDRESS_WITH_NAME.matcher(remitente);
        if (!matcher.matches()) {
            return new Sender(senderName, remitente.trim());
        }
        String nombre = matcher.group(1).replace("\"", "").trim();
        return new Sender(nombre.isBlank() ? senderName : nombre, matcher.group(2).trim());
    }

    private record Sender(String name, String email) {
    }

    private record Recipient(String email) {
    }

    @JsonInclude(JsonInclude.Include.NON_NULL)
    private record EmailRequest(Sender sender, List<Recipient> to, String subject,
                                String textContent, String htmlContent) {
    }

    private record BrevoResponse(String messageId) {
    }
}
