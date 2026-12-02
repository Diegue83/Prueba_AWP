package com.proyecto.servicios.service;

import com.proyecto.servicios.service.impl.DeployEmailTestService;
import com.proyecto.servicios.service.impl.BrevoEmailService;
import org.junit.jupiter.api.Test;

import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;

class DeployEmailTestServiceTest {

    @Test
    void enviaCorreoDePruebaAlIniciarLaAplicacion() {
        BrevoEmailService brevoEmailService = mock(BrevoEmailService.class);
        DeployEmailTestService servicio = new DeployEmailTestService(
                brevoEmailService, true, "deploy@gestopago.example");

        servicio.enviarCorreoDePrueba();

        verify(brevoEmailService).enviarCorreo(
                eq("deploy@gestopago.example"),
                eq("4181180400d@gmail.com"),
                eq("Prueba de envío de correo - GestoPago"),
                eq("El envío de correos funciona. La aplicación GestoPago inició correctamente."));
    }

    @Test
    void noEnviaCorreoCuandoLaFuncionEstaDeshabilitada() {
        BrevoEmailService brevoEmailService = mock(BrevoEmailService.class);
        DeployEmailTestService servicio = new DeployEmailTestService(
                brevoEmailService, false, "deploy@gestopago.example");

        servicio.enviarCorreoDePrueba();

        verify(brevoEmailService, never()).enviarCorreo(
                org.mockito.ArgumentMatchers.anyString(),
                org.mockito.ArgumentMatchers.anyString(),
                org.mockito.ArgumentMatchers.anyString(),
                org.mockito.ArgumentMatchers.anyString());
    }
}
