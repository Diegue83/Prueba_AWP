package com.proyecto.servicios.service;

import com.proyecto.servicios.exception.CatalogoPostalException;
import com.proyecto.servicios.model.onboarding.CodigoPostalResponse;
import com.sun.net.httpserver.HttpServer;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpStatus;
import org.springframework.web.client.RestClient;

import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.util.concurrent.atomic.AtomicInteger;
import java.util.concurrent.atomic.AtomicReference;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

class CatalogoPostalServiceTest {

    @Test
    void consultaCopomexConCacheYDevuelveColoniasCiudadYEstado() throws Exception {
        HttpServer servidor = HttpServer.create(new InetSocketAddress("127.0.0.1", 0), 0);
        AtomicInteger consultas = new AtomicInteger();
        AtomicReference<String> query = new AtomicReference<>();
        servidor.createContext("/query/info_cp/09810", solicitud -> {
            consultas.incrementAndGet();
            query.set(solicitud.getRequestURI().getRawQuery());
            byte[] cuerpo = """
                    {"error":false,"response":{"cp":"09810","asentamiento":["Minerva","Centro"],\
                    "municipio":"Iztapalapa","ciudad":"Ciudad de México","estado":"Ciudad de México","pais":"México"}}
                    """.getBytes(StandardCharsets.UTF_8);
            solicitud.getResponseHeaders().add("Content-Type", "application/json");
            solicitud.sendResponseHeaders(200, cuerpo.length);
            solicitud.getResponseBody().write(cuerpo);
            solicitud.close();
        });
        servidor.start();

        try {
            CatalogoPostalService service = new CatalogoPostalService(
                    RestClient.builder(),
                    "http://127.0.0.1:" + servidor.getAddress().getPort(),
                    "test-token",
                    1000,
                    1000);

            CodigoPostalResponse primera = service.consultar("09810");
            CodigoPostalResponse segunda = service.consultar("09810");

            assertEquals("09810", primera.codigoPostal());
            assertEquals("Iztapalapa", primera.municipio());
            assertEquals("Ciudad de México", primera.ciudad());
            assertEquals("Ciudad de México", primera.estado());
            assertEquals(java.util.List.of("Minerva", "Centro"), primera.colonias());
            assertEquals(primera, segunda);
            assertEquals(1, consultas.get());
            org.junit.jupiter.api.Assertions.assertTrue(query.get().contains("type=simplified"));
            org.junit.jupiter.api.Assertions.assertTrue(query.get().contains("token=test-token"));
        } finally {
            servidor.stop(0);
        }
    }

    @Test
    void codigoPostalInvalidoSeRechazaAntesDeLlamarAlProveedor() {
        CatalogoPostalService service = new CatalogoPostalService(
                RestClient.builder(),
                "http://localhost",
                "test-token",
                1000,
                1000);

        CatalogoPostalException error = assertThrows(
                CatalogoPostalException.class,
                () -> service.consultar("1234"));

        assertEquals(HttpStatus.BAD_REQUEST, error.getEstatus());
        assertEquals("CODIGO_POSTAL_INVALIDO", error.getClave());
    }
}
