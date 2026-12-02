package com.proyecto.servicios.model.onboarding;

import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Digits;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.math.BigDecimal;

@Getter
@Setter
@NoArgsConstructor
public class AcreditarSaldoRequest extends SolicitudEstricta {

    @NotBlank(message = "numeroCuenta: es obligatoria")
    @Pattern(regexp = "^\\d{10}$", message = "numeroCuenta: debe contener exactamente 10 dígitos")
    private String numeroCuenta;

    @NotNull(message = "monto: es obligatorio")
    @DecimalMin(value = "0.01", message = "monto: debe ser mayor que cero")
    @Digits(integer = 13, fraction = 2, message = "monto: admite hasta 13 enteros y 2 decimales")
    private BigDecimal monto;
}
