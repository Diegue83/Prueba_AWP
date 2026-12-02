package com.proyecto.servicios.service.impl;

import com.proyecto.servicios.entity.onboarding.Cuenta;
import com.proyecto.servicios.enums.EstatusCuenta;
import com.proyecto.servicios.exception.ClienteInactivoException;
import com.proyecto.servicios.exception.CuentaInactivaException;
import com.proyecto.servicios.exception.CuentaNoEncontradaException;
import com.proyecto.servicios.exception.ValidacionException;
import com.proyecto.servicios.mapper.ClienteMapper;
import com.proyecto.servicios.model.GenericResponse;
import com.proyecto.servicios.model.onboarding.CuentaRequest;
import com.proyecto.servicios.model.onboarding.CuentaResponse;
import com.proyecto.servicios.model.onboarding.ConsultaCuentaRequest;
import com.proyecto.servicios.model.onboarding.SaldoResponse;
import com.proyecto.servicios.repositorys.onboarding.CuentaRepository;
import com.proyecto.servicios.security.ControlAcceso;
import com.proyecto.servicios.service.CuentaService;
import com.proyecto.servicios.validation.ClienteValidador;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.List;

@Service
public class CuentaServiceImpl implements CuentaService {

    private static final BigDecimal SALDO_MAXIMO = new BigDecimal("9999999999999.99");
    private static final BigDecimal MONTO_MINIMO = new BigDecimal("0.01");

    private final CuentaRepository cuentaRepository;
    private final ClienteMapper clienteMapper;
    private final ClienteValidador validador;
    private final ControlAcceso controlAcceso;

    public CuentaServiceImpl(CuentaRepository cuentaRepository, ClienteMapper clienteMapper, ClienteValidador validador, ControlAcceso controlAcceso) {
        this.validador = validador;
        this.cuentaRepository = cuentaRepository;
        this.clienteMapper = clienteMapper;
        this.controlAcceso = controlAcceso;
    }

    @Override
    public GenericResponse consultarPorNumero(CuentaRequest request) {
        String numeroCuenta = request.getNumeroCuenta();
        validador.validarNumeroCuenta(numeroCuenta);
        Cuenta cuenta = obtenerCuentaPropia(numeroCuenta);
        GenericResponse respuesta = new GenericResponse();
        respuesta.setCodigo(0);
        respuesta.setMensaje("Consulta de cuenta realizada correctamente");
        respuesta.setDatos(clienteMapper.aRespuestaCuenta(cuenta));
        return respuesta;
    }

    @Override
    public GenericResponse consultar(ConsultaCuentaRequest request) {
        if (request.getFechaAperturaDesde() != null && request.getFechaAperturaHasta() != null
                && request.getFechaAperturaDesde().isAfter(request.getFechaAperturaHasta())) {
            throw new ValidacionException(
                    "El rango de fechas de apertura no es válido",
                    List.of("fechaAperturaDesde: debe ser igual o anterior a fechaAperturaHasta"));
        }
        Integer clienteId = controlAcceso.obtenerClienteAutenticado();
        List<CuentaResponse> cuentas = cuentaRepository.buscarPorCriterios(
                        clienteId,
                        request.getNumeroCuenta(),
                        request.getEstatus(),
                        request.getFechaAperturaDesde(),
                        request.getFechaAperturaHasta())
                .stream()
                .map(clienteMapper::aRespuestaCuenta)
                .toList();
        GenericResponse respuesta = new GenericResponse();
        respuesta.setCodigo(0);
        respuesta.setMensaje("Consulta de cuentas realizada correctamente");
        respuesta.setDatos(cuentas);
        return respuesta;
    }

    @Override
    public GenericResponse consultarActivas() {
        Integer clienteAutenticado = controlAcceso.obtenerClienteAutenticado();
        List<CuentaResponse> cuentas = cuentaRepository.buscarPorEstatusYCliente(EstatusCuenta.ACTIVA, clienteAutenticado).stream()
                .map(clienteMapper::aRespuestaCuenta)
                .toList();
        GenericResponse respuesta = new GenericResponse();
        respuesta.setCodigo(0);
        respuesta.setMensaje("Consulta de cuentas activas realizada correctamente");
        respuesta.setDatos(cuentas);
        return respuesta;
    }

    @Override
    public GenericResponse consultarSaldo(CuentaRequest request) {
        String numeroCuenta = request.getNumeroCuenta();
        validador.validarNumeroCuenta(numeroCuenta);
        Cuenta cuenta = obtenerCuentaPropia(numeroCuenta);
        GenericResponse respuesta = new GenericResponse();
        respuesta.setCodigo(0);
        respuesta.setMensaje("Consulta de saldo realizada correctamente");
        respuesta.setDatos(new SaldoResponse(numeroCuenta, cuenta.getSaldo()));
        return respuesta;
    }

    @Override
    @Transactional
    public GenericResponse acreditarSaldoDev(String numeroCuenta, BigDecimal monto) {
        validador.validarNumeroCuenta(numeroCuenta);
        if (monto == null || monto.compareTo(MONTO_MINIMO) < 0
                || monto.scale() > 2 || monto.compareTo(SALDO_MAXIMO) > 0) {
            throw new ValidacionException(
                    "El monto a acreditar debe ser positivo, tener máximo dos decimales y no exceder el límite de la cuenta",
                    List.of("monto: debe estar entre 0.01 y 9999999999999.99"));
        }

        Cuenta cuenta = cuentaRepository.bloquearPorNumero(numeroCuenta)
                .orElseThrow(() -> new CuentaNoEncontradaException(numeroCuenta));
        controlAcceso.verificarPropietario(cuenta.getCliente().getId());
        if (!cuenta.getCliente().isActivo()) {
            throw new ClienteInactivoException("El cliente está dado de baja y no puede recibir saldo");
        }
        if (!cuenta.estaActiva()) {
            throw new CuentaInactivaException();
        }
        if (cuenta.getSaldo().add(monto).compareTo(SALDO_MAXIMO) > 0) {
            throw new ValidacionException("El saldo resultante excede la capacidad de la cuenta");
        }

        cuenta.acreditar(monto.setScale(2, RoundingMode.UNNECESSARY));
        cuentaRepository.save(cuenta);

        GenericResponse respuesta = new GenericResponse();
        respuesta.setCodigo(0);
        respuesta.setMensaje("Saldo de desarrollo acreditado correctamente");
        respuesta.setDatos(new SaldoResponse(numeroCuenta, cuenta.getSaldo()));
        return respuesta;
    }

    private Cuenta obtenerCuentaPropia(String numeroCuenta) {
        Cuenta cuenta = cuentaRepository.buscarPorNumero(numeroCuenta)
                .orElseThrow(() -> new CuentaNoEncontradaException(numeroCuenta));
        controlAcceso.verificarPropietario(cuenta.getCliente().getId());
        return cuenta;
    }
}
