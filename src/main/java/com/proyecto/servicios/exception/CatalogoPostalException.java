package com.proyecto.servicios.exception;

import org.springframework.http.HttpStatus;

import java.util.List;

public class CatalogoPostalException extends NegocioException {

    public CatalogoPostalException(HttpStatus estatus, String clave, String mensaje) {
        super(estatus, clave, mensaje);
    }

    public CatalogoPostalException(HttpStatus estatus, String clave, String mensaje, List<String> detalles) {
        super(estatus, clave, mensaje, detalles);
    }
}
