package com.proyecto.servicios.controller;

import com.proyecto.servicios.model.GenericResponse;
import com.proyecto.servicios.model.onboarding.AcreditarSaldoRequest;
import com.proyecto.servicios.service.CuentaService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import org.springframework.context.annotation.Profile;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@Profile({"dev & !prod & !production", "test & !prod & !production"})
@RestController
@RequestMapping(value = "/dev/cuentas", produces = MediaType.APPLICATION_JSON_VALUE)
@Tag(name = "Desarrollo", description = "Operaciones disponibles solo en desarrollo y pruebas")
public class DevSaldoController {

    private final CuentaService cuentaService;

    public DevSaldoController(CuentaService cuentaService) {
        this.cuentaService = cuentaService;
    }

    @Operation(
            summary = "Acredita saldo de prueba a una cuenta propia",
            description = "Disponible únicamente con el perfil dev o test. No representa un depósito real.")
    @PostMapping(value = "/saldo", consumes = MediaType.APPLICATION_JSON_VALUE)
    public ResponseEntity<GenericResponse> acreditarSaldo(@Valid @RequestBody AcreditarSaldoRequest request) {
        return ResponseEntity.ok(
                cuentaService.acreditarSaldoDev(request.getNumeroCuenta(), request.getMonto()));
    }
}
