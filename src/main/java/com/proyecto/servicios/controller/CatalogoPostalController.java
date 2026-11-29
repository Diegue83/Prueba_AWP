package com.proyecto.servicios.controller;

import com.proyecto.servicios.model.GenericResponse;
import com.proyecto.servicios.service.CatalogoPostalService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping(value = "/catalogos/codigos-postales", produces = MediaType.APPLICATION_JSON_VALUE)
@Tag(name = "Catálogo postal", description = "Consulta de domicilios por código postal")
public class CatalogoPostalController {

    private final CatalogoPostalService catalogoPostalService;

    public CatalogoPostalController(CatalogoPostalService catalogoPostalService) {
        this.catalogoPostalService = catalogoPostalService;
    }

    @Operation(summary = "Busca estado, municipio, ciudad y colonias por código postal")
    @GetMapping("/{codigoPostal}")
    public ResponseEntity<GenericResponse> consultar(@PathVariable String codigoPostal) {
        GenericResponse respuesta = new GenericResponse();
        respuesta.setCodigo(0);
        respuesta.setMensaje("Consulta postal realizada correctamente");
        respuesta.setDatos(catalogoPostalService.consultar(codigoPostal));
        return ResponseEntity.ok(respuesta);
    }
}
