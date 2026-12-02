package com.proyecto.servicios.entity.onboarding;

import org.junit.jupiter.api.Test;

import java.math.BigDecimal;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

class CuentaTest {

    @Test
    void acreditarSumaSaldoSinPerderCentavos() {
        Cliente cliente = new Cliente();
        cliente.abrirCuenta("1000000001", new BigDecimal("12.35"));

        cliente.getCuenta().acreditar(new BigDecimal("7.65"));

        assertThat(cliente.getCuenta().getSaldo()).isEqualByComparingTo("20.00");
    }

    @Test
    void acreditarRechazaImportesQueRequierenRedondeo() {
        Cliente cliente = new Cliente();
        cliente.abrirCuenta("1000000001", new BigDecimal("12.35"));

        assertThatThrownBy(() -> cliente.getCuenta().acreditar(new BigDecimal("1.001")))
                .isInstanceOf(ArithmeticException.class);
        assertThat(cliente.getCuenta().getSaldo()).isEqualByComparingTo("12.35");
    }

    @Test
    void acreditarRechazaUnaCuentaInactiva() {
        Cliente cliente = new Cliente();
        cliente.abrirCuenta("1000000001", new BigDecimal("12.35"));
        cliente.darDeBaja();

        assertThatThrownBy(() -> cliente.getCuenta().acreditar(new BigDecimal("1.00")))
                .isInstanceOf(IllegalStateException.class);
    }
}
