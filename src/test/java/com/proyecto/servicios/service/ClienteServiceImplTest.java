package com.proyecto.servicios.service;

import com.proyecto.servicios.repositorys.onboarding.CriteriosBusquedaCliente;
import com.proyecto.servicios.config.OnboardingProperties;
import com.proyecto.servicios.entity.onboarding.Cliente;
import com.proyecto.servicios.enums.EstadoCivil;
import com.proyecto.servicios.enums.EstatusCuenta;
import com.proyecto.servicios.enums.Sexo;
import com.proyecto.servicios.exception.ClienteInactivoException;
import com.proyecto.servicios.exception.ClienteNoEncontradoException;
import com.proyecto.servicios.exception.ClienteYaRegistradoException;
import com.proyecto.servicios.exception.AccesoDenegadoException;
import com.proyecto.servicios.exception.CurpDuplicadaException;
import com.proyecto.servicios.exception.RfcDuplicadoException;
import com.proyecto.servicios.exception.ValidacionException;
import com.proyecto.servicios.mapper.ClienteMapper;
import com.proyecto.servicios.model.GenericResponse;
import com.proyecto.servicios.model.onboarding.ClienteRequest;
import com.proyecto.servicios.model.onboarding.ClienteResponse;
import com.proyecto.servicios.model.onboarding.ConsultaClienteRequest;
import com.proyecto.servicios.repositorys.onboarding.ClienteRepository;
import com.proyecto.servicios.repositorys.onboarding.CuentaRepository;
import com.proyecto.servicios.service.impl.ClienteServiceImpl;
import com.proyecto.servicios.security.ControlAcceso;
import com.proyecto.servicios.validation.ClienteValidador;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;

import static com.proyecto.servicios.service.DatosDePrueba.CONTRASENA;
import static com.proyecto.servicios.service.DatosDePrueba.CORREO;
import static com.proyecto.servicios.service.DatosDePrueba.CURP;
import static com.proyecto.servicios.service.DatosDePrueba.NUMERO_CUENTA;
import static com.proyecto.servicios.service.DatosDePrueba.RFC;
import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.assertj.core.api.Assertions.catchThrowableOfType;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import com.proyecto.servicios.service.NacionalidadService;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.lenient;

@ExtendWith(MockitoExtension.class)
class ClienteServiceImplTest {

    @Mock
    private ClienteRepository clienteRepository;
    @Mock
    private CuentaRepository cuentaRepository;
    @Mock
    private NacionalidadService nacionalidadService;
    @Mock
    private ControlAcceso controlAcceso;

    private final PasswordEncoder passwordEncoder = new BCryptPasswordEncoder(4);
    private OnboardingProperties propiedades;
    private ClienteServiceImpl servicio;

    @BeforeEach
    void preparar() {
        propiedades = new OnboardingProperties();
        propiedades.setSaldoInicial(new BigDecimal("500"));
        lenient().when(nacionalidadService.obtenerNombreValido(anyString())).thenReturn("Mexicana");
        servicio = new ClienteServiceImpl(clienteRepository, cuentaRepository, new ClienteMapper(),
                new ClienteValidador(), passwordEncoder, propiedades, nacionalidadService, controlAcceso);
    }

    // ------------------------------ Alta ------------------------------

    @Test
    void registrarCreaClienteConDomicilioCuentaActivaYLogin() {
        when(cuentaRepository.siguienteNumeroCuenta()).thenReturn(1000000001L);
        when(clienteRepository.save(any(Cliente.class))).thenAnswer(invocacion -> invocacion.getArgument(0));

        GenericResponse envelope = servicio.registrar(DatosDePrueba.solicitudDeAlta());
        ClienteResponse respuesta = (ClienteResponse) envelope.getDatos();

        assertThat(envelope.getCodigo()).isZero();
        assertThat(envelope.getMensaje()).isEqualTo("Cliente registrado correctamente");
        assertThat(respuesta.isActivo()).isTrue();
        assertThat(respuesta.getCurp()).isEqualTo(CURP);
        assertThat(respuesta.getCorreo()).isEqualTo(CORREO);                 // normalizado a minúsculas
        assertThat(respuesta.getSexo()).isEqualTo(Sexo.MUJER);
        assertThat(respuesta.getEstadoCivil()).isEqualTo(EstadoCivil.SOLTERO);   // llegó como "S"
        assertThat(respuesta.getIngresoMensual().toPlainString()).isEqualTo("15000.50");   // 2 decimales
        assertThat(respuesta.getDomicilio().getCodigoPostal()).isEqualTo("37800");
        assertThat(respuesta.getCuenta().getNumeroCuenta()).isEqualTo(NUMERO_CUENTA);
        assertThat(respuesta.getCuenta().getSaldo().toPlainString()).isEqualTo("500.00");   // 2 decimales
        assertThat(respuesta.getCuenta().getEstatus()).isEqualTo(EstatusCuenta.ACTIVA);

        // La contraseña se guarda cifrada, nunca en claro.
        ArgumentCaptor<Cliente> guardado = ArgumentCaptor.forClass(Cliente.class);
        verify(clienteRepository).save(guardado.capture());
        String hash = guardado.getValue().getAcceso().getContrasena();
        assertThat(hash).isNotEqualTo(CONTRASENA).hasSize(60);
        assertThat(passwordEncoder.matches(CONTRASENA, hash)).isTrue();
    }

    @ParameterizedTest
    @ValueSource(strings = {"Estudiante", "Desempleado"})
    void registrarPermiteOcupacionesQueNoRequierenEmpresa(String ocupacion) {
        when(cuentaRepository.siguienteNumeroCuenta()).thenReturn(1000000001L);
        when(clienteRepository.save(any(Cliente.class)))
                .thenAnswer(invocacion -> invocacion.getArgument(0));
        ClienteRequest solicitud = DatosDePrueba.solicitudDeAlta();
        solicitud.setOcupacion(ocupacion);
        solicitud.setEmpresa(null);

        ClienteResponse respuesta = (ClienteResponse) servicio.registrar(solicitud).getDatos();

        assertThat(respuesta.getOcupacion()).isEqualTo(ocupacion);
        assertThat(respuesta.getEmpresa()).isNull();
    }

    @Test
    void registrarSigueRequiriendoEmpresaParaLasDemasOcupaciones() {
        ClienteRequest solicitud = DatosDePrueba.solicitudDeAlta();
        solicitud.setEmpresa(null);

        assertThatThrownBy(() -> servicio.registrar(solicitud))
                .isInstanceOf(ValidacionException.class)
                .hasFieldOrProperty("detalles")
                .satisfies(error -> assertThat(((ValidacionException) error).getDetalles())
                        .anyMatch(detalle -> detalle.startsWith("empresa:")));
        verify(clienteRepository, never()).save(any());
    }

    @Test
    void registrarConDatosInvalidosRespondeTodosLosErroresJuntos() {
        ClienteRequest solicitud = DatosDePrueba.solicitudDeAlta();
        solicitud.setNombre("Zayda3");
        solicitud.setTelefonoMovil("123");
        solicitud.setIngresoMensual(new BigDecimal("10.999"));
        solicitud.getDomicilio().setCodigoPostal("3780");
        solicitud.setContrasena("corta");

        ValidacionException error = catchThrowableOfType(
                () -> servicio.registrar(solicitud), ValidacionException.class);

        assertThat(error).isNotNull();
        assertThat(error.getDetalles())
                .anyMatch(detalle -> detalle.startsWith("nombre:"))
                .anyMatch(detalle -> detalle.startsWith("telefonoMovil:"))
                .anyMatch(detalle -> detalle.startsWith("ingresoMensual:"))
                .anyMatch(detalle -> detalle.startsWith("domicilio.codigoPostal:"))
                .anyMatch(detalle -> detalle.startsWith("contrasena:"));
        verify(clienteRepository, never()).save(any());
    }

    @Test
    void registrarConCuerpoNuloDevuelveErrorDeValidacion() {
        assertThatThrownBy(() -> servicio.registrar(null))
                .isInstanceOf(ValidacionException.class)
                .hasMessage("La información enviada no es válida")
                .hasFieldOrPropertyWithValue("detalles",
                        java.util.List.of("cuerpo: no puede ser null; envía un objeto JSON con los datos requeridos"));

        verify(clienteRepository, never()).save(any());
    }

    @Test
    void registrarRechazaCurpQueNoCoincideConLaFechaDeNacimiento() {
        ClienteRequest solicitud = DatosDePrueba.solicitudDeAlta();
        solicitud.setFechaNacimiento("1995-03-13");

        assertThatThrownBy(() -> servicio.registrar(solicitud)).isInstanceOf(ValidacionException.class);
        verify(clienteRepository, never()).save(any());
    }

    @Test
    void registrarRechazaCurpDuplicada() {
        when(clienteRepository.existeCurp(CURP)).thenReturn(true);

        assertThatThrownBy(() -> servicio.registrar(DatosDePrueba.solicitudDeAlta()))
                .isInstanceOf(CurpDuplicadaException.class);
        verify(clienteRepository, never()).save(any());
    }

    @Test
    void registrarRechazaRfcDuplicado() {
        when(clienteRepository.existeRfc(RFC)).thenReturn(true);

        assertThatThrownBy(() -> servicio.registrar(DatosDePrueba.solicitudDeAlta()))
                .isInstanceOf(RfcDuplicadoException.class);
        verify(clienteRepository, never()).save(any());
    }

    @Test
    void registrarRechazaCorreoDuplicado() {
        when(clienteRepository.existeCorreo(CORREO)).thenReturn(true);

        assertThatThrownBy(() -> servicio.registrar(DatosDePrueba.solicitudDeAlta()))
                .isInstanceOf(ClienteYaRegistradoException.class);
        verify(clienteRepository, never()).save(any());
    }

    @Test
    void registrarRechazaSaldoInicialNegativo() {
        propiedades.setSaldoInicial(new BigDecimal("-1"));
        when(cuentaRepository.siguienteNumeroCuenta()).thenReturn(1000000001L);

        assertThatThrownBy(() -> servicio.registrar(DatosDePrueba.solicitudDeAlta()))
                .isInstanceOf(IllegalArgumentException.class);
        verify(clienteRepository, never()).save(any());
    }

    // -------------------------- Actualización --------------------------

    @Test
    void actualizarCambiaDatosPeroConservaCurpRfcYCuenta() {
        when(clienteRepository.buscarPorId(1)).thenReturn(Optional.of(DatosDePrueba.clienteExistente("hash")));
        when(clienteRepository.saveAndFlush(any(Cliente.class)))
                .thenAnswer(invocacion -> invocacion.getArgument(0));

        ClienteRequest cambios = new ClienteRequest();
        cambios.setId(1);
        DatosDePrueba.llenarDatos(cambios);
        cambios.setNombre("Fernanda");
        cambios.setCorreo("nuevo@correo.com");
        cambios.getDomicilio().setCodigoPostal("37000");

        GenericResponse envelope = servicio.actualizar(cambios);
        ClienteResponse respuesta = (ClienteResponse) envelope.getDatos();

        assertThat(respuesta.getNombre()).isEqualTo("Fernanda");
        assertThat(respuesta.getCorreo()).isEqualTo("nuevo@correo.com");
        assertThat(respuesta.getDomicilio().getCodigoPostal()).isEqualTo("37000");
        assertThat(respuesta.getCurp()).isEqualTo(CURP);
        assertThat(respuesta.getRfc()).isEqualTo(RFC);
        assertThat(respuesta.getCuenta().getNumeroCuenta()).isEqualTo(NUMERO_CUENTA);
    }

    @Test
    void actualizarConDatosInvalidosNoConsultaLaBaseDeDatos() {
        ClienteRequest cambios = new ClienteRequest();
        cambios.setId(1);
        DatosDePrueba.llenarDatos(cambios);
        cambios.setFechaNacimiento("12/03/1995");

        assertThatThrownBy(() -> servicio.actualizar(cambios)).isInstanceOf(ValidacionException.class);
        verify(clienteRepository, never()).buscarPorId(any());
    }

    @Test
    void actualizarSinIdEnElCuerpoRechazaLaSolicitudAntesDeConsultarLaBase() {
        ClienteRequest cambios = new ClienteRequest();
        DatosDePrueba.llenarDatos(cambios);

        assertThatThrownBy(() -> servicio.actualizar(cambios))
                .isInstanceOf(ValidacionException.class)
                .hasFieldOrPropertyWithValue("detalles", List.of("id: es obligatorio y debe ser un número entero"));
        verify(clienteRepository, never()).buscarPorId(any());
    }

    @Test
    void actualizarRechazaCorreoDeOtroCliente() {
        when(clienteRepository.buscarPorId(1)).thenReturn(Optional.of(DatosDePrueba.clienteExistente("hash")));
        when(clienteRepository.existeCorreoEnOtroCliente(CORREO, 1)).thenReturn(true);

        ClienteRequest cambios = new ClienteRequest();
        cambios.setId(1);
        DatosDePrueba.llenarDatos(cambios);

        assertThatThrownBy(() -> servicio.actualizar(cambios))
                .isInstanceOf(ClienteYaRegistradoException.class);
    }

    @Test
    void actualizarRechazaClienteDadoDeBaja() {
        Cliente inactivo = DatosDePrueba.clienteExistente("hash");
        inactivo.darDeBaja();
        when(clienteRepository.buscarPorId(1)).thenReturn(Optional.of(inactivo));

        ClienteRequest cambios = new ClienteRequest();
        cambios.setId(1);
        DatosDePrueba.llenarDatos(cambios);

        assertThatThrownBy(() -> servicio.actualizar(cambios))
                .isInstanceOf(ClienteInactivoException.class);
    }

    // --------------------------- Baja lógica ---------------------------

    @Test
    void darDeBajaDesactivaClienteEInactivaSuCuentaSinBorrarNada() {
        Cliente existente = DatosDePrueba.clienteExistente("hash");
        when(clienteRepository.buscarPorId(1)).thenReturn(Optional.of(existente));

        ClienteRequest baja = new ClienteRequest();
        baja.setId(1);
        servicio.darDeBaja(baja);

        assertThat(existente.isActivo()).isFalse();
        assertThat(existente.getCuenta().getEstatus()).isEqualTo(EstatusCuenta.INACTIVA);
        verify(clienteRepository).save(existente);
        verify(clienteRepository, never()).delete(any());
        verify(clienteRepository, never()).deleteById(any());
    }

    // ----------------------------- Consultas -----------------------------

    @Test
    void consultarPorIdInexistenteLanzaClienteNoEncontrado() {
        when(clienteRepository.buscarPorId(99)).thenReturn(Optional.empty());

        assertThatThrownBy(() -> servicio.consultarPorId(99))
                .isInstanceOf(ClienteNoEncontradoException.class);
    }

    @Test
    void consultarPorIdDeOtroClienteSeDeniegaAntesDeConsultarLaBaseDeDatos() {
        doThrow(new AccesoDenegadoException()).when(controlAcceso).verificarPropietario(2);

        assertThatThrownBy(() -> servicio.consultarPorId(2))
                .isInstanceOf(AccesoDenegadoException.class);

        verify(clienteRepository, never()).buscarPorId(2);
    }

    @Test
    void consultarTodosSoloDevuelveElClienteAutenticado() {
        when(controlAcceso.obtenerClienteAutenticado()).thenReturn(1);
        when(clienteRepository.buscarPorId(1)).thenReturn(Optional.empty());

        assertThat((List<?>) servicio.consultarTodos().getDatos()).isEmpty();
    }

    @Test
    void consultarCombinaFiltrosYLimitaLaBusquedaAlClienteAutenticado() {
        LocalDate desde = LocalDate.parse("2025-01-01");
        LocalDate hasta = LocalDate.parse("2025-12-31");
        when(controlAcceso.obtenerClienteAutenticado()).thenReturn(1);
        when(clienteRepository.buscarPorCriterios(any()))
                .thenReturn(List.of(DatosDePrueba.clienteExistente("hash")));
        ClienteRequest criterios = new ClienteRequest();
        criterios.setCurp(CURP.toLowerCase());
        criterios.setRfc(RFC.toLowerCase());
        criterios.setCorreo(CORREO.toUpperCase());
        criterios.setNumeroCuenta(NUMERO_CUENTA);
        criterios.setActivo(true);
        criterios.setFechaRegistroDesde(desde);
        criterios.setFechaRegistroHasta(hasta);

        GenericResponse envelope = servicio.consultar(criterios);
        List<?> resultados = (List<?>) envelope.getDatos();

        assertThat(resultados).hasSize(1);
        assertThat(((ClienteResponse) resultados.get(0)).getCurp()).isEqualTo(CURP);
        assertThat(criteriosEnviados()).usingRecursiveComparison().isEqualTo(CriteriosBusquedaCliente.builder()
                .clienteId(1).curp(CURP).rfc(RFC).correo(CORREO).numeroCuenta(NUMERO_CUENTA).activo(true)
                .fechaRegistroDesde(desde).fechaRegistroHasta(hasta).build());
    }

    @Test
    void consultaConRequestEspecificoConservaLosFiltrosYElAlcanceDelTitular() {
        LocalDate desde = LocalDate.parse("2025-01-01");
        LocalDate hasta = LocalDate.parse("2025-12-31");
        when(controlAcceso.obtenerClienteAutenticado()).thenReturn(1);
        when(clienteRepository.buscarPorCriterios(any())).thenReturn(List.of());

        ConsultaClienteRequest criterios = new ConsultaClienteRequest();
        criterios.setActivo(true);
        criterios.setFechaRegistroDesde(desde);
        criterios.setFechaRegistroHasta(hasta);

        assertThat((List<?>) servicio.consultar(criterios).getDatos()).isEmpty();
        assertThat(criteriosEnviados()).usingRecursiveComparison().isEqualTo(CriteriosBusquedaCliente.builder()
                .clienteId(1).activo(true).fechaRegistroDesde(desde).fechaRegistroHasta(hasta).build());
    }

    @Test
    void consultarRechazaRangoDeFechasInvertidoAntesDeConsultarLaBase() {
        ClienteRequest criterios = new ClienteRequest();
        criterios.setFechaRegistroDesde(LocalDate.parse("2025-12-31"));
        criterios.setFechaRegistroHasta(LocalDate.parse("2025-01-01"));

        assertThatThrownBy(() -> servicio.consultar(criterios))
                .isInstanceOf(ValidacionException.class)
                .hasMessageContaining("rango de fechas");
        verify(clienteRepository, never()).buscarPorCriterios(any());
    }

    @Test
    void consultaRechazaCamposQueNoSonCriteriosDeBusqueda() {
        ClienteRequest criterios = new ClienteRequest();
        criterios.setNombre("Zayda");

        assertThatThrownBy(() -> servicio.consultar(criterios))
                .isInstanceOf(ValidacionException.class)
                .hasFieldOrProperty("detalles");
        verify(clienteRepository, never()).buscarPorCriterios(any());
    }

    @Test
    void consultasRechazanParametrosInvalidos() {
        assertThatThrownBy(() -> servicio.consultarPorId(0)).isInstanceOf(ValidacionException.class);
        assertThatThrownBy(() -> servicio.consultarPorCurp("ABC")).isInstanceOf(ValidacionException.class);
        assertThatThrownBy(() -> servicio.consultarPorRfc("ABC")).isInstanceOf(ValidacionException.class);
        assertThatThrownBy(() -> servicio.consultarPorCorreo("sin-arroba")).isInstanceOf(ValidacionException.class);
        assertThatThrownBy(() -> servicio.consultarPorNumeroCuenta("123")).isInstanceOf(ValidacionException.class);
        assertThatThrownBy(() -> servicio.consultarRegistradosEntre("2026-02-01", "2026-01-01"))
                .isInstanceOf(ValidacionException.class);
        assertThatThrownBy(() -> servicio.consultarRegistradosEntre("01/02/2026", null))
                .isInstanceOf(ValidacionException.class);
    }

    private CriteriosBusquedaCliente criteriosEnviados() {
        ArgumentCaptor<CriteriosBusquedaCliente> captor = ArgumentCaptor.forClass(CriteriosBusquedaCliente.class);
        verify(clienteRepository).buscarPorCriterios(captor.capture());
        return captor.getValue();
    }
}
