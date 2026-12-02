package com.proyecto.servicios.service;

import com.proyecto.servicios.service.impl.DeployEmailTestService;
import com.proyecto.servicios.service.impl.ResendEmailService;
import org.junit.jupiter.api.Test;

import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;

class DeployEmailTestServiceTest {

    @Test
    void enviaCorreoDePruebaAlIniciarLaAplicacion() {
        ResendEmailService resendEmailService = mock(ResendEmailService.class);
        DeployEmailTestService servicio = new DeployEmailTestService(
                resendEmailService, true, "deploy@gestopago.example");

        servicio.enviarCorreoDePrueba();

        verify(resendEmailService).enviarCorreo(
                eq("deploy@gestopago.example"),
                eq("4181180400d@gmail.com"),
                eq("Prueba de envío de correo - GestoPago"),
                eq("El envío de correos funciona. La aplicación GestoPago inició correctamente."));
    }

    @Test
    void noEnviaCorreoCuandoLaFuncionEstaDeshabilitada() {
        ResendEmailService resendEmailService = mock(ResendEmailService.class);
        DeployEmailTestService servicio = new DeployEmailTestService(
                resendEmailService, false, "deploy@gestopago.example");

        servicio.enviarCorreoDePrueba();

        verify(resendEmailService, never()).enviarCorreo(
                org.mockito.ArgumentMatchers.anyString(),
                org.mockito.ArgumentMatchers.anyString(),
                org.mockito.ArgumentMatchers.anyString(),
                org.mockito.ArgumentMatchers.anyString());
    }
}
