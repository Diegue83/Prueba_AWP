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

    private final RestClient cliente;
    private final ConcurrentMap<String, CodigoPostalResponse> cache = new ConcurrentHashMap<>();

    public CatalogoPostalService(
            RestClient.Builder builder,
            @Value("${postali.url:https://postali.app}") String url,
            @Value("${postali.connect-timeout-ms:3000}") int connectTimeoutMs,
            @Value("${postali.read-timeout-ms:5000}") int readTimeoutMs) {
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
        return cache.computeIfAbsent(codigoPostal, this::consultarProveedor);
    }

    private CodigoPostalResponse consultarProveedor(String codigoPostal) {
        try {
            JsonNode raiz = cliente.get()
                    .uri(uri -> uri.path("/api/v1/mx/cp/{codigoPostal}").build(codigoPostal))
                    .retrieve()
                    .body(JsonNode.class);
            return convertirRespuesta(raiz);
        } catch (CatalogoPostalException e) {
            throw e;
        } catch (RestClientException e) {
            throw new CatalogoPostalException(
                    HttpStatus.BAD_GATEWAY,
                    "CATALOGO_POSTAL_NO_DISPONIBLE",
                    "No se pudo consultar el catálogo postal. Intenta de nuevo en unos momentos.");
        }
    }

    private CodigoPostalResponse convertirRespuesta(JsonNode raiz) {
        if (raiz == null || !raiz.isObject()) {
            throw new CatalogoPostalException(
                    HttpStatus.NOT_FOUND,
                    "CODIGO_POSTAL_NO_ENCONTRADO",
                    "No encontramos información para ese código postal. Verifícalo e intenta de nuevo.");
        }
        String cp = raiz.path("cp").asText("");
        String municipio = raiz.path("municipio").asText("");
        String estado = raiz.path("estado").asText("");
        JsonNode asentamientos = raiz.path("asentamientos");
        if (cp.isBlank() || municipio.isBlank() || estado.isBlank() || !asentamientos.isArray()) {
            throw new CatalogoPostalException(
                    HttpStatus.BAD_GATEWAY,
                    "CATALOGO_POSTAL_RESPUESTA_INVALIDA",
                    "El catálogo postal no pudo completar la consulta. Intenta de nuevo más tarde.");
        }

        List<String> colonias = new ArrayList<>();
        String ciudad = "";
        for (JsonNode asentamiento : asentamientos) {
            agregarColonia(colonias, asentamiento.path("nombre").asText(""));
            if (ciudad.isBlank()) {
                ciudad = asentamiento.path("ciudad").asText("");
            }
        }
        if (colonias.isEmpty()) {
            throw new CatalogoPostalException(
                    HttpStatus.NOT_FOUND,
                    "CODIGO_POSTAL_SIN_COLONIAS",
                    "No encontramos colonias para ese código postal. Verifícalo e intenta de nuevo.");
        }

        return new CodigoPostalResponse(
                cp,
                municipio,
                ciudad,
                estado,
                "México",
                List.copyOf(colonias));
    }

    private void agregarColonia(List<String> colonias, String colonia) {
        String limpia = colonia == null ? "" : colonia.trim();
        if (!limpia.isEmpty() && !colonias.contains(limpia)) {
            colonias.add(limpia);
        }
    }
}
