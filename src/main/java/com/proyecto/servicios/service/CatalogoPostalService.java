package com.proyecto.servicios.service;

import com.fasterxml.jackson.databind.JsonNode;
import com.proyecto.servicios.exception.CatalogoPostalException;
import com.proyecto.servicios.model.onboarding.CodigoPostalResponse;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;
import org.springframework.http.client.SimpleClientHttpRequestFactory;

import java.time.Duration;
import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.ConcurrentMap;

@Service
public class CatalogoPostalService {

    private static final String MENSAJE_NO_CONFIGURADO =
            "La búsqueda postal no está disponible por el momento. Puedes capturar el domicilio manualmente.";

    private final String token;
    private final RestClient cliente;
    private final ConcurrentMap<String, CodigoPostalResponse> cache = new ConcurrentHashMap<>();

    public CatalogoPostalService(
            RestClient.Builder builder,
            @Value("${copomex.url:https://api.copomex.com}") String url,
            @Value("${copomex.token:}") String token,
            @Value("${copomex.connect-timeout-ms:3000}") int connectTimeoutMs,
            @Value("${copomex.read-timeout-ms:5000}") int readTimeoutMs) {
        this.token = token;
        SimpleClientHttpRequestFactory requestFactory = new SimpleClientHttpRequestFactory();
        requestFactory.setConnectTimeout(Duration.ofMillis(connectTimeoutMs));
        requestFactory.setReadTimeout(Duration.ofMillis(readTimeoutMs));
        this.cliente = builder.baseUrl(url).requestFactory(requestFactory).build();
    }

    public CodigoPostalResponse consultar(String codigoPostal) {
        if (codigoPostal == null || !codigoPostal.matches("\\d{5}")) {
            throw new CatalogoPostalException(
                    HttpStatus.BAD_REQUEST,
                    "CODIGO_POSTAL_INVALIDO",
                    "El código postal debe contener exactamente 5 dígitos.");
        }
        if (token.isBlank()) {
            throw new CatalogoPostalException(
                    HttpStatus.SERVICE_UNAVAILABLE,
                    "CATALOGO_POSTAL_NO_CONFIGURADO",
                    MENSAJE_NO_CONFIGURADO);
        }
        return cache.computeIfAbsent(codigoPostal, this::consultarProveedor);
    }

    private CodigoPostalResponse consultarProveedor(String codigoPostal) {
        try {
            JsonNode raiz = cliente.get()
                    .uri(uri -> uri.path("/query/info_cp/{codigoPostal}")
                            .queryParam("type", "simplified")
                            .queryParam("token", token)
                            .build(codigoPostal))
                    .retrieve()
                    .body(JsonNode.class);
            return convertirRespuesta(codigoPostal, raiz);
        } catch (CatalogoPostalException e) {
            throw e;
        } catch (RestClientException e) {
            throw new CatalogoPostalException(
                    HttpStatus.BAD_GATEWAY,
                    "CATALOGO_POSTAL_NO_DISPONIBLE",
                    "No se pudo consultar el catálogo postal. Intenta de nuevo en unos momentos.");
        }
    }

    private CodigoPostalResponse convertirRespuesta(String codigoPostal, JsonNode raiz) {
        JsonNode resultado = raiz;
        if (resultado != null && resultado.isArray()) {
            resultado = resultado.isEmpty() ? null : resultado.get(0);
        }
        if (resultado == null) {
            throw new CatalogoPostalException(
                    HttpStatus.NOT_FOUND,
                    "CODIGO_POSTAL_NO_ENCONTRADO",
                    "No encontramos información para ese código postal. Verifícalo e intenta de nuevo.");
        }
        if (resultado.path("error").asBoolean(true)) {
            throw new CatalogoPostalException(
                    HttpStatus.BAD_GATEWAY,
                    "CATALOGO_POSTAL_RESPUESTA_INVALIDA",
                    "El catálogo postal no pudo completar la consulta. Intenta de nuevo más tarde.");
        }

        JsonNode datos = resultado.path("response");
        if (datos.isMissingNode() || datos.isNull()) {
            throw new CatalogoPostalException(
                    HttpStatus.NOT_FOUND,
                    "CODIGO_POSTAL_NO_ENCONTRADO",
                    "No encontramos información para ese código postal. Verifícalo e intenta de nuevo.");
        }

        List<String> colonias = new ArrayList<>();
        JsonNode asentamientos = datos.path("asentamiento");
        if (asentamientos.isArray()) {
            asentamientos.forEach(colonia -> agregarColonia(colonias, colonia.asText()));
        } else if (asentamientos.isTextual()) {
            agregarColonia(colonias, asentamientos.asText());
        }
        if (colonias.isEmpty()) {
            throw new CatalogoPostalException(
                    HttpStatus.NOT_FOUND,
                    "CODIGO_POSTAL_SIN_COLONIAS",
                    "No encontramos colonias para ese código postal. Verifícalo e intenta de nuevo.");
        }

        return new CodigoPostalResponse(
                datos.path("cp").asText(codigoPostal),
                datos.path("municipio").asText(""),
                datos.path("ciudad").asText(""),
                datos.path("estado").asText(""),
                datos.path("pais").asText("México"),
                List.copyOf(colonias));
    }

    private void agregarColonia(List<String> colonias, String colonia) {
        String limpia = colonia == null ? "" : colonia.trim();
        if (!limpia.isEmpty() && !colonias.contains(limpia)) {
            colonias.add(limpia);
        }
    }
}
