package com.proyecto.servicios.model.onboarding;

import java.util.List;

public record CodigoPostalResponse(
        String codigoPostal,
        String municipio,
        String ciudad,
        String estado,
        String pais,
        List<String> colonias) {
}
