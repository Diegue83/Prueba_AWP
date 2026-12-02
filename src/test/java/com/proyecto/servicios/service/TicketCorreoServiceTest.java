package com.proyecto.servicios.service;

import com.proyecto.servicios.entity.gestopago.GestoPagoProduct;
import com.proyecto.servicios.entity.onboarding.Cliente;
import com.proyecto.servicios.entity.onboarding.Cuenta;
import com.proyecto.servicios.entity.pagos.Pago;
import com.proyecto.servicios.enums.EstatusPago;
import com.proyecto.servicios.repositorys.gestopago.GestoPagoProductRepository;
import com.proyecto.servicios.repositorys.onboarding.CuentaRepository;
import com.proyecto.servicios.service.impl.BrevoEmailService;
import com.proyecto.servicios.service.impl.TicketCorreoService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class TicketCorreoServiceTest {

    @Mock
    private BrevoEmailService brevoEmailService;
    @Mock
    private CuentaRepository cuentaRepository;
    @Mock
    private GestoPagoProductRepository productRepository;
    @Mock
    private Cuenta cuenta;
    @Mock
    private Cliente cliente;
    @Mock
    private GestoPagoProduct producto;

    private TicketCorreoService servicio;

    @BeforeEach
    void preparar() {
        servicio = new TicketCorreoService(brevoEmailService, cuentaRepository, productRepository,
                true, "tickets@gestopago.example");
        when(cuentaRepository.buscarPorNumero("1000000001")).thenReturn(Optional.of(cuenta));
        when(cuenta.getCliente()).thenReturn(cliente);
        when(cliente.getCorreo()).thenReturn("cliente@correo.com");
        when(productRepository.findById(14302)).thenReturn(Optional.of(producto));
        when(producto.getServicio()).thenReturn("Telefonía <img src=x>");
        when(producto.getProducto()).thenReturn("Recarga 100");
        when(producto.getLeyenda()).thenReturn("Aclaraciones: 800 123 4567");
    }

    @Test
    void enviaTicketAlCorreoRegistradoYConservaElMotivoDeUnPagoRechazado() {
        Pago pago = Pago.builder()
                .clienteId(1)
                .cuentaId(5)
                .idProducto(14302)
                .idServicio(2284)
                .tipoFront(1)
                .monto(new BigDecimal("100.00"))
                .comision(BigDecimal.ZERO)
                .claveIdempotencia("pago-0001-abcdef")
                .upc("UPC000000000001")
                .horaLocal("20261130100000")
                .telefono("5512345678")
                .build();
        org.springframework.test.util.ReflectionTestUtils.setField(pago, "id", 31L);
        org.springframework.test.util.ReflectionTestUtils.setField(pago, "estatus", EstatusPago.RECHAZADO);
        org.springframework.test.util.ReflectionTestUtils.setField(
                pago, "fechaCreacion", LocalDateTime.of(2026, 11, 30, 10, 0));
        org.springframework.test.util.ReflectionTestUtils.setField(pago, "codigoRespuesta", "05");

        servicio.enviarTicket(pago, "1000000001");

        org.mockito.ArgumentCaptor<String> texto = org.mockito.ArgumentCaptor.forClass(String.class);
        org.mockito.ArgumentCaptor<String> html = org.mockito.ArgumentCaptor.forClass(String.class);
        verify(brevoEmailService).enviarCorreo(
                eq("tickets@gestopago.example"),
                eq("cliente@correo.com"),
                eq("Ticket GestoPago #31"),
                texto.capture(),
                html.capture());
        assertThat(texto.getValue())
                .contains("Estado: Rechazado")
                .contains("Servicio: Telefonía <img src=x>")
                .contains("Motivo: El proveedor rechazó el pago")
                .contains("código del proveedor: 05")
                .contains("Aclaraciones: 800 123 4567");
        assertThat(html.getValue())
                .contains("Ticket de pago", "Estado: Rechazado", "Total", "&lt;img src=x&gt;")
                .doesNotContain("<img src=x>");
    }
}
